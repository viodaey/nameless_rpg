extends StoryMap
## The forest, with the scene in which orcs try to rob the pixies.
## Afterwards: Morning Song. The youngest pixie has lost the tune, and three flowers still know a piece of it.

const PATH := "res://Scenes/Forest/Forest.tscn"

const LITTLE := Vector2(928, 236)
const FLOWERS: Array[Vector2] = [Vector2(112, 300), Vector2(560, 524), Vector2(432, 172)]
const TUNE: Array[int] = [0, 3, 1, 0, 2, 3]
const CRYSTAL := preload("res://bg_art/ForestCrystal_painted.png")
const BEAR := Vector2(868, 46)
## From tools/story_maps/forest_path.py. The pixies light them
const HANNE_AT := Vector2(792, 376)
const LANTERNS: Array[Vector2] = [Vector2(1088, 384), Vector2(1088, 232), Vector2(1040, 88), Vector2(888, 72), Vector2(740, 40), Vector2(588, 24),
	Vector2(452, 88), Vector2(276, 40), Vector2(124, 68), Vector2(96, 216), Vector2(112, 368), Vector2(128, 520)]

@onready var scene1: Node2D = $Forest_subscene1
@onready var scene_cam: Camera2D = $Forest_subscene1/dialogue/diaCamera2D
@onready var fog: ColorRect = $Forest_subscene1/dialogue/diaCamera2D/Fog
@onready var orcleader: AnimatedSprite2D = $Forest_subscene1/npcs/scen1orcteen
var _cam_start: Vector2
## Hanne, and the two wolves that keep her company
var _hanne_here: Array = []
## The seventh lamp, counted from the valley, is somebody's home
const LODGER := 6
const LAMP_SIGN := Vector2(1076, 470)
var _lamps: Array[Sprite2D] = []
var _lamp_spots: Array[Dictionary] = []


func _setup() -> void:
	y_sort_enabled = true
	add_exit($ForestExit, "res://Scenes/Overworld/overworld.tscn", Vector2(-34, 0))
	add_exit($Forest2Entrance, "res://Scenes/Forest2/Forest2.tscn", Vector2(40, 0), "", _path_is_free)
	_cam_start = scene_cam.position
	_dress_up()
	if quests.done("song"):
		Tonight.autumn(self, [$TileMapLayer_2])
	var b := bounds()
	scene_cam.limit_left = int(b.position.x)
	scene_cam.limit_top = int(b.position.y)
	scene_cam.limit_right = int(b.end.x)
	scene_cam.limit_bottom = int(b.end.y)
	# a lost fight or an old save can leave us halfway: start again from there
	if player.scene_progression["forest"] == 2:
		player.scene_progression["forest"] = 1
	player_body.disabled_spawn = player.scene_progression["forest"] == 0
	if player.scene_progression["forest"] >= 3:
		_remove_orcs()
		_settle()

## A worn path, lanterns along it, and pollen in the air
func _dress_up() -> void:
	var path := Sprite2D.new()
	path.texture = texture("forest_path")
	path.centered = false
	path.texture_filter = TEXTURE_FILTER_NEAREST
	path.z_index = -2
	add_child(path)
	var air := CanvasModulate.new()
	air.color = Color(0.86, 0.89, 0.86)
	add_child(air)
	for at in LANTERNS:
		var l := PointLight2D.new()
		l.texture = texture("light")
		l.texture_scale = 0.9
		l.energy = 0.55
		l.color = Color("ffcf7a")
		l.position = Vector2(0, -10)
		var post := prop("lantern_post", at)
		post.add_child(l)
		_lamps.append(post)
	var pollen := CPUParticles2D.new()
	pollen.amount = 40
	pollen.lifetime = 7.0
	pollen.preprocess = 7.0
	pollen.local_coords = false
	pollen.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	pollen.emission_rect_extents = Vector2(300, 170)
	pollen.direction = Vector2(1, -0.3)
	pollen.gravity = Vector2.ZERO
	pollen.initial_velocity_min = 4.0
	pollen.initial_velocity_max = 12.0
	pollen.scale_amount_min = 1.0
	pollen.scale_amount_max = 2.0
	var fade := Gradient.new()
	fade.colors = [Color(1, 0.95, 0.6, 0), Color(1, 0.95, 0.6, 0.75), Color(1, 0.95, 0.6, 0)]
	fade.offsets = [0.0, 0.5, 1.0]
	pollen.color_ramp = fade
	pollen.z_index = 40
	player_body.add_child(pollen)

func _path_is_free() -> bool:
	if player.scene_progression["forest"] >= 3:
		return true
	player_body.position.x += 24
	dialog.say("", "You hear shouting further back in the forest. You can't just leave.", "blue")
	return false

func _on_subscene1_trigger_entered(body: Node2D) -> void:
	if body == player_body and player.scene_progression["forest"] == 0:
		player.scene_progression["forest"] = 1
		await _start_scene(_cam_start)
		create_tween().tween_property(scene_cam, "position:x", scene_cam.position.x + 80, 6)
		await get_tree().create_timer(1.0).timeout
		_stomp()
		await dialog.say("Orc", "You give us crystal, NOW!", "green")
		await dialog.say("Fire Pixie", "...never!", "red")
		await dialog.say("Water Pixie", "Stay away from us, you creep! Help!!", "cyan")
		await _end_scene()
		player_body.disabled_spawn = false

func _on_subscene1_trigger_2_body_entered(body: Node2D) -> void:
	if body == player_body and player.scene_progression["forest"] == 1 and not player_body.frozen and not sceneManager.busy:
		player.scene_progression["forest"] = 2
		await _start_scene(orcleader.position + Vector2(20, -10))
		await dialog.say("Fire Pixie", "Just leave us alone!", "red")
		await dialog.say("Orc", "... NO GIVE CRYSTAL?  .... I SMASH!!", "green")
		_stomp()
		await dialog.say("Orc", "KHAZ'KHE GRUB GRUB!!", "green")
		await dialog.say("Orc", "....... who dhere?!", "green")
		create_tween().tween_property(orcleader, "position", orcleader.position + Vector2(3, 8), 0.9)
		create_tween().tween_property(scene_cam, "position:y", scene_cam.position.y + 10, 1)
		await dialog.say("Orc", "...... HUMAN??!!  ....SMASH HUMAN!!", "green")
		_stomp()
		for baby in [$Forest_subscene1/npcs/scen1orcbaby3, $Forest_subscene1/npcs/scen1orcbaby4]:
			create_tween().tween_property(baby, "position", scene1.to_local(player_body.global_position), 1.6)
		await get_tree().create_timer(1.2).timeout
		_give_back_camera()
		sceneManager.start_battle({
			"enemies": ["orc_evo2", "orc_evo1", "orc_evo1"],
			"lvls": Areas.STORY["orcs"],
			"can_escape": false,
			# they have had enough of it
			"guests": [Enemy.by_id("PixieFire"), Enemy.by_id("PixieWater")],
			"guest_lvl": Areas.STORY["pixies"],
			# and they have been at it for a while
			"guest_hp": 0.7,
			"rule": BossRule.new("Orc", {0.5: ["SMASH! SMASH!!"]}, 1.1),
		})

func after_battle(result: String) -> void:
	super(result)
	if player.scene_progression["forest"] != 2:
		return
	if result != "won":
		player.scene_progression["forest"] = 1
		return
	player.scene_progression["forest"] = 3
	_remove_orcs(false)
	player_body.frozen = true
	await get_tree().create_timer(0.8).timeout
	await dialog.say("Water Pixie", "They're gone! You really did it!", "cyan")
	await dialog.say("Water Pixie", "You're bleeding. Hold still.", "cyan")
	player.full_heal()
	Sfx.play("heal")
	await dialog.say("", "Your wounds close. Everyone is fully healed.", "green")
	await dialog.say("Fire Pixie", "They were after the forest crystal...", "red")
	await dialog.backdrop(CRYSTAL)
	await dialog.say("Fire Pixie", "The forest crystal is the heart of this forest. Without it every tree here would wither.", "red")
	await dialog.say("Water Pixie", "We sing to it every morning. Sometimes it feels like it is listening.", "cyan")
	Sfx.play("crystal")
	await dialog.say("", "For a moment the light in the crystal moves. It hums two notes. Then it is still again.")
	await dialog.say("Water Pixie", "That's not our song. It never does that.", "cyan")
	await dialog.backdrop(null)
	var pick := await dialog.choose("Fire Pixie", "Let one of us come with you. We owe you that.", ["Fire Pixie", "Water Pixie"], "red")
	var friend: String = ["PixieFire", "PixieWater"][pick]
	var m := monSlot.create(Enemy.by_id(friend), Areas.STORY["pixies"])
	inv.add_monster(m)
	await dialog.say("", "%s (level %d) joined you! You can arrange your party in the menu." % [m.species._name, m.lvl], "green")
	if not "Fireball_1" in player.flags.get("learned", []):
		await dialog.say("Fire Pixie", "And I'll teach you something. Hold out your hand. Don't look at it!", "red")
		player.learn("Fireball_1")
		await dialog.say("", "You learned Fireball!", "green")
	if quests.stage("hanne") < 2:
		await dialog.say("Water Pixie", "There is an old woman in the middle of the forest. There were wolves all around her. Can you help her?", "cyan")
		quests.advance("hanne", 1)
	await dialog.say("Water Pixie", "The path to the west is free again. Be careful, it gets dark there.", "cyan")
	_remove_orcs()
	_settle()
	player_body.frozen = false

func _remove_orcs(pixies_too := true) -> void:
	for n in scene1.get_node("npcs").get_children():
		if "orc" in n.name or pixies_too:
			n.hide()

func _stomp() -> void:
	Sfx.play("stomp")
	var t := create_tween().set_loops(3)
	t.tween_property(orcleader, "position:y", -1.5, 0.08).as_relative()
	t.tween_property(orcleader, "position:y", 1.5, 0.08).as_relative()

func _start_scene(cam: Vector2) -> void:
	player_body.frozen = true
	fog.show()
	fog.color.a = 0
	await sceneManager.fade(1.0, 0.4)
	scene_cam.position = cam
	scene_cam.enabled = true
	scene_cam.make_current()
	fog.hide()
	await sceneManager.fade(0.0, 1.2)

func _end_scene() -> void:
	await sceneManager.fade(1.0, 0.6)
	_give_back_camera()
	await sceneManager.fade(0.0, 0.6)

func _give_back_camera() -> void:
	scene_cam.enabled = false
	player_body.get_node("Camera2D").make_current()
	player_body.frozen = false


# --- once it is quiet again --------------------------------------------------

func _settle() -> void:
	if quests.stage("hanne") < 2:
		_put_hanne()
	chest("ChestPath", Vector2(160, 588), inv.item_id[0], 2)
	chest("ChestEast", Vector2(1080, 204), inv.item_id[1], 3)
	_put_lamps()
	if not player.flags.get("bear_chest", false):
		prop("../Tilesets/overworld/chest", BEAR + Vector2(18, 2))
		actor("warbear_evo1", BEAR, true)
		add_interactable(BEAR + Vector2(8, 6), "Look", _bear, 44)
	actor("PixieWater", LITTLE, true)
	add_interactable(LITTLE + Vector2(0, 6), "Talk", _little, 40)
	mark(LITTLE, func(): return Tonight.can_ask("pixie") or quests.stage("morning") == 0 or (quests.stage("morning") == 1
			and range(3).all(func(k): return player.flags.get("morning_%d" % k, false))))
	for i in FLOWERS.size():
		var f := prop("singing_flower", FLOWERS[i])
		var l := PointLight2D.new()
		l.texture = texture("light")
		l.texture_scale = 0.5
		l.energy = 0.45
		l.color = Color("a8f0c0")
		f.add_child(l)
		add_interactable(FLOWERS[i], "Listen", _flower.bind(i), 34)

# --- a secret: the seventh lamp ----------------------------------------------

func _put_lamps() -> void:
	if not Secrets.around("lamp"):
		return
	prop("post", LAMP_SIGN)
	add_interactable(LAMP_SIGN + Vector2(0, 6), "Read", func():
		await Secrets.read("lamp")
		_lamps_can_go_out(), 26)
	if Secrets.known("lamp"):
		_lamps_can_go_out()

func _lamps_can_go_out() -> void:
	if not _lamp_spots.is_empty():
		return
	for i in LANTERNS.size():
		_lamp_spots.append(add_interactable(LANTERNS[i] + Vector2(0, 6), "Put it out", _put_out.bind(i), 24))

func _put_out(i: int) -> void:
	if not Secrets.around("lamp"):
		return
	var light: PointLight2D = _lamps[i].get_child(0)
	light.hide()
	if i != LODGER:
		await narrate(["The lamp goes out. A moment later it lights itself again."])
		light.show()
		return
	await Secrets.meet(self, "lamp", LANTERNS[i] + Vector2(-22, 6))
	light.show()

# --- Back for Supper: Hanne, and what the cards are for ----------------------

func _put_hanne() -> void:
	_hanne_here = [prop("town_old", HANNE_AT)]
	add_interactable(HANNE_AT + Vector2(0, 6), "Talk", _hanne, 40)
	if not player.can_capture():
		_hanne_here.append(actor("wolfnature_evo1", HANNE_AT + Vector2(-34, 6), true, false))
		_hanne_here.append(actor("wolfnature_evo1", HANNE_AT + Vector2(34, 4), false, false))
	_hanne_here.append(mark(HANNE_AT))

func _hanne() -> void:
	const WHO := "Hanne"
	if player.can_capture():
		await narrate(["It's still there, behind that tree. Try again. Choose Items, then the card."], WHO)
		if inv.count(inv.item_id[1]) == 0:
			await gift([[1, 2]])
		_first_catch()
		return
	freeze()
	await narrate(["Careful. They haven't moved since last night.",
		"I came here to draw, and then these two showed up. I can't outrun a wolf."], WHO)
	if await dialog.choose(WHO, "Can you chase them away?", ["Yes", "Not yet"]) == 1:
		release()
		return
	release()
	fight_then({"enemies": ["wolfnature_evo1", "wolfnature_evo1"], "lvl": Areas.STORY["hanne"]}, _wolves_gone)

func _wolves_gone() -> void:
	const WHO := "Hanne"
	freeze()
	await arrived()
	for w in _hanne_here.slice(1, 3):
		w.hide()
	await narrate(["Thank you. I'm Hanne, from the house by the road. I... wait. Don't move."], WHO)
	_hanne_here[2].show()
	await narrate(["One of the wolves has come back. It is limping."])
	await narrate(["It isn't angry any more. I think it wants to come with you.",
		"Take these cards. When a monster is weak, hold one up. If it trusts you, it will follow you."], WHO)
	player.flags["capture"] = true
	await gift([[1, 5]])
	await dialog.say("", "Choose Items, then the capture card. The weaker the monster, the better the chance. Strong monsters are harder to capture.", "blue")
	release()
	_first_catch()

func _first_catch() -> void:
	fight_then({"enemies": ["wolfnature_evo1"], "lvl": Areas.STORY["hanne"], "foe_hp": 0.3, "sure_catch": true}, _hanne_goes)

func _hanne_goes() -> void:
	const WHO := "Hanne"
	freeze()
	await arrived()
	_hanne_here[2 if _hanne_here.size() > 2 else 0].visible = _hanne_here.size() <= 2
	if inv.itemInventory.monsterlist.any(func(m): return m.species.id() == "wolfnature_evo1"):
		await narrate(["Look at that. It likes you."], WHO)
	else:
		await narrate(["Oh well. There will be others."], WHO)
	await narrate(["I'm going home. My supper must be cold by now.", "Come and visit me. I have a book you might like."], WHO)
	await sceneManager.fade(1.0, 0.6)
	for n in _hanne_here:
		n.queue_free()
	_hanne_here.clear()
	_remove_interactable(HANNE_AT + Vector2(0, 6))
	quests.advance("hanne", 2)
	await sceneManager.fade(0.0, 0.6)
	release()

func _bear() -> void:
	if await dialog.choose("", "A bear is asleep with its head on a chest.", ["Pull the chest out", "Let it sleep"]) == 1:
		return
	fight_then({"enemies": ["warbear_evo1", "warbear_evo1"], "lvl": Areas.STORY["bear"]}, func():
		await arrived()
		player.flags["bear_chest"] = true
		await gift([[5, 1], [3, 1], [2, 3]])
		reload_here())

func _flower(i: int) -> void:
	if quests.stage("morning") != 1:
		await narrate(["There is a small light in this flower. If you hold still, it hums two notes."])
		return
	if await Lute.learn("A piece of the morning song", TUNE.slice(i * 2, i * 2 + 2)):
		player.flags["morning_%d" % i] = true
		var n := range(3).filter(func(k): return player.flags.get("morning_%d" % k, false)).size()
		dialog.toast("You know %d of the 3 pieces" % n)

func _little() -> void:
	const WHO := "Little Pixie"
	freeze()
	if await Tonight.ask("pixie", ["The crystal is shaking. The big ones are all sitting around it and holding hands.", "You're going to sing? I know how to sing! I'm coming!"], "cyan"):
		release()
		return
	if quests.done("morning"):
		await narrate(["Mi, mi, miii... I still know it! Do you want to hear it?"], WHO, "cyan")
		player.full_heal()
		await dialog.say("", "You are fully healed.", "green")
	elif quests.stage("morning") == 0:
		await narrate(["Please don't tell anyone. Tomorrow I have to start the morning song, and I've forgotten how it goes.",
			"The flowers know it. Three of them each hum a piece. But I'm not allowed to go that far."], WHO, "cyan")
		quests.advance("morning", 1)
	elif range(3).all(func(k): return player.flags.get("morning_%d" % k, false)):
		await narrate(["You know all of it? Sing it with me!"], WHO, "cyan")
		if await Lute.learn("The morning song", TUNE):
			await narrate(["All around you the flowers open. For a moment you feel cold."])
			if player.flags.get("crystal_truth", false):
				await narrate(["You look sad. Is it true, what they say about the crystal?", "Then I'll only sing every other day."], WHO, "cyan")
			else:
				await narrate(["That was it! Thank you!"], WHO, "cyan")
			quests.finish("morning")
			player.learn("morningSong_1")
			await dialog.say("", "You learned Morning Song! Your whole side gets going faster.", "green")
			await gift([[3, 2], [2, 3]])
	else:
		await narrate(["One is in the west, one in the south, and one is close to where the orcs were."], WHO, "cyan")
	release()
