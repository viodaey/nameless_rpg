extends TileMapLayer
## Every piece of a tree is as far to the front as the foot of that tree,
## so that you walk behind the tops and in front of the trunks.

const FOOT := 6


func _use_tile_data_runtime_update(_cell: Vector2i) -> bool:
	return true

func _tile_data_runtime_update(cell: Vector2i, data: TileData) -> void:
	var down := 0
	while down < 2 and get_cell_atlas_coords(cell + Vector2i(0, down)).y != FOOT and get_cell_source_id(cell + Vector2i(0, down + 1)) != -1:
		down += 1
	data.y_sort_origin = down * 16 - 8
