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
	await narrate(["This is the gap. In the middle of it lies something small and warm, curled up in a shell. It is lovely. You want to pick it up."])
	await narrate(["That is what it looked like the first time, too.", "It grows on fighting. An army hit it for six years, and it only got bigger. So nobody hits it. Is that clear? ROY."], "Joris")
	await narrate(["I didn't say anything!"], "Roy's skull")
	await narrate(["\"Roy? Is that you? It's so cold out there. Come in, it's warm.\""], "Wenna's voice")
	await narrate(["...", "Nice try. Wenna never asked me to come in. She told me to wipe my feet."], "Roy's skull")
	if _people.has("murr"):
		await narrate(["It says come. It always says come. I'll hold the crack, then my hands have something to do. You sing."], "Murr")
	else:
		await narrate(["There used to be someone strong enough to hold that crack.", "Nobody says anything for a moment. Something in the shell is laughing."])
	await narrate(["The wolves have come when it called. That's not their fault, but you may hit THEM."], "Azuur")
	await pan(Vector2.INF, 1.0)
	release()

func setup_fight() -> Dictionary:
	var rule := SleepRule.new()
	rule.murr_helps = not player.flags.get("murr_dead", false)
	return {"enemies": ["wolfelec_evo2", "sleeper", "wolffire_evo2"], "lvl": fair_lvl(12, 26, 1), "can_escape": false, "music": "sleeper",
			"guests": [Enemy.by_id("azuur"), Enemy.by_id("roy_young")], "rule": rule}

func _sing() -> void:
	if quests.stage("song") != 3:
		await narrate(["It breathes slowly. The shell has closed. Its lips are moving, but there is no sound."])
		return
	if await dialog.choose("", "Everyone is looking at you. It can't be beaten. It has to be sung to sleep, by all of you together.", ["Play", "Not yet"]) == 1:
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
	await narrate(["The crack closes. The voice is still saying \"come\", but it gets smaller, and then it is only a shape that a mouth makes.", "High above you, very far away, a wolf howls. Another one joins in. They have it right."])
	await narrate(["...I did my four notes. Did you hear? All four. Three hundred years late, but I did them."], "Roy's skull")
	player.learn("lullaby_1")
	await dialog.say("", "You learned Lullaby! It can put every enemy to sleep for a moment. Wild wolves won't hunt you any more.", "green")
	quests.advance("song", 4)
	await narrate(["So that is how it ends. I had never heard the end. Come up when you're ready. To where the paint stops. I have something to finish, and I need someone who is good at counting."], "Joris")
	await sceneManager.fade(1.0, 0.6)
	for p in _people.values():
		p.queue_free()
	_people.clear()
	for i in interactables:
		i["prompt"] = "Listen"
	await sceneManager.fade(0.0, 0.6)
	release()
