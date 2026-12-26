extends CanvasLayer
## Conversations. Use from anywhere:
##   await dialog.say("Knight", "Halt!")
##   var picked: int = await dialog.choose("Knight", "Will you help?", ["Yes", "No"])
##   dialog.toast("Game saved")

const COLORS := {
	"black": preload("res://textures/UI/tt_texture.png"),
	"blue": preload("res://textures/UI/dialog_texture-blue.png"),
	"cyan": preload("res://textures/UI/dialog_texture-cyan.png"),
	"green": preload("res://textures/UI/dialog_texture-green.png"),
	"red": preload("res://textures/UI/dialog_texture-red.png"),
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

func toast(text: String) -> void:
	toast_label.text = text
	var t := create_tween()
	t.tween_property(toast_label, "modulate:a", 1.0, 0.15)
	t.tween_interval(1.6)
	t.tween_property(toast_label, "modulate:a", 0.0, 0.4)

func _show(who: String, text: String, color: String) -> void:
	is_open = true
	hint.hide()
	speaker.text = who
	speaker.visible = who != ""
	text_label.text = text
	var style: StyleBoxTexture = box.get_theme_stylebox("panel").duplicate()
	style.texture = COLORS[color]
	box.add_theme_stylebox_override("panel", style)
	box.show()
	text_label.visible_ratio = 0
	_typing = create_tween()
	_typing.tween_property(text_label, "visible_ratio", 1.0, text.length() * 0.025)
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
			_advance.emit()
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
