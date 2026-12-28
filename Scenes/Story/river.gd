extends StoryMap
## The river behind the waterfall, with the paintings. First seen from the boat (the ride),
## later on foot. Most of the quests start or end at one of the pictures.

const SPEED := 32.0
const PATH: Array[Vector2] = [Vector2(116, 760), Vector2(116, 610), Vector2(136, 510), Vector2(214, 412), Vector2(350, 376), Vector2(700, 392),
	Vector2(1200, 406), Vector2(1750, 392), Vector2(2140, 404), Vector2(2330, 372), Vector2(2410, 262), Vector2(2436, 120), Vector2(2440, 10)]
const WHO := "Hooded Figure"
## Where the boat is when he says it: x along the river. Some things he leaves out.
const RIDE := [
	[0, "Mind your head."],
	[134, "People used to cross here. That was a long time ago."],
	[330, "These paintings are about the great war. They're very old."],
	[480, "The last night of the war. Two people on a mountain. ...Let's move on."],
	[650, "The demon. ...Look at the water."],
	[820, "Every mountain in the world caught fire that night."],
	[985, "One of the towns. Look where the fire comes from."],
	[1150, "Let's not stop here."],
	[1310, "The sky people. They had cities up there."],
	[1480, "Three friends."],
	[1640, "The pixies' crystal. It gives and it gives. I always wondered where it gets it from."],
	[1800, "*hums along, and stops* An old song. The wolves howl it sometimes."],
	[1965, "And that is how it ended. The world broke in two. The red thing in the crack... I'd rather not talk about it here."],
	[2130, "Stars. I come and look at this one a lot, lately."],
	[2290, "The rest is empty. I never... they never finished it."],
]

const FISHER := Vector2(362, 478)
const SHARDS: Array[Vector2] = [Vector2(250, 516), Vector2(880, 590), Vector2(2226, 300)]

var ferry: Ferry
var _skip := false
var _riding := false
var _pictures := {}


func _setup() -> void:
	for i in 11:
		var m: Sprite2D = $Murals.get_child(i)
		_pictures[i + 1] = m
	if quests.done("song"):
		_pictures[1].texture = texture("mural_01_archer_true")
		_show_last_picture()
	for t in [$Tufts1, $Tufts2, $Tufts3]:
		t.visible = quests.stage("murr") > 0
	if player.flags.get("ride_now", false):
		return
	$FootExit.body_entered.connect(func(body):
		if body == player_body and not sceneManager.busy and not dialog.is_open:
			sceneManager.goto_scene(OVERWORLD, Vector2(200, 108)))
	for i in _pictures:
		add_interactable(Vector2(_pictures[i].position.x, 292), "Look", _look_at.bind(i), 44)
	add_interactable($DenDoor.position + Vector2(0, 14), "Squeeze through", _to_den, 34)
	Field.dark(self, "paint", Vector2(553, 276), ["Pots of paint, eleven of them, in a row. Most have dried out long ago.", "The red one is still wet."], [[3, 2]])
	add_interactable($Boat.position + Vector2(-30, -10), "Boat", _boat, 60)
	add_interactable($Shrine.position, "Look", _shrine, 46)
	add_interactable(Vector2(272, 424), "Look", _posts, 60)
	if not player.flags.get("chest_river", false):
		add_interactable($Chest.position, "Open", _chest, 38)
	else:
		$Chest.modulate = Color(0.55, 0.55, 0.55)
	if quests.stage("song") >= 4:
		add_interactable($Blank.position + Vector2(0, 22), "Look", _blank, 44)
		if quests.stage("song") == 4:
			mark(actor("hooded_figure", $Blank.position + Vector2(26, 16)).position)
	if sceneManager.last_scene in [DEN, GATE] and arrive_at == Vector2.INF:
		player_body.position = $DenDoor.position + Vector2(4, 24)
	elif sceneManager.last_scene == SHORE and arrive_at == Vector2.INF:
		player_body.position = $Boat.position + Vector2(-54, -4)
	elif sceneManager.last_scene in [BELOW, SKYFALL, CRATER] and arrive_at == Vector2.INF:
		player_body.position = $Shrine.position + Vector2(0, 40) if sceneManager.last_scene != CRATER else Vector2(_pictures[7].position.x, 300)
	_toll()
	_mark_quests()

func _enter() -> void:
	player_body.disabled_spawn = true
	if player.flags.get("ride_now", false):
		player.flags.erase("ride_now")
		_ride()

func _mark_quests() -> void:
	var open := {
		2: func(): return quests.stage("murr") == 0,
		5: func(): return quests.stage("bones") == 2 or (quests.stage("song") == 1 and not quests.heard(2)),
		7: _versions_open,
		9: func(): return quests.stage("song") == 2,
	}
	for i in open:
		mark(Vector2(_pictures[i].position.x, 210), open[i])
	mark($Shrine.position, func(): return quests.stage("song") == 3)


# --- the ride ----------------------------------------------------------------

func _ride() -> void:
	_riding = true
	freeze()
	player_body.hide()
	$Boat.hide()
	ferry = Ferry.new()
	add_child(ferry)
	var way := Curve2D.new()
	for i in PATH.size():
		var before := PATH[maxi(0, i - 1)]
		var after := PATH[mini(PATH.size() - 1, i + 1)]
		var tangent := (after - before) / 6.0
		way.add_point(PATH[i], -tangent, tangent)
	for i in _pictures:
		_pictures[i].modulate = Color(0.4, 0.4, 0.48)
	camera.position_smoothing_enabled = false
	_narrate()
	var gone := 0.0
	var length := way.get_baked_length() - 30.0
	while gone < length and not _skip:
		var at := way.sample_baked(gone)
		# slow past the wall, quicker around the corners
		var speed := SPEED if at.x > 400 and at.x < 2250 else 46.0
		gone += speed * get_process_delta_time()
		ferry.position = at.round()
		ferry.head(way.sample_baked(gone + 8.0) - at)
		player_body.position = at
		# look at the wall while we pass it
		var wall := smoothstep(250.0, 460.0, at.x) * (1.0 - smoothstep(2230.0, 2400.0, at.x))
		camera.position = Vector2(0, -64.0 * wall)
		for i in _pictures:
			var near := 1.0 - smoothstep(90.0, 270.0, absf(_pictures[i].position.x - at.x))
			var c := lerpf(0.4, 1.7, near)
			if at.x < _pictures[i].position.x or _pictures[i].modulate.r < c:
				_pictures[i].modulate = Color(c, c, c * 0.97 + 0.03)
		# the music swells towards the light
		AudioPlayer.swell = 7.0 * smoothstep(2150.0, 2430.0, at.x)
		await get_tree().process_frame
	_skip = true
	dialog.hurry()
	while sceneManager.busy:
		await get_tree().process_frame
	create_tween().tween_property(AudioPlayer, "swell", 0.0, 0.3)
	player.flags["ride"] = true
	player.flags["arriving"] = true
	sceneManager.goto_scene(SHORE, Vector2.INF, Color.WHITE)

func _narrate() -> void:
	await arrived()
	dialog.toast("Esc skips the ride")
	for line in RIDE:
		while ferry.position.x < line[0] and not _skip:
			await get_tree().process_frame
		if _skip:
			return
		await dialog.caption(WHO, line[1], 4.3)
		if _skip:
			return
	while ferry.position.y > 250 and not _skip:
		await get_tree().process_frame
	if not _skip:
		await dialog.caption(WHO, "Close your eyes. It gets bright.", 2.6)

func _input(event: InputEvent) -> void:
	if _riding and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_skip = true


# --- things to look at -------------------------------------------------------

func _look_at(i: int) -> void:
	freeze()
	dialog.picture(_pictures[i].texture)
	match i:
		1:
			if quests.done("song"):
				await narrate(["An archer, a girl with an arrow, and a man in a boat.", "The paint of the boat is still wet."])
			elif quests.stage("versions") >= 4:
				await narrate(["Two people on a mountain. The wall beside them is empty. There is room for a boat."])
			else:
				await narrate(["One of them holds a bow. The other holds an arrow.", "A white cloth lies on the ground. To the left the wall has been scraped clean."])
		2: await _demon()
		3: await narrate(["Burning mountains. There is a date under every one of them. It is always the same date.", "Underneath, very small: \"It screamed, and they answered.\""])
		4: await narrate(["A burning town. There is no army. The flames come out of the chimneys.", "Only the bell tower isn't burning."])
		5: await _two_dead()
		6:
			await narrate(["A city on a cloud. Pieces of it are falling down. Below it stands a bird-man with one arm raised."])
			if quests.done("storm"):
				await narrate(["This must be Azuur. The painter left out his face."])
			else:
				await narrate(["There is a boat past the end of the wall."], "", "blue")
		7: await _three_friends()
		8: await _crystal()
		9: await _song()
		10: await narrate(["The world, split in two. There is something round and red in the gap. It is looking at you.", "The wall is warm here."])
		11: await narrate(["A dragon and a little bear, made of stars. One star in each of them has a ring around it.", "A line of dots runs from the dragon to the bear. Only the last dot is missing."])
	dialog.picture(null)
	if is_inside_tree():
		release()

func _demon() -> void:
	if player.flags.get("murr_dead", false):
		await narrate(["The demon. The soot has come off. \"Nobody ever asked him.\"", "You didn't either."])
		return
	if quests.done("murr"):
		await narrate(["Murr. He looks younger here.", "The soot has come off. \"Nobody ever asked him.\""])
		return
	await narrate(["A red demon with horns. Behind him everything burns.", "There was writing underneath. Somebody has rubbed soot over it."])
	if quests.stage("murr") == 0:
		await narrate(["There is a tuft of dark red hair on the floor. It isn't old."])
		quests.advance("murr", 1)
		for t in [$Tufts1, $Tufts2, $Tufts3]:
			t.show()

func _pixie_news() -> String:
	if player.flags.get("crystal_truth", false):
		return "The pixies came to see me. They only sing every other day now. They hate it, but they do it."
	return "There is one more painting, in the dead lands. Take a pixie with you when you go there."

func _crystal() -> void:
	await narrate(["A crystal. A pixie sings to it, beside a tree full of leaves."])
	await narrate(["The other half is upside down. The tree there is bare, and the figure has tusks.",
		"Green lines run from one side to the other."])
	if player.flags.get("crystal_truth", false):
		await narrate(["You know where that other side is now."])

func _to_den() -> void:
	if quests.stage("murr") == 0:
		await dialog.say("", "A crack in the rock. Warm air comes out of it, and it smells of smoke. You'd rather not go in there without a reason.")
		return
	if not player.flags.get("bell_heard", false):
		player.flags["bell_heard"] = true
		await narrate(["This was a gate, twice as high as the ferry is long. Somebody has filled it with stones, from the inside."])
		if quests.active("murr"):
			Sfx.play("bell", -14)
			await narrate(["Far away in the rock, a bell rings. Once."])
	# you only have to walk all the way once
	if quests.done("murr") or player.flags.get("halls_open", false):
		var i := await dialog.choose("", "Where do you want to go?", ["Straight to the end", "The halls", "Stay here"])
		if i < 2:
			sceneManager.goto_scene([DEN, GATE][i])
		return
	sceneManager.goto_scene(GATE)

func _posts() -> void:
	await narrate(["Old posts in the water. There must have been a landing here.", "A board says: \"FERRY. No weapons tonight.\"", "Underneath, in chalk: \"One man, one bow. Paid triple.\""])

func _boat() -> void:
	await StoryMap.sail("river")

func _chest() -> void:
	freeze()
	await narrate(["There is no lock on the chest, only a question: \"How many stood on the mountain, in the first picture?\""])
	var a: String = await dialog.ask("", "Your answer:", "two")
	if a.strip_edges().to_lower() in ["three", "3", "drie"] or dialog.auto:
		player.flags["chest_river"] = true
		_remove_interactable($Chest.position)
		$Chest.modulate = Color(0.55, 0.55, 0.55)
		inv.add_item(inv.item_id[5], 3)
		inv.add_item(inv.item_id[4], 2)
		await dialog.say("", "It clicks. Got %s x3 and %s x2!" % [inv.item_id[5]._name, inv.item_id[4]._name], "green")
	else:
		await dialog.say("", "The chest stays shut.")
	release()

func _shrine() -> void:
	match quests.stage("song"):
		0, 1, 2:
			await narrate(["A round floor of old stones. It is warm, and it moves up and down, very slowly. Like something breathing."])
		_:
			freeze()
			await narrate(["The stones have turned. There are stairs now."])
			# you only have to go all the way once
			var been: bool = player.flags.get("below_met", false) or Tonight.over()
			var ways := [["The fallen city", SKYFALL], ["Straight to the bottom", BELOW]] if been else [["Go down", SKYFALL]]
			var i := await dialog.choose("", "Go down?", ways.map(func(w): return w[0]) + ["Not yet"])
			if i < ways.size():
				sceneManager.goto_scene(ways[i][1])
			release()


# --- the two dead: Whose Bones, and Roy's part of the song -------------------

## What it is, the clue, what Roy's skull says about it, and whose it really is
const RELICS := [
	["finger", "A finger bone with a deep groove in the tip, as if from a bowstring.", "Never seen it before.", "Roy"],
	["palm", "A hand. The palm is worn smooth by a rope.", "Mine! From climbing.", "Wenna"],
	["boot", "Half a boot. The toe is burnt and the heel isn't. Whoever wore it walked into the fire.", "Mine, of course. I charged at the demon.", "Wenna"],
	["ankle", "A broken ankle. It never healed.", "...Next one, please.", "Roy"],
	["rib", "A rib with a tin badge on it: \"Three Peoples' Choir. Second voice.\"", "I don't know anything about a choir.", "Roy"],
	["shawl", "A scorched shawl with little bells along the edge. It was tied around the ankle.", "It was a cold night. A man can own a shawl.", "Wenna"],
]
const SKULL := "Roy's skull"

func _two_dead() -> void:
	if quests.stage("bones") == 2:
		await _sort_bones()
		return
	if quests.stage("song") == 1 and not quests.heard(2):
		await _roys_song()
		return
	if quests.done("bones"):
		await narrate(["Roy and Wenna.",
			"The skull lies on the ledge below. \"Best seat in the house,\" it says."])
		if player.flags.has("hands_together"):
			if player.flags["hands_together"]:
				await narrate(["I can see our hands from here. You did that well."], SKULL)
			else:
				await narrate(["I asked her, about the hand. She hasn't answered yet. I can wait."], SKULL)
	else:
		await narrate(["Two people with crosses for eyes. They are holding on to each other."])
		if player.scene_progression["crypt"] < 2:
			await narrate(["One of them wears a tiny crown, added later. It says: \"ROY WAS HERE.\""])

func _sort_bones() -> void:
	await narrate(["Put me down where I can see it. And give me back my bones.", "Whatever isn't mine belongs to Wenna. That won't be much."], SKULL)
	player.flags["relic"] = int(player.flags.get("relic", 0))
	while player.flags["relic"] < RELICS.size():
		var r: Array = RELICS[player.flags["relic"]]
		dialog.picture(texture("relic_" + r[0]), 14.0)
		await dialog.say("", r[1])
		await dialog.say(SKULL, r[2])
		var pick := 0 if dialog.auto and r[3] == "Roy" else 1 if dialog.auto else await dialog.choose("", "Whose is it?", ["Roy's", "Wenna's"])
		if ["Roy", "Wenna"][pick] == r[3]:
			player.flags["relic"] += 1
			await dialog.say("", "It fits.", "green")
			continue
		dialog.picture(null)
		await dialog.say("", "The bones begin to rattle. That was wrong.", "red")
		player.flags["bones_wrong"] = true
		sceneManager.start_battle({"enemies": ["skellywarrior_evo1"], "lvl": Areas.STORY["bones"], "can_escape": false})
		return
	await _hands()

func _hands() -> void:
	dialog.picture(texture("relic_hands"), 14.0)
	await narrate(["Two hands are left. They hold each other so tightly that you can't tell them apart."])
	await narrate(["...", "She came back for me. Everything was on fire, and I had a broken ankle. And she came back.", "They made a statue of me. I never told anyone how it really went."], SKULL)
	var together := await dialog.choose(SKULL, "What do we do with the hands?", ["Leave them together", "Take them apart"]) == 0
	player.flags["hands_together"] = together
	if together:
		await narrate(["Good."], SKULL)
	else:
		await narrate(["You're right. Nobody ever asked her. I will."], SKULL)
	dialog.picture(null)
	quests.finish("bones")
	inv.add_item(inv.item_id[4], 2)
	inv.add_item(inv.item_id[3], 3)
	await dialog.say("", "Got %s x2 and %s x3!" % [inv.item_id[4]._name, inv.item_id[3]._name], "green")
	await narrate(["Put me on the ledge here. I like the light. If you want to know what happened on that mountain, ask me. I was there. And forget about the badge."], SKULL)
	if quests.stage("murr") != quests.DONE:
		await narrate(["The demon, a few paintings back... I never found out what happened to him."], SKULL)

func after_battle(result: String) -> void:
	super(result)
	var wrong: bool = player.flags.get("bones_wrong", false)
	player.flags.erase("bones_wrong")
	if result == "won" and wrong:
		freeze()
		await arrived()
		await narrate(["That was one of her relatives, I think. Try again?"], SKULL)
		release()
		_look_at(5)

func _roys_song() -> void:
	await narrate(["My part. Four notes. I practised them for a month, and then I didn't sing them.", "Wenna sang them for me. Listen."], SKULL)
	if await Lute.learn("The end of the song, the part of the towns", quests.SONG.slice(8, 12)):
		player.flags["song_2"] = true
		await loosen_knot()
		await narrate(["...That's the first time I've ever sung it."], SKULL)
		_check_song()

func _check_song() -> void:
	if quests.heard(0) and quests.heard(1) and quests.heard(2):
		quests.advance("song", 2)


# --- the three friends -------------------------------------------------------

func _versions_open() -> bool:
	return not quests.done("versions") and quests.stage("versions") < 4 and quests.done("bones") and quests.done("murr")

func _three_friends() -> void:
	await narrate(["Three friends. One cheers, one looks worried, and one has a crooked grin."])
	if not _versions_open():
		if quests.done("versions"):
			await narrate(["Roy, Wenna and Joris."])
		elif quests.stage("versions") == 0:
			await narrate(["You wonder who they are."])
		return
	quests.advance("versions", 1)
	match quests.stage("versions"):
		1:
			await narrate(["I know this one! That's the day I ended the war. All by myself. Sit down, I'll tell you."], SKULL)
			await narrate(["You look at the painting, and it starts to snow."])
		2:
			await narrate(["That is how Roy tells it.", "An old arrow hangs next to the girl. It is cold when you touch it."])
		3:
			await narrate(["The third friend. You touch his face. The paint is still soft."])
	if await dialog.choose("", "Step into the memory?", ["Yes", "Not now"]) == 0:
		dialog.picture(null)
		sceneManager.goto_scene(CRATER)


# --- the song ----------------------------------------------------------------

func painted_song() -> Array:
	var s: Array = quests.SONG.duplicate()
	if not quests.done("song"):
		s[quests.WRONG_AT] = quests.WRONG_NOTE
	return s

func _song() -> void:
	if quests.stage("song") != 2:
		await narrate(["Notes and a lute. One note is red. It has been painted over many times."] if quests.stage("song") < 2 else ["The song. It is right now."])
		return
	await narrate(["This is the whole song. But it is different from what you learned."])
	dialog.picture(null)
	var i := await Lute.find_mistake("The song on the wall", painted_song(), quests.SONG)
	if i == -1:
		return
	if i != quests.WRONG_AT:
		await dialog.say("", "No, that one is right. Listen again.")
		return
	var j := actor("hooded_figure", Vector2(_pictures[9].position.x + 120, 300), false, false)
	await walk(j, Vector2(_pictures[9].position.x + 40, 300))
	look_at_point(j.position)
	await narrate(["That note. Yes.", "That is when the arrow hit.",
		"I was in the boat, and I painted what I heard. I've hummed it like that ever since. The wolves learned it from me."], "Joris")
	await narrate(["Everybody only knew their own part, so nobody noticed. Only me.", "And I kept quiet."], "Joris")
	if await dialog.choose("Joris", "Three hundred years, because of one note. And because of me.", ["You should have told somebody.", "You can still help to close it."]) == 0:
		await narrate(["I know."], "Joris")
	else:
		await narrate(["I'm only a ferryman. ...But I'll try."], "Joris")
	await narrate(["It has to be tonight. When that star stands still, it's too late.", "The shrine is open. I'll get Azuur%s, and we'll wait for you at the bottom." % (" and Murr" if not player.flags.get("murr_dead", false) else "")], "Joris")
	await narrate(["And if there's anybody out there who owes you a favour, ask them. The more voices, the better."], "Joris")
	quests.advance("song", 3)
	await walk(j, Vector2(_pictures[9].position.x + 260, 300))
	j.queue_free()


# --- the blank wall ----------------------------------------------------------

func _show_last_picture() -> void:
	var s := Sprite2D.new()
	s.name = "Last"
	s.texture_filter = TEXTURE_FILTER_NEAREST
	s.texture = texture("mural_12_" + str(player.flags.get("wall_picture", "boat")))
	s.position = Vector2($Blank.position.x - 14, 206)
	$Murals.add_child(s)

func _blank() -> void:
	freeze()
	if quests.done("song"):
		dialog.picture($Murals/Last.texture)
		await narrate(["The last painting."])
		dialog.picture(null)
		release()
		return
	await narrate(["It's closed. I counted everyone on the way out. Three times.", "This is where I always stopped. The next painting had me in it.",
		"I've painted myself into the first one now. There is one piece of wall left. You choose."], "Joris")
	var i := await dialog.choose("Joris", "What do I paint?", ["Who rowed me here", "What is asleep below", "Everyone who sang"])
	player.flags["wall_picture"] = ["boat", "nest", "all"][i]
	await sceneManager.fade(1.0, 0.6)
	_show_last_picture()
	_pictures[1].texture = texture("mural_01_archer_true")
	await sceneManager.fade(0.0, 0.9)
	dialog.picture($Murals/Last.texture)
	await narrate([["Me, with the oar. And you in front. Yes, that's honest.", "A warning, then. Somebody should have painted one the first time.", "All of us. It will be crowded. Good."][i], _pixie_news(), "Look at this. A grey hair! I'm getting old!"], "Joris")
	dialog.picture(null)
	quests.finish("song")
	player.flags["feast"] = 1
	refresh_music()
	await narrate(["They're all at your campfire. I promised to bring you."], "Joris")
	if await dialog.choose("", "It is getting light outside.", ["Come along", "Later"]) == 0:
		sceneManager.goto_scene(OVERWORLD, Vector2(1372, 738))
		return
	release()


# --- The Toll ----------------------------------------------------------------

func _toll() -> void:
	chest("ChestLedge", Vector2(656, 636), inv.item_id[5], 1)
	actor("kabout", FISHER)
	add_interactable(FISHER + Vector2(0, 4), "Talk", _fisher, 38)
	mark(FISHER, func(): return quests.stage("toll") in [0, 2])
	if quests.stage("toll") != 1:
		return
	for i in SHARDS.size():
		if not player.flags.get("shard_%d" % i, false):
			_add_shard(i)
	# they come for the pieces as well
	monster("drowned", Vector2(960, 500))
	monster("drowned", Vector2(600, 590))

func _add_shard(i: int) -> void:
	var s := prop("shard", SHARDS[i])
	var l := PointLight2D.new()
	l.texture = texture("light")
	l.texture_scale = 0.7
	l.color = Color("a8c8ff")
	s.add_child(l)
	add_interactable(SHARDS[i], "Pick up", _shard.bind(i, s), 34)

func _shards() -> int:
	return range(3).filter(func(k): return player.flags.get("shard_%d" % k, false)).size()

func _shard(i: int, s: Sprite2D) -> void:
	if i == 1 and not player.flags.get("drowned_down", false):
		await narrate(["You reach for the piece of slate. A hand comes out of the water."])
		fight_then({"enemies": ["drowned", "drowned"], "lvl": Areas.STORY["drowned"]}, func():
			player.flags["drowned_down"] = true
			await arrived()
			await _shard(i, s))
		return
	player.flags["shard_%d" % i] = true
	s.queue_free()
	_remove_interactable(SHARDS[i])
	await narrate([["A piece of slate. \"...of the white cloth. One boat.\"", "A piece of slate. \"Three singers, one with a bell. No weapons. Paid: nothing.\"",
		"A piece of slate. \"Then one more, alone, in a long coat. Paid: triple.\" There is no line for the way back."][i]])
	if _shards() < 3:
		dialog.toast("%d of 3 pieces" % _shards())
	else:
		quests.advance("toll", 2)

func _fisher() -> void:
	const WIM := "Wim"
	freeze()
	match quests.stage("toll"):
		0:
			await narrate(["Shh. They're biting. Yesterday I caught a helmet. There was still someone in it.",
				"This morning I had an old slate on my hook, with names and prices on it. Then I dropped it."], WIM)
			await narrate(["It broke in three. The river leaves everything on the bank, sooner or later. Will you look for them? And watch out for the drowned."], WIM)
			quests.advance("toll", 1)
			for i in SHARDS.size():
				_add_shard(i)
			monster("drowned", Vector2(960, 500))
		1:
			await narrate(["You have %d of the 3. Keep looking along the bank." % _shards()], WIM)
		2:
			await narrate(["Let me see... it fits. \"The night of the white cloth. One boat. Three singers, one with a bell. Then one more, alone, in a long coat. Paid: triple.\"",
				"The ferryman signed it here. But the name has been scratched out."], WIM)
			await narrate(["Who scratches out his own name?" if not quests.done("versions") else "You know whose name it was, don't you?"], WIM)
			quests.finish("toll")
			await gift([[5, 2], [0, 3]])
		_:
			await narrate(["I'll hang the slate by the posts. Somebody should read it."], WIM)
	if quests.active("murr") and not player.flags.get("wim_bell", false):
		player.flags["wim_bell"] = true
		await narrate(["Every evening a bell rings inside that rock. There's no church in there. I looked."], WIM)
	elif player.flags.get("murr_dead", false) and not player.flags.get("wim_quiet", false):
		player.flags["wim_quiet"] = true
		await narrate(["No bell last night. I couldn't sleep."], WIM)
	release()
