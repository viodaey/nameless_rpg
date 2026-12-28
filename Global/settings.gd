extends Node
## What the player can set up: volume, text and battle speed, full screen and screen shake.
## Kept apart from the saves, in user://settings.cfg

const PATH := "user://settings.cfg"
const SPEEDS := {"Slow": 0.045, "Normal": 0.025, "Fast": 0.01, "At once": 0.0}
## How many times as fast everything in a battle goes, except while you choose
const BATTLE_SPEEDS := {"Normal": 1.0, "Fast": 1.5, "Very fast": 2.25}
## The settings with a few words to choose from
const WORDS := {"Text speed": SPEEDS, "Battle speed": BATTLE_SPEEDS}

var values := {"Music": 80, "Sounds": 80, "Text speed": "Normal", "Battle speed": "Normal", "Full screen": true, "Screen shake": true}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var f := ConfigFile.new()
	if f.load(PATH) == OK:
		for k in values:
			var v = f.get_value("settings", k, values[k])
			if typeof(v) == typeof(values[k]):
				values[k] = v
	for k in WORDS:
		if not values[k] in WORDS[k]:
			values[k] = "Normal"
	_apply()

func letter_time() -> float:
	return SPEEDS[values["Text speed"]]

func battle_speed() -> float:
	return BATTLE_SPEEDS[values["Battle speed"]]

func change(key: String, by: int) -> void:
	var v = values[key]
	if v is bool:
		values[key] = not v
	elif v is int:
		values[key] = clampi(v + by * 10, 0, 100)
	else:
		var all: Array = WORDS[key].keys()
		values[key] = all[wrapi(all.find(v) + by, 0, all.size())]
	_apply()
	var f := ConfigFile.new()
	for k in values:
		f.set_value("settings", k, values[k])
	f.save(PATH)

func _apply() -> void:
	for bus in ["Music", "Sounds"]:
		var i := AudioServer.get_bus_index(bus)
		if i >= 0:
			# 80 is how loud it was made to be
			AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.0001, values[bus] / 80.0)))
			AudioServer.set_bus_mute(i, values[bus] == 0)
	if DisplayServer.get_name() == "headless" or OS.has_feature("editor") and Engine.is_embedded_in_editor():
		return
	var full := DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
	var maximized := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MAXIMIZED
	if values["Full screen"] and not full:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif not values["Full screen"] and (full or not maximized):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)

func text(key: String) -> String:
	var v = values[key]
	return ("On" if v else "Off") if v is bool else "%d%%" % v if v is int else v

## One button for every setting. Left and right change it, and so does pressing it
func add_rows(list: Container) -> void:
	for k in values:
		var b := Button.new()
		b.custom_minimum_size = Vector2(460, 50)
		b.text = "%s:   %s" % [k, text(k)]
		var turn := func(by: int):
			change(k, by)
			b.text = "%s:   %s" % [k, text(k)]
		b.pressed.connect(func(): turn.call(-10 if values[k] is int and values[k] == 100 else 1))
		b.gui_input.connect(func(e: InputEvent):
			for d in [["ui_left", -1], ["ui_right", 1]]:
				if e.is_action_pressed(d[0]):
					b.accept_event()
					turn.call(d[1]))
		list.add_child(b)
