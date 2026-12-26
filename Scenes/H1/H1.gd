extends MapScene

func _setup() -> void:
	const OVERWORLD := "res://Scenes/Overworld/overworld.tscn"
	add_exit($H1Exitfront, OVERWORLD, Vector2(0, -30), "south")
	add_exit($H1Exitback, OVERWORLD, Vector2(30, 0), "west")
	player_body.disabled_spawn = true
