extends StoryMap
## The house by the road. Hanne keeps the monster book, and a hearth that she only lights when she is looking at it.
## She wants to hear about your monsters. She never asks you to leave one with her.

const HANNE := "Hanne"
const SPOT := Vector2(806, 446)
## How many kinds have travelled with you, and what she gives you for telling her about them
const REPORTS := {3: [[1, 3]], 6: [[5, 2], [0, 2]], 10: [[5, 3], [3, 2]], 15: [[4, 3], [5, 3]], 22: [[4, 5], [3, 5]]}


var _burning: Sprite2D


func _setup() -> void:
	add_exit($H1Exitfront, OVERWORLD, Vector2(0, -30), "south")
	add_exit($H1Exitback, OVERWORLD, Vector2(30, 0), "west")
	player_body.disabled_spawn = true
	y_sort_enabled = true
	_flat("house_rug", Vector2(862, 478))
	_furniture("house_hearth", Vector2(760, 386), 56)
	_furniture("house_logs", Vector2(824, 384), 62)
	_furniture("house_logs", Vector2(696, 384), 62)
	_furniture("house_shelf", Vector2(950, 384), 60)
	_furniture("house_bed", Vector2(1050, 390), 36)
	_furniture("house_table", Vector2(960, 500), 50)
	_furniture("town_then_barrel", Vector2(1056, 578), 18)
	var who := _furniture("town_old", SPOT, 16)
	who.flip_h = true
	add_interactable(SPOT + Vector2(0, 6), "Talk", _hanne, 40)
	add_interactable(Vector2(756, 416), "Look", _hearth, 34)
	if Tonight.now():
		_burning = prop("town_hearth_fire", Vector2(760, 378))
		_burning.hframes = 4
		_burning.offset.x = -_burning.texture.get_width() / 8.0
		var glow := PointLight2D.new()
		glow.texture = texture("light")
		glow.texture_scale = 2.6
		glow.color = Color("ff8a6a")
		_burning.add_child(glow)
	add_interactable(Vector2(950, 416), "Read", _books, 36)
	add_interactable(Vector2(960, 510), "Look", _book, 36)
	add_interactable(Vector2(1036, 424), "Rest", _rest, 38)
	mark(SPOT, func(): return not player.flags.get("hanne", false) or _next_report() > 0 or Secrets.news() or (player.flags.get("dug_box", false) and not player.flags.get("told_box", false)))

func _furniture(file: String, pos: Vector2, width: float) -> Sprite2D:
	var s := prop(file, pos)
	var body := StaticBody2D.new()
	var c := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(width, 14)
	c.shape = r
	c.position = Vector2(0, 9)
	body.add_child(c)
	s.add_child(body)
	return s

## Something on the floor: always behind everybody
func _flat(file: String, middle: Vector2) -> void:
	var s := prop(file, Vector2(middle.x, bounds().position.y))
	s.offset = Vector2(-s.texture.get_width() / 2, middle.y - s.position.y - s.texture.get_height() / 2)

func _known() -> int:
	return player.book.values().filter(func(b): return b.get("caught", false)).size()

## The report you can make now, or 0
func _next_report() -> int:
	for n in REPORTS:
		if _known() >= n and not player.flags.get("report_%d" % n, false):
			return n
	return 0

func _process(_delta: float) -> void:
	if _burning:
		_burning.frame = Time.get_ticks_msec() / 140 % 4

func _hanne() -> void:
	freeze()
	if Tonight.now() and quests.stage("hanne") > 2 and not player.flags.get("hanne_tonight", false):
		player.flags["hanne_tonight"] = true
		await narrate(["Don't look at the hearth. It lit itself. There isn't a stick of wood in it.", "It asked me if I was cold. I said I had a blanket."], HANNE)
		await narrate(["I'm too old to climb down anywhere. But take these, and come back for supper."], HANNE)
		await gift([[0, 5], [3, 3]])
		release()
		return
	if quests.stage("hanne") == 2:
		player.flags["hanne"] = true
		player.flags["has_book"] = true
		await narrate(["There you are! Come in.",
			"This is my monster book. I've drawn every creature on this road. But I'm done with walking into forests, so I need somebody to tell me about the rest.",
			"Travel with them for a while. Then come and tell me what they are like."], HANNE)
		await narrate(["Here, take a copy. It's still mostly empty."], HANNE)
		quests.finish("hanne")
		await gift([[1, 3], [0, 2]])
		dialog.toast("Monster book: in the menu, under Monsters")
	elif not player.flags.get("hanne", false):
		player.flags["hanne"] = true
		await narrate(["Come in. I'm Hanne.",
			"I'm writing a book about monsters. I've drawn every creature on this road, but I'm too old to go any further. So I need somebody to tell me about the rest.",
			"Travel with them for a while. Then come and tell me what they are like."], HANNE)
		await narrate(["Here, take a copy. It's still mostly empty."], HANNE)
		dialog.toast("Monster book: in the menu, under Monsters")
	if player.flags.get("dug_box", false) and not player.flags.get("told_box", false):
		player.flags["told_box"] = true
		await narrate(["You found my box! I buried that behind the lake. We still had a boat then.",
			"My gran knitted a scarf for that mole. I suppose the others wanted one too."], HANNE)
		await narrate(["Keep the drawing with you. No? Then it goes on the wall. And you take these."], HANNE)
		await gift([[4, 2], [3, 2]])
	if player.flags.get("has_book", false):
		while Secrets.news():
			await Secrets.tell_hanne()
	var n := _next_report()
	if n > 0:
		player.flags["report_%d" % n] = true
		await narrate(["%d kinds already? Sit down, tell me everything!" % _known(),
			"...", "I'll have to start a new page. Here, take these."], HANNE)
		await gift(REPORTS[n])
	else:
		match await dialog.choose(HANNE, "What can I do for you?", ["About my monster", "Any advice?", "Just passing"]):
			0: await _about_friend()
			1: await narrate([_advice()], HANNE)
			2: await narrate(["The bed is free, if you're tired."], HANNE)
	release()

func _about_friend() -> void:
	var party := inv.party()
	if party.is_empty():
		await narrate(["You're alone? Weaken a monster, then hold up a card. Some of them will come with you."], HANNE)
		return
	var m: monSlot = party.pick_random()
	var line: String = MonsterBook.LINES.get(m.species.id(), "I have never seen one of those.")
	if m.nickname != "":
		await narrate(["%s! That's a good name. Let me see..." % m.nickname], HANNE)
	await narrate(["\"%s\"" % line, "Is that right?"], HANNE)

func _advice() -> String:
	if inv.party().is_empty():
		return "Don't travel alone. Weaken a monster, then use a card. It's easier when it is asleep, frozen or stunned."
	var tips := ["If something big gets ready to hit you, guard. Or kick it.",
		"There are moles near the graveyard, with scarves. They can dig better than any wolf.",
		"Wolves go for whoever is hurt. Let that one guard, and the wolf falls over its own feet.",
		"The dead all go after the same one. You can see who it is.",
		"My gran wrote riddles in the back of the book. There is an animal behind every one of them. The first is on the old stone, up the hill from the road.",
		"Water puts out fire, and fire burns plants. Once you've hit a monster with something it can't stand, it's in the book.",
		"An ordinary attack gives you a bit of MP back."]
	var weak := inv.party().filter(func(m): return m.species.evolution != null and m.species.evo_lvl - m.lvl <= 3 and m.species.evo_lvl > m.lvl)
	if not weak.is_empty():
		return "Keep an eye on %s. I think it's about to change." % weak[0].shown_name()
	return tips.pick_random()

func _hearth() -> void:
	if Tonight.now():
		await narrate(["There is no wood under the fire.", "\"There is room for one more,\" it says."])
		return
	if not player.flags.get("hanne_hearth", false) or not quests.done("hearths"):
		player.flags["hanne_hearth"] = true
		await narrate(["The hearth is cold and clean. There is a lot of wood next to it."])
		await narrate(["We only burn wood here. And we never leave a fire alone. My gran was very strict about that."], HANNE)
	if quests.done("hearths"):
		await narrate(["You've been to Saltmere, haven't you? I can smell the ash.",
			"My gran had a rhyme about that place. Something about knocking. My cousin Maud knows it."], HANNE)

func _books() -> void:
	# this one first, everybody should have heard of the demon
	if not player.flags.get("hanne_war", false):
		player.flags["hanne_war"] = true
		await narrate(["\"The Great War, for Children.\" A brave archer shoots a demon, and everybody goes home.", "Two pages are glued together."])
		await narrate(["My gran did that. The demon is on them. None of us could sleep."], HANNE)
		return
	await narrate([["\"On Wolves, Part One.\" There are eleven parts.",
		"\"The Great War, for Children.\" A brave archer shoots a demon, and everybody goes home. Two pages are glued together.",
		"\"A Hundred Ways to Stack Wood.\" It has been read many times.",
		"\"Songs of the Three Peoples.\" One page has been torn out. In the margin it says: \"Sorry. J.\""].pick_random()])

func _book() -> void:
	await narrate(["The monster book. %s" % ("Every page has a drawing." if _known() < 10 else "Next to the newest drawings it says \"told to me by %s\"." % player._name)])

func _rest() -> void:
	player.rest()
	await player.choose_moves()
	await dialog.say("", "You sleep under Hanne's patchwork blanket. Everyone is fully healed, and the game is saved.", "green")
