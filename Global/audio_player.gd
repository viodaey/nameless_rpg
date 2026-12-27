extends Node
## Background music. Tracks fade into each other, and after a fight the music of the map
## goes on where it was. The names are used by the enemies ("battle01") and the maps.

## name: [file, dB]. The dB make them equally loud, maps a bit softer than fights
const TRACKS := {
	"title": ["Title", 4.0],
	"title_true": ["Title_true", 4.0],
	"fieldOverworld": ["Field_-_Wide_World", -6.5],
	"forest": ["Forest", -8.0],
	"deadland": ["Deadland", -8.0],
	"saltmere": ["Saltmere", -9.0],
	"shore": ["Shore", -8.0],
	"dungeon": ["Dungeon_-_Catacomb_Crawler", 8.5],
	"river": ["Painted_River", -3.5],
	"river_true": ["Painted_River_true", -3.5],
	"battle01": ["Battle_-_Steel_Soldiers", -8.0],
	"battleBoss": ["Battle_-_No_Way_Out", -4.5],
	"roy": ["Battle_-_Warrior_Spirit", -7.0],
	"sleeper": ["Sleeper", -6.0],
}
const FADE := 0.8
const SILENT := -60.0

## What is playing now, "" for silence
var track := ""
## Extra dB, for the end of the ride
var swell := 0.0
## 0 to 1. The voice below: the music sinks away and one single pitch is left
var calling := 0.0:
	set(v):
		calling = clampf(v, 0.0, 1.0)
		_muffle.cutoff_hz = lerpf(9.9, 5.7, calling)
		_muffle.cutoff_hz = exp(_muffle.cutoff_hz)

var _players: Array[AudioStreamPlayer] = [AudioStreamPlayer.new(), AudioStreamPlayer.new()]
var _loudness: Array[float] = [SILENT, SILENT]
var _on := 0
var _left_at := {}
var _ducked := 0.0
var _duck := 0.0
var _hold := 0.0
var _tone := AudioStreamPlayer.new()
var _muffle := AudioEffectLowPassFilter.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for p in _players:
		p.bus = "Music"
		add_child(p)
	_tone.stream = load("res://audio/sfx/caller.wav").duplicate()
	_tone.stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	_tone.stream.loop_end = int(_tone.stream.get_length() * _tone.stream.mix_rate)
	_tone.bus = "Sounds"
	_tone.volume_db = SILENT
	add_child(_tone)
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Music"), _muffle)
	calling = 0.0

func play_music_level(which: String) -> void:
	if which in ["river", "title"] and quests.done("song"):
		which += "_true"
	elif which == "title" and player.has_save():
		var all: Array = player.saves()
		if int(all[0]["data"]["flags"].get("q_song", 0)) == quests.DONE:
			which = "title_true"
	if which == track:
		return
	if which != "" and not which in TRACKS:
		push_warning("There is no music called " + which)
		return
	if track != "":
		_left_at[track] = _players[_on].get_playback_position()
	track = which
	if which == "":
		return
	_on = 1 - _on
	var p := _players[_on]
	var stream: AudioStreamOggVorbis = load("res://musig/%s.ogg" % TRACKS[which][0])
	stream.loop = true
	p.stream = stream
	_loudness[_on] = SILENT
	# fights start at the beginning, a map goes on where you left it
	var is_fight: bool = which.begins_with("battle") or which in ["roy", "sleeper"]
	p.play(0.0 if is_fight else fmod(_left_at.get(which, 0.0), stream.get_length()))
	if is_fight:
		_loudness[_on] = TRACKS[which][1]

## Softer while something else has to be heard, such as the lute
func duck(on: bool) -> void:
	_ducked = -14.0 if on else 0.0

## A short tune, with the music out of the way
func sting(sound: String) -> void:
	Sfx.play(sound)
	_hold = Sfx.length(sound) * 0.8

func _process(delta: float) -> void:
	_hold = maxf(0, _hold - delta)
	_duck = move_toward(_duck, -30.0 if _hold > 0 else _ducked, delta * 60.0)
	for i in 2:
		var p := _players[i]
		if not p.playing:
			continue
		var to: float = TRACKS[track][1] if i == _on and track != "" else SILENT
		_loudness[i] = move_toward(_loudness[i], to, delta * (90.0 if to > _loudness[i] else 45.0) / FADE)
		p.volume_db = _loudness[i] + _duck + swell - 18.0 * calling
		if _loudness[i] <= SILENT:
			p.stop()
	var wanted := linear_to_db(maxf(0.001, calling)) - 9.0
	if calling > 0.0 and not _tone.playing:
		_tone.play()
	elif calling <= 0.0 and _tone.playing:
		_tone.stop()
	_tone.volume_db = maxf(SILENT, wanted)
