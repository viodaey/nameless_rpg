extends StoryMap
## Where the boat comes out of the light. Weather Permitting: help Azuur back to his old post.

const WHO := "Azuur"
const QUILL := Vector2(586, 692)
## Where the wind takes each page: it flies up twice before you can catch it
const PAGES := [
	[Vector2(300, 690), Vector2(400, 780), Vector2(250, 790)],
	[Vector2(1000, 620), Vector2(940, 720), Vector2(1050, 780)],
	[Vector2(600, 410), Vector2(470, 470), Vector2(640, 340)],
]
## On the sand above the last cliff. No path goes there
const LONE_POST := Vector2(196, 170)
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
	_islet()
	if Secrets.around("shore"):
		prop("post", LONE_POST)
		add_interactable(LONE_POST + Vector2(0, 6), "Read", _lone_post, 34)
	if quests.stage("lamp") > 0:
		# the anchor chain of the last city, see skyway.gd
		prop("sky_chain", Skyway.CHAIN)
		add_interactable(Skyway.CHAIN + Vector2(0, 14), "Climb", _climb, 34)
		mark(Skyway.CHAIN + Vector2(0, 20), func(): return quests.stage("lamp") == 1)
	if quests.done("storm"):
		_minutes()
	_talk = add_interactable(at, "Talk", _azuur, 44)
	$Gate1.body_entered.connect(_gate.bind(1))
	$Gate2.body_entered.connect(_gate.bind(2))
	$Top.body_entered.connect(_gate.bind(3))

# --- the island: you see it from the beach, but there is no boat to it ---------

const ISLET := Vector2(60, 446)
const ISLET_LAYER := 1 << 10

func _islet() -> void:
	prop("islet", ISLET + Vector2(0, 22)).z_index = -8
	prop("three_cups", ISLET + Vector2(4, -10))
	var spot := add_interactable(ISLET + Vector2(4, -4), "Look", func(): await narrate([
		"A flat stone, with three cups on it. One of them is broken.",
		"There is a letter scratched under each cup. An R, a W, and a J."]), 26)
	spot["away"] = true
	# the sea is one big wall, so whoever is on the island gets walls of its own
	var shore := StaticBody2D.new()
	shore.collision_layer = ISLET_LAYER
	shore.collision_mask = 0
	for i in 16:
		var c := CollisionShape2D.new()
		var s := SegmentShape2D.new()
		s.a = Vector2.from_angle(TAU * i / 16) * Vector2(36, 18)
		s.b = Vector2.from_angle(TAU * (i + 1) / 16) * Vector2(36, 18)
		c.shape = s
		shore.add_child(c)
	shore.position = ISLET + Vector2(0, 11)
	add_child(shore)
	Field.ferry(self, Vector2(158, 440), ISLET + Vector2(20, 2), _on_islet)

func _on_islet(yes: bool) -> void:
	player_body.collision_mask = ISLET_LAYER if yes else 1
	player_body.disabled_spawn = yes

func _enter() -> void:
	if player_body.position.distance_to(ISLET) < 48:
		_on_islet(true)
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

func _lone_post() -> void:
	await Secrets.read("shore")
	if not Secrets.around("shore"):
		return
	var windy := inv.party().filter(func(m): return m.species.element == "wind" and m.hp > 0)
	if windy.is_empty():
		await narrate(["Something moves behind the trees. It looks at who is with you, and stays there."])
		return
	await Secrets.meet(self, "shore", LONE_POST + Vector2(40, 0), windy[0].shown_name())

func _arrive() -> void:
	freeze()
	var j := actor("hooded_figure", $BoatSpot.position + Vector2(0, -14), true)
	look("right")
	await arrived()
	await pause(0.8)
	await narrate(["There. The other side."], quests.ferryman())
	await pan($AzuurBeach.position + Vector2(-20, 0), 1.2)
	await narrate(["You there! Stay off that cliff!"], "???")
	await pan(Vector2.INF, 0.8)
	await narrate(["One of the sky people. I thought they were all gone.",
		"The boat is yours from now on. It knows the way back. I'm going to walk."], quests.ferryman())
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
		await narrate(["Go on. I'm right behind you."], WHO)
		release()
		return
	if quests.stage("storm") == 0:
		await narrate(["You came through the waterfall. So you have seen the paintings, and now you think we were storm gods.",
			"We were just people. We had cities up there. When the war came, we watched it for six years and did nothing.",
			"On the last night I gave an order. After that there were no more cities."], WHO)
		await narrate(["My old guard post is up there. Every time I come near it, that storm strikes. The others say it's my punishment.",
			"But my star charts are still up there, and I need them."], WHO)
	elif quests.stage("storm") == 2:
		await narrate(["Ready? It has been growling at me this whole time."], WHO)
	if await dialog.choose(WHO, "Will you walk up there with me?", ["Lead the way, captain", "Not now"]) == 0:
		await narrate(["If you see a circle on the ground, get out of it."], WHO)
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
		await _fight(["Halt! You can't come up here, Captain Azuur! That storm wakes up as soon as you come near!", "There are EGGS up there!"], ["birdman_evo1", "birdman_evo1"], 1)
	elif which == 2 and stage == 2 and not player.flags.get("storm_talk", false):
		player.flags["storm_talk"] = true
		freeze()
		await narrate(["Do you hear that? With every step I take, it gets faster.", "It doesn't sound angry."], WHO)
		release()
	elif which == 3 and stage == 2:
		await _fight(["This far and no further! You dropped the sky on that mountain!", "Our grandmothers LIVED up there!"], ["birdman_Evo2", "birdman_evo1", "birdman_evo1"], 2)

func _fight(lines: Array, ids: Array, number: int) -> void:
	freeze()
	var foes: Array[AnimatedSprite2D] = []
	for i in ids.size():
		foes.append(actor(ids[i], player_body.position + Vector2(-26 + i * 52, -64), i == 0, false))
	await narrate(lines, "The flock")
	if number == 1:
		await narrate(["They were born on the ground. They only know what they were told. Be careful, the lightning hits whoever moves!"], WHO)
	for f in foes:
		f.queue_free()
	release()
	player.flags["storm_fight"] = number
	sceneManager.start_battle({"enemies": ids, "lvl": Areas.STORY["storm"][number - 1], "can_escape": false,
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
		await narrate(["It hit them as well. It never hurt our own people before.", "Come on. One more cliff."], WHO)
	elif number == 2:
		_on_top()

func _on_top() -> void:
	freeze()
	following = false
	await arrived()
	await walk(azuur, $AzuurTop.position)
	look_at_point(azuur.position)
	await narrate(["My post. The charts should be under that stone, and..."], WHO)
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
	await narrate(["...", "That's Pip. My storm hound. When she barks, it thunders.",
		"I told her to stay. I said I'd be right back. And then there was nothing to come back to, and I was too ashamed to come up here.",
		"She smelled me. That's all it was. She was happy."], WHO)
	Sfx.play("yap")
	await narrate(["*yap!*"], "Pip")
	await narrate(["At ease, Pip. The war is over."], WHO)
	t = create_tween().set_parallel()
	for c in clouds:
		t.tween_property(c, "modulate:a", 0.0, 1.2)
	await t.finished
	for c in clouds:
		c.queue_free()
	clouds.clear()
	player.flags["pup_stays"] = await dialog.choose(WHO, "She can't stay here alone. Where should she go?", ["She should stay with you", "She can come with me"]) == 0
	if player.flags["pup_stays"]:
		await narrate(["With me? ...Look at that tail.", "Here, take these. They were struck by lightning, but they still work."], WHO)
		inv.add_item(inv.item_id[5], 2)
		inv.add_item(inv.item_id[3], 2)
		await dialog.say("", "Got %s x2 and %s x2!" % [inv.item_id[5]._name, inv.item_id[3]._name], "green")
	else:
		pup.queue_free()
		await narrate(["Walk a lot, she likes that. And never tell her to stay if you don't mean it."], WHO)
		inv.add_monster(monSlot.create(Enemy.by_id("wolfelec_evo1"), clampi(player.lvl, 4, 13)))
		await dialog.say("", "Pip, the little Elecwolf, joined you!", "green")
	await narrate(["And here are the charts. The whole sky turns around one star. In the year of the war that star let go, and something woke up under the mountain.", "We knew it was coming. We voted on whether to warn the people below. I voted no.", "Now the next star is almost in its place. I don't know what happens then. But the wolves sound just like they did in those days."], WHO)
	if not quests.done("murr"):
		await narrate(["One of them I still dream about. The red one. He walked in front, and the army came behind him. At night you could see where he had been.",
			"He came out of the rock behind your waterfall. I don't know what became of him."], WHO)
	quests.finish("storm")
	_minutes()
	add_interactable($AzuurTop.position, "Talk", _azuur, 44)
	release()

func _climb() -> void:
	if Tonight.now():
		return
	sceneManager.goto_scene("res://Scenes/Story/skyway.tscn")

func _after() -> void:
	if quests.stage("lamp") == 1 and not player.flags.get("azuur_chain", false):
		player.flags["azuur_chain"] = true
		await narrate(["It came down in the night. That's an anchor chain, one of ours.",
			"I gave that city an order. I don't think I should be the first one to knock."], WHO)
		return
	if quests.done("lamp") and not player.flags.get("azuur_lamp", false):
		player.flags["azuur_lamp"] = true
		await narrate(["So there was one missing, and he waited.", "I counted cities that night. He counted people."], WHO)
		return
	if quests.stage("song") == 1 and not quests.heard(0):
		await narrate(["The song? Every people had one part, and nobody was told the others. Ours is the beginning.", "Listen."], WHO)
		if await Lute.learn("The start of the song, the part of the sky", quests.SONG.slice(0, 4)):
			player.flags["song_0"] = true
			await loosen_knot()
			await narrate(["That's it. The mountain has the middle, and the towns the end. I never heard theirs."], WHO)
			if quests.heard(1) and quests.heard(2):
				quests.advance("song", 2)
		return
	if quests.done("song"):
		await narrate(["The star stands still. This time I went and told everyone. It took all day."], WHO)
	else:
		await narrate(["No thunder. I keep waiting for it. One of the young ones asked me about the vote today. I told her."], WHO)


# --- The Minutes -------------------------------------------------------------

func _minutes() -> void:
	actor("birdman_Evo2", QUILL)
	add_interactable(QUILL + Vector2(0, 4), "Talk", _quill, 40)
	mark(QUILL, func(): return Tonight.can_ask("quill") or quests.stage("minutes") in [0, 2])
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
	await narrate([["\"Item one. The thing below the mountain will wake up this winter. Do we tell the ground?\"",
		"\"Captain Azuur: the ash blows the other way. Why bring bad news to people who can't do anything about it?\"",
		"\"In favour of telling them: four. Against: eleven. Next item: the leak in the east tower.\""][i]])
	if _pages.is_empty():
		quests.advance("minutes", 2)

func _quill() -> void:
	const WHO_Q := "Quill"
	freeze()
	if await Tonight.ask("quill", ["The whole flock can hear it. Three of them flew off, and nobody saw where to.", "The last time we knew, and stayed up here. Not this time. I'm coming."]):
		release()
		return
	match quests.stage("minutes"):
		0:
			await narrate(["Have you seen any paper? Three sheets?",
				"They're the minutes of our last meeting. They were in a box for three hundred years. I open it once, and the wind takes them."], WHO_Q)
			if not quests.done("murr"):
				await narrate(["My grandmother was there. She never talked about it. She only used to say: lights out, or the red one sees you."], WHO_Q)
			await narrate(["Can you catch them? They fly up when you come close, but they get tired."], WHO_Q)
			quests.advance("minutes", 1)
			_scatter()
		1:
			await narrate(["They can't be far. Two of them went over the meadow, and one went up the cliff."], WHO_Q)
		2:
			await narrate(["There they are. Eleven against four...",
				"Nobody ever told the young ones that we voted."], WHO_Q)
			var read := await dialog.choose(WHO_Q, "What should I do with it?", ["Read it out to everyone", "Put it back in the box"]) == 0
			player.flags["minutes_read"] = read
			if read:
				await narrate(["All of it? ...Yes. All of it."], WHO_Q)
			else:
				await narrate(["Then it goes back in the box. But I won't lock it."], WHO_Q)
			quests.finish("minutes")
			await gift([[5, 2], [3, 2]])
		_:
			if player.flags.get("minutes_read", false):
				await narrate(["I read it out. Nobody said anything for an hour."], WHO_Q)
			else:
				await narrate(["Nobody has asked about the box yet."], WHO_Q)
	release()
