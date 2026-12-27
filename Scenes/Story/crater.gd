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
				"The demon had burned fifty-seven towns. One of them was mine. So I climbed up, alone, in the snow, with nothing but my bow and my good looks."], SKULL)
			await narrate(["Is that singing?"], player._name)
			await narrate(["That's the WIND. I'm telling this."], SKULL)
		2:
			await narrate(["The same mountain. There is a lot less of everything: one demon, one boy, one girl. And a white cloth, trampled into the snow.", "Behind her, with a hole in his side, the demon is still singing. She has just pulled the arrow out."])
		3:
			await narrate(["The same mountain. There is nobody here.", "\"I wasn't there,\" says a voice. It seems to come from the snow, and it is a little out of tune.", "But something is lying at the edge of the water."])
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
		await narrate(["The snow falls upwards for a moment. Everybody stands where they stood before.",
			"She didn't fight him. She only stood there, and she sang."])
		release()
		return
	_done = true
	if rule.version == "roy":
		await narrate(["And that is exactly how the war ended.", "...", "There may have been a girl. And there may have been some singing."], SKULL)
		quests.advance("versions", 2)
	else:
		await narrate(["He lowered the bow. They finished the song, the two of them, and it was one note short of right.",
			"Then something under the mountain screamed, and every mountain you can see from here caught fire."])
		await narrate(["I was supposed to sing. I had four notes. That badge is mine.", "He burned my town, and then he stood there under a white cloth, SINGING, and everybody thought that was fine. So I shot him. And a hundred other towns paid for it.", "...Hey. How did I get up there with a bow? There's a river in between, and they searched everyone at the ferry."], SKULL)
		quests.advance("versions", 3)
	sceneManager.goto_scene(RIVER, Vector2(1466, 300))

func _snow() -> void:
	await narrate(["Footprints, half snowed under. Two people came up from the water. One of them walked a little behind the other, and stopped to look at something on his back."])

func _boat() -> void:
	freeze()
	await narrate(["A small boat. You know this boat. You have sat in it.", "On the landing is a sign: \"No weapons tonight.\" On the bench, right below it, are three coins in a neat little row. Nobody has touched them.",
		"From here you can hear the song. You can hear exactly where it goes wrong."])
	var n := await dialog.choose("", "How many people did it take to break the song?", ["One", "Two", "Three"])
	if dialog.auto:
		n = 1
	if n == 0:
		await narrate(["One to shoot. The snow keeps falling, and the coins keep lying there. There is one more, isn't there?"])
		release()
		return
	await narrate([["Two. One to shoot, and one to row him there.", "One to shoot, one to row him there, and one who knew about the bow and warned nobody. She never forgave herself for that."][n - 1], "\"...I was hoping you'd be bad at counting,\" says the voice."])
	quests.advance("versions", 4)
	sceneManager.goto_scene(RIVER, Vector2(1466, 300))
