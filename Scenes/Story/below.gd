extends StoryMap
## Under the shrine: the egg that the world grew on. The end of The Wrong Note.

var _people := {}


func _setup() -> void:
	$Exit.body_entered.connect(func(body):
		if body == player_body and not sceneManager.busy and not dialog.is_open and not player_body.frozen:
			sceneManager.goto_scene(RIVER))
	add_interactable($Sing.position + Vector2(0, 14), "Play the lullaby" if quests.stage("song") == 3 else "Listen", _sing, 52)
	if quests.stage("song") != 3:
		return
	$Egg.texture = texture("egg_awake")
	var light := $EggLight.create_tween().set_loops()
	light.tween_property($EggLight, "energy", 1.5, 0.35)
	light.tween_property($EggLight, "energy", 0.8, 0.5)
	_people = {
		"azuur": actor("azuur", $AzuurSpot.position, true),
		"joris": actor("hooded_figure", $JorisSpot.position),
	}
	if not player.flags.get("murr_dead", false):
		_people["murr"] = actor("murr", $MurrSpot.position)
	prop("skull", $RoySpot.position)
	mark($Sing.position + Vector2(0, -90))

func _enter() -> void:
	player_body.disabled_spawn = true
	if quests.stage("song") != 3 or player.flags.get("below_seen", false):
		return
	player.flags["below_seen"] = true
	freeze()
	await arrived()
	await pan($Egg.position + Vector2(0, 30), 2.0)
	await narrate(["In the middle of the world lies an egg. It is as warm as a sleeping animal, and it isn't sleeping very well."])
	await narrate(["The dragon in the stars is its mother. Everything up there, the forest, the dock, your campfire, grew on the shell.", "So we do not hit it. Is that clear? Nobody hits it. ROY."], "Joris")
	await narrate(["I didn't say anything!"], "Roy's skull")
	if _people.has("murr"):
		await narrate(["The crack is wider than it was. I'll hold it. I'm good at that. You sing."], "Murr")
	else:
		await narrate(["There used to be someone who held that crack shut.", "Nobody says anything for a moment."])
	await narrate(["The wolves are here as well. They hear the wrong song in their heads all day. If they come at you, that's not their fault, but you may hit THEM."], "Azuur")
	await pan(Vector2.INF, 1.0)
	release()

func setup_fight() -> Dictionary:
	var rule := SleepRule.new()
	rule.murr_helps = not player.flags.get("murr_dead", false)
	return {"enemies": ["wolfelec_evo2", "sleeper", "wolffire_evo2"], "lvl": fair_lvl(12, 24, -1), "can_escape": false,
			"guests": [Enemy.by_id("azuur"), Enemy.by_id("roy_young")], "rule": rule}

func _sing() -> void:
	if quests.stage("song") != 3:
		await narrate(["The egg breathes slowly. On the inside, something small is dreaming, and it wags its tail."])
		return
	if await dialog.choose("", "Everyone is looking at you. The Sleeper has to be put to sleep, not beaten.", ["Play", "Not yet"]) == 1:
		return
	sceneManager.start_battle(setup_fight())

func after_battle(result: String) -> void:
	super(result)
	if result != "won":
		return
	freeze()
	await arrived()
	$Egg.texture = texture("egg")
	await pause(0.8)
	await narrate(["It is quiet. Then, high above you, very far away, a wolf howls. Another one joins in.", "They have it right."])
	await narrate(["...That's how it goes. That's how she used to ring it."], "Roy's skull")
	player.learn("lullaby_1")
	await dialog.say("", "You learned Lullaby! It can put every enemy to sleep for a moment. Wild wolves won't hunt you any more.", "green")
	quests.advance("song", 4)
	await narrate(["Come up when you're ready. To where the paint stops. I have something to finish, and I need someone who is good at counting."], "Joris")
	await sceneManager.fade(1.0, 0.6)
	for p in _people.values():
		p.queue_free()
	_people.clear()
	for i in interactables:
		i["prompt"] = "Listen"
	await sceneManager.fade(0.0, 0.6)
	release()
