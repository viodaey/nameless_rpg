extends MapScene
## Story here, in scene_progression["overworld"]:
## 0 start, 1 fighting beside the hooded figure, 2 rescued, 3 knows your name,
## 4 agreed to help

## His name, once you know it
var WHO: String:
	get:
		return quests.ferryman()
const HOODED: Enemy = preload("res://enemy_resources/npcs/hooded_figure.tres")
## The stone with two hollows, in the graveyard
const GRAVE := Vector2(440, 204)
## In the clearing with the broken cart, next to the hooded figure
const RESCUE_SPOT := Vector2(1042, 624)

@onready var _camera: Camera2D = $Player/Camera2D
@onready var _hero: AnimatedSprite2D = $Player/AnimatedSprite2D
@onready var _figure: AnimatedSprite2D = $"Hooded Figure"


func _setup() -> void:
	add_exit($CaveEntrance, "res://Scenes/Cave/cave_001.tscn", Vector2(0, 26), "", func(): return player.scene_progression["crypt"] > 0)
	add_exit($ForestEntrance, "res://Scenes/Forest/Forest.tscn", Vector2(34, -10))
	add_exit($H1Entrancefront, "res://Scenes/H1/H1.tscn", Vector2(0, 22), "south", _is_home.bind(Vector2(0, 14)))
	add_exit($H1Entranceback, "res://Scenes/H1/H1.tscn", Vector2(-24, -8), "west", _is_home.bind(Vector2(-14, 0)))
	add_interactable($Campfire.position, "Rest", _rest, 40)
	Sfx.put("amb_fire", $Campfire)
	var fall := Node2D.new()
	fall.position = Vector2(200, 100)
	add_child(fall)
	Sfx.put("amb_fall", fall, 420)
	add_interactable($Knight.position, "Talk", _knight, 40)
	add_interactable(_tile(71, 13), "Read", _stone, 40)
	add_interactable(_tile(51, 28), "Read", _signpost.bind("North: the crypt.  West: the dock.\nSouthwest, over the bridge: the forest.  East: the camp."), 28)
	add_interactable(_tile(72, 39), "Read", _signpost.bind("West: the crossroads.  East: the camp."), 28)
	add_interactable(_tile(29, 39), "Read", _signpost.bind("Forest ahead. Travel in company."), 28)
	add_chest($ChestCircle, inv.item_id[1], 2)
	add_chest($ChestLake, inv.item_id[0], 2)
	add_chest($ChestNorth, inv.item_id[2], 2)
	if player.scene_progression["crypt"] > 0:
		$Knight.position.x += 40
	for w in [[$Rescue/WolfEarth, "wolfearth_evo1"], [$Rescue/WolfNature, "wolfnature_evo1"]]:
		_dress(w[0], Enemy.by_id(w[1]))
	$RescueTrigger.body_entered.connect(func(body):
		if body == player_body and player.scene_progression["overworld"] < 2 and not player_body.frozen:
			_call_for_help())
	_show_rescue(player.scene_progression["overworld"] < 2)
	if player.scene_progression["overworld"] >= 2:
		add_interactable(_figure.position, "Talk", _hooded_figure, 40)
	mark(_figure.position, func(): return _figure.visible and _has_news())

	# behind the waterfall, once you have been there
	if player.flags.get("ride", false):
		var door := Sprite2D.new()
		door.texture = load("res://textures/story/cave_door.png")
		door.texture_filter = TEXTURE_FILTER_NEAREST
		door.position = Vector2(200, 78)
		door.z_index = -1
		add_child(door)
		add_interactable(Vector2(200, 100), "Behind the waterfall", func(): sceneManager.goto_scene(StoryMap.RIVER), 32)
		add_interactable(Vector2(208, 306), "Boat", _boat, 30)
	if quests.stage("bones") == 1:
		add_interactable(GRAVE, "Dig", _dig, 34)

func _enter() -> void:
	if player.scene_progression["overworld"] >= 2:
		return
	# also after losing the first fight: the cry for help comes again
	player.scene_progression["overworld"] = 0
	player_body.disabled_spawn = true
	if player.flags.get("intro", false):
		return
	player.flags["intro"] = true
	await get_tree().create_timer(0.8).timeout
	await dialog.say("", "You wake up beside a fire that you didn't light. Your boots are wet. There is no river here.")
	await dialog.say("", "Move with WASD or the arrow keys, press E to interact and Esc for the menu. Rest at the campfire whenever you are hurt.", "blue")

func _has_news() -> bool:
	var p := player.scene_progression
	return p["overworld"] in [2, 3] or (p["forest"] >= 3 and p["crypt"] == 0) or quests.stage("versions") == 4

func _tile(x: int, y: int) -> Vector2:
	return Vector2(x * 16 + 8, y * 16)

## Wolves look the same here as the ones that roam the map
func _dress(s: AnimatedSprite2D, e: Enemy) -> void:
	s.sprite_frames = e.map_frames if e.map_frames else e.animatedSprite
	s.scale = Vector2.ONE if e.map_frames else Vector2.ONE * e.map_scale
	s.centered = false
	var used := Rect2(s.sprite_frames.get_frame_texture("idle", 0).get_image().get_used_rect())
	s.offset = Vector2(-used.get_center().x, 16 / s.scale.y - used.end.y)
	s.flip_h = true
	s.play("idle")

## Before the rescue the hooded figure is at the broken cart, afterwards at the dock
func _show_rescue(on: bool) -> void:
	$Rescue.visible = on
	$Rescue/HoodedFigure/Body/Shape.set_deferred("disabled", not on)
	_figure.visible = not on


# --- the rescue --------------------------------------------------------------

func _call_for_help() -> void:
	player_body.frozen = true
	await dialog.say("???", "Hey! You there!")
	_look("left")
	await dialog.say("???", "Over here! Help me!")
	var away: Vector2 = $Rescue/HoodedFigure.position - player_body.position
	var t := create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(_camera, "position", away, 1.4)
	await t.finished
	await dialog.say("???", "I can't hold them off much longer...")
	t = create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(_camera, "position", Vector2.ZERO, 0.6)
	await t.finished
	# run to them, along the path
	_hero.play("move left")
	for spot in [Vector2(1140, 660), RESCUE_SPOT]:
		t = create_tween()
		t.tween_property(player_body, "position", spot, player_body.position.distance_to(spot) / 130.0)
		await t.finished
	_look("left")
	player.scene_progression["overworld"] = 1
	player.engagement = 0
	sceneManager.start_battle({
		"enemies": ["wolfearth_evo1", "wolfnature_evo1"],
		"lvl": 1,
		"can_escape": false,
		"guest": HOODED,
		"guest_hp": 0.6,
	})

func _look(dir: String) -> void:
	player_body.last_input = dir
	_hero.play("idle " + dir)

func after_battle(result: String) -> void:
	super(result)
	if player.flags.get("digging", false):
		player.flags.erase("digging")
		if result == "won":
			_dug()
		return
	if player.scene_progression["overworld"] != 1:
		return
	if result == "won":
		player.scene_progression["overworld"] = 2
		_thanks()
	else:
		player.scene_progression["overworld"] = 0

func _thanks() -> void:
	player_body.frozen = true
	$Rescue/WolfEarth.hide()
	$Rescue/WolfNature.hide()
	while sceneManager.busy:
		await get_tree().process_frame
	await get_tree().create_timer(0.5).timeout
	await dialog.say(WHO, "*panting* ...That should be the last of them.")
	await dialog.say(WHO, "I can usually hold my own against the wildlife. But they are more ferocious than ever, and they just kept coming.")
	await dialog.say(WHO, "I'm glad you showed up, stranger. Thank you.")
	await dialog.say(WHO, "You know how to handle yourself. I might still teach you a thing or two... and we could really use someone like you.")
	await dialog.say(WHO, "Come and see me at the dock when you have the time. It's where the river meets the mountains, northwest of here.")
	await dialog.say(WHO, "One last thing before you go. Let me see those wounds, and take these.")
	player.full_heal()
	inv.add_item(inv.item_id[0], 2)
	await dialog.say("", "You are fully healed. Got Potion x2!", "green")
	await sceneManager.fade(1.0, 0.6)
	_show_rescue(false)
	add_interactable(_figure.position, "Talk", _hooded_figure, 40)
	await sceneManager.fade(0.0, 0.6)
	await dialog.say("", "Monsters roam these fields. When something gets ready for a heavy blow, guard. When you are hurt, rest at the campfire.", "blue")
	player_body.disabled_spawn = false
	player_body.frozen = false
	player_body.grace(3.0)
	dialog.toast("Visit the hooded figure at the dock")


# --- people and things -------------------------------------------------------

func _rest() -> void:
	player.rest()
	await player.choose_moves()
	await dialog.say("", "You rest by the fire. Everyone is fully healed, and the game is saved.", "green")

## Nobody opens until Hanne is back
func _is_home(away: Vector2) -> bool:
	if quests.stage("hanne") >= 2:
		return true
	player_body.position += away
	_note()
	return false

func _note() -> void:
	await dialog.say("", "The door is locked. There is a note on it: \"Gone to the pixies' forest, to draw an orc. Back for supper. Hanne.\" Through the window you can see supper. It has been there since yesterday.")
	quests.advance("hanne", 1)

func _signpost(text: String) -> void:
	await dialog.say("Signpost", text)

func _stone() -> void:
	await dialog.say("", "The stone hums under your hand. Most of the runes have worn away.")
	await dialog.say("", "\"...laid to rest below the mountain, and may no one wake them.\"")

func _hooded_figure() -> void:
	if quests.stage("versions") == 4:
		await _confession()
		return
	if player.scene_progression["overworld"] == 2:
		await _introduce()
	if player.scene_progression["forest"] < 3:
		if player.scene_progression["overworld"] == 3:
			await _ask_for_help()
		else:
			await dialog.say(WHO, "You should check the forest, southwest of here. The pixies will not last without help.")
			await _offer_healing()
		return
	player.scene_progression["overworld"] = 4
	if player.scene_progression["crypt"] == 0:
		if not player.flags.get("forest_told", false):
			player.flags["forest_told"] = true
			await dialog.say(WHO, "So the forest still stands. You have my thanks, %s." % player._name)
			await dialog.say(WHO, "The orcs wanted the crystal, didn't they? They aren't the first. Before I send you anywhere else, there is something you should see.")
		if await _offer_ride():
			return
		await dialog.say(WHO, "Now then. What once was a resting place for the fallen has been disturbed. Something evil is spreading in the crypt.")
		await dialog.say(WHO, "You stayed alive in that forest. Are you brave enough to stop whatever is down there?")
		if not "Multistrike_1" in player.flags.get("learned", []):
			await dialog.say(WHO, "There are a lot of them down there, and they won't wait their turn. I said that I might teach you a thing or two. Give me that sword. No, by the handle. Watch.")
			player.learn("Multistrike_1")
			await dialog.say("", "You learned Multistrike! It hits every enemy.", "green")
		await dialog.say(WHO, "Tell the knight that I sent you.")
		player.scene_progression["crypt"] = 1
		create_tween().tween_property($Knight, "position:x", $Knight.position.x + 40, 1.0)
	elif player.scene_progression["crypt"] == 1:
		await dialog.say(WHO, "The crypt awaits. Do not go in there alone.")
		await _offer_healing()
	else:
		for l in _what_now():
			await dialog.say(WHO, l)
		await _offer_healing()
	await _offer_ride()

# --- the boat ----------------------------------------------------------------

## What he has to say depends on what you have been up to
func _what_now() -> Array:
	if quests.done("song"):
		return ["The wolves were in tune last night. I cried a bit. Don't tell the wolves."]
	if quests.stage("song") == 3:
		return ["Tonight, then. Under the shrine by the river. I'll be there. I'm only the ferryman, but I'll be there."]
	if quests.done("versions"):
		return ["You're still talking to me. I hadn't planned for that.", "The song. Three parts, three people. Azuur, the bell in the den, and Roy. When you have them all, look at the painting of the lute."]
	if quests.stage("versions") > 0:
		return ["You keep looking at that one painting. The three friends. ...It's only paint, you know."]
	if player.flags.get("murr_dead", false):
		return ["So the demon is dead. I thought that would feel better. I've waited three hundred years for it, and it doesn't feel like anything."]
	if quests.done("murr"):
		return ["You TALKED to the demon? And? ...No. Don't tell me. Tell me later."]
	if quests.done("bones"):
		return ["You dug them up, Roy and the girl? Good. It was a small grave for two people. I always thought so."]
	return ["Roy has been put to rest, and still something calls. So it was never him. This is not over."]

## Returns true if you get in
func _offer_ride() -> bool:
	if player.flags.get("ride", false) or player.scene_progression["overworld"] < 4:
		return false
	await dialog.say(WHO, "There is one more thing. Mad wolves, orcs, the dead getting up: it is all the same thing, and it is old. There was a war. You should know what you are walking around in.")
	if await dialog.choose(WHO, "It is painted on a wall, behind the waterfall. I can row you there. It won't take long.", ["Get in the boat", "Another time"]) == 1:
		await dialog.say(WHO, "It has been there for three hundred years. It can wait. Not very long, but it can wait.")
		return false
	_ride()
	return true

## Into the waterfall. The rest of the trip is in river.gd
func _ride() -> void:
	player_body.frozen = true
	player_body.disabled_spawn = true
	await sceneManager.fade(1.0, 0.5)
	var ferry := Ferry.new()
	ferry.position = Vector2(212, 262)
	add_child(ferry)
	ferry.z_index = 0
	ferry.light.hide()
	player_body.hide()
	player_body.position = ferry.position
	_camera.reset_smoothing()
	_figure.hide()
	$Rowboat.hide()
	ferry.head(Vector2.LEFT)
	await sceneManager.fade(0.0, 0.5)
	var t := create_tween()
	t.tween_property(ferry, "position", Vector2(150, 190), 2.2)
	t.parallel().tween_property(player_body, "position", Vector2(150, 190), 2.2)
	t.tween_callback(ferry.head.bind(Vector2.UP))
	t.tween_property(ferry, "position", Vector2(144, 138), 1.6)
	t.parallel().tween_property(player_body, "position", Vector2(144, 138), 1.6)
	dialog.caption(WHO, "Sit still, and keep your hands inside. The boat is older than it looks.", 3.4)
	await t.finished
	create_tween().tween_property(ferry, "modulate:a", 0.0, 0.4)
	await get_tree().create_timer(0.3).timeout
	player.flags["ride_now"] = true
	sceneManager.goto_scene(StoryMap.RIVER)

func _boat() -> void:
	await StoryMap.sail("dock")

# --- Whose Bones, and what the ferryman did ----------------------------------

func _dig() -> void:
	await dialog.say("", "One stone, two hollows. There are no names on it, only a very small painted boat.")
	await dialog.say("", "You start to dig. Somebody else starts to dig too, from below.", "red")
	player.flags["digging"] = true
	sceneManager.start_battle({"enemies": ["skellywarrior_evo1", "skellywarrior_evo1"], "lvl": clampi(player.lvl - 2, 8, 20), "catch": false})

func _dug() -> void:
	player_body.frozen = true
	while sceneManager.busy:
		await get_tree().process_frame
	_remove_interactable(GRAVE)
	quests.advance("bones", 2)
	await dialog.say("", "Under the stone you find a heap of bones, a boot and a shawl. Far too many bones for one person.", "blue")
	await dialog.say("Roy's skull", "Wenna's in there too. Same grave. They built me a statue, and her they put in with me. Take it all to the wall, to the picture of the two of us, then I can see what I'm doing.")
	player_body.frozen = false

func _confession() -> void:
	player_body.frozen = true
	await dialog.say(WHO, "You have that look. The look of someone who has done some counting.")
	await dialog.choose(WHO, "Go on, then.", ["You rowed him there.", "Three coins. One man, one bow."])
	await dialog.say(WHO, "...Yes.")
	await dialog.say(WHO, "I saw the bow. I was standing right next to the sign. I said \"nice bow\". He paid triple, and I thought: that's triple.")
	await dialog.say(WHO, "That's what I always say, anyway. The truth is that I knew what it was for. The demon had burned my town as well. I wanted Roy to do it.")
	await dialog.say(WHO, "One arrow, one wrong note, and the world is in two pieces. I painted it all down so that nobody would forget. And I left out one boat.")
	await dialog.say(WHO, "I opened that crypt, too. I wanted to tell Roy that he wasn't the only one. He woke up before I got to that part.")
	match await dialog.choose(WHO, "Well. Say something.", ["You didn't shoot the bow.", "You could have said something.", "What is your name?"]):
		0: await dialog.say(WHO, "No. I only brought it. I've been saying that to myself for three hundred years, and it doesn't get any better.")
		1: await dialog.say(WHO, "Yes. To anyone. At any time. That's the whole thing, isn't it.")
		2: await dialog.say(WHO, "Nobody has asked me that since. I was very careful about that.")
	quests.finish("versions")
	await dialog.say("Joris", "Joris. My name is Joris. Pleased to meet you, %s. Properly, this time." % player._name)
	await dialog.say("Joris", "There's one more thing on that wall, and it's the worst one. It is in the song. That song is a lock, and it has never closed. Learn it from the ones who sang it, and you'll hear why.")
	quests.advance("song", 1)
	await dialog.say("Joris", "Everyone knows only their own part. We thought that was safe. Azuur has the beginning. The middle was Murr's, and the bell in his den remembers it. And Roy has the end, I'm afraid.")
	player_body.frozen = false

func _introduce() -> void:
	await dialog.say(WHO, "Ah, there you are. Glad you could make it.")
	await dialog.say(WHO, "Thank you for helping me out back there. If it wasn't for you, I would have been dog food.")
	player._name = await dialog.ask(WHO, "Come to think of it, I never asked your name.", player._name)
	await dialog.say(WHO, "%s. Hm. You didn't say, in the boat." % player._name)
	await dialog.choose(WHO, "...", ["What boat?"])
	await dialog.say(WHO, "Did I say boat? Nice to meet you, %s." % player._name)
	player.scene_progression["overworld"] = 3

func _ask_for_help() -> void:
	await dialog.say(WHO, "There is something strange going on. Every night something calls, from a long way down. You don't hear it, but the wolves do, and it is driving them mad. And now the forest: it went quiet... and then loud. Orcs, I think.")
	if await dialog.choose(WHO, "I could use your help. Will you assist me?", ["Most certainly!", "Not right now"]) == 1:
		await dialog.say(WHO, "Fine. Come back when you're ready.")
		return
	player.scene_progression["overworld"] = 4
	await dialog.say(WHO, "Wonderful. Go and see the forest, southwest of here. The pixies there will not last without help.")
	if not player.flags.get("hooded_gift", false):
		player.flags["hooded_gift"] = true
		await dialog.say(WHO, "Take these. You will be on your own out there, until you find somebody to walk with.")
		inv.add_item(inv.item_id[0], 3)
		await dialog.say("", "Got Potion x3!", "green")
	await _heal("Before you head out, let me tend to your wounds.")

func _offer_healing() -> void:
	if await dialog.choose(WHO, "Do you want me to tend to your wounds?", ["Yes", "Not right now"]) == 0:
		await _heal("Let me see.")

func _heal(line: String) -> void:
	await dialog.say(WHO, line)
	player.full_heal()
	await dialog.say("", "You are fully healed.", "green")

func _knight() -> void:
	if player.scene_progression["crypt"] == 0:
		await dialog.say("Knight", "Halt! Nobody enters the crypt. The hooded one at the dock decides who may pass.")
	else:
		var words := "You may pass. May the light go with you."
		if player.scene_progression["crypt"] >= 2:
			words = "You came back out. Nobody comes back out. I had already written something nice about you."
		elif player.lvl < 7:
			words = "You may pass. But you look a bit new for it, if you don't mind me saying so. The dead down there are level 8 and up."
		await dialog.say("Knight", words)
