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
			await narrate(["Look at that. The mountain, in the winter. And there I am. Look at those SHOULDERS.",
				"The demon king had eaten nine villages that week. So I climbed up, alone, in the snow, with nothing but my bow and my good looks."], SKULL)
			await narrate(["Wasn't there a girl?"], player._name)
			await narrate(["I'm TELLING this."], SKULL)
		2:
			await narrate(["The same mountain. There is a lot less of everything: one demon, one boy, one girl.", "There is an arrow in the snow, with blood on it. She has just pulled it out."])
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
			"She didn't fight him. She only stood there."])
		release()
		return
	_done = true
	if rule.version == "roy":
		await narrate(["And that is exactly how it went.", "...", "There may have been a girl."], SKULL)
		quests.advance("versions", 2)
	else:
		await narrate(["He lowered the bow. Then the big one got up, very carefully, so as not to step on anyone, and walked away into the snow.",
			"Down by the fire, something started to boil."])
		await narrate(["...I forgot that. No. I didn't forget it. I told it differently until it went away.", "Hey. How did I get up there? There's a river in between. I can't swim."], SKULL)
		quests.advance("versions", 3)
	sceneManager.goto_scene(RIVER, Vector2(1466, 300))

func _snow() -> void:
	await narrate(["Three sets of footprints, half snowed under. One big, two small.", "None of the small ones come from the village side. They come from the water."])

func _boat() -> void:
	freeze()
	await narrate(["A small boat. You know this boat. You have sat in it.", "On the bench are three coins, in a neat little row. Nobody has touched them.",
		"The oar is dark red, and it isn't made of wood. It is a horn. It is as long as Murr's."])
	var n := await dialog.choose("", "How many people stood at the crossing that day?", ["Two", "Three", "None, he wasn't there"])
	if dialog.auto:
		n = 1
	if n != 1:
		await narrate(["The snow keeps falling. The coins keep lying there."])
		release()
		return
	await narrate(["Three. One to shoot, one to stand in the way, and one to row.", "\"...I was hoping you'd be bad at counting,\" says the voice."])
	quests.advance("versions", 4)
	sceneManager.goto_scene(RIVER, Vector2(1466, 300))
