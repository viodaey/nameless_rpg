extends MapScene

func _setup() -> void:
	add_exit($CaveEntrance, "res://Scenes/Cave/cave_001.tscn", Vector2(34, 44))
	add_exit($ForestEntrance, "res://Scenes/Forest/Forest.tscn", Vector2(44, 0))
	add_exit($H1Entrancefront, "res://Scenes/H1/H1.tscn", Vector2(0, 26), "south")
	add_exit($H1Entranceback, "res://Scenes/H1/H1.tscn", Vector2(-26, 0), "west")
	add_interactable($Campfire.position, "Rest", _rest)
	add_interactable($"Hooded Figure".position, "Talk", _hooded_figure, 44)
	add_interactable($Knight.position, "Talk", _knight, 50)
	if player.scene_progression["crypt"] > 0:
		$Knight.position.x += 40

func _enter() -> void:
	if player.scene_progression["overworld"] == 0:
		player.scene_progression["overworld"] = 1
		await get_tree().create_timer(0.8).timeout
		await dialog.say("", "Monsters roam these fields. Weaken one, then use a Capture Card from your items to make it fight at your side.", "blue")
		await dialog.say("", "Move with WASD or the arrow keys, press E to interact and Esc for the menu. Rest at the campfire whenever you are hurt.", "blue")

func _rest() -> void:
	player.full_heal()
	player.save_game()
	await dialog.say("", "You rest by the fire. Everyone is fully healed, and the game is saved.", "green")

func _hooded_figure() -> void:
	const WHO := "Hooded Figure"
	if player.scene_progression["forest"] < 3:
		await dialog.say(WHO, "The forest in the west has gone quiet... and then loud. Orcs, I think.")
		await dialog.say(WHO, "The pixies there will not last without help. Prove yourself, and we will talk.")
		if not player.flags.get("hooded_gift", false):
			player.flags["hooded_gift"] = true
			inv.add_item(inv.item_id[1], 3)
			await dialog.say("", "Got Basic Capture Card x3!", "green")
	elif player.scene_progression["crypt"] == 0:
		await dialog.say(WHO, "So the forest still stands. You have my thanks.")
		await dialog.say(WHO, "What once was a resting place for the fallen has been disturbed. Something evil is spreading in the crypt.")
		await dialog.say(WHO, "You stayed alive in that forest. Are you brave enough to stop whatever is down there?")
		await dialog.say(WHO, "Tell the knight that I sent you.")
		player.scene_progression["crypt"] = 1
		create_tween().tween_property($Knight, "position:x", $Knight.position.x + 40, 1.0)
	elif player.scene_progression["crypt"] == 1:
		await dialog.say(WHO, "The crypt awaits. Do not go in there alone.")
	else:
		await dialog.say(WHO, "Roy is gone, yet the dead lands beyond him still stir. This is not over.")

func _knight() -> void:
	if player.scene_progression["crypt"] == 0:
		await dialog.say("Knight", "Halt! Nobody enters the crypt. The hooded one at the dock decides who may pass.")
	else:
		await dialog.say("Knight", "You may pass. May the light go with you.")
