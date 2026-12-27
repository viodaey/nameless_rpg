extends Control
## The first screen: you and your monsters around the fire. Continue, a new game, or the settings.

const BACK := preload("res://bg_art/PNG/Fields_battle_test2.jpg")
const LETTERS := preload("res://textures/fonts/Merienda-Black.ttf")
const NIGHT := Color(0.24, 0.27, 0.46)
const FIRE := Vector2(1080, 690)

var buttons := VBoxContainer.new()
var info := Label.new()
var _glow := Sprite2D.new()
var _time := 0.0


func _ready() -> void:
	var back := TextureRect.new()
	back.texture = BACK
	back.set_anchors_preset(PRESET_FULL_RECT)
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	back.modulate = NIGHT
	add_child(back)
	_campfire()
	var name_label := _text("Nameless RPG", 84, Vector2(110, 90), Color("ffe2a8"))
	name_label.add_theme_font_override("font", LETTERS)
	buttons.position = Vector2(120, 330)
	buttons.custom_minimum_size.x = 400
	buttons.add_theme_constant_override("separation", 12)
	add_child(buttons)
	info.position = Vector2(120, 270)
	info.add_theme_font_size_override("font_size", 22)
	info.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.08))
	info.add_theme_constant_override("outline_size", 8)
	add_child(info)
	AudioPlayer.play_music_level("title")
	show_main()

func _text(text: String, font_size: int, at: Vector2, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.position = at
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.08))
	l.add_theme_constant_override("outline_size", 14)
	add_child(l)
	return l

func _process(delta: float) -> void:
	_time += delta
	_glow.modulate.a = 0.75 + 0.1 * sin(_time * 7.0) + 0.06 * sin(_time * 17.0)


# --- the picture -------------------------------------------------------------

func _campfire() -> void:
	var soft := GradientTexture2D.new()
	soft.gradient = Gradient.new()
	soft.gradient.set_color(0, Color.WHITE)
	soft.gradient.set_color(1, Color(1, 1, 1, 0))
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	soft.width = 256
	soft.height = 256
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.texture = soft
	_glow.material = add
	_glow.position = FIRE
	_glow.scale = Vector2(6.4, 3.6)
	_glow.self_modulate = Color(1.0, 0.5, 0.18, 0.62)
	add_child(_glow)
	# you, and whoever was with you last time
	var last: Array = player.saves()
	var friends: Array = last[0]["data"]["inventory"]["monsters"].slice(0, inv.PARTY_SIZE) if not last.is_empty() else []
	var spots := [Vector2(200, 34), Vector2(330, -30), Vector2(-440, -40)]
	# from back to front
	for i in range(friends.size() - 1, -1, -1):
		var sp := Enemy.by_id(friends[i]["species"])
		if sp and sp.battle_frames:
			_stand(sp.battle_frames, minf(sp.battle_height, 230.0), FIRE + spots[i], i == 2)
	_stand(BattleUnit.HERO, BattleUnit.HERO_HEIGHT, Vector2(FIRE.x - 210, FIRE.y + 40), false)
	var flames := CPUParticles2D.new()
	flames.texture = soft
	flames.material = add
	flames.position = FIRE + Vector2(0, 14)
	flames.amount = 46
	flames.lifetime = 0.9
	flames.preprocess = 2.0
	flames.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	flames.emission_rect_extents = Vector2(26, 5)
	flames.direction = Vector2.UP
	flames.spread = 10
	flames.gravity = Vector2(0, -90)
	flames.initial_velocity_min = 45
	flames.initial_velocity_max = 105
	flames.scale_amount_min = 0.12
	flames.scale_amount_max = 0.3
	var thin := Curve.new()
	thin.add_point(Vector2(0, 1))
	thin.add_point(Vector2(1, 0.1))
	flames.scale_amount_curve = thin
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.8, 0.4, 0.7))
	ramp.add_point(0.45, Color(1.0, 0.42, 0.12, 0.5))
	ramp.set_color(ramp.get_point_count() - 1, Color(0.6, 0.1, 0.05, 0.0))
	flames.color_ramp = ramp
	add_child(flames)
	var sparks: CPUParticles2D = flames.duplicate()
	sparks.amount = 14
	sparks.lifetime = 3.2
	sparks.spread = 30
	sparks.gravity = Vector2(12, -30)
	sparks.scale_amount_min = 0.015
	sparks.scale_amount_max = 0.03
	add_child(sparks)
	for l in [[-24, 0.2], [22, -0.24]]:
		var wood := Polygon2D.new()
		wood.polygon = [Vector2(-46, -9), Vector2(46, -7), Vector2(48, 7), Vector2(-46, 9)]
		wood.color = Color("2a1812")
		wood.rotation = l[1]
		wood.position = FIRE + Vector2(l[0] * 0.4, 24)
		add_child(wood)

func _stand(frames: SpriteFrames, height: float, feet: Vector2, flip: bool) -> void:
	var s := Sprite2D.new()
	s.texture = frames.get_frame_texture("idle", 0)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var used := Rect2(s.texture.get_image().get_used_rect())
	s.centered = false
	s.offset = Vector2(-s.texture.get_width() * 0.5, -used.end.y)
	s.flip_h = flip
	s.scale = Vector2.ONE * height / used.size.y
	s.position = feet
	s.modulate = Color(0.72, 0.52, 0.5)
	add_child(s)
	var t := s.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	t.tween_property(s, "scale:y", s.scale.y * 1.018, randf_range(1.3, 1.7))
	t.tween_property(s, "scale:y", s.scale.y, randf_range(1.3, 1.7))


# --- the buttons -------------------------------------------------------------

func _list(text: String, options: Array) -> void:
	info.text = text
	for b in buttons.get_children():
		buttons.remove_child(b)
		b.queue_free()
	for o in options:
		var b := Button.new()
		b.text = o[0]
		b.custom_minimum_size = Vector2(400, 56)
		b.pressed.connect(o[1])
		b.mouse_entered.connect(b.grab_focus)
		buttons.add_child(b)
	if buttons.get_child_count() > 0:
		buttons.get_child(0).grab_focus()

func show_main() -> void:
	var all: Array = player.saves()
	var options := [["New game", _new], ["Settings", show_settings], ["Quit", func(): get_tree().quit()]]
	if not all.is_empty():
		options.push_front(["Continue", _load.bind(all[0]["path"])])
		if all.size() > 1:
			options.insert(1, ["Load the older save", _load.bind(all[1]["path"])])
	_list(MainMenu.save_text(all[0]) if not all.is_empty() else "", options)

func show_settings() -> void:
	_list("Left and right change a setting.", [["Back", show_main]])
	settings.add_rows(buttons)

func _load(path: String) -> void:
	if not player.load_game(path):
		info.text = "That save can't be loaded."

func _new() -> void:
	if not player.has_save():
		_start()
		return
	_list("Your saves are kept until you rest at a campfire or the game\nsaves itself. Start again from the beginning?", [["No, go back", show_main], ["Yes, a new game", _start]])

func _start() -> void:
	if sceneManager.busy:
		return
	# just in case
	for s in player.saves():
		DirAccess.copy_absolute(s["path"], s["path"] + ".old")
	player.new_game()
	sceneManager.goto_scene(player.START_SCENE)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		var f := get_viewport().gui_get_focus_owner()
		if f is Button:
			accept_event()
			f.pressed.emit()
	elif event.is_action_pressed("ui_cancel"):
		accept_event()
		show_main()
