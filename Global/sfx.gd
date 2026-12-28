extends Node
## Short sounds, footsteps and the sound of a place. Files are in audio/sfx.
##   Sfx.play("chest")
## Buttons make their own sounds, see _on_node_added.

const FOLDER := "res://audio/sfx/"
const NAMES: Array[String] = [
	"battle_start", "bell", "bolt", "call", "card_broke", "card_caught", "card_throw", "card_wobble", "chest", "crystal",
	"el_dark", "el_earth", "el_elec", "el_fire", "el_ice", "el_nature", "el_water", "el_wind", "faint", "heal",
	"hit_big", "hit_blade", "hit_claw", "howl", "jingle_done", "jingle_new", "jingle_won", "knock", "level_up", "lever",
	"notice", "oar", "pixie_song", "step_grass", "step_stone", "stomp", "turn_ready", "ui_back", "ui_move", "ui_ok", "ui_page", "yap",
]
## map: [sound of the place, floor]
const PLACES := {
	"overworld": ["amb_meadow", "grass"], "shore": ["amb_meadow", "grass"],
	"Forest": ["amb_forest", "grass"], "Forest2": ["amb_forest", "grass"],
	"cave_001": ["amb_cave", "stone"], "crypt_a": ["amb_cave", "stone"], "crypt_b": ["amb_cave", "stone"], "cave_00b": ["amb_cave", "stone"],
	"river": ["amb_cave", "stone"], "den": ["amb_cave", "stone"], "below": ["amb_cave", "stone"],
	"gate": ["amb_wind", "stone"], "muster": ["amb_cave", "stone"], "bells": ["amb_cave", "stone"],
	"Deadland": ["amb_wind", "grass"], "saltmere": ["amb_wind", "grass"], "crater": ["amb_wind", "stone"],
	"skyway": ["amb_wind", "stone"], "lastcity": ["amb_wind", "stone"], "town": ["amb_meadow", "grass"], "H1": ["amb_fire", "stone"], "skyfall": ["amb_wind", "stone"], "undertown": ["amb_fire", "stone"],
}
## These sound a little different every time
const VARIED: Array[String] = ["hit_blade", "hit_claw", "step_grass", "step_stone", "ui_move", "card_wobble", "oar", "stomp"]
const VOICES := 14

## The last sounds, for the tests
var played: Array[String] = []
var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _around: Array[AudioStreamPlayer] = [AudioStreamPlayer.new(), AudioStreamPlayer.new()]
var _on := 0
var _place := ""
var _moved_at := -1000
var _silent := DisplayServer.get_name() == "headless"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOICES:
		var v := AudioStreamPlayer.new()
		v.bus = "Sounds"
		add_child(v)
		_voices.append(v)
	for a in _around:
		a.bus = "Around"
		add_child(a)
	get_tree().node_added.connect(_on_node_added)
	get_viewport().gui_focus_changed.connect(_on_focus)

## A low pitch makes everything bigger
func play(sound: String, db := 0.0, pitch := 1.0) -> void:
	if not sound in NAMES:
		push_error("There is no sound called " + sound)
		return
	played.append(sound)
	if played.size() > 60:
		played.pop_front()
	if _silent:
		return
	var v := _voices[_next]
	_next = (_next + 1) % VOICES
	v.stream = load(FOLDER + sound + ".wav")
	v.volume_db = db
	v.pitch_scale = pitch * (randf_range(0.92, 1.08) if sound in VARIED else 1.0)
	v.play()

func length(sound: String) -> float:
	return load(FOLDER + sound + ".wav").get_length()

func step() -> void:
	play("step_" + PLACES.get(_place, ["", "grass"])[1])

## The sound of a map, "" for none
func around(place: String) -> void:
	var before: String = PLACES.get(_place, [""])[0]
	_place = place
	var now: String = PLACES.get(place, [""])[0]
	if now == before or _silent:
		return
	var old := _around[_on]
	var t := create_tween().set_parallel()
	t.tween_property(old, "volume_db", -60.0, 1.2)
	t.tween_callback(old.stop).set_delay(1.2)
	if now == "":
		return
	_on = 1 - _on
	var p := _around[_on]
	p.stream = looped(now)
	p.volume_db = -30.0
	p.play()
	t.tween_property(p, "volume_db", 0.0, 1.2)

static func looped(sound: String) -> AudioStream:
	var s: AudioStreamOggVorbis = load(FOLDER + sound + ".ogg")
	s.loop = true
	return s

## Something on the map that you hear when you are near
func put(sound: String, on: Node2D, reach := 170.0) -> AudioStreamPlayer2D:
	var p := AudioStreamPlayer2D.new()
	p.stream = looped(sound)
	p.bus = "Around"
	p.max_distance = reach
	p.attenuation = 1.6
	p.autoplay = true
	on.add_child(p)
	return p

# --- buttons -----------------------------------------------------------------

func _on_node_added(n: Node) -> void:
	if n is BaseButton and not n.pressed.is_connected(_on_pressed.bind(n)):
		n.pressed.connect(_on_pressed.bind(n))

func _on_pressed(b: BaseButton) -> void:
	if b.focus_mode != Control.FOCUS_NONE:
		play("ui_back" if b is Button and b.text in ["Back", "Resume", "Leave"] else "ui_ok")

func _input(event: InputEvent) -> void:
	# only a focus that moves because somebody moved it makes a sound
	if event is InputEventMouseMotion or event.is_action_pressed("ui_up", true) or event.is_action_pressed("ui_down", true) \
			or event.is_action_pressed("ui_left", true) or event.is_action_pressed("ui_right", true):
		_moved_at = Engine.get_process_frames()

func _on_focus(c: Control) -> void:
	if c is BaseButton and Engine.get_process_frames() - _moved_at <= 1:
		play("ui_move")
