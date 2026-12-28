extends Halls
## Behind the crack: the old entrance of the mountain. One bowl still burns, and the two beside the door don't.


## It is quiet until the door has opened
func music_now() -> String:
	return music if _open.get("Door", false) else ""

func _halls() -> void:
	quests.advance("murr", 2)
	add_exit($Exit, RIVER, Vector2(0, -48))
	add_door("Door", MUSTER, Vector2(0, 44), lit(1) and lit(2), "Shut. Two cold bowls stand beside it.")
	add_door("Side", BELLS, Vector2(0, 44), player.flags.get("halls_open", false), "A smaller door. It is barred from the other side.")
	look_here("Claws", ["Scratches in the rock, high above your head. Four at a time."])
	Field.dark(self, "notches", Vector2(134, 704), ["An old doorpost, with notches in it. There are signs beside them that you can't read.",
		"The highest notch is far above your head. The lowest one comes up to your chest, and next to it somebody drew a flower."], [])
	look_here("OldDoors", ["Two bronze doors lie flat on the ground. They were broken from the inside."])
	if not (lit(1) or lit(2)):
		mark($Bowl0.position, func(): return coal <= 0 and not (lit(1) or lit(2)))
	refresh_music()

func _enter() -> void:
	super()
	player_body.disabled_spawn = true
	if player.flags.has("bowls_gate"):
		return
	player.flags["bowls_gate"] = 1
	freeze()
	await arrived()
	await pan($DoorSpot.position + Vector2(0, -60), 3.0)
	await pause(0.8)
	await pan(Vector2.INF, 1.6)
	await narrate(["Every step comes up to your knee."])
	release()

func _bowl_lit(_i: int) -> void:
	if _open["Door"] or not (lit(1) and lit(2)):
		return
	freeze()
	await pause(0.9)
	await open_door("Door", 4.5)
	await let_go()
