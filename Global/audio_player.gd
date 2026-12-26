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

func play_music_level(track: String) -> void:
	var music: AudioStream = tracks.get(track)
	if music == null or stream == music:
		return
	stream = music
	play()
