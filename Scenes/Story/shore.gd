extends StoryMap
## Where the boat comes out of the light. Weather Permitting: help Azuur up the cliff.

const WHO := "Azuur"
const BIRDS: Array[String] = ["birdman_evo1", "birdman_evo1", "wolfwind_evo1", "wolfelec_evo1"]
## How far a bolt reaches on the map
const REACH := 26.0

var azuur: AnimatedSprite2D
var cloud: Sprite2D
var following := false
var _trail: Array[Vector2] = []
var _next_bolt := 3.0
var _marker: Label
var _talk := {}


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
		cloud = prop("cloud", at)
		cloud.z_index = 20
		_marker = mark(at + Vector2(0, -18))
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
	match await dialog.choose("", "Where do you want to go?", ["To the painted river", "To the dock", "Stay here"]):
		0: sceneManager.goto_scene(RIVER)
		1: sceneManager.goto_scene(OVERWORLD, Vector2(208, 300))

func _arrive() -> void:
	freeze()
	var j := actor("hooded_figure", $BoatSpot.position + Vector2(0, -14), true)
	look("right")
	await arrived()
	await pause(0.8)
	await narrate(["There. The other side.", "Nobody has painted this part yet. I suppose that is up to you."], quests.ferryman())
	await pan($AzuurBeach.position + Vector2(-20, 0), 1.2)
	await narrate(["HELLO! Could you stand a bit FURTHER AWAY, please?"], "???")
	await pan(Vector2.INF, 0.8)
	await narrate(["Him you have seen. Sixth picture. He won't bite, but I'd watch that cloud.",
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
		await narrate(["Lead the way! I'll be right behind you. Not TOO close."], WHO)
		release()
		return
	if quests.stage("storm") == 0:
		await narrate(["Further. Further. ...Oh, never mind, you're here now. Watch your hair.",
			"I put out a burning mountain once, you know. I dragged a thunderstorm all the way there. On foot, because you can't fly with one of these.",
			"The fire went out. The storm never went away. That was a long time ago, and it has been raining on me ever since."], WHO)
		await narrate(["If I could get to the top of that cliff, I could perhaps push it off. But the flock up there won't let me through. I'm bad for the nests."], WHO)
	elif quests.stage("storm") == 2:
		await narrate(["Ready for the rest? I've been standing in one puddle this whole time."], WHO)
	if await dialog.choose(WHO, "Will you walk up there with me?", ["Lead the way, stormbringer", "Not now"]) == 0:
		await narrate(["When you see a circle on the ground, don't be in it. That is really all I've learned in all those years."], WHO)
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
	if cloud:
		cloud.position = azuur.position + Vector2(sin(Time.get_ticks_msec() / 700.0) * 3.0, -46)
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
		await _fight(["Halt! Not one step further with that weather!", "There are EGGS up there!"], ["birdman_evo1", "birdman_evo1"], 1)
	elif which == 2 and stage == 2 and not player.flags.get("storm_talk", false):
		player.flags["storm_talk"] = true
		freeze()
		await narrate(["Do you hear that? The thunder. It isn't very deep, for thunder.", "I've had this cloud for ages, and lately I get the feeling that it is scared of ME."], WHO)
		release()
	elif which == 3 and stage == 2:
		await _fight(["You again! And you brought it closer!", "Fine. Then we knock you off the cliff, and the cloud with you."], ["birdman_Evo2", "birdman_evo1", "birdman_evo1"], 2)

func _fight(lines: Array, ids: Array, number: int) -> void:
	freeze()
	var foes: Array[AnimatedSprite2D] = []
	for i in ids.size():
		foes.append(actor(ids[i], player_body.position + Vector2(-26 + i * 52, -64), i == 0, false))
	await narrate(lines, "The flock")
	if number == 1:
		await narrate(["They are right, you know. But I can't stay down there forever either. Remember: it hits whoever moves!"], WHO)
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
		await narrate(["Ha! Did you see that? They hit themselves with it!", "Come on. One more cliff, and then the top."], WHO)
	elif number == 2:
		_on_top()

func _on_top() -> void:
	freeze()
	following = false
	await arrived()
	await walk(azuur, $AzuurTop.position)
	look_at_point(azuur.position)
	await narrate(["This is it. High enough. Now I only have to... push..."], WHO)
	var light := ColorRect.new()
	light.color = Color(1, 1, 1, 0.8)
	light.size = Vector2(1120, 1200)
	light.z_index = 90
	add_child(light)
	var t := create_tween()
	t.tween_property(light, "color:a", 0.0, 0.5)
	t.parallel().tween_property(cloud, "modulate:a", 0.0, 0.9)
	await t.finished
	light.queue_free()
	cloud.queue_free()
	cloud = null
	var pup := prop("pup", $AzuurTop.position + Vector2(-26, 4))
	await narrate(["*yap!*"], "The curse")
	await narrate(["...", "That is a puppy.", "All those years. It was lost, it crawled into the first cloud it saw, and every time it barked... Oh, you poor little thing."], WHO)
	await narrate(["*yap!* The hair on your arms stands up."], "The curse")
	player.flags["pup_stays"] = await dialog.choose(WHO, "It should be with someone who can take care of it. What do you think?", ["It should stay with you", "It can come with me"]) == 0
	if player.flags["pup_stays"]:
		await narrate(["With me? ...I did carry it all this way.", "I'll teach it to bark away from the nests. Here, take these. I found them, they were all struck by lightning, but they still work."], WHO)
		inv.add_item(inv.item_id[5], 2)
		inv.add_item(inv.item_id[3], 2)
		await dialog.say("", "Got %s x2 and %s x2!" % [inv.item_id[5]._name, inv.item_id[3]._name], "green")
	else:
		pup.queue_free()
		await narrate(["Good. Walk a lot, it likes that. And don't let it sleep on metal."], WHO)
		inv.add_monster(monSlot.create(Enemy.by_id("wolfelec_evo1"), fair_lvl(3, 13)))
		await dialog.say("", "The little Elecwolf joined you!", "green")
	await narrate(["Look at that. Blue. I had forgotten it was blue.", "Those paintings, on the wall behind the light. Whoever made them got my beak right. Tell them that."], WHO)
	quests.finish("storm")
	add_interactable($AzuurTop.position, "Talk", _azuur, 44)
	release()

func _after() -> void:
	if quests.stage("song") == 1 and not quests.heard(0):
		await narrate(["The lullaby? The wind knows the start of it. It used to blow over that village every evening, when the bell rang.", "Listen."], WHO)
		if await Lute.learn("The start of the song, as the wind hums it", quests.SONG.slice(0, 4)):
			player.flags["song_0"] = true
			await narrate(["That's it. Strange, it sounds different from what the old ferryman hums."], WHO)
			if quests.heard(1) and quests.heard(2):
				quests.advance("song", 2)
		return
	if quests.done("song"):
		await narrate(["I can fly again. I still walk most of the time. You get to talk to people."], WHO)
	else:
		await narrate(["Dry feathers. You have no idea."], WHO)
