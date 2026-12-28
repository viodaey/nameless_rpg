extends StoryMap
## The dead lands: once the green country of the orcs. This is where the life in the pixies' forest comes from.
## The Last Orchard: three gates keep the spring from the fields, and no lever does only one thing.

const ELDER := "Grakk"
## Which gates each lever moves, one bit each. At the start only the middle one is open
const LEVERS: Array[int] = [0b011, 0b110, 0b111]
const GATES_START := 0b010

const STONE := Vector2(220, 588)
## A tree with notches in it, one for every morning
const NOTCHES := Vector2(668, 566)

## Whether the orcs know who you are. Until then their camp is empty
var _camp_is_open := false

var _gates: Array[Sprite2D] = []
var _levers: Array[Sprite2D] = []
var _little: AnimatedSprite2D
var _old_tree: AnimatedSprite2D


func _setup() -> void:
	add_exit($Cave_00bEntrance, "res://Scenes/Cave/cave_00b.tscn", Vector2(40, -16))
	_orchards()
	var s := Sprite2D.new()
	s.texture = load("res://textures/story/orchard_stone.png")
	s.texture_filter = TEXTURE_FILTER_NEAREST
	s.position = STONE + Vector2(0, -54)
	s.z_index = -1
	add_child(s)
	add_interactable(STONE + Vector2(0, 10), "Look", _stone, 60)
	if quests.done("song"):
		var shoot := Sprite2D.new()
		shoot.texture = load("res://textures/story/shoot.png")
		shoot.texture_filter = TEXTURE_FILTER_NEAREST
		shoot.position = STONE + Vector2(96, 10)
		add_child(shoot)
		add_interactable(shoot.position, "Look", _shoot, 34)

func _enter() -> void:
	_from = player_body.position
	if not player.flags.get("deadland_seen", false):
		player.flags["deadland_seen"] = true
		freeze()
		await arrived()
		await pause(0.4)
		await narrate(["Everything here is grey. Even the dust."])
		if pixie():
			await narrate(["It's so quiet."], pixie().species._name)
		release()

## The orcs have stopped fighting you
func met() -> bool:
	return player.flags.get("orcs_met", false) or quests.stage("orchard") > 0 or player.flags.get("crystal_truth", false)

## The pixie who travels with you, or null
func pixie() -> monSlot:
	for m in inv.itemInventory.monsterlist:
		if m.species.id().begins_with("Pixie"):
			return m
	return null

func _stone() -> void:
	dialog.picture(load("res://textures/story/orchard_stone.png"))
	await dialog.say("", "A painting of a green country, full of fruit trees. The people picking the fruit have tusks.")
	await dialog.say("", "Underneath, very small: \"This one I didn't dare to put with the others.\"")
	dialog.picture(null)
	if pixie() and not player.flags.get("pixie_stone", false) and not player.flags.get("crystal_truth", false):
		player.flags["pixie_stone"] = true
		await narrate(["Those are orcs. They look happy."], pixie().species._name)

func _shoot() -> void:
	await dialog.say("", "A small green shoot. Someone has put a fence around it, made of clubs.")

# --- What the crystal does, seen from the other side ---------------------------
# First there are only signs: a grey country, trees in rows, and a song that makes it worse. Then come the orcs, who
# heard the singing. The elder tells the rest, and the pixie needs a walk before she says it.

## Where the last thing happened. The next one comes a little further on
var _from := Vector2.ZERO

func _physics_process(_delta: float) -> void:
	if player_body.frozen or sceneManager.busy or dialog.is_open:
		return
	var at := player_body.position
	var gone := at.distance_to(_from)
	if not met():
		if at.x < 640:
			return
		if not player.flags.get("pixie_rows", false):
			player.flags["pixie_rows"] = true
			_from = at
			_scene(["These trees stand in rows. Somebody planted them."])
		elif pixie() and not player.flags.get("pixie_sang", false):
			if gone > 180:
				_sing()
		elif gone > 180:
			_raid()
	elif pixie() and player.flags.get("pixie_heard", false) and not player.flags.get("crystal_truth", false) and gone > 200:
		_truth()

func _scene(lines: Array) -> void:
	freeze()
	await arrived()
	await pause(0.4)
	await narrate(lines, pixie().species._name if pixie() else "")
	release()

func _sing() -> void:
	player.flags["pixie_sang"] = true
	freeze()
	var who: String = pixie().species._name
	await narrate(["Wait. I want to try something.", "At home this always helps."], who)
	await _grey()
	await narrate(["She sings. The nearest tree turns white, and a branch breaks off."])
	await narrate(["...It never does that at home."], who)
	_from = player_body.position
	release()

## The nearest dead trees lose the last of their colour
func _grey(amount := 1) -> void:
	var trees: Array = $Dead.get_children().filter(func(t): return not t.name in _white())
	trees.sort_custom(func(a, b): return a.position.distance_to(player_body.position) < b.position.distance_to(player_body.position))
	Sfx.play("pixie_song")
	var t := create_tween().set_parallel()
	t.tween_interval(1.5)
	for tree in trees.slice(0, amount):
		player.flags["white_trees"] = _white() + [str(tree.name)]
		t.tween_property(tree, "modulate", WHITE, 1.5)
	await t.finished

const WHITE := Color(1.5, 1.6, 1.75)

func _white() -> Array:
	return player.flags.get("white_trees", [])

## The orcs of the camp have heard her sing. Without a pixie they know you from the forest
func _raid() -> void:
	freeze()
	var who: String = pixie().species._name if pixie() else ""
	if pixie():
		await narrate(["She hums while she walks. She doesn't seem to notice it herself."])
		await _grey(3)
		await narrate(["YOU HEAR? PIXIE SING!"], "???", "green")
	else:
		await narrate(["YOU SEE? HUMAN! HUMAN FROM FOREST!"], "???", "green")
	var side := -1.0 if player_body.position.x > 1000 else 1.0
	var orcs: Array[AnimatedSprite2D] = []
	for o in [["orc_evo3", 58, 0], ["orc_evo2", 80, -34], ["orc_evo2", 84, 30]]:
		var to := player_body.position + Vector2(o[1] * side, o[2])
		orcs.append(actor(o[0], to + Vector2(190 * side, 0), side < 0, false))
		walk(orcs.back(), to, 130.0)
	look("right" if side > 0 else "left")
	await pause(1.6)
	if pixie():
		await narrate(["PIXIE SING, TREE DIE! PIXIES STEAL GREEN!"], "Orc", "green")
		await narrate(["What? We don't steal anything!"], who)
	else:
		await narrate(["HUMAN HELP PIXIES! PIXIES STEAL GREEN!"], "Orc", "green")
	await narrate(["NO MORE SING! SMASH!!"], "Orc", "green")
	fight_then({"enemies": ["orc_evo3", "orc_evo2", "orc_evo2"], "lvls": Areas.STORY["raid"], "can_escape": false,
			"rule": BossRule.new("Orc", {0.6: ["WE HAD TREES! WE HAD APPLES!"], 0.3: ["GIVE GREEN BACK!"]}, 1.05)},
		_raid_over.bind(orcs), func():
			for o in orcs:
				o.queue_free()
			_from = player_body.position
			release())

func _raid_over(orcs: Array[AnimatedSprite2D]) -> void:
	freeze()
	await arrived()
	await narrate(["The biggest one drops his club and sits down in the dust."])
	await narrate(["ORC TIRED. TREES STILL DEAD."], "Orc", "green")
	var side := signf(orcs[0].position.x - player_body.position.x)
	var little := actor("orc_evo1", player_body.position + Vector2(230 * side, 14), side < 0, false)
	await walk(little, player_body.position + Vector2(36 * side, 14), 120.0)
	await narrate(["STOP! GRAKK SAY STOP! GRAKK SAY HUMAN COME TO FIRE."], "Little orc", "green")
	await sceneManager.fade(1.0, 0.5)
	for o in orcs + [little]:
		o.queue_free()
	player.flags["orcs_met"] = true
	_open_camp()
	player.autosave_soon()
	await sceneManager.fade(0.0, 0.6)
	if pixie():
		await narrate(["Why would they say that? We've never even been here."], pixie().species._name)
	await narrate(["There is smoke in the southwest now, between the tents."])
	_from = player_body.position
	release()

## A secret, in the gap between the trees of the old orchard
const STUMP := Vector2(731, 336)

func _stump() -> void:
	await narrate(["A stump, worn smooth. There are tusk marks in the wood, and words."])
	await Secrets.read("apple")
	var apple: item = inv.item_id[2]
	if not Secrets.around("apple") or inv.count(apple) == 0:
		return
	if await dialog.choose("", "You have %d apple%s." % [inv.count(apple), "" if inv.count(apple) == 1 else "s"], ["Leave one on the stump", "Keep them"]) == 1:
		return
	inv.sub_item(apple)
	await Secrets.meet(self, "apple", STUMP + Vector2(34, 4))

func _notches() -> void:
	await narrate(["Somebody has cut notches into this tree, in neat rows of ten. There are hundreds. The last one is fresh."])

func _ashes() -> void:
	await narrate(["The fire is out, but the ashes are warm. There are five bowls, and one of them is very small."])

## The elder says when it happened
func _mornings() -> void:
	if not pixie() or player.flags.get("pixie_heard", false) or player.flags.get("crystal_truth", false):
		return
	player.flags["pixie_heard"] = true
	if quests.stage("orchard") > 0:
		await narrate(["Every morning a little more turns grey, you know. We cut a notch for each."], ELDER)
	await narrate(["Every morning?"], pixie().species._name)
	_from = player_body.position

func _truth() -> void:
	player.flags["crystal_truth"] = true
	freeze()
	var who: String = pixie().species._name
	await narrate(["Can we stop for a moment?", "When I sang here, something left the trees. I could feel where it went.", "It went home, to our forest."], who)
	if await dialog.choose(who, "We sing every morning.", ["You didn't know.", "What do you want to do now?"]) == 0:
		await narrate(["No. And nobody ever asked."], who)
	else:
		await narrate(["I have to tell the others. They won't believe me."], who)
	await narrate(["I'm not singing that song again."], who)
	release()


# --- The Last Orchard --------------------------------------------------------

func _orchards() -> void:
	add_chest($ChestCorner, inv.item_id[5], 3)
	add_chest($ChestSpring, inv.item_id[4], 2)
	add_chest($ChestRock, inv.item_id[3], 3)
	add_interactable(NOTCHES, "Look", _notches, 30)
	if Secrets.around("apple"):
		prop("post_cut", STUMP)
		add_interactable(STUMP + Vector2(0, 6), "Look", _stump, 34)
	for t in $Dead.get_children():
		if t.name in _white():
			t.modulate = WHITE
	$FireLight.hide()
	if met():
		_open_camp()
	else:
		add_interactable($Fire.position, "Look", _ashes, 36)
	for i in 3:
		_gates.append(prop("sluice_shut", get_node("Gate%d" % i).position + Vector2(0, 6)))
		_levers.append(prop("lever_down", get_node("Lever%d" % i).position))
		add_interactable(get_node("Lever%d" % i).position, "Pull", _pull.bind(i), 32)
	_old_tree = actor("old_orchard", $OldTree.position)
	add_interactable($OldTree.position + Vector2(0, 8), "Look", _tree, 46)
	_show_water()
	if quests.stage("orchard") >= 2:
		_bloom()

## The orcs are home: the fire burns, and you can rest there
func _open_camp() -> void:
	if _camp_is_open:
		return
	_camp_is_open = true
	var fire := AnimatedSprite2D.new()
	var frames := SpriteFrames.new()
	for f in 4:
		var a := AtlasTexture.new()
		a.atlas = load("res://textures/Tilesets/overworld/campfire.png")
		a.region = Rect2(f * 28, 0, 28, 34)
		frames.add_frame("default", a)
	fire.sprite_frames = frames
	fire.texture_filter = TEXTURE_FILTER_NEAREST
	fire.position = $Fire.position
	add_child(fire)
	fire.play("default", 1.4)
	$FireLight.show()
	_remove_interactable($Fire.position)
	add_interactable($Fire.position, "Rest", _rest, 36)
	actor("orc_evo3", $Elder.position)
	if not quests.done("orchard"):
		_little = actor("orc_evo1", $Elder.position + Vector2(-92, -8), true)
	for o in [[Vector2(-128, 30), true, "HUMAN HIT HARD. GOOD."], [Vector2(-6, 58), false, "ORC NOT ANGRY NOW. ORC HUNGRY."]]:
		actor("orc_evo2", $Elder.position + o[0], o[1])
		add_interactable($Elder.position + o[0], "Talk", narrate.bind([o[2]], "Orc", "green"), 30)
	add_interactable($Elder.position + Vector2(0, 8), "Talk", _elder, 42)
	mark($Elder.position + Vector2(0, -8), func(): return Tonight.can_ask("grakk") or quests.stage("orchard") in [0, 2])

func gates() -> int:
	var open := GATES_START
	for i in 3:
		if int(player.flags.get("levers", 0)) >> i & 1:
			open ^= LEVERS[i]
	return open

func _show_water() -> void:
	var open := gates()
	var flows := true
	for i in 4:
		get_node("Flow%d" % i).visible = flows
		if i < 3:
			flows = flows and open >> i & 1 == 1
			_gates[i].texture = texture("sluice_open" if open >> i & 1 else "sluice_shut")
			_levers[i].texture = texture("lever_up" if int(player.flags.get("levers", 0)) >> i & 1 else "lever_down")

func _pull(i: int) -> void:
	if quests.stage("orchard") >= 2:
		await narrate(["The water is running. Better leave it."])
		return
	player.flags["levers"] = int(player.flags.get("levers", 0)) ^ (1 << i)
	Sfx.play("lever")
	_show_water()
	if gates() == 0b111:
		await _wake_tree()

func _wake_tree() -> void:
	freeze()
	await narrate(["All three gates are open. The water starts to flow."])
	await pan($OldTree.position + Vector2(0, 20), 2.0)
	await narrate(["It reaches the oldest tree. The tree moves."])
	await pan(Vector2.INF, 0.8)
	release()
	fight_then({"enemies": ["old_orchard"], "lvl": Areas.STORY["orchard"], "can_escape": true, "rule": BossRule.new("The Oldest Tree", {
		0.7: ["*The water has reached its roots.*"],
		0.4: ["*It slows down.*"]}, 0.85, true)}, _calmed)

func _calmed() -> void:
	freeze()
	await arrived()
	await narrate(["The tree lowers its branches and stands still."])
	await sceneManager.fade(1.0, 0.8)
	quests.advance("orchard", 2)
	_bloom()
	await sceneManager.fade(0.0, 1.2)
	await narrate(["There are leaves on it. Nobody sang for them."])
	release()

func _bloom() -> void:
	$Green.show()
	$Alive.show()
	$Dead.hide()
	_old_tree.stop()
	if not _old_tree.has_node("Leaves"):
		var leaves := Sprite2D.new()
		leaves.name = "Leaves"
		leaves.texture = texture("old_tree_leaves")
		leaves.centered = _old_tree.centered
		leaves.offset = _old_tree.offset
		_old_tree.add_child(leaves)

func _tree() -> void:
	if quests.stage("orchard") >= 2:
		await narrate(["A single fruit hangs from the oldest tree. You pick it, and another one grows."])
		player.full_heal()
		await dialog.say("", "You are fully healed.", "green")
	elif gates() == 0b111:
		await _wake_tree()
	else:
		await narrate(["The oldest tree in the orchard. The channel ends at its roots. It is dry."])

func _rest() -> void:
	player.rest()
	await player.choose_moves()
	await dialog.say("", "The orcs make room for you. Everyone is fully healed, and the game is saved.", "green")

func _elder() -> void:
	freeze()
	if await Tonight.ask("grakk", ["The old tree is leaning towards the mountain. So was my father, the night he left.", "You are going to tell it no? Then I'm coming to watch. I can hold a tune."]):
		release()
		return
	match quests.stage("orchard"):
		0:
			await narrate(["Sit down. They'll be fine. They have hard heads.",
				"You're surprised that I can talk. I learned your language from a cook. They learned it from soldiers."], ELDER)
			await narrate(["This was our orchard. My grandmother planted the first row.",
				"One spring the leaves came out grey. Since then it takes a little more every morning. We cut a notch for each."], ELDER)
			await _mornings()
			await narrate(["The young ones say the pixies have a crystal, and that they steal our green with it. I don't know. I've never met a pixie who looked like a thief." if pixie() == null else "The young ones say the pixies steal our green, with that crystal of theirs. Yours doesn't look like a thief to me."], ELDER)
			await narrate(["They went to the forest to get it, and a human chased them away. Was that you?"], ELDER)
			if await dialog.choose(ELDER, "Well?", ["I didn't know.", "They were waving clubs."]) == 0:
				await narrate(["No. How could you?"], ELDER)
			else:
				await narrate(["Of course they were. Nobody listens to an orc without a club."], ELDER)
			await narrate(["There is still water in the northeast, behind three gates. Every lever moves more than one of them, and I'm too old to run back and forth."], ELDER)
			quests.advance("orchard", 1)
		1:
			await narrate(["All three gates have to be open. The water shows you how far you are."], ELDER)
		2:
			await narrate(["I saw it from here. I'm not crying. That's the smoke.", "All that fighting over a crystal. And there was water here the whole time."], ELDER)
			quests.finish("orchard")
			await gift([[2, 10], [5, 2]])
			await narrate(["GRUB COME WITH HUMAN. GRUB CARRY APPLES."], "The little one", "green")
			await narrate(["He has been practising that all morning. Take him with you. I want him to see something green."], ELDER)
			var m := monSlot.create(Enemy.by_id("orc_evo1"), maxi(12, player.lvl - 1))
			m.nickname = "Grub"
			m.met = "Deadland"
			m.met_lvl = m.lvl
			inv.add_monster(m)
			player.meet("orc_evo1")["caught"] = true
			await dialog.say("", "Grub, the elder's grandson, joined you!", "green")
			if _little:
				_little.queue_free()
		_:
			await narrate(["I water the first row myself now. Is the little one eating well?"], ELDER)
	await _mornings()
	release()
