extends StoryMap
## The mountain, long ago. The same afternoon three times: Roy's version, Wenna's version, and
## the one of the man who says he wasn't there. Which one it is, is the stage of the quest.

const SKULL := "Roy's skull"

var _done := false


func _setup() -> void:
	var v := quests.stage("versions")
	player_body.position = Vector2(300, 330)
	hero.modulate = Color(1, 1, 1, 0.75)
	if v < 3:
		$Boat.hide()
	if v == 3:
		add_interactable($BoatSpot.position, "Look in the boat", _boat, 60)
		add_interactable($Murr.position, "Look", _snow, 50)
		return
	var roy := actor("roy_young", $Roy.position, true, false)
	if v == 1:
		for p in [Vector2.ZERO, Vector2(-50, 60), Vector2(70, 70)]:
			actor("murr", $Murr.position + p, false, false)
		add_interactable(roy.position, "Be Roy", _fight.bind("roy"), 60)
	else:
		actor("murr", $Murr.position, false, false)
		var wenna := actor("wenna", $Wenna.position, false, false)
		add_interactable(wenna.position, "Be Wenna", _fight.bind("wenna"), 60)

func _enter() -> void:
	player_body.disabled_spawn = true
	freeze()
	await arrived()
	match quests.stage("versions"):
		1:
			await narrate(["Look at that. The mountain, on the last night of the war. And there I am. Look at those SHOULDERS.",
				"The demon had burned my town. So I climbed up, alone, in the snow, with nothing but my bow."], SKULL)
			await narrate(["Is that singing?"], player._name)
			await narrate(["That's the WIND. I'm telling this."], SKULL)
		2:
			await narrate(["The same mountain. There is only one demon now. And one boy, and one girl. A white cloth lies in the snow.", "The demon is hurt, but he is singing. The girl has just pulled an arrow out of him."])
		3:
			await narrate(["The same mountain. Nobody is here.", "\"I wasn't there,\" says a voice.", "Something is lying at the edge of the water."])
	release()

func _fight(who: String) -> void:
	if _done:
		return
	if who == "roy":
		sceneManager.start_battle({"enemies": ["murr", "murr", "murr"], "lvl": 5, "as": Enemy.by_id("roy_young"), "rule": MemoryRule.of("roy"),
				"quiet": true, "no_defeat": true, "can_escape": false})
	else:
		sceneManager.start_battle({"enemies": ["roy_young"], "lvl": 8, "as": Enemy.by_id("wenna"), "rule": MemoryRule.of("wenna"),
				"quiet": true, "no_defeat": true, "can_escape": false})

func after_battle(result: String) -> void:
	super(result)
	var rule: MemoryRule = sceneManager.battle_setup["rule"]
	freeze()
	await arrived()
	if result != "won":
		await narrate(["The snow falls upwards. Everybody stands where they stood before.",
			"She didn't fight him. She only stood there."])
		release()
		return
	_done = true
	if rule.version == "roy":
		await narrate(["And that is how I ended the war.", "...", "There may have been a girl. And there may have been some singing."], SKULL)
		quests.advance("versions", 2)
	else:
		await narrate(["Roy lowered the bow. They finished the song together, but one note was wrong.",
			"Then something screamed below the mountain, and every mountain caught fire."])
		await narrate(["I was supposed to sing. That badge is mine.", "He burned my town. And then he stood there, singing, and everybody thought that was fine. So I shot him.", "...Wait. How did I get up there with a bow? They searched everyone at the ferry."], SKULL)
		quests.advance("versions", 3)
	sceneManager.goto_scene(RIVER, Vector2(1466, 300))

func _snow() -> void:
	await narrate(["Footprints. Two people came up from the water. One walked behind the other."])

func _boat() -> void:
	freeze()
	await narrate(["A small boat. You know this boat.", "On the landing is a sign: \"No weapons tonight.\" Three coins lie on the bench.",
		"You can hear the song from here. You can hear it go wrong."])
	var n := await dialog.choose("", "How many people did it take to break the song?", ["One", "Two", "Three"])
	if dialog.auto:
		n = 1
	if n == 0:
		await narrate(["Only the one who shot? The three coins are still lying there."])
		release()
		return
	await narrate([["One who shot, and one who rowed him there.", "One who shot, one who rowed him there, and one who knew and said nothing."][n - 1], "\"...I hoped you wouldn't see it,\" says the voice."])
	quests.advance("versions", 4)
	sceneManager.goto_scene(RIVER, Vector2(1466, 300))
