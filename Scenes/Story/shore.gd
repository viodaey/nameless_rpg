extends StoryMap
## Where the boat comes out of the light. Weather Permitting: help Azuur back to his old post.

const WHO := "Azuur"
const BIRDS: Array[String] = ["birdman_evo1", "birdman_evo1", "wolfwind_evo1", "wolfelec_evo1"]
const QUILL := Vector2(586, 692)
## Where the wind takes each page: it flies up twice before you can catch it
const PAGES := [
	[Vector2(300, 690), Vector2(400, 780), Vector2(250, 790)],
	[Vector2(1000, 620), Vector2(940, 720), Vector2(1050, 780)],
	[Vector2(600, 410), Vector2(470, 470), Vector2(640, 340)],
]
## How far a bolt reaches on the map
const REACH := 26.0

var azuur: AnimatedSprite2D
## The storm over the old guard post. It stays up there
var clouds: Array[Sprite2D] = []
var following := false
var _trail: Array[Vector2] = []
var _next_bolt := 3.0
var _marker: Label
var _talk := {}
## page number: {sprite, spot}
var _pages := {}


func _setup() -> void:
	world_enemies.assign(BIRDS.map(func(b): return Enemy.by_id(b)))
	add_interactable($BoatSpot.position, "Boat", _boat, 44)
	player_body.position = $BoatSpot.position + Vector2(36, 4)
	var at: Vector2 = $AzuurBeach.position
	if quests.stage("storm") == 2:
		at = $AzuurMeadow.position
	elif quests.done("storm"):
		at = $AzuurTop.position
	azuur = actor("azuur", at, false, quests.done("storm"))
	if quests.done("storm"):
		if player.flags.get("pup_stays", false):
			_pup($AzuurTop.position + Vector2(30, 6))
	else:
		for off in [Vector2(-70, -34), Vector2(0, -58), Vector2(74, -30)]:
			var c := prop("cloud", $AzuurTop.position + off)
			c.scale = Vector2(2, 2)
			c.z_index = 20
			clouds.append(c)
		_marker = mark(at + Vector2(0, -18))
	chest("ChestCliff", Vector2(1056, 84), inv.item_id[3], 2)
	chest("ChestWest", Vector2(236, 390), inv.item_id[0], 3)
	chest("ChestBeach", Vector2(1060, 1050), inv.item_id[1], 3)
	if quests.done("storm"):
		_minutes()
	_talk = add_interactable(at, "Talk", _azuur, 44)
	$Gate1.body_entered.connect(_gate.bind(1))
	$Gate2.body_entered.connect(_gate.bind(2))
	$Top.body_entered.connect(_gate.bind(3))

func _enter() -> void:
	if player.flags.get("arriving", false):
		player.flags.erase("arriving")
		_arrive()

func _pup(at: Vector2) -> void:
	var p := prop("pup", at)
	var t := p.create_tween().set_loops()
	t.tween_property(p, "position:y", at.y - 3, 0.18)
	t.tween_property(p, "position:y", at.y, 0.18)
	t.tween_interval(0.9)

func _boat() -> void:
	await StoryMap.sail("shore")

func _arrive() -> void:
	freeze()
	var j := actor("hooded_figure", $BoatSpot.position + Vector2(0, -14), true)
	look("right")
	await arrived()
	await pause(0.8)
	await narrate(["There. The other side.", "Nobody has painted this part yet. I suppose that is up to you."], quests.ferryman())
	await pan($AzuurBeach.position + Vector2(-20, 0), 1.2)
	await narrate(["You there! Stay off that cliff! ...As long as I'm with you, at least."], "???")
	await pan(Vector2.INF, 0.8)
	await narrate(["Him you have seen. Sixth picture. One of the sky people, from when there was still something up there. Keep an eye on that storm.",
		"The boat is yours from now on. It knows the way back, to the wall and to the dock. I'm going to walk."], quests.ferryman())
	await sceneManager.fade(1.0, 0.4)
	j.queue_free()
	await sceneManager.fade(0.0, 0.4)
	release()


# --- Azuur -------------------------------------------------------------------

func _azuur() -> void:
	freeze()
	look_at_point(azuur.position)
	azuur.flip_h = player_body.position.x > azuur.position.x
	if quests.done("storm"):
		await _after()
		release()
		return
	if following:
		await narrate(["Go on. I'll be right behind you. It will strike as soon as it notices me."], WHO)
		release()
		return
	if quests.stage("storm") == 0:
		await narrate(["You came through the light. So you have seen the wall, and now you think that we were storm gods. Everyone does.",
			"We were a people. We had cities up there, as big as this bay. We sold rain to the towns below. When the war came, we watched it for six years, because the ash blew the other way.",
			"And then it didn't, and we joined in, and on the last night I gave an order. After that there were no more cities."], WHO)
		await narrate(["That up there is the only storm we have left. It was my guard post. Anyone can walk past it, except when I'm with them. Then it strikes.",
			"The flock says that it is my sentence. They are probably right. But my star charts are up there, and I have to read them once more. Soon."], WHO)
	elif quests.stage("storm") == 2:
		await narrate(["Ready for the rest? It has been growling at me this whole time."], WHO)
	if await dialog.choose(WHO, "Will you walk up there with me?", ["Lead the way, captain", "Not now"]) == 0:
		await narrate(["When you see a circle on the ground, don't be in it. That is the whole of the training, by the way. We were not very good at the ground."], WHO)
		quests.advance("storm", 1)
		_start_walking()
	release()

func _start_walking() -> void:
	following = true
	_trail = [azuur.position]
	_next_bolt = 2.5
	interactables.erase(_talk)
	if _marker:
		_marker.queue_free()
		_marker = null
	for c in azuur.find_children("*", "StaticBody2D", true, false):
		c.queue_free()

func _physics_process(delta: float) -> void:
	for i in clouds.size():
		clouds[i].offset.x = -clouds[i].texture.get_width() / 2.0 + sin(Time.get_ticks_msec() / 900.0 + i * 2.0) * 4.0
	_blow()
	if not following or not player_body.can_move():
		return
	var last: Vector2 = _trail.back() if not _trail.is_empty() else azuur.position
	if last.distance_to(player_body.position) > 8:
		_trail.append(player_body.position)
	# in your footsteps, so he never gets stuck
	if _trail.size() > 6:
		var to := _trail[0]
		azuur.flip_h = to.x > azuur.position.x if absf(to.x - azuur.position.x) > 1 else azuur.flip_h
		azuur.play("run")
		azuur.position = azuur.position.move_toward(to, delta * (75.0 if _trail.size() < 14 else 120.0))
		if azuur.position.distance_to(to) < 1:
			_trail.pop_front()
	else:
		azuur.play("idle")
	_next_bolt -= delta
	if _next_bolt <= 0:
		_next_bolt = randf_range(2.0, 3.6)
		# where you will be if you keep going
		_bolt(player_body.position + player_body.velocity * 0.9 + Vector2.from_angle(randf() * TAU) * randf_range(0, 18))

## A circle, and a moment later lightning. Being in it hurts, but never kills.
func _bolt(at: Vector2) -> void:
	var ring := Polygon2D.new()
	var pts: PackedVector2Array = []
	for i in 24:
		pts.append(Vector2.from_angle(i * TAU / 24) * REACH * Vector2(1, 0.62))
	ring.polygon = pts
	ring.color = Color(1, 0.9, 0.35, 0.0)
	ring.position = at + Vector2(0, 14)
	ring.z_index = -1
	add_child(ring)
	var t := ring.create_tween()
	t.tween_property(ring, "color:a", 0.55, 1.0)
	await t.finished
	var b := prop("bolt", at)
	Sfx.play("bolt", -4)
	b.z_index = 30
	b.create_tween().tween_property(b, "modulate:a", 0.0, 0.35).set_delay(0.1)
	b.create_tween().tween_callback(b.queue_free).set_delay(0.5)
	ring.queue_free()
	var d := (player_body.position - at) / Vector2(1, 0.62)
	if d.length() < REACH and player_body.can_move():
		player.health = maxi(1, player.health - maxi(1, player.max_health / 10))
		dialog.toast("Struck by lightning! %d HP left" % player.health)
		hero.modulate = Color(3, 3, 1.5)
		create_tween().tween_property(hero, "modulate", Color.WHITE, 0.4)

func _gate(body: Node2D, which: int) -> void:
	if body != player_body or sceneManager.busy or dialog.is_open or player_body.frozen:
		return
	var stage := quests.stage("storm")
	if stage == 0 or stage == quests.DONE or not following:
		return
	if which == 1 and stage == 1:
		await _fight(["Halt! Captain Azuur doesn't come up here! That storm wakes up as soon as it smells him!", "There are EGGS up there!"], ["birdman_evo1", "birdman_evo1"], 1)
	elif which == 2 and stage == 2 and not player.flags.get("storm_talk", false):
		player.flags["storm_talk"] = true
		freeze()
		await narrate(["Do you hear that? Every step I take, it gets faster.", "I was a judge's son. I have seen a lot of people being punished. It never sounded this... excited."], WHO)
		release()
	elif which == 3 and stage == 2:
		await _fight(["This far and no further! You dropped the sky on that mountain!", "Our grandmothers' HOUSES were on it!"], ["birdman_Evo2", "birdman_evo1", "birdman_evo1"], 2)

func _fight(lines: Array, ids: Array, number: int) -> void:
	freeze()
	var foes: Array[AnimatedSprite2D] = []
	for i in ids.size():
		foes.append(actor(ids[i], player_body.position + Vector2(-26 + i * 52, -64), i == 0, false))
	await narrate(lines, "The flock")
	if number == 1:
		await narrate(["They were hatched on the ground. They have never seen a city, they only know whose fault it is. Remember: it hits whoever moves!"], WHO)
	for f in foes:
		f.queue_free()
	release()
	player.flags["storm_fight"] = number
	sceneManager.start_battle({"enemies": ids, "lvl": fair_lvl(2, 14, number - 1), "can_escape": false,
			"guest": Enemy.by_id("azuur"), "rule": StormRule.new()})

func after_battle(result: String) -> void:
	super(result)
	var number: int = player.flags.get("storm_fight", 0)
	player.flags.erase("storm_fight")
	if result != "won":
		return
	if number == 1:
		quests.advance("storm", 2)
		await arrived()
		await narrate(["It hit them as well. It was never supposed to do that, not our own people.", "Come on. One more cliff, and then my post."], WHO)
	elif number == 2:
		_on_top()

func _on_top() -> void:
	freeze()
	following = false
	await arrived()
	await walk(azuur, $AzuurTop.position)
	look_at_point(azuur.position)
	await narrate(["My post. It has hardly changed. The charts should be under that stone, and the guard..."], WHO)
	var light := ColorRect.new()
	light.color = Color(1, 1, 1, 0.8)
	light.size = Vector2(1120, 1200)
	light.z_index = 90
	add_child(light)
	var t := create_tween()
	t.tween_property(light, "color:a", 0.0, 0.5)
	var pup := prop("pup", $AzuurTop.position + Vector2(-26, 4))
	await t.finished
	light.queue_free()
	Sfx.play("yap")
	await narrate(["*yap!*"], "The guard")
	await narrate(["...", "That is Pip. That's my storm hound. They bark, and it thunders, that is how it worked.",
		"I told her: sit, stay, I'll be right back. And then there was no city to come back to, and I didn't dare to come up here.",
		"Every time I took a step up this cliff, she smelled me. It wasn't a sentence. She was GLAD."], WHO)
	Sfx.play("yap")
	await narrate(["*yap!* The hair on your arms stands up."], "Pip")
	await narrate(["At ease, Pip. The war is over. You were very good. You were much better than I was."], WHO)
	t = create_tween().set_parallel()
	for c in clouds:
		t.tween_property(c, "modulate:a", 0.0, 1.2)
	await t.finished
	for c in clouds:
		c.queue_free()
	clouds.clear()
	player.flags["pup_stays"] = await dialog.choose(WHO, "She has seen enough of this rock. What do you think?", ["She should stay with you", "She can come with me"]) == 0
	if player.flags["pup_stays"]:
		await narrate(["With me? After three hundred years of 'right back'? ...Look at that tail.", "I'll teach her to bark away from the nests. Here, take these. They were all struck by lightning, but they still work."], WHO)
		inv.add_item(inv.item_id[5], 2)
		inv.add_item(inv.item_id[3], 2)
		await dialog.say("", "Got %s x2 and %s x2!" % [inv.item_id[5]._name, inv.item_id[3]._name], "green")
	else:
		pup.queue_free()
		await narrate(["Good. Walk a lot, she likes that. And never tell her to stay if you don't mean it."], WHO)
		inv.add_monster(monSlot.create(Enemy.by_id("wolfelec_evo1"), fair_lvl(3, 13)))
		await dialog.say("", "Pip, the little Elecwolf, joined you!", "green")
	await narrate(["And here are the charts. Look. The whole sky turns around one star that stands still. It used to be this one, in the Dragon. In the year of the war it let go, and that is when the thing under the mountain woke up.", "We knew the date. We knew what was down there. We held a vote on whether we should tell the people below. I voted no.", "The next star is almost in its place. What is tied down by then stays tied. What is loose stays loose. And I don't like the sound of those wolves."], WHO)
	quests.finish("storm")
	_minutes()
	add_interactable($AzuurTop.position, "Talk", _azuur, 44)
	release()

func _after() -> void:
	if quests.stage("song") == 1 and not quests.heard(0):
		await narrate(["The song. So somebody is finally asking. Every people had one part, and nobody was told the others. Ours is the beginning. It goes the way the wind goes.", "I carried it down to that mountain myself, after six years of saying that it was none of our business. Listen."], WHO)
		if await Lute.learn("The start of the song, the part of the sky", quests.SONG.slice(0, 4)):
			player.flags["song_0"] = true
			await narrate(["That's it. The mountain has the middle, and the towns the end. I never learned if they got theirs right. I only know that it didn't close."], WHO)
			if quests.heard(1) and quests.heard(2):
				quests.advance("song", 2)
		return
	if quests.done("song"):
		await narrate(["The star stands still. It's the one in the Bear, exactly where the chart says. I went and told everyone, this time. The flock, the dock, some orcs. It took all day."], WHO)
	else:
		await narrate(["No thunder. I keep waiting for it. The young ones came to look at the charts today, and one of them asked about the vote. I told her."], WHO)


# --- The Minutes -------------------------------------------------------------

func _minutes() -> void:
	actor("birdman_Evo2", QUILL)
	add_interactable(QUILL + Vector2(0, 4), "Talk", _quill, 40)
	mark(QUILL, func(): return quests.stage("minutes") in [0, 2])
	if quests.stage("minutes") == 1:
		_scatter()

func _scatter() -> void:
	for i in PAGES.size():
		if not player.flags.get("page_%d" % i, false) and not _pages.has(i):
			_pages[i] = {"sprite": prop("page", PAGES[i][0]), "spot": 0, "flying": false}

func _blow() -> void:
	for i in _pages:
		var p: Dictionary = _pages[i]
		if p["flying"] or p["spot"] == 2 or not player_body.can_move() or player_body.position.distance_to(p["sprite"].position) > 46:
			continue
		p["flying"] = true
		p["spot"] += 1
		var to: Vector2 = PAGES[i][p["spot"]]
		var s: Sprite2D = p["sprite"]
		var t := create_tween()
		t.tween_property(s, "position", (s.position + to) / 2 + Vector2(0, -50), 0.7).set_trans(Tween.TRANS_SINE)
		t.tween_property(s, "position", to, 0.8).set_trans(Tween.TRANS_SINE)
		t.parallel().tween_property(s, "rotation", 0.0, 0.8).from(0.6)
		t.tween_callback(func():
			p["flying"] = false
			if p["spot"] == 2:
				add_interactable(to, "Catch", _catch.bind(i), 34))

func _catch(i: int) -> void:
	player.flags["page_%d" % i] = true
	_pages[i]["sprite"].queue_free()
	_pages.erase(i)
	_remove_interactable(PAGES[i][2])
	await narrate([["\"Item one. The thing below the mountain. The astronomer says: it wakes up this winter. Do we tell the ground?\"",
		"\"Azuur, captain of the guard: the ash is blowing the other way. Why would we bring bad news to people who can't do anything about it?\"",
		"\"In favour of telling them: four. Against: eleven. Any other business: the leak in the east tower.\""][i]])
	if _pages.is_empty():
		quests.advance("minutes", 2)

func _quill() -> void:
	const WHO_Q := "Quill"
	freeze()
	match quests.stage("minutes"):
		0:
			await narrate(["Have you seen any paper? Three sheets? I'm the secretary. My mother was too, and hers.",
				"We have the minutes of the meeting. THE meeting. Three hundred years in a box, and the first time I open it there's a gust of wind. I almost think it was on purpose."], WHO_Q)
			await narrate(["They're somewhere on this level and the one above. They fly up when you get close, but they never manage it more than twice."], WHO_Q)
			quests.advance("minutes", 1)
			_scatter()
		1:
			await narrate(["Three sheets. Two here in the meadow, west and east, and one on the level above. Just keep walking, they get tired before you do."], WHO_Q)
		2:
			await narrate(["There they are. Eleven against four. And then they talked about a leak.",
				"The young ones think that we were too late because the news was too late. Nobody has ever told them that we voted."], WHO_Q)
			var read := await dialog.choose(WHO_Q, "What should a secretary do with that?", ["Read it out to everyone", "Put it back in the box"]) == 0
			player.flags["minutes_read"] = read
			if read:
				await narrate(["All of it? Including the leak? ...Yes. Especially the leak."], WHO_Q)
			else:
				await narrate(["Then it goes back into the box. But I'm leaving the lid off. If somebody asks, I won't say that I don't know."], WHO_Q)
			quests.finish("minutes")
			await gift([[5, 2], [3, 2]])
		_:
			if player.flags.get("minutes_read", false):
				await narrate(["I read it out. It was silent for an hour. Then the smallest one asked who the four were, and now they all want to be called after them."], WHO_Q)
			else:
				await narrate(["Nobody has asked yet. But they do walk past the box a lot."], WHO_Q)
	release()
