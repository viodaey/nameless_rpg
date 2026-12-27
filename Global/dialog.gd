extends CanvasLayer
## Conversations. Use from anywhere:
##   await dialog.say("Knight", "Halt!")
##   var picked: int = await dialog.choose("Knight", "Will you help?", ["Yes", "No"])
##   var name: String = await dialog.ask("Knight", "Who goes there?", "Nobody")
##   dialog.toast("Game saved")

## The same frame as every menu, with a hint of colour
const COLORS := {
	"black": Color.WHITE, "blue": Color(0.78, 0.86, 1.15), "cyan": Color(0.75, 1.05, 1.1),
	"green": Color(0.82, 1.12, 0.84), "red": Color(1.25, 0.76, 0.74),
}

@onready var box: PanelContainer = $Box
@onready var speaker: Label = $Box/VBox/Speaker
@onready var text_label: Label = $Box/VBox/Text
@onready var options: HBoxContainer = $Box/VBox/Options
@onready var hint: Label = $Hint
@onready var toast_label: Label = $Toast

var is_open := false
## Skips waiting for the player; the tests use this
var auto := false
var _typing: Tween
var _picture: Control
var _backdrop: Control
var _toasts: Array[String] = []
var _toasting := false
var _tween: Tween
var _place := ""

signal _advance
signal _picked(index: int)


func _ready() -> void:
	box.hide()
	hint.hide()
	toast_label.modulate.a = 0

func say(who: String, text: String, color := "black") -> void:
	await _show(who, text, color)
	hint.show()
	if not auto:
		await _advance
	_close()

## For cutscenes: goes away by itself. E makes it go away sooner.
func caption(who: String, text: String, seconds: float, color := "black") -> void:
	await _show(who, text, color)
	if not auto:
		var t := get_tree().create_timer(maxf(0.1, seconds - text.length() * settings.letter_time()))
		var over := [false]
		var stop := func(): over[0] = true
		t.timeout.connect(stop, CONNECT_ONE_SHOT)
		_advance.connect(stop, CONNECT_ONE_SHOT)
		while not over[0]:
			await get_tree().process_frame
		if _advance.is_connected(stop):
			_advance.disconnect(stop)
	_close()

## Ends whatever is being said now, for when a cutscene is skipped
func hurry() -> void:
	if not is_open:
		return
	if _typing and _typing.is_running():
		_typing.custom_step(999)
	_advance.emit()

## Shows something large above the text, until it is called with null
func picture(texture: Texture2D, zoom := 5.0) -> void:
	if _picture:
		_picture.queue_free()
		_picture = null
	if texture == null:
		return
	# on a piece of the wall, because the drawings have no background of their own
	var frame := Panel.new()
	var stone := StyleBoxFlat.new()
	stone.bg_color = Color("a39686")
	stone.border_color = Color("3b3340")
	stone.set_border_width_all(6)
	stone.set_corner_radius_all(4)
	frame.add_theme_stylebox_override("panel", stone)
	frame.size = texture.get_size() * zoom + Vector2(48, 48)
	frame.position = Vector2(800, 330) - frame.size * 0.5
	var r := TextureRect.new()
	r.texture = texture
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.size = texture.get_size()
	r.scale = Vector2.ONE * zoom
	r.position = Vector2(24, 24)
	frame.add_child(r)
	_picture = frame
	add_child(_picture)

## A painting that fills the screen behind the words, until it is called with null. It comes closer very slowly
func backdrop(texture: Texture2D, time := 1.2) -> void:
	if auto:
		time = 0.0
	if texture == null:
		if _backdrop:
			var old := _backdrop
			_backdrop = null
			var away := create_tween()
			away.tween_property(old, "modulate:a", 0.0, time)
			await away.finished
			old.queue_free()
		return
	_backdrop = Control.new()
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.clip_contents = true
	var r := TextureRect.new()
	r.texture = texture
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.add_child(r)
	add_child(_backdrop)
	# behind the words
	move_child(_backdrop, 0)
	r.pivot_offset = get_viewport().get_visible_rect().size * Vector2(0.5, 0.62)
	r.create_tween().tween_property(r, "scale", Vector2.ONE * 1.12, 24.0)
	_backdrop.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(_backdrop, "modulate:a", 1.0, time)
	await t.finished

func choose(who: String, text: String, choices: Array, color := "black") -> int:
	await _show(who, text, color)
	for i in choices.size():
		var b := Button.new()
		b.text = choices[i]
		b.custom_minimum_size = Vector2(220, 48)
		b.pressed.connect(func(): _picked.emit(i))
		options.add_child(b)
	options.get_child(0).grab_focus()
	var index: int = 0
	if not auto:
		index = await _picked
	for b in options.get_children():
		b.queue_free()
	_close()
	return index

## Lets the player type something. An empty answer gives back the suggestion.
func ask(who: String, text: String, suggestion: String, color := "black") -> String:
	await _show(who, text, color)
	var line := LineEdit.new()
	line.text = suggestion
	line.max_length = 14
	line.custom_minimum_size = Vector2(320, 48)
	line.select_all_on_focus = true
	var ok := Button.new()
	ok.text = "OK"
	ok.custom_minimum_size = Vector2(120, 48)
	ok.pressed.connect(func(): _picked.emit(0))
	line.text_submitted.connect(func(_t): _picked.emit(0))
	options.add_child(line)
	options.add_child(ok)
	# otherwise the E that opened this ends up in the name
	await get_tree().process_frame
	line.grab_focus()
	if not auto:
		await _picked
	var answer := line.text.strip_edges()
	line.queue_free()
	ok.queue_free()
	_close()
	return answer if answer != "" else suggestion

## The name of the place you walk into. Doesn't wait behind the name of the last one
func where(text: String) -> void:
	_toasts = _toasts.filter(func(t): return t != _place)
	if _toasting and toast_label.text == _place:
		_tween.kill()
		_tween.finished.emit()
	_place = text
	toast(text)

func toast(text: String) -> void:
	if text in _toasts:
		return
	_toasts.append(text)
	if _toasting:
		return
	_toasting = true
	while not _toasts.is_empty():
		toast_label.text = _toasts[0]
		toast_label.reset_size()
		toast_label.position.x = (1600 - toast_label.size.x) * 0.5
		# the menu pauses the game, but not this
		var t := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_tween = t
		t.tween_property(toast_label, "modulate:a", 1.0, 0.15)
		t.tween_interval(1.6)
		t.tween_property(toast_label, "modulate:a", 0.0, 0.25)
		var shown := _toasts[0]
		await t.finished
		_toasts.erase(shown)
	_toasting = false

func _show(who: String, text: String, color: String) -> void:
	is_open = true
	hint.hide()
	speaker.text = who
	speaker.visible = who != ""
	text_label.text = text
	var style: StyleBoxTexture = box.get_theme_stylebox("panel").duplicate()
	style.modulate_color = COLORS[color]
	box.add_theme_stylebox_override("panel", style)
	box.show()
	text_label.visible_ratio = 0
	_typing = create_tween()
	_typing.tween_property(text_label, "visible_ratio", 1.0, text.length() * settings.letter_time())
	if not auto:
		await _typing.finished
	text_label.visible_ratio = 1

func _close() -> void:
	box.hide()
	hint.hide()
	is_open = false

func _input(event: InputEvent) -> void:
	if not is_open:
		return
	if options.get_child_count() > 0:
		var focused := get_viewport().gui_get_focus_owner()
		if event.is_action_pressed("interact") and focused is Button:
			get_viewport().set_input_as_handled()
			focused.pressed.emit()
		return
	var click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept") or click:
		get_viewport().set_input_as_handled()
		if _typing and _typing.is_running():
			_typing.custom_step(999)
		else:
			Sfx.play("ui_page")
			_advance.emit()
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
