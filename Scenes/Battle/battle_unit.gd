extends Node2D
class_name BattleUnit
## A fighter on the battlefield. The node's position is where its feet are.

const HERO := preload("res://textures/player/hero_battle_frames.tres")
const HERO_HEIGHT := 215.0
const MIN_HEIGHT := 90.0
const MAX_HEIGHT := 300.0

var who: Combatant
var home: Vector2
var size := Vector2(100, 100)
var selected := false: set = _set_selected
## Has separate pictures for attacking and getting hurt
var painted := false
var _pose_count := 0
var _breath: Tween
@onready var body: AnimatedSprite2D = $Body
@onready var info: VBoxContainer = $Info
@onready var hp_bar: ProgressBar = $Info/HP
@onready var name_label: Label = $Info/Name
@onready var status_box: HBoxContainer = $Info/Status
@onready var marker: Sprite2D = $Marker
@onready var hint: Label = $Marker/Hint


func setup(c: Combatant, pos: Vector2) -> void:
	who = c
	c.unit = self
	home = pos
	position = pos
	painted = c.is_hero or c.species.battle_frames != null
	if painted:
		body.sprite_frames = HERO if c.is_hero else c.species.battle_frames
		body.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	else:
		body.sprite_frames = c.species.animatedSprite
		body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	body.play("idle")
	# the art has a lot of empty space around it: measure what is really drawn
	var tex := body.sprite_frames.get_frame_texture("idle", 0)
	var used := Rect2(tex.get_image().get_used_rect())
	var s: float
	if painted:
		s = (HERO_HEIGHT if c.is_hero else c.species.battle_height) / used.size.y
	else:
		s = clampf(2.0 * c.species.battle_scale, MIN_HEIGHT / used.size.y, MAX_HEIGHT / used.size.y)
	body.scale = Vector2(s, s)
	body.centered = false
	body.offset = Vector2(-used.get_center().x, -used.end.y)
	# monsters are drawn facing left
	if not c.is_foe and not c.is_hero:
		body.flip_h = true
		body.offset.x = -(tex.get_width() - used.get_center().x)
	if painted:
		body.offset.x = -tex.get_width() * 0.5
		_breathe()
	size = used.size * s
	var hover := c.species.battle_hover if painted and not c.is_hero else 0.0
	body.position.y = -hover
	size.y += hover
	info.position.y = -size.y - 62
	name_label.text = "%s  Lv %d" % [c.name, c.lvl]
	info.visible = c.is_foe
	marker.position.y = -size.y - (96 if c.is_foe else 30)
	marker.hide()
	refresh(false)
	queue_redraw()

func _draw() -> void:
	# soft shadow under the feet
	draw_set_transform(Vector2(0, -2), 0, Vector2(1, 0.22))
	for i in 5:
		draw_circle(Vector2.ZERO, minf(size.x, size.y) * (0.52 - i * 0.05), Color(0, 0, 0, 0.09))

func middle() -> Vector2:
	return position + Vector2(0, -size.y * 0.5)

func hit_box() -> Rect2:
	return Rect2(position + Vector2(-size.x * 0.5, -size.y), size).grow(12)

func _set_selected(on: bool) -> void:
	selected = on
	marker.visible = on

func refresh(animate := true) -> void:
	hp_bar.max_value = who.max_hp
	if animate:
		create_tween().tween_property(hp_bar, "value", who.hp, 0.35)
	else:
		hp_bar.value = who.hp
	for n in status_box.get_children():
		n.queue_free()
	for s in who.statuses:
		status_box.add_child(status_icon(s))

static func status_icon(status: String) -> TextureRect:
	var t := TextureRect.new()
	t.texture = Combatant.STATUS_INFO[status]["icon"]
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.custom_minimum_size = Vector2(22, 22)
	t.tooltip_text = status.capitalize()
	return t

## A slow rise and fall, so painted fighters don't stand there like cardboard
func _breathe() -> void:
	if _breath:
		_breath.kill()
	var s := body.scale.x
	var time := randf_range(1.0, 1.3)
	_breath = create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if not who.is_hero and who.species.battle_hover > 0:
		_breath.tween_property(body, "position:y", -who.species.battle_hover - 9, time)
		_breath.tween_property(body, "position:y", -who.species.battle_hover, time)
		return
	_breath.tween_property(body, "scale", Vector2(s * 0.995, s * 1.02), time)
	_breath.tween_property(body, "scale", Vector2(s, s), time)

## Shows a painted pose for a moment. A newer pose always wins.
func pose(anim: String, seconds: float) -> void:
	if not painted:
		return
	_pose_count += 1
	var mine := _pose_count
	body.play(anim)
	await get_tree().create_timer(seconds, false).timeout
	if mine == _pose_count and who.alive():
		body.play("idle")

func lunge() -> void:
	var dir := -1.0 if who.is_foe else 1.0
	if painted:
		pose("windup", 1.0)
		var p := create_tween()
		p.tween_property(self, "position", home + Vector2(-20 * dir, 0), 0.24).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		p.tween_callback(pose.bind("strike", 0.38))
		p.tween_property(self, "position", home + Vector2(90 * dir, 0), 0.09)
		p.tween_interval(0.2)
		p.tween_property(self, "position", home, 0.25).set_ease(Tween.EASE_OUT)
		await get_tree().create_timer(0.32).timeout
		return
	var t := create_tween()
	t.tween_property(self, "position", home + Vector2(-14 * dir, 0), 0.12)
	t.tween_property(self, "position", home + Vector2(70 * dir, 0), 0.1).set_ease(Tween.EASE_IN)
	t.tween_property(self, "position", home, 0.25).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(0.2).timeout

func flash(color := Color(3, 3, 3)) -> void:
	body.modulate = color
	create_tween().tween_property(body, "modulate", Color.WHITE, 0.25)

func shake() -> void:
	pose("hurt", 0.4)
	var t := create_tween()
	for i in 4:
		t.tween_property(body, "position:x", 7.0 if i % 2 == 0 else -7.0, 0.035)
	t.tween_property(body, "position:x", 0.0, 0.035)

func popup(text: String, color: Color, big := false) -> void:
	var l := Label.new()
	l.text = text
	l.z_index = 50
	l.add_theme_font_size_override("font_size", 42 if big else 30)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.08))
	l.add_theme_constant_override("outline_size", 10)
	add_child(l)
	l.reset_size()
	l.position = Vector2(-l.size.x / 2 + randf_range(-22, 22), -size.y * 0.75)
	var t := create_tween()
	t.tween_property(l, "position:y", l.position.y - 60, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(l, "modulate:a", 0.0, 0.25)
	t.tween_callback(l.queue_free)

func faint() -> void:
	info.hide()
	if painted:
		_pose_count += 1
		body.play("hurt")
		_breath.kill()
	create_tween().tween_property(body, "modulate", Color(0.35, 0.3, 0.4, 0.0 if who.is_foe else 0.6), 0.5)
	if who.is_foe:
		create_tween().tween_property(self, "self_modulate:a", 0.0, 0.5)
	else:
		body.pause()

func revive() -> void:
	_pose_count += 1
	body.play("idle")
	if painted:
		_breathe()
	flash()
