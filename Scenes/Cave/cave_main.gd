extends MapScene
## Used by both cave rooms: cave_001 (entrance) and cave_00b (Roy)

const FIRST := "res://Scenes/Cave/cave_001.tscn"
const ROY := "res://Scenes/Cave/cave_00b.tscn"

func _setup() -> void:
	if has_node("CaveRoyEntrance"):
		add_exit($CaveExit, "res://Scenes/Overworld/overworld.tscn", Vector2(0, -34))
		add_exit($CaveRoyEntrance, ROY, Vector2(-34, 0))
		return
	add_exit($CaveExit, FIRST, Vector2(34, 0))
	_open_arches()
	if player.scene_progression["crypt"] >= 2:
		_open_passage()
	else:
		$Boss_R.body_entered.connect(_meet_roy)

## The arches in the corridor are wall tiles. Lift them above the player, so you
## walk underneath instead of bumping into them.
func _open_arches() -> void:
	var walls: TileMapLayer = $TileMapLayer_1
	var above := TileMapLayer.new()
	above.tile_set = walls.tile_set
	above.collision_enabled = false
	above.z_index = 5
	add_child(above)
	for x in range(34, 37):
		for y in range(13, 30):
			var c := Vector2i(x, y)
			if walls.get_cell_source_id(c) != -1:
				above.set_cell(c, walls.get_cell_source_id(c), walls.get_cell_atlas_coords(c), walls.get_cell_alternative_tile(c))
				walls.erase_cell(c)

func _meet_roy(body: Node2D) -> void:
	if body != player_body or player_body.is_safe():
		return
	await dialog.say("ROY THE TERRIBLE", "WHO DARES?! I AM ROY! ROY THE TERRIBLE!", "red")
	sceneManager.start_battle({"enemies": ["roy_the_terrible"], "lvl": max_lvl, "can_escape": false}, $Boss_R)

func after_battle(result: String) -> void:
	super(result)
	if result == "won" and sceneManager.battle_setup["enemies"] == ["roy_the_terrible"]:
		player.scene_progression["crypt"] = 2
		_open_passage()
		await get_tree().create_timer(0.6).timeout
		await dialog.say("", "Behind Roy, a passage leads further down. Cold air blows out of it.", "blue")

func _open_passage() -> void:
	var spot: Vector2 = $Boss_R.position + Vector2(0, 24)
	$Boss_R.queue_free()
	add_interactable(spot, "Enter the passage", func(): sceneManager.goto_scene("res://Scenes/Deadland/Deadland.tscn"), 60)
	if sceneManager.last_scene == "res://Scenes/Deadland/Deadland.tscn" and arrive_at == Vector2.INF:
		player_body.position = spot
