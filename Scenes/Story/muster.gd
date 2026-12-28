extends Halls
## The hall where the army stood. The bowls at the far end of both wings open the door in the middle.


func _halls() -> void:
	add_exit($Exit, GATE, Vector2(0, -48))
	add_door("Door", BELLS, Vector2(0, 44), lit(2) and lit(4),
			"Shut. Two bowls are carved into it: one far to the left, and one far to the right.")
	add_interactable($Racks.position, "Look", func():
		await narrate(["Racks for spears, row after row. Most of them are empty."])
		if player.flags.get("murr_dead", false) and player.flags.get("banner_broken", false) and not player.flags.get("glaive", false):
			await Glaive.from_the_rack()
		if not Secrets.found("seat"):
			await narrate(["Somebody has scratched words into the last one."])
			await Secrets.read("seat"), 44.0)
	look_here("MapTable", ["A map, cut into the stone. The towns have been burnt out of it."])
	look_here("Shields", ["Swords, bent double. A shield with four holes in it. You can put your fist through them."])
	hall_chest("Chest1", "chest_halls1", inv.item_id[5], 2)

func _bowl_lit(i: int) -> void:
	if not i in [2, 4] or _open["Door"]:
		return
	freeze()
	await pause(0.9)
	if lit(2) and lit(4):
		await open_door("Door")
	else:
		# half of it is done: something moves behind the door
		Sfx.play("stomp", 0, 0.5)
		shake(3.0, 0.7)
		await pan($DoorSpot.position + Vector2(0, -60), 1.4)
		await pause(0.8)
	await let_go()
