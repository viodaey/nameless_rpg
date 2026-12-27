extends StoryMap
## Murr's home, behind the crack in the wall. Nobody Asked Him.

const WHO := "Murr"

var murr: AnimatedSprite2D


func _setup() -> void:
	quests.advance("murr", 2)
	player.flags["met_murr"] = true
	$Exit.body_entered.connect(func(body):
		if body == player_body and not sceneManager.busy and not dialog.is_open:
			sceneManager.goto_scene(RIVER))
	add_interactable($Bell.position + Vector2(0, 14), "Look", _bell, 40)
	add_interactable($Shoe.position + Vector2(0, 8), "Look", _shoe, 36)
	add_interactable($TallySpot.position + Vector2(0, 12), "Look", _tally, 40)
	if player.flags.get("murr_dead", false) or quests.stage("song") in [3, 4]:
		$MurrBody.queue_free()
		if player.flags.get("murr_dead", false):
			add_interactable($Murr.position + Vector2(0, 20), "Look", _empty_bed, 44)
		return
	murr = actor("murr", $Murr.position, false, false)
	add_interactable($Murr.position + Vector2(0, 24), "Talk", _murr, 46)
	if not quests.done("murr"):
		mark($Murr.position)
	elif quests.stage("song") == 1 and not quests.heard(1):
		mark($Bell.position)

func _enter() -> void:
	player_body.disabled_spawn = true

func _clue(key: String) -> void:
	if quests.done("murr") or player.flags.get("clue_" + key, false):
		return
	player.flags["clue_" + key] = true
	dialog.toast("You could say something about this (%d of 3)" % ["bell", "shoe", "tally"].filter(func(k): return player.flags.get("clue_" + k, false)).size())

func _bell() -> void:
	if quests.stage("song") == 1 and not quests.heard(1):
		await _bell_song()
		return
	await narrate(["A bronze bell in a wooden frame, with a crack from top to bottom. \"EMBERWICK\", it says. \"Ring in case of fire.\"",
		"The rope is still there. Its end is worn smooth by one hand. It wasn't pulled on the last night: the knot is still tied."])
	_clue("bell")

func _shoe() -> void:
	await narrate(["A child's shoe, scorched at the heel. It stands on a clean piece of cloth.",
		"Around it are big clawed footprints. They go towards the village, and come back, and go again."])
	_clue("shoe")

func _tally() -> void:
	await narrate(["Marks on the wall, in neat groups of five. Fifty-seven. Two of them have a circle around them.",
		"Underneath there are more, much fainter, the same fifty-seven. And under those, again."])
	_clue("tally")

func _empty_bed() -> void:
	await narrate(["The nest is empty. It is a little colder in here than it was."])

func _murr() -> void:
	freeze()
	look_at_point(murr.position)
	if quests.done("murr"):
		await _after()
		release()
		return
	await narrate(["Oh. A person. With a weapon.", "It has been a while. You can put your things there, if you like. Or do we start right away?"], WHO)
	if await dialog.choose("", "There are things in this cave that you could look at first.", ["Look around first", "Step forward"]) == 0 and not dialog.auto:
		await narrate(["Take your time. I'll be here. I'm always here."], WHO)
		release()
		return
	release()
	sceneManager.start_battle({"enemies": ["murr"], "lvl": fair_lvl(5, 18), "can_escape": true, "rule": _rule()})

func _rule() -> SpeakRule:
	var r := SpeakRule.new()
	r.free_to_leave = true
	return r

func after_battle(result: String) -> void:
	super(result)
	if result != "won":
		return
	freeze()
	await arrived()
	if sceneManager.battle_setup["rule"].peace:
		await _peace()
	else:
		await _dead()
	quests.finish("murr")
	release()

func _dead() -> void:
	player.flags["murr_dead"] = true
	await sceneManager.fade(1.0, 0.8)
	murr.queue_free()
	for i in interactables.duplicate():
		if i["prompt"] == "Talk":
			interactables.erase(i)
	add_interactable($Murr.position + Vector2(0, 20), "Look", _empty_bed, 44)
	await sceneManager.fade(0.0, 0.8)
	await narrate(["It is quiet now.", "On the wall there are fifty-seven marks. Nobody will count them tonight."])
	inv.add_item(inv.item_id[5], 1)
	await dialog.say("", "Got %s x1." % inv.item_id[5]._name, "green")

func _peace() -> void:
	await narrate(["I kept the fire. That was all I did. Something is asleep down there, and it has to stay warm, but not too warm.",
		"That winter they came and asked for embers. I said no. I should have said why. I just said no.",
		"Then a boy came with a bow. I thought: if I stay, he shoots again. If I leave, nobody watches the fire. I thought about it for too long, and then I left."], WHO)
	if await dialog.choose(WHO, "Fifty-seven people. You have seen the wall. What do you say?", ["It wasn't your fault.", "It wasn't only your fault."]) == 0:
		await narrate(["That is kind. It isn't true, but it is kind. I'll put it next to the shoe."], WHO)
	else:
		await narrate(["...", "Only. Not ONLY. No. You are right. There were a lot of us.",
			"I have been carrying it as if it was all of it. Thank you. That is a lot less heavy."], WHO)
	await narrate(["Here. I can teach you the thing I do. It isn't much. It is only keeping something warm."], WHO)
	player.learn("keepWarm_1")
	await dialog.say("", "You learned Keep Warm! It heals everyone on your side.", "green")

func _after() -> void:
	if quests.done("song"):
		await narrate(["I went to the village, what is left of it. I stood there for a while. Someone waved."], WHO)
	elif quests.stage("song") == 1 and not quests.heard(1):
		await narrate(["The song? She used to ring it. Every evening, all the way up the mountain. Try the bell. Softly, on the good side."], WHO)
	else:
		await narrate(["You came back. People don't usually come back.", "Come and sit. It's warm here."], WHO)
		player.full_heal()
		await dialog.say("", "You are fully healed.", "green")

func _bell_song() -> void:
	freeze()
	await narrate(["You knock on the good side of the bell. It remembers exactly one tune."])
	if await Lute.learn("The middle of the song, as the bell rings it", quests.SONG.slice(4, 8)):
		player.flags["song_1"] = true
		if quests.heard(0) and quests.heard(2):
			quests.advance("song", 2)
		if murr:
			await narrate(["That's the one. ...The old man hums it differently. It has bothered me for years."], WHO)
	release()
