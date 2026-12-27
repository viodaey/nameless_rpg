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
	[330, "Ah. The wall. Everything that ever happened to this world, in the right order. More or less."],
	[480, "It starts with an archer on a mountain. Two people were there. Only two. Moving on."],
	[650, "That one kept the mountain warm. Whoever painted him could not do eyes. He did not look that sad. ...He looked sadder."],
	[820, "Then nobody was there to watch the fire."],
	[985, "Emberwick. Good bread. It had a bell for this sort of thing."],
	[1150, "Let's not stop at this one."],
	[1310, "He brought the rain. On foot. People laughed about that, until it started raining."],
	[1480, "Three friends. This one hangs in the wrong place, it belongs at the beginning."],
	[1640, "Pixies. The pretty stone is eggshell. No, I will not say of what."],
	[1800, "*hums a tune, and winces at one of the notes* A lullaby. The wolves used to know it too."],
	[1965, "That is what the world looks like from the inside. So please don't stamp."],
	[2130, "And the stars. The big one is a dragon. She is not angry, she is looking for something."],
	[2290, "Here the paint stops. I never... they never got any further than this."],
]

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
	_mark_quests()

func _enter() -> void:
	player_body.disabled_spawn = true
	if player.flags.get("ride_now", false):
		player.flags.erase("ride_now")
		_ride()

func _mark_quests() -> void:
	var at: Array[int] = []
	if quests.stage("murr") == 0:
		at.append(2)
	if quests.stage("bones") == 2 or (quests.stage("song") == 1 and not quests.heard(2)):
		at.append(5)
	if _versions_open():
		at.append(7)
	if quests.stage("song") == 2:
		at.append(9)
	for i in at:
		mark(Vector2(_pictures[i].position.x, 210))
	if quests.stage("song") == 3:
		mark($Shrine.position)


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
	var volume := AudioPlayer.volume_db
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
		AudioPlayer.volume_db = volume + 7.0 * smoothstep(2150.0, 2430.0, at.x)
		await get_tree().process_frame
	_skip = true
	dialog.hurry()
	while sceneManager.busy:
		await get_tree().process_frame
	create_tween().tween_property(AudioPlayer, "volume_db", volume, 0.3)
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
				await narrate(["Someone aims a bow. The other holds an arrow, and it isn't pointed at anyone.", "To the left the wall has been scraped clean. Something used to be there."])
		2: await _demon()
		3: await narrate(["A mountain, boiling over like a pot of milk.", "In the corner, very small: \"Nobody was watching it.\""])
		4: await narrate(["A village on fire. Every house has a face in the window, except the tower with the bell. That one is empty."])
		5: await _two_dead()
		6:
			await narrate(["A blue bird-man under a thundercloud, on foot. The lightning is painted with a lot of enthusiasm."])
			if quests.done("storm"):
				await narrate(["Somebody has scratched a very small wolf into the cloud."])
			else:
				await narrate(["The boat past the end of the wall goes to the shore where he still walks around."], "", "blue")
		7: await _three_friends()
		8: await narrate(["A green crystal, and two pixies. One of them stands on her head. Or the other one does."])
		9: await _song()
		10: await narrate(["The world, cut in half like an apple. In the middle there is something round and red.", "If you hold your hand against it, the wall is warm."])
		11: await narrate(["Stars, joined by lines. A long dragon, curled around nothing, and beside her a little bear.", "She looks at the empty spot. The bear looks at her."])
	dialog.picture(null)
	if is_inside_tree():
		release()

func _demon() -> void:
	if quests.done("murr"):
		await narrate(["Murr. He was right about one thing, the eyes are not good."])
		return
	await narrate(["A big red demon with horns. He looks terribly sad. Under him are four words: \"Nobody ever asked him.\""])
	if quests.stage("murr") == 0:
		await narrate(["On the floor below the painting lies a tuft of dark red hair. It is not paint, and it is not old."])
		quests.advance("murr", 1)
		for t in [$Tufts1, $Tufts2, $Tufts3]:
			t.show()

func _to_den() -> void:
	if quests.stage("murr") == 0:
		await dialog.say("", "A crack in the rock, and warm air. It smells like wet dog. You would need a reason to go in there.")
		return
	sceneManager.goto_scene(DEN)

func _posts() -> void:
	await narrate(["Three posts and a piece of one, all that is left of a landing.", "There is a slate nailed to it: \"Ferry. One man, one bow. Paid triple.\""])

func _boat() -> void:
	match await dialog.choose("", "Where do you want to go?", ["To the far shore", "To the dock", "Stay here"]):
		0: sceneManager.goto_scene(SHORE)
		1: sceneManager.goto_scene(OVERWORLD, Vector2(208, 300))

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
			await narrate(["A round floor of old stones, fitted without a gap. It is warm in the middle, and it goes up and down very slowly. As if something breathes."])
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
	["boot", "Half a boot. The toe is burnt and the heel is not: whoever wore it was walking INTO the fire.", "Mine, obviously. I was charging in. ...I was already in there? Who says that?", "Wenna"],
	["ankle", "A broken ankle. It broke that night, and it never healed. This person could not have walked out.", "...Next one, please.", "Roy"],
	["rib", "A rib with a tin medal stuck to it: \"Emberwick shooting contest, second place.\"", "SECOND? I have never heard of that medal. Or of that contest. Or of second place.", "Roy"],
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
		await narrate(["Two people, in the wrong place at the wrong time. Together, at least.",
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
	await narrate(["...", "She came back in for me. I had a broken ankle, and I had just burned down her village, and she came back in.", "I told everyone that we were fighting. Terrible is a better name than stupid."], SKULL)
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
	await narrate(["Put me on the ledge here. I like the light. And if you ever hear someone tell the story of the mountain, call me. They always tell it wrong."], SKULL)
	if quests.stage("murr") != quests.DONE:
		await narrate(["The big red one two pictures back, though... I never found out what happened to him."], SKULL)

func after_battle(result: String) -> void:
	super(result)
	if result == "won" and player.flags.get("bones_wrong", false):
		player.flags.erase("bones_wrong")
		freeze()
		await arrived()
		await narrate(["That was somebody from her side of the family. Try again?"], SKULL)
		release()
		_look_at(5)

func _roys_song() -> void:
	await narrate(["The lullaby? Of course I know it. Everybody in Emberwick had to listen to that bell. Twice a day.", "I only know it with my own words. They're about the baker, and they are not nice."], SKULL)
	if await Lute.learn("The end of the song, Roy's version", quests.SONG.slice(8, 12)):
		player.flags["song_2"] = true
		await narrate(["Not bad, for someone with lungs."], SKULL)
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
			await narrate(["Oh, I know this one! This is the day I beat the demon. Sit down. Look at the picture, and listen."], SKULL)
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
		await narrate(["Notes and a lute. It is a real tune, you could play it. The third line has been painted over many times."] if quests.stage("song") < 2 else ["The lullaby. Now it is right."])
		return
	await narrate(["The whole lullaby, note for note. You have heard each part from someone who was there, and this is not quite the same."])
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
	await narrate(["That note. Yes.", "I painted it wrong. I hum it wrong, every night, loud enough for the wolves to learn it.",
		"It is a lullaby, and something underneath us needs it. If the song was wrong, it would stir. And if it stirred, someone would come and ask me why.",
		"It took a lot longer than I thought. And then the wolves got angry, and I didn't dare to stop."], "Joris")
	if await dialog.choose("Joris", "So. Now you know what I am.", ["Someone who should have just told somebody.", "Someone who can still fix it."]) == 0:
		await narrate(["That would have been easier. Yes."], "Joris")
	else:
		await narrate(["We'll see. I'm a ferryman. I bring people to places, I don't usually go in."], "Joris")
	await narrate(["The shrine is open. Go down and play it the way it should be. I'll get the others."], "Joris")
	quests.advance("song", 3)
	await walk(j, Vector2(_pictures[9].position.x + 260, 300))
	j.queue_free()
	mark($Shrine.position)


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
	await narrate(["Everybody made it out. I counted three times.", "This is where I stopped, you know. The next honest picture had me in it.",
		"I have painted myself into the first one. It isn't flattering. Now there is this bit of wall left, and I think you should choose."], "Joris")
	var i := await dialog.choose("Joris", "What do I paint?", ["You, in the boat", "The egg, asleep", "All of us"])
	player.flags["wall_picture"] = ["boat", "nest", "all"][i]
	await sceneManager.fade(1.0, 0.6)
	_show_last_picture()
	_pictures[1].texture = texture("mural_01_archer_true")
	await sceneManager.fade(0.0, 0.9)
	dialog.picture($Murals/Last.texture)
	await narrate([["Rowing, for once, and not being rowed. It suits you.", "If it ever wakes up, it will know who sang.", "It's crowded. I like it crowded."][i], "Now go home. There is a forest waiting, and a crypt, and somebody has to tell the wolves."], "Joris")
	dialog.picture(null)
	quests.finish("song")
	AudioPlayer.play_music_level("river")
	release()
