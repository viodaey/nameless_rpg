extends StoryMap
## The river behind the waterfall, with the paintings. First seen from the boat (the ride),
## later on foot. Most of the quests start or end at one of the pictures.

const SPEED := 32.0
const PATH: Array[Vector2] = [Vector2(116, 760), Vector2(116, 610), Vector2(136, 510), Vector2(214, 412), Vector2(350, 376), Vector2(700, 392),
	Vector2(1200, 406), Vector2(1750, 392), Vector2(2140, 404), Vector2(2330, 372), Vector2(2410, 262), Vector2(2436, 120), Vector2(2440, 10)]
const WHO := "Hooded Figure"
## Where the boat is when he says it: x along the river. Some things he leaves out.
const RIDE := [
	[0, "Mind your head. Behind the water it is mostly dry."],
	[134, "Those posts? Somebody used to cross here. It was a long time ago, and it was a bad crossing."],
	[330, "Ah. The wall. The great war, or the bits that people still dared to paint. Don't think it is the whole story."],
	[480, "An archer on a mountain, the night it ended. Two people were there. Only two. Moving on."],
	[650, "The demon. He burned fifty-seven towns. That part is true."],
	[820, "Every mountain in the world, in one night. Mountains don't do that by themselves."],
	[985, "A town. It could be any of a hundred. Look where the fire comes out."],
	[1150, "Let's not stop at this one."],
	[1310, "The sky people. They had cities up there. They came late, and with everything they had."],
	[1480, "Three friends, on the morning of that day. This one hangs in the wrong place."],
	[1640, "The pixies' crystal. It gives and it gives. Hardly anybody asks who pays."],
	[1800, "*hums a tune, and winces* The song that ended it. The wolves howl it every night, to keep it ended."],
	[1965, "And that is what ending it cost. The red thing in the crack? We called it the Caller. It only knows one word."],
	[2130, "Stars. That isn't decoration, it's a calendar. And we are nearly at the end of it."],
	[2290, "Here the paint stops. I never... they never got any further than this."],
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
	if sceneManager.last_scene == DEN and arrive_at == Vector2.INF:
		player_body.position = $DenDoor.position + Vector2(4, 24)
	elif sceneManager.last_scene == SHORE and arrive_at == Vector2.INF:
		player_body.position = $Boat.position + Vector2(-54, -4)
	elif sceneManager.last_scene in [BELOW, CRATER] and arrive_at == Vector2.INF:
		player_body.position = $Shrine.position + Vector2(0, 40) if sceneManager.last_scene == BELOW else Vector2(_pictures[7].position.x, 300)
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
				await narrate(["An archer, a girl with an arrow, and now also a boat, with a man in it. He is painted a little too small.", "The new paint is still wet."])
			elif quests.stage("versions") >= 4:
				await narrate(["Two people on a mountain. Next to them there is a lot of empty wall, exactly as wide as a boat."])
			else:
				await narrate(["Someone aims a bow. The other holds an arrow, and it isn't pointed at anyone.", "On the ground lies a white cloth, the kind you carry when you come to talk. To the left the wall has been scraped clean."])
		2: await _demon()
		3: await narrate(["Mountains, all of them on fire. Someone has written the same date under every one.", "Underneath, very small: \"It screamed, and they answered.\""])
		4: await narrate(["A town on fire. There is no army anywhere. The flames come out of the chimneys, as if the hearths did it.", "Only the tower isn't burning. The bell in it is still ringing."])
		5: await _two_dead()
		6:
			await narrate(["A city on a cloud, and pieces of it falling down. Under it stands a bird-man with one arm up. He isn't attacking anyone. He is giving an order."])
			if quests.done("storm"):
				await narrate(["Azuur. The painter didn't do his face. Perhaps he didn't know what to put there."])
			else:
				await narrate(["The boat past the end of the wall goes to the shore where one of them still walks around."], "", "blue")
		7: await _three_friends()
		8: await _crystal()
		9: await _song()
		10: await narrate(["The world, cut in half like an apple. In the gap there is something round and red, and it is looking at you.", "If you hold your hand against it, the wall is warm."])
		11: await narrate(["A long dragon and a little bear, made of stars. One star in the dragon has a red ring around it, and one in the bear a yellow ring.", "Small dots go from the one to the other. There are a lot of them, and only the last one is missing."])
	dialog.picture(null)
	if is_inside_tree():
		release()

func _demon() -> void:
	if player.flags.get("murr_dead", false):
		await narrate(["The demon. \"Nobody ever asked him.\" Somebody could have. It would have been you."])
		return
	if quests.done("murr"):
		await narrate(["Murr. He says that it is a good likeness, and that he would have left out the hair."])
		return
	await narrate(["A big red demon with horns. He looks terribly sad for someone who burned fifty-seven towns. Under him are four words: \"Nobody ever asked him.\""])
	if quests.stage("murr") == 0:
		await narrate(["On the floor below the painting lies a tuft of dark red hair. It is not paint, and it is not old."])
		quests.advance("murr", 1)
		for t in [$Tufts1, $Tufts2, $Tufts3]:
			t.show()

func _pixie_news() -> String:
	if player.flags.get("crystal_truth", false):
		return "The pixies came to see me. They only sing every other day now. Their leaves are turning yellow, and they are very upset about it. But they do it."
	return "Go and take a look at the dead lands, some day. Take a pixie with you. There is a picture there that I didn't dare to put on this wall."

func _crystal() -> void:
	await narrate(["A green crystal. On one side a pixie sings, next to a tree in full leaf."])
	await narrate(["On the other side everything is upside down: the tree is bare, and the figure isn't a pixie. It has tusks.",
		"The green lines run from the one to the other. If you follow them with your finger, they only go one way."])
	if player.flags.get("crystal_truth", false):
		await narrate(["You know now where that other side is."])

func _to_den() -> void:
	if quests.stage("murr") == 0:
		await dialog.say("", "A crack in the rock, and warm air. It smells of smoke. You would need a reason to go in there.")
		return
	sceneManager.goto_scene(DEN)

func _posts() -> void:
	await narrate(["Three posts and a piece of one, all that is left of a landing.", "There is a board nailed to it: \"FERRY. No weapons tonight. By order of all three peoples.\"", "Under it someone kept accounts, in chalk: \"One man, one bow. Paid triple.\""])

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
		await dialog.say("", "The chest stays shut. It almost sounds disappointed.")
	release()

func _shrine() -> void:
	match quests.stage("song"):
		0, 1, 2:
			await narrate(["A round floor of old stones, fitted without a gap. It is warm in the middle, and it goes up and down very slowly. If you put your ear to it, someone seems to say your name."])
		_:
			freeze()
			await narrate(["The stones have turned a little, and there are stairs now."])
			if await dialog.choose("", "Go down?", ["Go down", "Not yet"]) == 0:
				sceneManager.goto_scene(BELOW)
			release()


# --- the two dead: Whose Bones, and Roy's part of the song -------------------

## What it is, the clue, what Roy's skull says about it, and whose it really is
const RELICS := [
	["finger", "A finger bone, with a deep groove worn into the tip. The kind that a bowstring makes.", "Never seen it before. Looks weak.", "Roy"],
	["palm", "The bones of a hand, polished smooth right across the palm. By a rope, pulled every single day.", "Mine! From climbing. Heroic climbing.", "Wenna"],
	["boot", "Half a boot. The toe is burnt and the heel is not: whoever wore it was walking INTO the fire.", "Mine, obviously. I was charging at the demon. ...I was already in there? Who says that?", "Wenna"],
	["ankle", "A broken ankle. It broke that night, and it never healed. This person could not have walked out.", "...Next one, please.", "Roy"],
	["rib", "A rib with a tin badge stuck to it: \"Three Peoples' Choir. Second voice.\"", "SECOND voice? I have never seen that badge. I didn't sing. Who says I had to sing? Archers don't sing.", "Roy"],
	["shawl", "A scorched shawl with little bells stitched along the edge. It was tied around the ankle, as a bandage.", "It was a cold night. A man can own a shawl.", "Wenna"],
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
		await narrate(["Roy and Wenna. A hundred towns burned that night, and these are the two that somebody painted.",
			"The skull lies on the ledge below. \"Best seat in the house,\" it says."])
	else:
		await narrate(["Two people with crosses for eyes. They hold on to each other. Or they fight. The painter wasn't sure."])
		if player.scene_progression["crypt"] < 2:
			await narrate(["One of them has a tiny crown, added later, in a different hand. It says: \"ROY WAS HERE.\""])

func _sort_bones() -> void:
	await narrate(["All right. Put me next to the wall, so I can see. And give me back my parts.", "Whatever is not mine belongs to Wenna. That should not be much."], SKULL)
	player.flags["relic"] = int(player.flags.get("relic", 0))
	while player.flags["relic"] < RELICS.size():
		var r: Array = RELICS[player.flags["relic"]]
		dialog.picture(texture("relic_" + r[0]), 14.0)
		await dialog.say("", r[1])
		await dialog.say(SKULL, r[2])
		var pick := 0 if dialog.auto and r[3] == "Roy" else 1 if dialog.auto else await dialog.choose("", "Whose is it?", ["Roy's", "Wenna's"])
		if ["Roy", "Wenna"][pick] == r[3]:
			player.flags["relic"] += 1
			await dialog.say("", "It fits. The other bones settle a little.", "green")
			continue
		dialog.picture(null)
		await dialog.say("", "The bones begin to rattle. That was wrong, and somebody minds.", "red")
		player.flags["bones_wrong"] = true
		sceneManager.start_battle({"enemies": ["skellywarrior_evo1"], "lvl": fair_lvl(10, 20, -2), "can_escape": false})
		return
	await _hands()

func _hands() -> void:
	dialog.picture(texture("relic_hands"), 14.0)
	await narrate(["One thing is left. Two hands, holding on to each other so tightly that you can't tell whose fingers are whose."])
	await narrate(["...", "She came back in for me. Everything was on fire, and I had a broken ankle, and it was my fault. And she came back in.", "In the stories I fell in battle. They made a statue. Nobody ever asked me, so I never had to say it."], SKULL)
	var together := await dialog.choose(SKULL, "What do we do with the hands?", ["Leave them together", "Take them apart"]) == 0
	player.flags["hands_together"] = together
	if together:
		await narrate(["Good. ...I wasn't going to ask. But good."], SKULL)
	else:
		await narrate(["Fair. She never said yes to a shared grave, somebody just ran out of stones.", "I'll ask her. I have the time."], SKULL)
	dialog.picture(null)
	quests.finish("bones")
	inv.add_item(inv.item_id[4], 2)
	inv.add_item(inv.item_id[3], 3)
	await dialog.say("", "Got %s x2 and %s x3!" % [inv.item_id[4]._name, inv.item_id[3]._name], "green")
	await narrate(["Put me on the ledge here. I like the light. And that badge... never mind the badge. If you ever hear someone tell the story of the mountain, call me. They always tell it wrong."], SKULL)
	if quests.stage("murr") != quests.DONE:
		await narrate(["The big red one two pictures back, though... I never found out what happened to him."], SKULL)

func after_battle(result: String) -> void:
	super(result)
	var wrong: bool = player.flags.get("bones_wrong", false)
	player.flags.erase("bones_wrong")
	if result == "won" and wrong:
		freeze()
		await arrived()
		await narrate(["That was somebody from her side of the family. Try again?"], SKULL)
		release()
		_look_at(5)

func _roys_song() -> void:
	await narrate(["My part. I had four notes. Four. I practised them for a month, and on the night itself I had something else in my hands.", "Wenna sang them for me. So I know exactly how they should sound. Listen."], SKULL)
	if await Lute.learn("The end of the song, the part of the towns", quests.SONG.slice(8, 12)):
		player.flags["song_2"] = true
		await narrate(["...That's the first time I've done it. Not bad, for someone without lungs."], SKULL)
		_check_song()

func _check_song() -> void:
	if quests.heard(0) and quests.heard(1) and quests.heard(2):
		quests.advance("song", 2)


# --- the three friends -------------------------------------------------------

func _versions_open() -> bool:
	return not quests.done("versions") and quests.stage("versions") < 4 and quests.done("bones") and quests.done("murr")

func _three_friends() -> void:
	await narrate(["Three friends. One cheers, one worries, and one has a crooked grin."])
	if not _versions_open():
		if quests.done("versions"):
			await narrate(["Roy, Wenna and Joris."])
		elif quests.stage("versions") == 0:
			await narrate(["It would help to know somebody who was there."])
		return
	quests.advance("versions", 1)
	match quests.stage("versions"):
		1:
			await narrate(["Oh, I know this one! The day I ended the war. By myself. Sit down. Look at the picture, and listen."], SKULL)
			await narrate(["You look at the picture, and it starts to snow."])
		2:
			await narrate(["That is how HE tells it.", "Next to the girl hangs an arrow. A real one, very old. When you touch it, it is cold."])
		3:
			await narrate(["The third one. The man with the crooked grin looks away, whatever you do. You touch his face, and the paint is still soft."])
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
		await narrate(["Notes and a lute. It is a real tune, you could play it. One note is red. It has been painted over many times, and every time it came out the same."] if quests.stage("song") < 2 else ["The song. Now it is right."])
		return
	await narrate(["The whole song, note for note. You have learned each part from someone who was there. Put together, they are not quite the same as this."])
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
	await narrate(["That note. Yes. In the middle of Murr's part.", "That is where the arrow hit.",
		"I was in the boat, and I heard it go wrong. I painted the song the way I heard it. I hummed it that way as well, every night, and the wolves learned it from me."], "Joris")
	await narrate(["Everyone who sang knows only their own part. So nobody could hear that somebody else's was wrong. Nobody but me.", "And I couldn't put it right without saying why it was wrong."], "Joris")
	if await dialog.choose("Joris", "So the lock never closed. Three hundred years, because of one note and one old coward.", ["You should have told somebody.", "You can still help to close it."]) == 0:
		await narrate(["Yes. I got as far as painting it on a wall behind a waterfall. That is not the same thing."], "Joris")
	else:
		await narrate(["We'll see. I'm a ferryman. I bring people to places, I don't usually go in."], "Joris")
	await narrate(["It has to be tonight, or close to it. When that star stands still, whatever is loose stays loose.", "The shrine is open. Go down. I'll get the others."], "Joris")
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
		await narrate(["The last picture. For now."])
		dialog.picture(null)
		release()
		return
	await narrate(["It's shut. The star stopped moving an hour ago, and it's shut. I counted everybody on the way out, three times.", "This is where I stopped, you know. The next honest picture had me in it.",
		"I have painted myself into the first one. It isn't flattering. Now there is this bit of wall left. The next stranger who comes by will believe whatever is on it, so I think you should choose."], "Joris")
	var i := await dialog.choose("Joris", "What do I paint?", ["Who rowed me here", "What is asleep below", "Everyone who sang"])
	player.flags["wall_picture"] = ["boat", "nest", "all"][i]
	await sceneManager.fade(1.0, 0.6)
	_show_last_picture()
	_pictures[1].texture = texture("mural_01_archer_true")
	await sceneManager.fade(0.0, 0.9)
	dialog.picture($Murals/Last.texture)
	await narrate([["Me, with the oar, and you to keep an eye on me. Yes. That's honest.", "A warning, then. Good. Somebody should have painted one the first time.", "It's crowded. I like it crowded. It only worked because it was crowded."][i], _pixie_news(), "And look at this. A grey hair! It has started again. I'm getting OLD. Isn't that wonderful?"], "Joris")
	dialog.picture(null)
	quests.finish("song")
	refresh_music()
	release()


# --- The Toll ----------------------------------------------------------------

func _toll() -> void:
	min_lvl = 5
	max_lvl = 18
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
		await narrate(["You reach for the piece of slate. Out of the water, a hand reaches for it too."])
		fight_then({"enemies": ["drowned", "drowned"], "lvl": fair_lvl(5, 17)}, func():
			player.flags["drowned_down"] = true
			await arrived()
			await _shard(i, s))
		return
	player.flags["shard_%d" % i] = true
	s.queue_free()
	_remove_interactable(SHARDS[i])
	await narrate([["A piece of slate. \"...of the white cloth. One boat.\"", "A piece of slate. \"Over: three singers, one with a bell. No weapons. Paid: nothing, it's for a good cause.\"",
		"A piece of slate. \"Then one more, alone, in a long coat. Paid: triple.\" After that there is no line for the way back."][i]])
	if _shards() < 3:
		dialog.toast("%d of 3 pieces" % _shards())
	else:
		quests.advance("toll", 2)

func _fisher() -> void:
	const WIM := "Wim"
	freeze()
	match quests.stage("toll"):
		0:
			await narrate(["Shh. They're biting. Well, something is. Yesterday I had a helmet, with somebody still in it.",
				"And this morning I hooked the ferryman's old toll slate! Everything was on it, who crossed and what they paid. I was so pleased that I dropped it."], WIM)
			await narrate(["Three pieces. The river always leaves things on the bank: one close by, one past the round floor, and one all the way at the end of the wall. Mind the soldiers. They think it's theirs."], WIM)
			quests.advance("toll", 1)
			for i in SHARDS.size():
				_add_shard(i)
			monster("drowned", Vector2(960, 500))
		1:
			await narrate(["%d of the 3. One close by, one past the round floor on the lower bank, one at the end of the wall." % _shards()], WIM)
		2:
			await narrate(["Let me see... it fits! \"The night of the white cloth. One boat. Over: three singers, one with a bell. Then one more, alone, in a long coat. Paid: triple.\"",
				"Underneath, where the ferryman signs, somebody has scratched the name out. They must have pressed very hard. The slate is almost through."], WIM)
			await narrate(["Who scratches out his own name? You'd think he was ashamed of something." if not quests.done("versions") else "You know whose name it is, don't you? I can see it. Don't tell me. It's a good fish that you throw back."], WIM)
			quests.finish("toll")
			await gift([[5, 2], [0, 3]])
		_:
			await narrate(["I'm hanging the slate up by the posts. Somebody should be able to read it. It's a good spot, this. Very quiet, apart from the soldiers."], WIM)
	release()
