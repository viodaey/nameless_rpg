extends StoryMap
## Murr's home, behind the crack in the wall. Nobody Asked Him.

const WHO := "Murr"

var murr: AnimatedSprite2D


## Nobody plays anything here, until you know who he is
func music_now() -> String:
	return music if quests.done("murr") else ""

func _setup() -> void:
	quests.advance("murr", 2)
	player.flags["met_murr"] = true
	# a save from the middle of the end
	if player.flags.get("murr_dead", false) and not quests.done("murr"):
		quests.finish("murr")
		quests.advance("hearths", 1)
	$Exit.body_entered.connect(func(body):
		if body == player_body and not sceneManager.busy and not dialog.is_open:
			sceneManager.goto_scene(RIVER))
	add_interactable($Bell.position + Vector2(0, 14), "Look", _bell, 40)
	if quests.stage("hearths") in [3, quests.DONE]:
		$Shoe.hide()
	else:
		add_interactable($Shoe.position + Vector2(0, 8), "Look", _shoe, 36)
		mark($Shoe.position, func(): return quests.stage("hearths") == 2)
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
	Sfx.play("bell")
	if quests.stage("song") == 1 and not quests.heard(1):
		await _bell_song()
		return
	await narrate(["A bronze bell in a wooden frame, with a crack from top to bottom. \"EMBERWICK\", it says.",
		"There are claw marks in the bronze, but only shallow ones. Somebody very strong has carried this for a very long way, and was careful with it."])
	_clue("bell")

func _shoe() -> void:
	if quests.stage("hearths") == 2:
		await _take_shoe()
		return
	await narrate(["A child's shoe, scorched at the heel. It stands on a clean piece of cloth.",
		"There is a name in it, and the name of a town, but not of Emberwick. Whoever lost this was running AWAY from the fire. And somebody let them."])
	_clue("shoe")

func _tally() -> void:
	await narrate(["Marks on the wall, in neat groups of five. Fifty-seven. Next to every mark is a name: Oldford. Three Chimneys. Saltmere. They are towns.",
		"The last two, Three Chimneys and Saltmere, have a circle around them. There is room for a fifty-eighth mark. It has been left empty."])
	_clue("tally")

func _empty_bed() -> void:
	await narrate(["The nest is empty, and it is colder in here than it was. The cloth that the shoe stood on is still perfectly clean."] if not quests.done("hearths") else ["The nest is empty. He would have wanted to know about the shoe."])

func _murr() -> void:
	freeze()
	look_at_point(murr.position)
	if quests.done("murr"):
		await _after()
		release()
		return
	await narrate(["Oh. A person. With a weapon.", "It has been a while. You have seen the painting, I suppose. It's true. Do we start right away?"], WHO)
	if await dialog.choose("", "There are things in this cave that you could look at first.", ["Look around first", "Step forward"]) == 0 and not dialog.auto:
		await narrate(["Take your time. Nobody has ever wanted to look first."], WHO)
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
	await _still_burning()
	release()

## Leads to No Wood Needed, in saltmere.gd
func _still_burning() -> void:
	if murr and not player.flags.get("murr_dead", false):
		await narrate(["One more thing, if you have a boat. Saltmere was the last one. There are three hearths there that never went out. I can't go near them. They still know my name."], WHO)
	else:
		await narrate(["The last mark on the wall, \"Saltmere\", is warm when you touch it. Something is still burning there. A boat could take you."])
	quests.advance("hearths", 1)

func _take_shoe() -> void:
	freeze()
	await narrate(["\"Tilly\", it says in the shoe. And below that: \"Saltmere\"."])
	if murr:
		await narrate(["So you saw her. She was quick.", "It told me to burn that town. It never said that I couldn't knock first. I thought that was very clever of me. Fifty-five towns too late.",
			"Take it home for me, will you? I kept it clean."], WHO)
	else:
		await narrate(["He knocked, and she ran. There is nobody left here to ask about it."])
	$Shoe.hide()
	_remove_interactable($Shoe.position + Vector2(0, 8))
	quests.advance("hearths", 3)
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
	await narrate(["The demon who burned fifty-seven towns is dead. It is quiet now.", "Next to the marks there is still that one empty spot. You never found out why."])
	inv.add_item(inv.item_id[5], 1)
	await dialog.say("", "Got %s x1." % inv.item_id[5]._name, "green")

func _peace() -> void:
	await narrate(["There is something below that calls. The Caller, your ferryman says. You don't hear a voice, you only notice that you are already walking. It said come, and I came. It said burn, and I burned. Fifty-seven times.",
		"Then I stood above Emberwick with the fire ready, and a girl rang a bell. It wasn't an order. It wasn't FOR anybody. I had never heard anything that didn't want something from me.",
		"So I went to its enemies, and told them how to stop it. You can't fight it, it likes that. You have to sing, with three peoples. It can't do that. It can only do one voice."], WHO)
	await narrate(["We met on the mountain. White cloth, no weapons. I was in the middle of my part when somebody shot me. The song didn't close, and it screamed, and you have seen the rest on that wall."], WHO)
	if await dialog.choose(WHO, "So. I changed sides. Does that count for anything?", ["Not for the fifty-seven.", "It counts for the fifty-eighth."]) == 0:
		await narrate(["No. Good. The last one who told me it was all right, I didn't believe either."], WHO)
	else:
		await narrate(["...", "The empty spot. You saw the empty spot.", "Nobody has ever counted that one."], WHO)
	await narrate(["Here. I can teach you something. It is the only thing I ever did with fire that didn't hurt someone."], WHO)
	player.learn("keepWarm_1")
	await dialog.say("", "You learned Keep Warm! It heals everyone on your side.", "green")

func _after() -> void:
	if quests.stage("hearths") == 2:
		await narrate(["It's quieter. You put them out, didn't you?", "The shoe is over there. You know whose it is now."], WHO)
	elif quests.done("hearths") and not player.flags.get("murr_shoe", false):
		player.flags["murr_shoe"] = true
		await narrate(["Is it by the door? ...Good.", "Fifty-seven towns, and I have put back one shoe. It's a start, isn't it? You can say no."], WHO)
	elif quests.done("song"):
		await narrate(["I went to Saltmere, what is left of it. I'm putting the wall back up. Someone came to look. She didn't say anything, but she left a bucket."], WHO)
	elif quests.stage("song") == 1 and not quests.heard(1):
		await narrate(["The song. My part was the middle. I don't want to sing it for you, I got it wrong when it mattered. Ask the bell. She rehearsed it with me, all summer. Softly, on the good side."], WHO)
	else:
		await narrate(["You came back. I still hear it, you know. When it's quiet. It says come. Then I look at the bell.", "Sit down. It's warm here."], WHO)
		player.full_heal()
		await dialog.say("", "You are fully healed.", "green")

func _bell_song() -> void:
	freeze()
	await narrate(["You knock on the good side of the bell. It remembers one tune, and it plays it without a mistake."])
	if await Lute.learn("The middle of the song, the part of the mountain", quests.SONG.slice(4, 8)):
		player.flags["song_1"] = true
		if quests.heard(0) and quests.heard(2):
			quests.advance("song", 2)
		if murr:
			await narrate(["Yes. Like that. That is how I sang it all summer.", "That night there was one note... I had just been shot. I thought nobody had noticed."], WHO)
	release()
