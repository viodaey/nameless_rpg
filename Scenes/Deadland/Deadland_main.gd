extends StoryMap
## The dead lands: once the green country of the orcs. This is where the life in the pixies' forest comes from.
## The Last Orchard: three gates keep the spring from the fields, and no lever does only one thing.

const ELDER := "Grakk"
## Which gates each lever moves, one bit each. At the start only the middle one is open
const LEVERS: Array[int] = [0b011, 0b110, 0b111]
const GATES_START := 0b010

const STONE := Vector2(220, 588)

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
	if pixie() and not player.flags.get("deadland_seen", false):
		player.flags["deadland_seen"] = true
		_orchard()

## The pixie who travels with you, or null
func pixie() -> monSlot:
	for m in inv.itemInventory.monsterlist:
		if m.species.id().begins_with("Pixie"):
			return m
	return null

func _stone() -> void:
	dialog.picture(load("res://textures/story/orchard_stone.png"))
	await dialog.say("", "A painting, in the same hand as the ones behind the waterfall. A green country full of fruit trees. The people with the baskets have tusks.")
	await dialog.say("", "Underneath, very small: \"This one I didn't dare to put with the others.\"")
	dialog.picture(null)

func _shoot() -> void:
	await dialog.say("", "One green shoot, no longer than your thumb. Somebody has put a little fence around it, made of clubs.")

## What the crystal does, seen from the other side
func _orchard() -> void:
	player_body.frozen = true
	player_body.disabled_spawn = true
	while sceneManager.busy:
		await get_tree().process_frame
	var who: String = pixie().species._name
	await get_tree().create_timer(0.6).timeout
	await dialog.say(who, "It's so quiet here. There aren't even any flies.")
	await dialog.say(who, "Look how those trees are standing. That's not a forest, somebody planted them. This was an orchard.")
	await dialog.say(who, "I'm going to try something. At home we sing to the crystal every morning, and then everything grows. Maybe it helps.")
	await dialog.say("", "She sings, very softly. The nearest tree turns a little greyer. The wind, blowing away from here, suddenly smells of leaves.", "blue")
	await dialog.say(who, "...It went the wrong way. It didn't come out of the song. It went IN. From here.")
	await dialog.say(who, "Every morning. We say thank you, every single morning, and nobody ever asked who to.")
	await dialog.say(who, "\"You give us crystal.\" I thought they came to steal something.")
	if await dialog.choose(who, "I was so happy when you chased them away.", ["They were about to smash it, and you.", "What do you want to do now?"]) == 0:
		await dialog.say(who, "Yes. And that was wrong as well. Can two things be wrong at the same time? That's really annoying.")
	else:
		await dialog.say(who, "Tell them at home. They'll say that it's holy. They'll be furious. It had better come from one of us.")
	await dialog.say(who, "I'm not singing it any more until I've thought of something. Come on. I don't want to stand here and be green.")
	player.flags["crystal_truth"] = true
	player_body.disabled_spawn = false
	player_body.frozen = false
	player_body.grace(3.0)


# --- The Last Orchard --------------------------------------------------------

func _orchards() -> void:
	add_chest($ChestCorner, inv.item_id[5], 3)
	add_chest($ChestSpring, inv.item_id[4], 2)
	add_chest($ChestRock, inv.item_id[3], 3)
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
	add_interactable($Fire.position, "Rest", _rest, 36)
	actor("orc_evo3", $Elder.position)
	if not quests.done("orchard"):
		_little = actor("orc_evo1", $Elder.position + Vector2(-92, -8), true)
	add_interactable($Elder.position + Vector2(0, 8), "Talk", _elder, 42)
	mark($Elder.position + Vector2(0, -8), func(): return quests.stage("orchard") in [0, 2])
	for i in 3:
		_gates.append(prop("sluice_shut", get_node("Gate%d" % i).position + Vector2(0, 6)))
		_levers.append(prop("lever_down", get_node("Lever%d" % i).position))
		add_interactable(get_node("Lever%d" % i).position, "Pull", _pull.bind(i), 32)
	_old_tree = actor("old_orchard", $OldTree.position)
	add_interactable($OldTree.position + Vector2(0, 8), "Look", _tree, 46)
	_show_water()
	if quests.stage("orchard") >= 2:
		_bloom()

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
		await narrate(["It is fine the way it is. Better not to touch it."])
		return
	player.flags["levers"] = int(player.flags.get("levers", 0)) ^ (1 << i)
	Sfx.play("lever")
	_show_water()
	if gates() == 0b111:
		await _wake_tree()

func _wake_tree() -> void:
	freeze()
	await narrate(["Three gates are open. The water hesitates, as if it has to remember the way, and then it runs."])
	await pan($OldTree.position + Vector2(0, 20), 2.0)
	await narrate(["It reaches the oldest tree. Something creaks. It has been thirsty for three hundred years, and it doesn't recognise anybody any more."])
	await pan(Vector2.INF, 0.8)
	release()
	fight_then({"enemies": ["old_orchard"], "lvl": fair_lvl(14, 24), "can_escape": true, "rule": BossRule.new("The Oldest Tree", {
		0.7: ["*The water has reached the first root.*"],
		0.4: ["*It stops in the middle of a blow, as if it tastes something.*"]}, 0.85, true)}, _calmed)

func _calmed() -> void:
	freeze()
	await arrived()
	await narrate(["The tree lowers its branches. It feels the ground, very carefully, with one root. It is wet."])
	await sceneManager.fade(1.0, 0.8)
	quests.advance("orchard", 2)
	_bloom()
	await sceneManager.fade(0.0, 1.2)
	await narrate(["Leaves. Not many, and not everywhere. Nobody has sung for them, and nobody has had to do without. It's only water."])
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
		await narrate(["The oldest tree holds out a branch. There is one fruit on it. As soon as you have picked it, there is another one."])
		player.full_heal()
		await dialog.say("", "You are fully healed.", "green")
	elif gates() == 0b111:
		await _wake_tree()
	else:
		await narrate(["The oldest tree in the orchard. The channel ends exactly at its roots. The ground is as dry as paper."])

func _rest() -> void:
	player.rest()
	await player.choose_moves()
	await dialog.say("", "The orcs make room for you. Everyone is fully healed, and the game is saved.", "green")

func _elder() -> void:
	freeze()
	match quests.stage("orchard"):
		0:
			await narrate(["Put that sword away, you're scaring the little one. ...What? Did you think that we all talk like my grandson?",
				"He was speaking YOUR language. For somebody who learned it from soldiers, he does it very well."], ELDER)
			await narrate(["This was the orchard of our people. Apples as big as your head. Then it went grey, a little every morning. Always in the morning. We sent the young ones to ask for it back, and they were chased away. By you, I hear."], ELDER)
			if await dialog.choose(ELDER, "Well?", ["I didn't know.", "They were waving clubs."]) == 0:
				await narrate(["No. Nobody ever does. At least you're saying it."], ELDER)
			else:
				await narrate(["Yes, that's what I told them, too. \"Ask nicely first.\" But nobody has ever understood us when we asked nicely."], ELDER)
			await narrate(["There is still a spring in the northeast. Three gates, three levers, built by three brothers who weren't on speaking terms. Every lever does something to somebody else's gate. My back won't let me any more."], ELDER)
			quests.advance("orchard", 1)
		1:
			await narrate(["All three gates have to be open. You can see from the water how far it gets. And don't trust all of the levers, one of those brothers was simply a nuisance."], ELDER)
		2:
			await narrate(["I saw it from here. I'm not crying, that's the smoke.", "Water. Three hundred years of sending armies, and it was WATER. We could have done it ourselves if we had stayed at home."], ELDER)
			quests.finish("orchard")
			await gift([[2, 10], [5, 2]])
			await narrate(["GRUB COME WITH HUMAN. GRUB CARRY APPLES."], "The little one", "green")
			await narrate(["He has been practising that all morning. Take him along, will you? He is a good boy, and he should see something that isn't grey."], ELDER)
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
			await narrate(["I water the front row myself now, every morning. My back complains, and I let it. Is the little one eating well? Does he still sing? Dreadfully, isn't it?"], ELDER)
	release()
