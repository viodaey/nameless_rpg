extends AudioStreamPlayer
## Background music. Short names are used by the enemies ("battle01") and maps.

const tracks := {
	"fieldOverworld": preload("res://musig/Field_-_Wide_World.ogg"),
	"dungeon": preload("res://musig/Dungeon_-_Catacomb_Crawler.ogg"),
	"battle01": preload("res://musig/Battle_-_Steel_Soldiers.ogg"),
	"battleBoss": preload("res://musig/Battle_-_No_Way_Out.ogg"),
	"victory": preload("res://musig/Battle_-_Warrior_Spirit.ogg"),
	"res://musig/Battle_-_No_Way_Out.ogg": preload("res://musig/Battle_-_No_Way_Out.ogg"),
}

## Written for the painted river. The "true" one has the right note in it
const own := {
	"river": preload("res://musig/Painted_River.ogg"),
	"river_true": preload("res://musig/Painted_River_true.ogg"),
}

func play_music_level(track: String) -> void:
	if track == "river" and quests.done("song"):
		track = "river_true"
	var music: AudioStream = tracks.get(track, own.get(track))
	if music == null or stream == music:
		return
	stream = music
	if track in own:
		music.loop = true
	play()
