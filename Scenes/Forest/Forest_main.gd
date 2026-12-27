extends StoryMap
## The forest, with the scene in which orcs try to rob the pixies.
## Afterwards: Morning Song. The youngest pixie has lost the tune, and three flowers still know a piece of it.

const PATH := "res://Scenes/Forest/Forest.tscn"

const LITTLE := Vector2(928, 236)
const FLOWERS: Array[Vector2] = [Vector2(112, 300), Vector2(560, 524), Vector2(432, 172)]
const TUNE: Array[int] = [0, 3, 1, 0, 2, 3]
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


func _setup() -> void:
	y_sort_enabled = true
	add_exit($ForestExit, "res://Scenes/Overworld/overworld.tscn", Vector2(-34, 0))
	add_exit($Forest2Entrance, "res://Scenes/Forest2/Forest2.tscn", Vector2(40, 0), "", _path_is_free)
	_cam_start = scene_cam.position
	_dress_up()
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
		prop("lantern_post", at).add_child(l)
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
			"lvl": clampi(player.lvl + 1, 4, 10),
			"can_escape": false,
			# they have had enough of it
			"guests": [Enemy.by_id("PixieFire"), Enemy.by_id("PixieWater")],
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
	await dialog.say("Water Pixie", "You did it! They ran so fast, the little one lost its club!", "cyan")
	await dialog.say("Fire Pixie", "They wanted the forest crystal. Without it every tree here would wither.", "red")
	await dialog.say("Water Pixie", "We sing to it every morning, and then everything grows. It never runs out! I once asked where it gets it all from.", "cyan")
	await dialog.say("Fire Pixie", "It's HOLY. You don't ask that.", "red")
	var pick := await dialog.choose("Fire Pixie", "One of us will travel with you, as thanks. Who shall it be?", ["Fire Pixie", "Water Pixie"], "red")
	var friend: String = ["PixieFire", "PixieWater"][pick]
	var m := monSlot.create(Enemy.by_id(friend), maxi(4, player.lvl - 1))
	inv.add_monster(m)
	await dialog.say("", "%s (level %d) joined you! You can arrange your party in the menu." % [m.species._name, m.lvl], "green")
	if not "Fireball_1" in player.flags.get("learned", []):
		await dialog.say("Fire Pixie", "And you get this from me. Hold your hand like this. Think of somebody who annoys you. Don't look at it!", "red")
		player.learn("Fireball_1")
		await dialog.say("", "You learned Fireball!", "green")
	if quests.stage("hanne") < 2:
		await dialog.say("Water Pixie", "There is an old woman in the middle of the forest, too, with two wolves. She says she's fine. She has been saying it since yesterday.", "cyan")
		quests.advance("hanne", 1)
	await dialog.say("Water Pixie", "The path in the west is open again. And someone at the dock was asking about you...", "cyan")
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
	if not player.flags.get("bear_chest", false):
		prop("../Tilesets/overworld/chest", BEAR + Vector2(18, 2))
		actor("warbear_evo1", BEAR, true)
		add_interactable(BEAR + Vector2(8, 6), "Look", _bear, 44)
	actor("PixieWater", LITTLE, true)
	add_interactable(LITTLE + Vector2(0, 6), "Talk", _little, 40)
	mark(LITTLE, func(): return quests.stage("morning") == 0 or (quests.stage("morning") == 1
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
		await narrate(["It is still there, behind that tree. It wants to come along, you can see it from the ears. Items, then the card."], WHO)
		if inv.count(inv.item_id[1]) == 0:
			await gift([[1, 2]])
		_first_catch()
		return
	freeze()
	await narrate(["Don't mind me, I'm drawing.",
		"I came for an orc, and I got wolves. They have been sitting there since yesterday, looking at my sandwiches. I could walk home, but my knees don't hurry, and those two do."], WHO)
	if await dialog.choose(WHO, "Would you mind?", ["Chase them off", "In a moment"]) == 1:
		release()
		return
	release()
	fight_then({"enemies": ["wolfnature_evo1", "wolfnature_evo1"], "lvl": fair_lvl(4, 9, -1)}, _wolves_gone)

func _wolves_gone() -> void:
	const WHO := "Hanne"
	freeze()
	await arrived()
	for w in _hanne_here.slice(1, 3):
		w.hide()
	await narrate(["Much better. Hanne, from the house by the road. I'm writing a book about every creature there is, and... wait. Don't move."], WHO)
	_hanne_here[2].show()
	await narrate(["One of the wolves has come back. It is limping, and it doesn't look angry any more."])
	await narrate(["You could hit it again. Or you could ask it to come along.",
		"This is a capture card. Wait until a creature is tired, hold up the card, and try to look like somebody worth following. If it says no, it says no. Then you try again."], WHO)
	player.flags["capture"] = true
	await gift([[1, 5]])
	await dialog.say("", "Choose Items, and then the capture card. The more tired a monster is, the better it works.", "blue")
	release()
	_first_catch()

func _first_catch() -> void:
	fight_then({"enemies": ["wolfnature_evo1"], "lvl": fair_lvl(4, 8, -1), "foe_hp": 0.3, "sure_catch": true}, _hanne_goes)

func _hanne_goes() -> void:
	const WHO := "Hanne"
	freeze()
	await arrived()
	_hanne_here[2 if _hanne_here.size() > 2 else 0].visible = _hanne_here.size() <= 2
	if inv.itemInventory.monsterlist.any(func(m): return m.species.id() == "wolfnature_evo1"):
		await narrate(["Look at that! It likes you. Be good to it. They remember everything, except where they left their bones."], WHO)
	else:
		await narrate(["Well. Or like that. There are plenty more who might like to come along."], WHO)
	await narrate(["I'm going home. My supper has been on the table since yesterday. No, no fire, I always put the fire out.", "Come by when you're in the valley. I have a book to show you."], WHO)
	await sceneManager.fade(1.0, 0.6)
	for n in _hanne_here:
		n.queue_free()
	_hanne_here.clear()
	_remove_interactable(HANNE_AT + Vector2(0, 6))
	quests.advance("hanne", 2)
	await sceneManager.fade(0.0, 0.6)
	release()

func _bear() -> void:
	if await dialog.choose("", "A bear is asleep with its head on a chest. It looks comfortable.", ["Pull the chest out", "Let it sleep"]) == 1:
		return
	fight_then({"enemies": ["warbear_evo1", "warbear_evo1"], "lvl": fair_lvl(4, 11)}, func():
		await arrived()
		player.flags["bear_chest"] = true
		await gift([[5, 1], [3, 1], [2, 3]])
		reload_here())

func _flower(i: int) -> void:
	if quests.stage("morning") != 1:
		await narrate(["A flower with a small light in it. If you hold still, it hums two notes."])
		return
	if await Lute.learn("A piece of the morning song", TUNE.slice(i * 2, i * 2 + 2)):
		player.flags["morning_%d" % i] = true
		var n := range(3).filter(func(k): return player.flags.get("morning_%d" % k, false)).size()
		dialog.toast("You know %d of the 3 pieces" % n)

func _little() -> void:
	const WHO := "Little Pixie"
	freeze()
	if quests.done("morning"):
		await narrate(["Mi, mi, miii... I still know it! Do you want to hear it again? You do, don't you."], WHO, "cyan")
		player.full_heal()
		await dialog.say("", "You are fully healed.", "green")
	elif quests.stage("morning") == 0:
		await narrate(["Don't tell anyone, please. Tomorrow I'm allowed to start the morning song, for the first time. And I've lost it. All of it.",
			"There are three flowers in this forest that hum along every day. They each still know a piece. But I'm not allowed to go that far by myself."], WHO, "cyan")
		quests.advance("morning", 1)
	elif range(3).all(func(k): return player.flags.get("morning_%d" % k, false)):
		await narrate(["You've got it? All of it? Do it with me, then I won't get stuck."], WHO, "cyan")
		if await Lute.learn("The morning song", TUNE):
			await narrate(["Around you the flowers open, one after the other. It is beautiful. Somewhere, very far away, something gets a little greyer."])
			if player.flags.get("crystal_truth", false):
				await narrate(["You're looking so sad. Is it true, then, what they say? That it comes from somewhere?", "Then I'll start tomorrow, and the day after I'll keep my mouth shut. Someone has to start with that as well."], WHO, "cyan")
			else:
				await narrate(["That was it! Every day, for ever! Where does it all come from, do you think?"], WHO, "cyan")
			quests.finish("morning")
			player.learn("morningSong_1")
			await dialog.say("", "You learned Morning Song! Your whole side gets going faster.", "green")
			await gift([[3, 2], [2, 3]])
	else:
		await narrate(["Three flowers: one in the west, one in the south, and one not far from where the orcs were. Listen carefully!"], WHO, "cyan")
	release()
