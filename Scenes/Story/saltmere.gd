extends StoryMap
## Saltmere, the last town that burned before Emberwick. No Wood Needed.
## Three hearths still burn. Every few seconds they call, and pull you closer. Whoever comes while they call
## is thrown back, so you have to come in between. Behind every fire is a piece of the town as it was.

const QUIET := 1.2
const WARN := 0.5
const CALL := 1.0
const REACH := 230.0
const PULL := 42.0
const SKULL := "Roy's skull"
## The chimneys that Tilly's rhyme is about: which ruin, who lived there, what you see
const CHIMNEYS := {
	"smith": [Vector2(1070, 540), "An anvil, sunk halfway into the ground. This was the smith's house."],
	"baker": [Vector2(110, 270), "An iron oven door, and a row of baking tins that have become one tin. This was the baker's house."],
	"nets": [Vector2(1090, 250), "Hundreds of little lead weights, in the pattern of a net that isn't there any more. A net maker lived here."],
	"home": [Vector2(410, 610), "A small hearth. In front of it, two stools: a big one and a little one."],
}
const RHYME: Array[String] = ["smith", "baker", "nets", "home"]
const RHYME_TEXT := "Knock for the smith, who is up before light. Knock for the baker, whose oven is bright. Knock for the nets that are out every night. Then knock at my own door, and hold on tight."

## Where in the rhythm the hearths are, in seconds
var beat := 0.0
var fires := {}
var _throwing := false
var _come := Label.new()
var _low := AudioStreamPlayer.new()
var _ruin_light: Color
var _cast: Array[Node2D] = []
var _knocked: Array[String] = []
## What to do after winning the fight that was started here
var _won := Callable()
var _maud_mark: Label


func _setup() -> void:
	quests.advance("hearths", 1)
	_ruin_light = $Light.color
	$ThenGround.modulate.a = 0
	$Then.modulate.a = 0
	$Then.hide()
	add_interactable($BoatSpot.position, "Boat", func(): StoryMap.sail("saltmere"), 44)
	add_interactable($Table.position, "Look", narrate.bind(["A table, laid for four. The plates have melted into the wood. Nobody had got up."]), 40)
	add_interactable($Wood.position, "Look", narrate.bind(["A pile of firewood, neatly stacked, and grey with age. It is the only thing in Saltmere that didn't burn. Nobody had needed it for years."]), 40)
	add_interactable($Ropes.position, "Look", narrate.bind(["Mooring ropes, for six boats. Five of them are still tied to something black. The sixth was untied. Somebody was out on the water that night."]), 40)
	add_interactable($Well.position + Vector2(0, 8), "Look", narrate.bind(["The well is full to the brim. There was more than enough water.", "But you don't put out a fire that has been so good to you."]), 40)
	add_interactable($Doorpost.position, "Look", _doorpost, 40)
	for i in 3:
		if not player.flags.get("hearth_%d" % i, false):
			_light_hearth(i)
	if quests.done("hearths"):
		_put_shoe()
	elif quests.stage("hearths") == 3:
		mark($Doorpost.position)
	if quests.done("song") and not player.flags.get("murr_dead", false):
		_wall()
	world_enemies.assign(["cinderwraith", "cinderwraith", "wolffire_evo1", "wolffire_evo2"].map(Enemy.by_id))
	min_lvl = 7
	max_lvl = 18
	add_chest($ChestWoods, inv.item_id[3], 2)
	add_chest($ChestBehind, inv.item_id[5], 2)
	add_chest($ChestBeach, inv.item_id[0], 3)
	for k in CHIMNEYS:
		add_interactable(CHIMNEYS[k][0] + Vector2(16, -2), "Look", _chimney.bind(k), 30)
	add_interactable($Maud.position + Vector2(0, 12), "Talk", _maud, 40)
	if not player.flags.get("maud", false) or (quests.done("hearths") and not player.flags.get("maud_tilly", false)):
		_maud_mark = mark($Maud.position)
	_come.text = "come"
	_come.scale = Vector2(0.5, 0.5)
	_come.add_theme_font_size_override("font_size", 34)
	_come.add_theme_color_override("font_color", Color("ffc0d8"))
	_come.add_theme_color_override("font_outline_color", Color("3a1024"))
	_come.add_theme_constant_override("outline_size", 10)
	_come.z_index = 60
	_come.modulate.a = 0
	add_child(_come)
	_low.stream = load("res://Scenes/Story/note_2.wav")
	_low.pitch_scale = 0.5
	add_child(_low)

func _enter() -> void:
	if player.flags.get("saltmere_seen", false):
		return
	player.flags["saltmere_seen"] = true
	freeze()
	await arrived()
	await narrate(["Saltmere. Nothing is left standing but the chimneys. Between them, the ash is moving.", "It has been three hundred years. In some of the hearths there is still a fire, and nobody has put any wood on it."])
	release()


# --- the hearths -------------------------------------------------------------

func hearth(i: int) -> Vector2:
	return get_node("Hearth%d" % i).position

func calling() -> bool:
	return beat > QUIET + WARN

func _light_hearth(i: int) -> void:
	var frames := SpriteFrames.new()
	frames.set_animation_speed("default", 7)
	for f in 4:
		var a := AtlasTexture.new()
		a.atlas = texture("town_hearth_fire")
		a.region = Rect2(f * 28, 0, 28, 26)
		frames.add_frame("default", a)
	var fire := AnimatedSprite2D.new()
	fire.sprite_frames = frames
	fire.texture_filter = TEXTURE_FILTER_NEAREST
	fire.centered = false
	fire.offset = Vector2(-14, -14)
	# behind the player, in front of the chimney
	fire.position = hearth(i) + Vector2(0, -9)
	fire.play()
	var light := PointLight2D.new()
	light.name = "Light"
	light.texture = texture("light")
	light.texture_scale = 2.2
	light.color = Color("ff8fb0")
	fire.add_child(light)
	add_child(fire)
	fires[i] = fire
	add_interactable(hearth(i) + Vector2(0, 10), "The fire", _touch.bind(i), 34)

## The burning hearth that has you in its reach, or -1
func _near_fire() -> int:
	var best := -1
	var best_d := REACH
	for i in fires:
		var d := player_body.position.distance_to(hearth(i))
		if d < best_d:
			best = i
			best_d = d
	return best

func _physics_process(delta: float) -> void:
	var i := _near_fire()
	# the fire wants you for itself
	player_body.disabled_spawn = i != -1
	if i == -1 or not player_body.can_move():
		beat = 0.0
		_come.modulate.a = 0
		for f in fires.values():
			f.get_node("Light").energy = 1.0
			f.modulate = Color.WHITE
		return
	var before := calling()
	beat = fmod(beat + delta, QUIET + WARN + CALL)
	var strength := clampf((beat - QUIET) / WARN, 0, 1)
	fires[i].get_node("Light").energy = 1.0 + strength * 1.6
	fires[i].modulate = Color.WHITE.lerp(Color(1.7, 1.4, 1.7), strength)
	_come.position = hearth(i) + Vector2(-_come.size.x * 0.25, -58)
	_come.modulate.a = strength
	if not calling():
		return
	if not before:
		_low.play()
	var way := (hearth(i) - player_body.position).normalized()
	player_body.move_and_collide(way * PULL * delta)
	# half a second to let go of the key
	if beat > QUIET + WARN + 0.3 and Input.get_vector("left", "right", "up", "down").dot(way) > 0.35:
		_throw_back(i)

func _throw_back(i: int) -> void:
	if _throwing:
		return
	_throwing = true
	freeze()
	var way := (player_body.position - hearth(i)).normalized()
	if way == Vector2.ZERO:
		way = Vector2.DOWN
	fires[i].modulate = Color(3, 2.4, 3)
	look_at_point(hearth(i))
	for step in 22:
		player_body.move_and_collide(way * (9.0 - step * 0.38))
		await get_tree().physics_frame
	if not player.flags.get("hearth_lesson", false):
		player.flags["hearth_lesson"] = true
		await narrate(["The fire called, and you came. It throws you back, and burns a little higher than before.", "It lives on that. Come closer when it is quiet. When it calls, stand still, or walk away."])
	else:
		dialog.toast("It called, and you came")
	beat = 0.0
	_throwing = false
	player_body.frozen = false

func _touch(i: int) -> void:
	if calling():
		await _throw_back(i)
		return
	freeze()
	look_at_point(hearth(i))
	if await dialog.choose("", "The fire leans towards you. It needs no wood. All it needs is somebody who comes when it calls, and you came when it was silent.", ["Stay standing", "Sit down for a moment"]) == 1:
		await sceneManager.fade(1.0, 1.0)
		player_body.position = $Square.position
		await sceneManager.fade(0.0, 1.0)
		await narrate(["It was warm. You have no idea how long you sat there. Something, luckily, made you get up."])
		player_body.frozen = false
		return
	if i == 2 and not player.flags.get("chimney_down", false):
		await narrate(["You stay standing. The fire doesn't get any smaller. Behind it, the chimney takes a deep breath."])
		_won = func():
			player.flags["chimney_down"] = true
			freeze()
			await arrived()
			await _put_out(2)
		player_body.frozen = false
		sceneManager.start_battle({"enemies": ["hearth_golem"], "lvl": fair_lvl(7, 18), "can_escape": true, "rule": HearthRule.new()})
		return
	await _put_out(i)

func after_battle(result: String) -> void:
	super(result)
	var next := _won
	_won = Callable()
	if result == "won" and next.is_valid():
		next.call()

func _put_out(i: int) -> void:
	var fire: AnimatedSprite2D = fires[i]
	fires.erase(i)
	_remove_interactable(hearth(i) + Vector2(0, 10))
	player.flags["hearth_%d" % i] = true
	var t := create_tween()
	t.tween_property(fire, "modulate:a", 0.0, 1.2)
	t.parallel().tween_property(fire.get_node("Light"), "energy", 0.0, 1.2)
	await t.finished
	fire.queue_free()
	await narrate(["It waits for you to sit down. You don't. It gets smaller, and then it goes out, like anything that nobody listens to."])
	await _vision(i)
	if fires.is_empty():
		quests.advance("hearths", 2)
	else:
		dialog.toast("%d of 3 hearths are out" % (3 - fires.size()))
	release()


# --- the neighbour, and the rhyme --------------------------------------------

func _maud() -> void:
	freeze()
	if _maud_mark:
		_maud_mark.queue_free()
		_maud_mark = null
	if quests.done("hearths") and not player.flags.get("maud_tilly", false):
		player.flags["maud_tilly"] = true
		await narrate(["They're out. All three. I walked up to the well, and then I just... kept walking. Because I wanted to.", "There is a little shoe by that door. And a name.",
			"Tilly. She was called TILLY. Three hundred years, and all we ever had was \"the girl from Saltmere\"."], "Maud")
		await narrate(["Here. I always bring too much. I never know how long I'm going to stand there."], "Maud")
		inv.add_item(inv.item_id[4], 2)
		inv.add_item(inv.item_id[2], 5)
		await dialog.say("", "Got %s x2 and %s x5!" % [inv.item_id[4]._name, inv.item_id[2]._name], "green")
	elif quests.done("song") and not player.flags.get("murr_dead", false):
		await narrate(["Somebody is building over there. Big fellow. Horns. I didn't know what to say to him, so I left him a bucket."], "Maud")
	elif not player.flags.get("maud", false):
		player.flags["maud"] = true
		await narrate(["Not too close to those fires! I say that every year, and there is never anybody to say it to. I'm Maud.",
			"My family comes from here. One girl got out, a very long time ago, and we're all descended from her. She never told anyone how. Only that somebody had knocked.",
			"So once a year I come with a bucket, to put them out. I have never got past the well. They call, and then I notice that I'm walking, and I go home."], "Maud")
		await narrate(["She left us one thing, and that is a skipping rhyme. Every child in my family knows it, and nobody knows what it's for."], "Maud")
		await narrate([RHYME_TEXT], "Maud", "blue")
	else:
		await narrate(["How does it go again..."], "Maud")
		await narrate([RHYME_TEXT], "Maud", "blue")
	release()

## The chimneys still sound. In the right order they open something
func _chimney(who: String) -> void:
	var open: bool = player.flags.get("chimneys", false)
	if open:
		await narrate([CHIMNEYS[who][1]] + (["The stone at the back of the hearth is open. The hollow behind it is just big enough for one child."] if who == "home" else []))
		return
	if await dialog.choose("", CHIMNEYS[who][1], ["Knock on the chimney", "Leave it"]) == 1:
		return
	freeze()
	_low.stream = load("res://Scenes/Story/note_%d.wav" % RHYME.find(who))
	_low.pitch_scale = 0.75
	_low.play()
	await pause(0.7)
	_low.stream = load("res://Scenes/Story/note_2.wav")
	_low.pitch_scale = 0.5
	if RHYME[_knocked.size()] == who:
		_knocked.append(who)
		if _knocked.size() < RHYME.size():
			dialog.toast("It sounds, clear and long, all through the town")
		else:
			player.flags["chimneys"] = true
			await narrate(["The fourth chimney answers. At the back of the hearth a stone turns aside. Behind it is a hollow with a blanket, a candle end and a rag doll. This is where a child would hide.",
				"She had put some things aside here, for if she ever came back."])
			inv.add_item(inv.item_id[5], 3)
			inv.add_item(inv.item_id[4], 2)
			await dialog.say("", "Got %s x3 and %s x2!" % [inv.item_id[5]._name, inv.item_id[4]._name], "green")
		release()
		return
	_knocked.clear()
	await narrate(["It gives a dull thud. Something in the soot wakes up, and it isn't pleased." if player.flags.get("maud", false) else "It gives a dull thud, and something in the soot wakes up. Perhaps there is somebody here who knows how this works."])
	release()
	sceneManager.start_battle({"enemies": ["cinderwraith"], "lvl": fair_lvl(6, 17, -1)})


# --- the town as it was ------------------------------------------------------

func _show_then(on: bool, light := Color.WHITE, time := 1.4) -> void:
	$Then.show()
	var t := create_tween().set_parallel()
	# what wasn't there yet
	var later: Array = [$Maud, $MaudBoat, $ChestWoods, $ChestBehind, $ChestBeach] + fires.values()
	if _maud_mark:
		later.append(_maud_mark)
	for n in later:
		t.tween_property(n, "self_modulate:a", 0.0 if on else 1.0, time)
	for f in fires.values():
		f.get_node("Light").visible = not on
	t.tween_property($ThenGround, "modulate:a", 1.0 if on else 0.0, time)
	t.tween_property($Then, "modulate:a", 1.0 if on else 0.0, time)
	t.tween_property($Now, "modulate:a", 0.0 if on else 1.0, time)
	t.tween_property($Light, "color", light if on else _ruin_light, time)
	for n in _cast:
		if not on:
			t.tween_property(n, "modulate:a", 0.0, time * 0.6)
	await t.finished
	if not on:
		$Then.hide()
		for n in _cast:
			n.queue_free()
		_cast.clear()

func person(kind: String, pos: Vector2, right := false) -> Sprite2D:
	var s := prop("town_" + kind, pos)
	s.flip_h = right
	_cast.append(s)
	return s

func _vision(i: int) -> void:
	# you are only watching
	player_body.modulate.a = 1.0
	hero.modulate.a = 0.45
	match i:
		0: await _first_winter()
		1: await _one_voice()
		2: await _last_evening()
	await _show_then(false)
	await pan(Vector2.INF, 0.8)
	hero.modulate.a = 1.0

func _first_winter() -> void:
	person("woman", Vector2(286, 366), true)
	person("man", Vector2(330, 370))
	pan(Vector2(310, 370), 1.0)
	await _show_then(true, Color(0.86, 0.92, 1.0))
	await narrate(["No wood at all! Come and look, it burns on nothing!"], "Woman")
	await narrate(["And what does it want for that?"], "Fisherman")
	await narrate(["Nothing. It only likes it when we come and sit with it."], "Woman")

func _one_voice() -> void:
	for p in [["woman", 552, 476, true], ["man", 646, 480, false], ["old", 566, 516, true], ["man2", 636, 520, false]]:
		person(p[0], Vector2(p[1], p[2]), p[3])
	var girl := person("girl", Vector2(600, 548), true)
	pan(Vector2(600, 490), 1.4)
	await _show_then(true, Color(1.0, 0.86, 0.74))
	await narrate(["Lovely evening. Come and sit."], "Woman")
	await narrate(["Lovely evening. Come and sit."], "Fisherman")
	await narrate(["Lovely evening. Come and sit."], "Everyone")
	girl.flip_h = false
	await narrate(["Why are you all saying it at the same time?"], "Girl")
	await narrate(["Nobody answers her. In every house the fire burns a little higher."])

func _last_evening() -> void:
	var murr := actor("murr", Vector2(690, 300), false, false)
	_cast.append(murr)
	pan(Vector2(620, 250), 1.0)
	await _show_then(true, Color(0.5, 0.5, 0.78))
	await walk(murr, Vector2(640, 236), 40.0)
	await narrate(["A demon stands at the door. Everything in him has been told to burn this place. He lifts one enormous hand.", "He knocks."])
	var girl := person("girl", Vector2(600, 216), true)
	await narrate(["Everybody's sitting by the fire. They won't get up."], "Girl")
	await narrate(["Run."], "Murr")
	girl.flip_h = false
	var t := create_tween()
	t.tween_property(girl, "position", Vector2(470, 250), 1.0)
	t.tween_property(girl, "position", Vector2(250, 60), 2.0)
	t.parallel().tween_property(girl, "modulate:a", 0.0, 2.0)
	await pause(0.7)
	var shoe := prop("shoe", Vector2(520, 246))
	_cast.append(shoe)
	await t.finished
	await walk(murr, Vector2(548, 246), 40.0)
	shoe.hide()
	await narrate(["He picks something up, very carefully. Then he does what he was told."])
	# the fire comes out of the chimneys
	await create_tween().tween_property($Light, "color", Color(1.05, 0.42, 0.32), 1.6).finished
	murr.hide()
	var roy := person("roy", Vector2(600, 742), false)
	person("boat", Vector2(636, 792))
	await pan(Vector2(600, 700), 1.6)
	await narrate(["A boat comes in. There is one boy in it, with a net full of fish."])
	await narrate(["Mother? ...Tilly?", "TILLY!"], "Boy")
	roy.flip_h = true
	await narrate(["He has seen the demon walk away. He hasn't seen anybody run."])


# --- the shoe ----------------------------------------------------------------

func _put_shoe() -> void:
	prop("shoe", $Doorpost.position + Vector2(0, -12))

func _doorpost() -> void:
	if quests.stage("hearths") == 3:
		await _home()
		return
	await narrate(["A doorpost with notches in it, to see how fast the children grew. The highest one says \"Roy\". The lowest one says \"Tilly\". Both stop in the same year."])
	if quests.done("hearths"):
		await narrate(["The little shoe stands next to it, neatly, the way you do when you come home."])
		await _roy_knows()

func _home() -> void:
	freeze()
	await narrate(["You put the shoe down by the door, under the notch that says \"Tilly\". Above it, in the same handwriting, is \"Roy\"."])
	_put_shoe()
	for l in find_children("*", "Label", false, false):
		if l.text == "!":
			l.queue_free()
	quests.finish("hearths")
	if not await _roy_knows():
		await narrate(["He was out on the water. Nobody ever told him that she got away."])
	inv.add_item(inv.item_id[5], 2)
	await dialog.say("", "Under the doorstep somebody had saved something. Got %s x2." % inv.item_id[5]._name, "green")
	release()

## Once, as soon as Roy's skull is with you
func _roy_knows() -> bool:
	if quests.stage("bones") == 0 or player.flags.get("roy_home", false):
		return false
	player.flags["roy_home"] = true
	await narrate(["That's our door.", "I was out fishing. I saw it burn from the water, and I counted all of them as dead. Every one. I never even asked.",
		"He KNOCKED?"], SKULL)
	await narrate(["The skull is silent for a very long time."])
	await narrate(["She'd be furious with me, you know. She never could stand it when somebody started before they had all the facts."], SKULL)
	return true

## After the song, if Murr is alive
func _wall() -> void:
	var at := Vector2(408, 354)
	prop("town_new_wall", at)
	prop("town_bucket", at + Vector2(42, 4))
	var body := StaticBody2D.new()
	var c := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(60, 12)
	c.shape = r
	body.position = at + Vector2(0, 8)
	body.add_child(c)
	add_child(body)
	add_interactable(at + Vector2(10, 20), "Look", narrate.bind(["A new wall, of large stones. Whoever is building it has very big hands, and hasn't done this before.",
		"Next to it is a bucket of clean water. That is from somebody else."]), 40)
