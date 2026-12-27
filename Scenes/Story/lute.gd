extends CanvasLayer
class_name Lute
## Playing the lullaby with the four direction keys (or the mouse).
##   if await Lute.learn("What the wind hums", [1, 3, 0, 3]): ...
## Every note has its own place, colour and arrow, so it also works without sound.

const ACTIONS := ["up", "left", "down", "right"]
const COLORS: Array[Color] = [Color("ffd76b"), Color("7ab8ff"), Color("e8653a"), Color("8cf07a")]
const PLACES: Array[Vector2] = [Vector2(0, -92), Vector2(-104, 0), Vector2(0, 92), Vector2(104, 0)]
const SIZE := 84.0

var middle := Vector2(800, 430)
var _title := Label.new()
var _hint := Label.new()
var _pads: Array[Button] = []
var _slots: Array[Label] = []
var _sound := AudioStreamPlayer.new()
var _notes: Array[AudioStream] = []
var _row := HBoxContainer.new()
## Only listens to the keys while this is on
var _listening := false

## While this is on, the direction keys are for the notes and not for walking
static var playing := false

signal _key(note: int)


static func _open(title: String) -> Lute:
	var l := Lute.new()
	l._title.text = title
	(Engine.get_main_loop() as SceneTree).root.add_child(l)
	return l

func _ready() -> void:
	layer = 60
	var shade := PanelContainer.new()
	shade.position = middle - Vector2(420, 290)
	shade.size = Vector2(840, 560)
	add_child(shade)
	for l in [[_title, -270, 30], [_hint, 215, 20]]:
		l[0].position = middle + Vector2(-400, l[1])
		l[0].size = Vector2(800, 40)
		l[0].horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l[0].add_theme_font_size_override("font_size", l[2])
		add_child(l[0])
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.position = middle + Vector2(-400, -215)
	_row.size = Vector2(800, 44)
	add_child(_row)
	for i in 4:
		var b := Button.new()
		b.position = middle + PLACES[i] - Vector2.ONE * SIZE * 0.5 + Vector2(0, 30)
		b.size = Vector2.ONE * SIZE
		b.pivot_offset = b.size * 0.5
		b.focus_mode = Control.FOCUS_NONE
		var arrow := Polygon2D.new()
		arrow.polygon = [Vector2(0, -22), Vector2(20, 6), Vector2(8, 6), Vector2(8, 22), Vector2(-8, 22), Vector2(-8, 6), Vector2(-20, 6)]
		arrow.rotation = [0.0, -PI / 2, PI, PI / 2][i]
		arrow.position = b.size * 0.5
		arrow.color = COLORS[i]
		b.add_child(arrow)
		b.modulate = Color(0.6, 0.6, 0.6)
		b.pressed.connect(func():
			if _listening:
				_key.emit(i))
		add_child(b)
		_pads.append(b)
		_notes.append(load("res://Scenes/Story/note_%d.wav" % i))
	_sound.volume_db = 4
	_sound.bus = "Sounds"
	add_child(_sound)
	AudioPlayer.duck(true)
	playing = true
	tree_exited.connect(func():
		playing = false
		AudioPlayer.duck(false))

func _input(event: InputEvent) -> void:
	if not _listening:
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
		return
	for i in 4:
		if event.is_action_pressed(ACTIONS[i]):
			get_viewport().set_input_as_handled()
			_key.emit(i)
			return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_key.emit(-1)

func _strike(i: int) -> void:
	_sound.stream = _notes[i]
	_sound.play()
	var p := _pads[i]
	p.modulate = Color(2.2, 2.2, 2.2)
	p.scale = Vector2.ONE * 1.15
	var t := create_tween().set_parallel()
	t.tween_property(p, "modulate", Color(0.6, 0.6, 0.6), 0.45)
	t.tween_property(p, "scale", Vector2.ONE, 0.3)

func _slots_for(amount: int) -> void:
	for s in _slots:
		s.queue_free()
	_slots.clear()
	for i in amount:
		var l := Label.new()
		l.text = "·"
		l.custom_minimum_size = Vector2(44, 44)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 30)
		_row.add_child(l)
		_slots.append(l)

func _show_phrase(phrase: Array) -> void:
	_listening = false
	for n in phrase:
		_strike(n)
		await get_tree().create_timer(0.55).timeout
	await get_tree().create_timer(0.2).timeout

## Returns how many notes in a row were right
func _repeat(phrase: Array) -> int:
	_slots_for(phrase.size())
	for i in phrase.size():
		_listening = true
		var n: int = await _key
		_listening = false
		if n == -1:
			return -1
		_strike(n)
		_slots[i].text = "♪"
		_slots[i].modulate = COLORS[n]
		if n != phrase[i]:
			_slots[i].text = "x"
			_slots[i].modulate = Color("ff6b5a")
			await get_tree().create_timer(0.7).timeout
			return i
		await get_tree().create_timer(0.12).timeout
	await get_tree().create_timer(0.5).timeout
	return phrase.size()

## Listen and repeat until it is right. False when the player gives up.
static func learn(title: String, phrase: Array) -> bool:
	if dialog.auto:
		return true
	var l := _open(title)
	var right := false
	while true:
		l._hint.text = "Listen..."
		l._slots_for(phrase.size())
		await l._show_phrase(phrase)
		l._hint.text = "Your turn. Use the direction keys, Esc to stop."
		var n := await l._repeat(phrase)
		if n == -1:
			break
		if n == phrase.size():
			right = true
			break
		l._hint.text = "Not quite."
		await l.get_tree().create_timer(0.6).timeout
	l.queue_free()
	return right

## One try, for in battle. The phrase is shown first. Returns the part that was right, 0 to 1
static func play(title: String, phrase: Array) -> float:
	var l := _open(title)
	l._hint.text = "Listen..."
	await l._show_phrase(phrase)
	l._hint.text = "Now you."
	var n := await l._repeat(phrase)
	l.queue_free()
	return maxf(0, float(n) / phrase.size())

## Shows a song in which one note is wrong. Returns the index the player points at, or -1
static func find_mistake(title: String, painted: Array, learned: Array) -> int:
	if dialog.auto:
		return quests.WRONG_AT
	var l := _open(title)
	l._hint.text = "Which note doesn't belong? Choose it with left, right and E."
	var result := [-2]
	var hear := func(song: Array) -> void:
		for b in l.find_children("*", "Button", true, false):
			b.disabled = true
		await l._show_phrase(song)
		for b in l.find_children("*", "Button", true, false):
			b.disabled = false
	for i in painted.size():
		var b := Button.new()
		b.text = ["↑", "←", "↓", "→"][painted[i]]
		b.custom_minimum_size = Vector2(46, 46)
		b.add_theme_font_size_override("font_size", 24)
		b.add_theme_color_override("font_color", COLORS[painted[i]])
		b.add_theme_color_override("font_focus_color", COLORS[painted[i]])
		b.pressed.connect(func(): result[0] = i)
		l._row.add_child(b)
	var below := HBoxContainer.new()
	below.position = l.middle + Vector2(-400, 262)
	below.size = Vector2(800, 46)
	below.alignment = BoxContainer.ALIGNMENT_CENTER
	l.add_child(below)
	for o in [["Play the painting", func(): hear.call(painted)], ["Hum what you learned", func(): hear.call(learned)], ["Leave", func(): result[0] = -1]]:
		var b := Button.new()
		b.text = o[0]
		b.custom_minimum_size = Vector2(230, 46)
		b.pressed.connect(o[1])
		below.add_child(b)
	for b in l._row.get_children():
		b.focus_neighbor_bottom = b.get_path_to(below.get_child(0))
	for b in below.get_children():
		b.focus_neighbor_top = b.get_path_to(l._row.get_child(0))
	below.get_child(0).grab_focus()
	# the key press that opened this doesn't count
	await l.get_tree().process_frame
	await l.get_tree().process_frame
	while result[0] == -2:
		await l.get_tree().process_frame
		# the game's own key for "yes"
		var f := l.get_viewport().gui_get_focus_owner()
		if Input.is_action_just_pressed("interact") and f is Button and not f.disabled:
			f.pressed.emit()
		if Input.is_action_just_pressed("ui_cancel"):
			result[0] = -1
	l.queue_free()
	return result[0]
