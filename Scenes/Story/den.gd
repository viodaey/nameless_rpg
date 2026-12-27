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
	await narrate(["A bronze bell with a crack in it. It says \"EMBERWICK\".",
		"There are claw marks on it, but they are shallow. Somebody strong carried this, very carefully."])
	_clue("bell")

func _shoe() -> void:
	if quests.stage("hearths") == 2:
		await _take_shoe()
		return
	await narrate(["A child's shoe, burnt at the heel. It stands on a clean piece of cloth.",
		"Whoever wore it was running away from the fire."])
	_clue("shoe")

func _tally() -> void:
	await narrate(["Marks on the wall, fifty-seven of them. There is a name next to each one: Oldford. Three Chimneys. Saltmere. They are towns.",
		"After the last mark there is one empty spot."])
	_clue("tally")

func _empty_bed() -> void:
	await narrate(["The nest is empty. It is cold in here."] if not quests.done("hearths") else ["The nest is empty. The cloth where the shoe stood is still clean."])

func _murr() -> void:
	freeze()
	look_at_point(murr.position)
	if quests.done("murr"):
		await _after()
		release()
		return
	await narrate(["Oh. A person. With a weapon.", "You have seen the painting, I suppose. It's true. Shall we start?"], WHO)
	if await dialog.choose("", "There are things in this cave you could look at first.", ["Look around first", "Step forward"]) == 0 and not dialog.auto:
		await narrate(["Take your time."], WHO)
		release()
		return
	release()
	sceneManager.start_battle({"enemies": ["murr"], "lvl": Areas.STORY["murr"], "can_escape": true, "rule": _rule()})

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
		await narrate(["One more thing, if you have a boat. Some of the fires in Saltmere never went out. I can't go near them."], WHO)
	else:
		await narrate(["The last mark on the wall, \"Saltmere\", is warm when you touch it. A boat could take you there."])
	quests.advance("hearths", 1)

func _take_shoe() -> void:
	freeze()
	await narrate(["There is a name in the shoe: \"Tilly\". And below it: \"Saltmere\"."])
	if murr:
		await narrate(["So you saw her.", "I was told to burn that town. Nobody had told me not to knock.",
			"Take it home for me, will you?"], WHO)
	else:
		await narrate(["He knocked, and she ran."])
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
	await narrate(["The demon is dead. It is quiet now.", "There is still one empty spot on the wall."])
	inv.add_item(inv.item_id[5], 1)
	await dialog.say("", "Got %s x1." % inv.item_id[5]._name, "green")

func _peace() -> void:
	await narrate(["There is something below us that calls. You don't hear it. You just notice that you are already walking. It said come, and I came. It said burn, and I burned. Fifty-seven times.",
		"Then I stood above Emberwick, and a girl rang a bell. It wasn't an order. It was just a bell.",
		"So I changed sides. I told them how to stop it. Fighting makes it stronger. You have to sing, all three peoples together."], WHO)
	await narrate(["We met on the mountain. White cloth, no weapons. I was singing when somebody shot me. The song went wrong, and you have seen the rest on that wall."], WHO)
	if await dialog.choose(WHO, "I changed sides. Does that count for anything?", ["Not for the fifty-seven.", "It counts for the fifty-eighth."]) == 0:
		await narrate(["No. I didn't think so."], WHO)
	else:
		await narrate(["...", "Nobody has ever counted that one."], WHO)
	await narrate(["Let me teach you something. It's the only good thing I ever did with fire."], WHO)
	player.learn("keepWarm_1")
	await dialog.say("", "You learned Keep Warm! It heals everyone on your side.", "green")

func _after() -> void:
	if quests.stage("hearths") == 2:
		await narrate(["It's quieter. You put them out, didn't you?", "The shoe is over there. You know whose it is now."], WHO)
	elif quests.done("hearths") and not player.flags.get("murr_shoe", false):
		player.flags["murr_shoe"] = true
		await narrate(["Is it by the door? ...Good.", "Fifty-seven towns, and I've brought back one shoe."], WHO)
	elif quests.done("song"):
		await narrate(["I went to Saltmere. I'm building a wall there. Somebody left me a bucket of water. She didn't say anything."], WHO)
	elif quests.stage("song") == 1 and not quests.heard(1):
		await narrate(["My part was the middle. I got it wrong when it mattered. Ask the bell. It remembers."], WHO)
	else:
		await narrate(["You came back.", "Sit down. It's warm here."], WHO)
		player.full_heal()
		await dialog.say("", "You are fully healed.", "green")

func _bell_song() -> void:
	freeze()
	await narrate(["You knock on the bell. It plays a tune, all by itself."])
	if await Lute.learn("The middle of the song, the part of the mountain", quests.SONG.slice(4, 8)):
		player.flags["song_1"] = true
		if quests.heard(0) and quests.heard(2):
			quests.advance("song", 2)
		if murr:
			await narrate(["Yes. Like that.", "That night one note went wrong. I had just been shot. I hoped nobody had noticed."], WHO)
	release()
