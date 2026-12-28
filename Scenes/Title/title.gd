extends Control
## The first screen: you and your monsters around the fire. Continue, load, a new game, or the settings.

const BACK := preload("res://bg_art/PNG/Fields_battle_test2.jpg")
const LETTERS := preload("res://textures/fonts/Merienda-Black.ttf")
const NIGHT := Color(0.24, 0.27, 0.46)
const FIRE := Vector2(1170, 700)
const HEARTH := FIRE + Vector2(0, 24)
## Painted flames next to each other in campfire_flames.png
const FLAMES := 7
const LEFT := 110.0

var buttons := VBoxContainer.new()
var info := Label.new()
var _card := PanelContainer.new()
var _glow := Sprite2D.new()
var _near := Sprite2D.new()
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
	_shade()
	_letters()
	var line := TextureRect.new()
	line.texture = preload("res://textures/UI/line.png")
	line.position = Vector2(LEFT, 236)
	line.size = Vector2(560, 16)
	line.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(line)
	info.position = Vector2(LEFT + 6, 272)
	info.add_theme_font_size_override("font_size", 21)
	info.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.08))
	info.add_theme_constant_override("outline_size", 8)
	add_child(info)
	var column := VBoxContainer.new()
	column.position = Vector2(LEFT, 272)
	column.custom_minimum_size.x = 460
	column.add_theme_constant_override("separation", 18)
	add_child(column)
	column.add_child(_card)
	column.add_child(buttons)
	buttons.add_theme_constant_override("separation", 12)
	var keys := _text("[E] Choose     [Esc] Back", 16, Vector2(LEFT + 6, 846), Color(0.85, 0.82, 0.76, 0.7))
	keys.add_theme_constant_override("outline_size", 6)
	AudioPlayer.play_music_level("title")
	show_main()

## Dark on the left, so that the words are easy to read
func _shade() -> void:
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color(0.04, 0.035, 0.1, 0.85))
	g.gradient.set_color(1, Color(0.04, 0.035, 0.1, 0.0))
	var t := TextureRect.new()
	t.texture = g
	t.size = Vector2(900, 900)
	t.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(t)

## Gold letters, lit from below by the fire
func _letters() -> void:
	var l := _text("Nameless RPG", 104, Vector2(LEFT - 4, 74), Color.WHITE)
	l.add_theme_font_override("font", LETTERS)
	l.add_theme_constant_override("outline_size", 0)
	var under: Label = l.duplicate()
	under.add_theme_color_override("font_color", Color(0.05, 0.03, 0.08, 0.95))
	under.add_theme_constant_override("outline_size", 20)
	under.position.y += 5
	add_child(under)
	move_child(under, l.get_index())
	var gold := Shader.new()
	gold.code = """shader_type canvas_item;
varying float height;
void vertex() { height = VERTEX.y; }
void fragment() {
	float t = smoothstep(30.0, 125.0, height);
	vec3 c = mix(vec3(1.0, 0.95, 0.78), vec3(0.93, 0.56, 0.22), t);
	COLOR = vec4(c, texture(TEXTURE, UV).a * COLOR.a);
}"""
	l.material = ShaderMaterial.new()
	l.material.shader = gold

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
	_glow.modulate.a = 0.78 + 0.035 * sin(_time * 5.3) + 0.025 * sin(_time * 13.7) + 0.015 * sin(_time * 23.0)
	_near.modulate.a = _glow.modulate.a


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
	var spots := [Vector2(222, 34), Vector2(346, -30), Vector2(-440, -40)]
	# from back to front
	for i in range(friends.size() - 1, -1, -1):
		var sp := Enemy.by_id(friends[i]["species"])
		if sp and sp.battle_frames:
			_stand(sp.battle_frames, minf(sp.battle_height, 230.0), FIRE + spots[i], i == 2)
	_stand(BattleUnit.hero_frames(last[0]["data"].get("flags", {}) if not last.is_empty() else {}), BattleUnit.HERO_HEIGHT, Vector2(FIRE.x - 226, FIRE.y + 40), false)
	# a shadow, the stones and the wood, the flames, and the front stones once more
	var under := Sprite2D.new()
	under.texture = soft
	under.position = HEARTH + Vector2(0, 14)
	under.scale = Vector2(1.05, 0.5)
	under.modulate = Color(0.05, 0.02, 0.06, 0.7)
	add_child(under)
	_piece(preload("res://textures/title/campfire.png"))
	var flames := Sprite2D.new()
	flames.texture = preload("res://textures/title/campfire_flames.png")
	flames.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	flames.region_enabled = true
	flames.region_rect = Rect2(0, 0, flames.texture.get_width() / float(FLAMES), flames.texture.get_height())
	flames.offset.y = -flames.region_rect.size.y * 0.5
	flames.position = HEARTH + Vector2(0, 22)
	flames.scale = Vector2(0.5, 0.46)
	flames.material = ShaderMaterial.new()
	flames.material.shader = _burning()
	add_child(flames)
	_piece(preload("res://textures/title/campfire_front.png"))
	# the light that falls on whatever is close
	_near.texture = soft
	_near.material = add
	_near.position = HEARTH + Vector2(0, -34)
	_near.scale = Vector2(1.7, 1.5)
	_near.self_modulate = Color(1.0, 0.46, 0.14, 0.3)
	add_child(_near)
	var sparks := CPUParticles2D.new()
	sparks.texture = soft
	sparks.material = add
	sparks.position = HEARTH + Vector2(0, -50)
	sparks.amount = 26
	sparks.lifetime = 3.4
	sparks.preprocess = 4.0
	sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	sparks.emission_rect_extents = Vector2(34, 24)
	sparks.direction = Vector2.UP
	sparks.spread = 26
	sparks.gravity = Vector2(10, -26)
	sparks.initial_velocity_min = 30
	sparks.initial_velocity_max = 90
	sparks.tangential_accel_min = -24
	sparks.tangential_accel_max = 24
	sparks.scale_amount_min = 0.014
	sparks.scale_amount_max = 0.034
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.86, 0.5, 1.0))
	ramp.add_point(0.5, Color(1.0, 0.5, 0.15, 0.9))
	ramp.set_color(ramp.get_point_count() - 1, Color(0.7, 0.12, 0.05, 0.0))
	sparks.color_ramp = ramp
	add_child(sparks)

func _piece(texture: Texture2D) -> void:
	var s := Sprite2D.new()
	s.texture = texture
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.position = HEARTH
	# flatter than it was painted, to lie on the same ground as everybody's feet
	s.scale = Vector2(0.43, 0.36)
	s.modulate = Color(0.95, 0.82, 0.76)
	add_child(s)

## Goes through the painted flames, melts each into the next one, and lets the tips sway
static func _burning() -> Shader:
	var s := Shader.new()
	s.code = """shader_type canvas_item;
const float COUNT = %d.0;
const float SPEED = 8.0;
vec4 flame(sampler2D sheet, vec2 at, float frame) {
	if (at.x < 0.004 || at.x > 0.996) { return vec4(0.0); }
	vec4 c = texture(sheet, vec2((at.x + mod(frame, COUNT)) / COUNT, at.y));
	return vec4(c.rgb * c.a, c.a);
}
void fragment() {
	vec2 at = vec2(UV.x * COUNT, UV.y);
	float up = 1.0 - at.y;
	at.x += (sin(TIME * 3.1 + up * 5.0) * 0.035 + sin(TIME * 7.3 + up * 11.0) * 0.012) * up;
	float t = TIME * SPEED;
	vec4 c = mix(flame(TEXTURE, at, floor(t)), flame(TEXTURE, at, floor(t) + 1.0), smoothstep(0.6, 1.0, fract(t)));
	// the foot glows through the wood instead of standing on it
	c *= smoothstep(0.0, 0.2, up);
	COLOR = vec4(c.rgb / max(c.a, 0.001), c.a);
}""" % FLAMES
	return s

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

## save: shown above the buttons, as a card with whoever was there
func _list(text: String, options: Array, save := {}) -> void:
	info.text = text
	for old in _card.get_children():
		_card.remove_child(old)
		old.queue_free()
	# the card and the text use the same spot
	_card.self_modulate.a = 1.0 if save else 0.0
	if save:
		_card.add_child(_about(save))
	else:
		var gap := Control.new()
		gap.custom_minimum_size.y = maxf(0.0, info.get_minimum_size().y - 56.0) if text != "" else 0.0
		_card.add_child(gap)
	for b in buttons.get_children():
		buttons.remove_child(b)
		b.queue_free()
	for o in options:
		var b := Button.new()
		b.text = o[0]
		b.custom_minimum_size = Vector2(460, 56)
		b.add_theme_font_size_override("font_size", 23)
		b.pressed.connect(o[1])
		b.mouse_entered.connect(b.grab_focus)
		if o.size() > 2:
			b.focus_entered.connect(_show_save.bind(o[2]))
		buttons.add_child(b)
	if buttons.get_child_count() > 0:
		buttons.get_child(0).grab_focus()

func _show_save(save: Dictionary) -> void:
	for old in _card.get_children():
		_card.remove_child(old)
		old.queue_free()
	_card.add_child(_about(save))

## Where you were, how far, and with whom
func _about(save: Dictionary) -> Control:
	var d: Dictionary = save["data"]
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 0)
	h.add_child(v)
	var minutes := int(d.get("played", 0) / 60.0)
	for l in [[quests.place(d["scene"]), 22, Color("ffe2a8")], ["Level %d,  %d:%02d played" % [int(d["lvl"]), minutes / 60, minutes % 60], 17, Color(0.92, 0.9, 0.84)],
			["Saved by itself" if save["path"] == player.auto_path() else "Saved by you", 15, Color(0.92, 0.9, 0.84, 0.65)]]:
		var label := Label.new()
		label.text = l[0]
		label.add_theme_font_size_override("font_size", l[1])
		label.add_theme_color_override("font_color", l[2])
		v.add_child(label)
	for m in d["inventory"]["monsters"].slice(0, inv.PARTY_SIZE):
		var sp := Enemy.by_id(m["species"])
		if sp:
			h.add_child(MainMenu._picture(MainMenu._portrait(sp), 58, sp.battle_frames != null))
	return h

func show_main() -> void:
	var all: Array = player.saves()
	var options := [["New game", _new], ["Settings", show_settings], ["Quit", func(): get_tree().quit()]]
	if all.is_empty():
		_list("", options)
		return
	options.push_front(["Load", show_load])
	options.push_front(["Continue", _load.bind(all[0]["path"])])
	_list("", options, all[0])

func show_load() -> void:
	var all: Array = player.saves()
	var options := all.map(func(s): return ["Automatic save" if s["path"] == player.auto_path() else "Your own save", _load.bind(s["path"]), s])
	_list("", options + [["Back", show_main]], all[0])

func show_settings() -> void:
	_list("Left and right change a setting.", [["Back", show_main]])
	settings.add_rows(buttons)

func _load(path: String) -> void:
	if not player.load_game(path):
		_list("That save can't be loaded.", [["Back", show_main]])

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
