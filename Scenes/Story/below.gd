extends StoryMap
## Under the shrine, in the gap of the world: what is left of the Caller. The end of The Wrong Note.

var _people := {}


func _setup() -> void:
	$Exit.body_entered.connect(func(body):
		if body == player_body and not sceneManager.busy and not dialog.is_open and not player_body.frozen:
			sceneManager.goto_scene(RIVER))
	add_interactable($Sing.position + Vector2(0, 14), "Play the song" if quests.stage("song") == 3 else "Listen", _sing, 52)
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
	await narrate(["Something small lies in the gap, curled up in a shell. It looks harmless. You want to pick it up."])
	await narrate(["Don't. That's what it looked like the first time, too.", "We fought it for six years, and it only got bigger. So nobody hits it. Is that clear? ROY."], "Joris")
	await narrate(["I didn't say anything!"], "Roy's skull")
	await narrate(["\"Roy? Is that you? It's so cold out there. Come in, it's warm.\""], "Wenna's voice")
	await narrate(["...", "That's not her."], "Roy's skull")
	if _people.has("murr"):
		await narrate(["I'll hold the crack. You sing."], "Murr")
	else:
		await narrate(["Somebody strong should hold that crack. But who?", "Nobody answers. Something in the shell laughs."])
	await narrate(["The wolves came when it called. You can hit THEM."], "Azuur")
	await pan(Vector2.INF, 1.0)
	release()

func setup_fight() -> Dictionary:
	var rule := SleepRule.new()
	rule.murr_helps = not player.flags.get("murr_dead", false)
	return {"enemies": ["wolfelec_evo2", "sleeper", "wolffire_evo2"], "lvl": Areas.STORY["caller"], "can_escape": false, "as_is": true, "music": "sleeper",
			"guests": [Enemy.by_id("azuur"), Enemy.by_id("roy_young")], "rule": rule}

func _sing() -> void:
	if quests.stage("song") != 3:
		await narrate(["It breathes slowly. The shell has closed."])
		return
	if await dialog.choose("", "Everyone is looking at you. It has to be sung to sleep.", ["Play", "Not yet"]) == 1:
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
	Sfx.play("howl")
	await narrate(["The shell closes. The voice still says \"come\", but it gets quieter, until you can't hear it any more.", "Far above you a wolf howls. Another one joins in."])
	await narrate(["...I sang it. Did you hear? All four notes."], "Roy's skull")
	player.learn("lullaby_1")
	await dialog.say("", "You learned Lullaby! It can put every enemy to sleep for a moment. Wild wolves won't hunt you any more.", "green")
	quests.advance("song", 4)
	await narrate(["So that's how it ends. I had never heard the end. Come up when you're ready, to where the paintings stop."], "Joris")
	await sceneManager.fade(1.0, 0.6)
	for p in _people.values():
		p.queue_free()
	_people.clear()
	for i in interactables:
		i["prompt"] = "Listen"
	await sceneManager.fade(0.0, 0.6)
	release()
