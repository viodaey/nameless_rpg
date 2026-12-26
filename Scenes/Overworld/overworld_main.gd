extends MapScene
## Story here, in scene_progression["overworld"]:
## 0 start, 1 fighting beside the hooded figure, 2 rescued, 3 knows your name,
## 4 agreed to help

const WHO := "Hooded Figure"
const HOODED: Enemy = preload("res://enemy_resources/npcs/hooded_figure.tres")
## In the clearing with the broken cart, next to the hooded figure
const RESCUE_SPOT := Vector2(1042, 624)

@onready var _camera: Camera2D = $Player/Camera2D
@onready var _hero: AnimatedSprite2D = $Player/AnimatedSprite2D
@onready var _figure: AnimatedSprite2D = $"Hooded Figure"


func _setup() -> void:
	add_exit($CaveEntrance, "res://Scenes/Cave/cave_001.tscn", Vector2(0, 26), "", func(): return player.scene_progression["crypt"] > 0)
	add_exit($ForestEntrance, "res://Scenes/Forest/Forest.tscn", Vector2(34, -10))
	add_exit($H1Entrancefront, "res://Scenes/H1/H1.tscn", Vector2(0, 22), "south")
	add_exit($H1Entranceback, "res://Scenes/H1/H1.tscn", Vector2(-24, -8), "west")
	add_interactable($Campfire.position, "Rest", _rest, 40)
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
	await dialog.say("", "Move with WASD or the arrow keys, press E to interact and Esc for the menu. Rest at the campfire whenever you are hurt.", "blue")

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
	await dialog.say("", "Monsters roam these fields. Weaken one, then use a Capture Card from your items to make it fight at your side.", "blue")
	player_body.disabled_spawn = false
	player_body.frozen = false
	player_body.grace(3.0)
	dialog.toast("Visit the hooded figure at the dock")


# --- people and things -------------------------------------------------------

func _rest() -> void:
	player.full_heal()
	player.save_game()
	await dialog.say("", "You rest by the fire. Everyone is fully healed, and the game is saved.", "green")

func _signpost(text: String) -> void:
	await dialog.say("Signpost", text)

func _stone() -> void:
	await dialog.say("", "The stone hums under your hand. Most of the runes have worn away.")
	await dialog.say("", "\"...laid to rest below the mountain, and may no one wake them.\"")

func _hooded_figure() -> void:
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
		await dialog.say(WHO, "So the forest still stands. You have my thanks, %s." % player._name)
		await dialog.say(WHO, "What once was a resting place for the fallen has been disturbed. Something evil is spreading in the crypt.")
		await dialog.say(WHO, "You stayed alive in that forest. Are you brave enough to stop whatever is down there?")
		await dialog.say(WHO, "Tell the knight that I sent you.")
		player.scene_progression["crypt"] = 1
		create_tween().tween_property($Knight, "position:x", $Knight.position.x + 40, 1.0)
	elif player.scene_progression["crypt"] == 1:
		await dialog.say(WHO, "The crypt awaits. Do not go in there alone.")
		await _offer_healing()
	else:
		await dialog.say(WHO, "Roy is gone, yet the dead lands beyond him still stir. This is not over.")
		await _offer_healing()

func _introduce() -> void:
	await dialog.say(WHO, "Ah, there you are. Glad you could make it.")
	await dialog.say(WHO, "Thank you for helping me out back there. If it wasn't for you, I would have been dog food.")
	player._name = await dialog.ask(WHO, "Come to think of it, I never asked your name.", player._name)
	await dialog.say(WHO, "%s? Interesting... Nice to meet you." % player._name)
	player.scene_progression["overworld"] = 3

func _ask_for_help() -> void:
	await dialog.say(WHO, "There is something strange going on. First the wolves, and now the forest: it went quiet... and then loud. Orcs, I think.")
	if await dialog.choose(WHO, "I could use your help. Will you assist me?", ["Most certainly!", "Not right now"]) == 1:
		await dialog.say(WHO, "Fine. Come back when you're ready.")
		return
	player.scene_progression["overworld"] = 4
	await dialog.say(WHO, "Wonderful. Go and see the forest, southwest of here. The pixies there will not last without help.")
	if not player.flags.get("hooded_gift", false):
		player.flags["hooded_gift"] = true
		await dialog.say(WHO, "Take these cards. A monster at your side is worth more than a sword.")
		inv.add_item(inv.item_id[1], 3)
		await dialog.say("", "Got Basic Capture Card x3!", "green")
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
		await dialog.say("Knight", "You may pass. May the light go with you.")
