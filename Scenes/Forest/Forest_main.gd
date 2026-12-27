extends MapScene
## The forest, with the scene in which orcs try to rob the pixies.

const PATH := "res://Scenes/Forest/Forest.tscn"

@onready var scene1: Node2D = $Forest_subscene1
@onready var scene_cam: Camera2D = $Forest_subscene1/dialogue/diaCamera2D
@onready var fog: ColorRect = $Forest_subscene1/dialogue/diaCamera2D/Fog
@onready var orcleader: AnimatedSprite2D = $Forest_subscene1/npcs/scen1orcteen
var _cam_start: Vector2


func _setup() -> void:
	add_exit($ForestExit, "res://Scenes/Overworld/overworld.tscn", Vector2(-34, 0))
	add_exit($Forest2Entrance, "res://Scenes/Forest2/Forest2.tscn", Vector2(40, 0), "", _path_is_free)
	_cam_start = scene_cam.position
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
	await dialog.say("Water Pixie", "The path in the west is open again. And someone at the dock was asking about you...", "cyan")
	_remove_orcs()
	player_body.frozen = false

func _remove_orcs(pixies_too := true) -> void:
	for n in scene1.get_node("npcs").get_children():
		if "orc" in n.name or pixies_too:
			n.hide()

func _stomp() -> void:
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
