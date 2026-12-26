extends MapScene

func _setup() -> void:
	add_exit($Forest2Exit, "res://Scenes/Forest/Forest.tscn", Vector2(-30, 0))
	add_chest($item_1, inv.item_id[5], 2)
	add_chest($Item_2, inv.item_id[4], 1)
