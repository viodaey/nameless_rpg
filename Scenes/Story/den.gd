extends StoryMap
## The end of the halls, where the demon from the painting lives. Nobody Asked Him.
## Nobody says his name here before he has told it himself.

const NAME := "Murr"
const BOWLS := 4
## Here he is as big as he really is
const BIG := Vector2(1.5, 1.5)
const EMBER := Color("ff9a4a")
## How dark it is while he sleeps, and once he is gone
const ASLEEP := Color(0.2, 0.17, 0.25)
const EMPTY := Color(0.5, 0.47, 0.58)
## Where his eyes are in the picture
const EYES: Array[Vector2] = [Vector2(6, 21), Vector2(11, 21)]

var murr: AnimatedSprite2D
var bowls: Array[Sprite2D] = []
var _eyes: Node2D
var _glow: PointLight2D
var _hall_light: Color
var _way_in: Vector2
var _waking := false


## Nobody plays anything here, until you know who he is
func music_now() -> String:
	return music if quests.done("murr") else ""

func _who() -> String:
	return quests.demon()

func _alive() -> bool:
	return not player.flags.get("murr_dead", false)

## He has seen you. That only happens once
func awake() -> bool:
	return player.flags.get("murr_awake", false) or quests.done("murr")

func _setup() -> void:
	quests.advance("murr", 2)
	player.flags["met_murr"] = true
	_way_in = player_body.position
	_hall_light = $Dark.color
	$Fire.set_meta("energy", $Fire.energy)
	# a save from the middle of the end
	if not _alive() and not quests.done("murr"):
		quests.finish("murr")
		quests.advance("hearths", 1)
	$Exit.body_entered.connect(func(body):
		if body == player_body and not sceneManager.busy and not dialog.is_open:
			sceneManager.goto_scene(_way_out()))
	for i in BOWLS:
		_add_bowl(i)
	add_interactable($Bell.position + Vector2(0, 14), "Look", _bell, 40)
	if quests.stage("hearths") in [3, quests.DONE]:
		$Shoe.hide()
	else:
		add_interactable($Shoe.position + Vector2(0, 8), "Look", _shoe, 36)
		mark($Shoe.position, func(): return quests.stage("hearths") == 2)
	add_interactable($TallySpot.position + Vector2(0, 12), "Look", _tally, 40)
	if not _alive() or quests.stage("song") in [3, 4]:
		$MurrBody.queue_free()
		if not _alive():
			_cold()
			add_interactable($Murr.position + Vector2(0, 20), "Look", _empty_bed, 44)
		return
	# his feet stay where they were
	murr = actor("murr", $Murr.position - Vector2(0, 16 * (BIG.y - 1)), false, false)
	murr.scale = BIG
	add_interactable($Murr.position + Vector2(0, 24), "Talk", _murr, 54)
	if quests.done("murr"):
		if quests.stage("song") == 1 and not quests.heard(1):
			mark($Bell.position)
		return
	mark($Murr.position + Vector2(0, -20), func(): return awake() and _alive() and not quests.done("murr") and not player_body.frozen)
	if not awake():
		_asleep()

func _enter() -> void:
	player_body.disabled_spawn = true
	_find_floor()
	if not _alive() or awake():
		return
	freeze()
	await arrived()
	await pause(0.8)
	await narrate(["It's warm here. The back wall is breathing."])
	release()
	_say_where()
	# somebody who saved past the line
	if _is_near():
		_near(player_body)

## Until the Warden is beaten there is no way through the halls. That can only happen with an old save
func _way_out() -> String:
	return BELLS if player.flags.get("warden_down", false) and not quests.done("murr") else RIVER

## This hall was a lot smaller once, and somebody may have saved in it
func _find_floor() -> void:
	if arrive_at == Vector2.INF:
		return
	await get_tree().physics_frame
	await get_tree().physics_frame
	if player_body.test_move(player_body.global_transform, Vector2.ZERO):
		player_body.position = _way_in


# --- the fires around the nest -----------------------------------------------

func _add_bowl(i: int) -> void:
	# the marker is where it stands, and everybody is 16 pixels above that
	var s := prop("bowl_cold", get_node("Bowl%d" % (i + 1)).position + Vector2(0, -16))
	var body := StaticBody2D.new()
	var c := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(20, 8)
	c.shape = r
	c.position = Vector2(0, 11)
	body.add_child(c)
	s.add_child(body)
	var light := PointLight2D.new()
	light.name = "Light"
	light.texture = texture("light")
	light.texture_scale = 3.4
	light.color = EMBER
	light.position = Vector2(0, -14)
	light.energy = 0.0
	s.add_child(light)
	bowls.append(s)
	if _alive() and awake():
		_burn(i, 0.0)

func _burn(i: int, time := 0.7) -> void:
	bowls[i].texture = texture("bowl_fire")
	bowls[i].hframes = 4
	Sfx.put("amb_fire", bowls[i], 150)
	var t := bowls[i].create_tween()
	if time > 0:
		t.tween_property(bowls[i].get_node("Light"), "energy", 1.8, time * 0.25)
	t.tween_property(bowls[i].get_node("Light"), "energy", 0.65, time)

func _go_out(i: int) -> void:
	bowls[i].frame = 0
	bowls[i].hframes = 1
	bowls[i].texture = texture("bowl_cold")
	bowls[i].create_tween().tween_property(bowls[i].get_node("Light"), "energy", 0.0, 0.5)
	for a in bowls[i].find_children("*", "AudioStreamPlayer2D", false, false):
		a.queue_free()

func _cold() -> void:
	$Dark.color = EMPTY
	$Fire.energy = 0.0


# --- he wakes up -------------------------------------------------------------

## A dark shape against the back wall, that is all you see of him
func _asleep() -> void:
	$Dark.color = ASLEEP
	$Fire.energy = 0.0
	$TallyLight.set_meta("energy", $TallyLight.energy)
	$TallyLight.energy = 0.0
	murr.self_modulate = Color(0.12, 0.09, 0.12)
	murr.pause()
	murr.scale = BIG * Vector2(1.06, 0.84)
	var t := murr.create_tween().set_loops()
	t.tween_property(murr, "scale:y", BIG.y * 0.88, 1.9).set_trans(Tween.TRANS_SINE)
	t.tween_property(murr, "scale:y", BIG.y * 0.84, 2.3).set_trans(Tween.TRANS_SINE)
	murr.set_meta("sleep", t)
	# enough to see where you walk
	_glow = PointLight2D.new()
	_glow.texture = texture("light")
	_glow.texture_scale = 1.8
	_glow.color = Color("a9a4c4")
	_glow.energy = 0.6
	player_body.add_child(_glow)
	_eyes = Node2D.new()
	var bright := CanvasItemMaterial.new()
	bright.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	for at in EYES:
		var e := ColorRect.new()
		e.color = Color("ffb347")
		e.size = Vector2(2, 2)
		e.position = murr.offset + at
		e.material = bright
		e.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_eyes.add_child(e)
	_eyes.hide()
	murr.add_child(_eyes)
	$Near.body_entered.connect(_near)

func _near(body: Node2D) -> void:
	if body != player_body or _waking or awake():
		return
	_waking = true
	while sceneManager.busy or dialog.is_open or player_body.frozen:
		await get_tree().process_frame
	_waking = false
	if awake() or not _is_near():
		return
	freeze()
	await _wake_up()
	await _offer(false)

## "Near" is a line from wall to wall
func _is_near() -> bool:
	return player_body.position.y < $Near.position.y + 16

func _blink(time: float) -> void:
	_eyes.hide()
	await pause(time)
	_eyes.show()

## Silence, two eyes, and then the fires, one by one
func _wake_up() -> void:
	player.flags["murr_awake"] = true
	var him := murr.position + Vector2(0, -6)
	look_at_point(murr.position)
	Sfx.around("")
	var dim := create_tween().set_parallel()
	var lamps := {$BellLight: $BellLight.energy, $ShoeLight: $ShoeLight.energy, $TallyLight: $TallyLight.get_meta("energy")}
	for l in [$BellLight, $ShoeLight, _glow]:
		dim.tween_property(l, "energy", 0.12, 1.4)
	await pause(1.8)
	Sfx.play("el_wind", -4, 0.5)
	zoom(1.25, 3.0)
	await pan(him, 2.6)
	await pause(0.9)
	_eyes.show()
	Sfx.play("stomp", 0, 0.4)
	await pause(1.3)
	await _blink(0.16)
	await pause(0.9)
	zoom(1.0, 3.4)
	for i in bowls.size():
		_burn(i)
		Sfx.play("el_fire", 0, 0.75 - 0.08 * i)
		Sfx.play("stomp", 0, 0.5)
		shake(2.0 + i, 0.35)
		var share := float(i + 1) / bowls.size()
		var t := create_tween().set_parallel()
		t.tween_property($Dark, "color", ASLEEP.lerp(_hall_light, share), 0.6)
		t.tween_property(murr, "self_modulate", Color(0.12, 0.09, 0.12).lerp(Color.WHITE, share * share), 0.6)
		await pause(0.95 - 0.12 * i)
	await pause(0.7)
	# he gets up
	murr.get_meta("sleep").kill()
	murr.play("idle")
	var up := create_tween()
	up.tween_property(murr, "scale", BIG * Vector2(0.96, 1.1), 0.5).set_trans(Tween.TRANS_BACK)
	up.tween_property(murr, "scale", BIG, 0.25)
	Sfx.play("hit_big", 2, 0.4)
	Sfx.play("stomp", 2, 0.35)
	_dust()
	shake(8.0, 1.2)
	_eyes.hide()
	var back := create_tween().set_parallel()
	back.tween_property($Fire, "energy", $Fire.get_meta("energy"), 1.0)
	for l in lamps:
		back.tween_property(l, "energy", lamps[l], 1.0)
	back.tween_property(_glow, "energy", 0.0, 1.0)
	await pause(1.8)
	Sfx.around("den")
	await dialog.choose(_who(), "How many of you are there?", ["Just me.", "..."])
	await narrate(["They used to send forty."], _who())

## The roof lets go of what has been lying on it
func _dust() -> void:
	var p := CPUParticles2D.new()
	p.position = murr.position + Vector2(0, -150)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(240, 6)
	p.direction = Vector2.DOWN
	p.spread = 8
	p.gravity = Vector2(0, 130)
	p.initial_velocity_min = 10
	p.initial_velocity_max = 60
	p.lifetime = 1.7
	p.amount = 90
	p.one_shot = true
	p.explosiveness = 0.5
	p.color = Color(0.72, 0.6, 0.52, 0.8)
	p.scale_amount_max = 2.0
	p.z_index = 40
	add_child(p)
	p.create_tween().tween_callback(p.queue_free).set_delay(4.0)

func _process(_delta: float) -> void:
	for i in bowls.size():
		if bowls[i].hframes > 1:
			bowls[i].frame = (Time.get_ticks_msec() / 130 + i) % bowls[i].hframes
	# he keeps an eye on you
	if is_instance_valid(murr) and murr.scale == BIG and absf(player_body.position.x - murr.position.x) > 12:
		murr.flip_h = player_body.position.x > murr.position.x


# --- what there is to see ----------------------------------------------------

func _clue(key: String) -> void:
	if quests.done("murr") or player.flags.get("clue_" + key, false):
		return
	player.flags["clue_" + key] = true
	dialog.toast("You could say something about this (%d of 3)" % ["bell", "shoe", "tally"].filter(func(k): return player.flags.get("clue_" + k, false)).size())

func _bell() -> void:
	Sfx.play("bell")
	if quests.stage("song") == 1 and not quests.heard(1):
		await _bell_song()
		return
	await narrate(["A bronze bell with a crack in it. It says \"EMBERWICK\".",
		"There are claw marks on it, but they are shallow. Somebody strong carried this, very carefully."])
	_clue("bell")

func _shoe() -> void:
	if quests.stage("hearths") == 2:
		await _take_shoe()
		return
	await narrate(["A child's shoe, burnt at the heel. It stands on a clean piece of cloth."])
	_clue("shoe")

func _tally() -> void:
	await narrate(["Marks on the wall, fifty-seven of them. There is a name next to each one: Oldford. Three Chimneys. Saltmere. They are towns.",
		"Only the one before Saltmere has no name.",
		"After the last mark there is one empty spot."])
	_clue("tally")

func _empty_bed() -> void:
	await narrate(["The nest is empty. It is cold in here."] if not quests.done("hearths") else ["The nest is empty. The cloth where the shoe stood is still clean."])



# --- him ---------------------------------------------------------------------

func _murr() -> void:
	freeze()
	look_at_point(murr.position)
	if quests.done("murr"):
		await _after()
		release()
		return
	if not awake():
		await _wake_up()
	await _offer(true)

## eager: the tests go straight to the fight
func _offer(eager: bool) -> void:
	var i := await dialog.choose("", "There are things in this hall you could look at first.", ["Look around first", "Step forward"])
	if i == 0 and not (dialog.auto and eager):
		await narrate(["Take your time."], _who())
		await _look_back()
		release()
		return
	# he has said this before, if you have fought him
	if not player.book.has("murr"):
		await narrate(["You've seen the painting. It's true. Come on, then."], _who())
	await _look_back()
	release()
	sceneManager.start_battle({"enemies": ["murr"], "lvl": Areas.STORY["murr"], "can_escape": true, "rule": _rule()})

func _look_back() -> void:
	if camera.position != Vector2.ZERO:
		await pan(Vector2.INF, 0.8)

func _rule() -> SpeakRule:
	var r := SpeakRule.new()
	r.free_to_leave = true
	return r

func after_battle(result: String) -> void:
	super(result)
	if result != "won":
		return
	freeze()
	var talked: bool = sceneManager.battle_setup["rule"].peace
	if not talked:
		# he lies where he fell
		player.flags["murr_dead"] = true
		murr.pause()
		murr.self_modulate = Color(0.5, 0.42, 0.45)
		murr.scale = BIG * Vector2(1.1, 0.7)
	await arrived()
	if talked:
		await _peace()
	else:
		await _dead()
	quests.finish("murr")
	await _still_burning()
	if not talked:
		inv.add_item(inv.item_id[5], 1)
		await dialog.say("", "Got %s x1." % inv.item_id[5]._name, "green")
	release()

## Leads to No Wood Needed, in saltmere.gd
func _still_burning() -> void:
	if _alive():
		await narrate(["One more thing, if you have a boat. Some of the fires in Saltmere never went out. I can't go near them."], NAME)
	else:
		await narrate(["The last mark on the wall, \"Saltmere\", is warm when you touch it. A boat could take you there."])
	quests.advance("hearths", 1)

func _take_shoe() -> void:
	freeze()
	await narrate(["There is a name in the shoe: \"Tilly\". And below it: \"Saltmere\"."])
	if murr:
		await narrate(["So you saw her.", "I was told to burn that town. Nobody had told me not to knock.",
			"Take it home for me, will you?"], NAME)
	else:
		await narrate(["He knocked, and she ran."])
	$Shoe.hide()
	_remove_interactable($Shoe.position + Vector2(0, 8))
	quests.advance("hearths", 3)
	release()

func _dead() -> void:
	shake(7.0, 3.0)
	for i in 4:
		Sfx.play("stomp", -2.0 * i, 0.4)
		await pause(0.6)
	await narrate(["The demon is dead. It takes a while before the floor stops shaking."])
	await pan($Murr.position, 1.0)
	for i in bowls.size():
		_go_out(i)
		Sfx.play("el_wind", -6, 0.6)
		create_tween().tween_property($Dark, "color", _hall_light.lerp(ASLEEP, (i + 1.0) / bowls.size()), 0.5)
		await pause(0.7)
	create_tween().tween_property($Fire, "energy", 0.0, 0.8)
	await sceneManager.fade(1.0, 1.0)
	murr.queue_free()
	murr = null
	if has_node("MurrBody"):
		$MurrBody.queue_free()
	for i in interactables.duplicate():
		if i["prompt"] == "Talk":
			interactables.erase(i)
	for l in find_children("*", "Label", false, false):
		if l.text == "!":
			l.queue_free()
	add_interactable($Murr.position + Vector2(0, 20), "Look", _empty_bed, 44)
	_cold()
	camera.position = $TallySpot.position - player_body.position
	await pause(0.5)
	await sceneManager.fade(0.0, 1.0)
	await narrate(["There is still one empty spot on the wall."])
	await pan(Vector2.INF, 1.2)
	await pause(1.0)
	await narrate(["It gets late. The bell doesn't ring."])

func _peace() -> void:
	await narrate(["Something below us calls. You don't hear it. You just notice that you are already walking. It said come, and I came. It said burn, and I burned.",
		"Above Emberwick a girl rang a bell. It wasn't an order. It was just a bell. I turned around.",
		"I told the others how to stop it. We tried, one night. It went wrong."], _who())
	await narrate(["There is an old scar below his shoulder. He puts his claw over it."])
	if await dialog.choose(_who(), "I changed sides. Does that count for anything?", ["Not for the fifty-seven.", "It counts for the fifty-eighth."]) == 0:
		await narrate(["No. I didn't think so."], _who())
	else:
		await narrate(["...", "Nobody has ever counted that one."], _who())
	await narrate(["Murr. That's my name. It isn't on the painting."], NAME)
	await narrate(["Let me teach you something. It's the only good thing I ever did with fire."], NAME)
	player.learn("keepWarm_1")
	await dialog.say("", "You learned Keep Warm! It heals everyone on your side.", "green")

func _after() -> void:
	if player.flags.get("banner_broken", false) and not player.flags.get("glaive", false) and int(player.flags.get("feast", 0)) != 1:
		await Glaive.from_murr()
	elif quests.stage("hearths") == 2:
		await narrate(["It's quieter. You put them out, didn't you?", "The shoe is over there. You know whose it is now."], NAME)
	elif quests.done("hearths") and not player.flags.get("murr_shoe", false):
		player.flags["murr_shoe"] = true
		await narrate(["Is it by the door? ...Good.", "Fifty-seven towns, and I've brought back one shoe."], NAME)
	elif not player.flags.get("murr_patch", false):
		player.flags["murr_patch"] = true
		await narrate(["He looks at your blanket. At one piece of it, a grey one, for too long."])
		await dialog.choose(NAME, "...", ["What is it?"])
		await narrate(["Nothing. It's a good blanket."], NAME)
	elif quests.done("hearths") and player.flags.get("murr_shoe", false) and not player.flags.get("murr_door", false):
		player.flags["murr_door"] = true
		if await dialog.choose("", "One of the marks on his wall has no name.", ["Ask about it", "Leave it"]) == 0:
			await narrate(["That one was up in the hills. I knocked there, too. It was the first time I tried.",
				"Nobody opened. They were all at home."], NAME)
			await narrate(["I never found out what it was called. There was nobody left to ask."], NAME)
		else:
			player.flags.erase("murr_door")
	elif quests.done("song"):
		await narrate(["I went to Saltmere. I'm building a wall there. Somebody left me a bucket of water. She didn't say anything."], NAME)
	elif quests.stage("song") == 1 and not quests.heard(1):
		await narrate(["My part was the middle. I got it wrong when it mattered. Ask the bell. It remembers."], NAME)
	else:
		await narrate(["You came back.", "Sit down. It's warm here."], NAME)
		player.full_heal()
		await dialog.say("", "You are fully healed.", "green")

func _bell_song() -> void:
	freeze()
	await narrate(["You knock on the bell. It plays a tune, all by itself."])
	if await Lute.learn("The middle of the song, the part of the mountain", quests.SONG.slice(4, 8)):
		player.flags["song_1"] = true
		await loosen_knot()
		if quests.heard(0) and quests.heard(2):
			quests.advance("song", 2)
		if murr:
			await narrate(["Yes. Like that.", "That night one note went wrong. I had just been shot. I hoped nobody had noticed."], NAME)
	release()
