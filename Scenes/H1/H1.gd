extends StoryMap
## The house by the road. Hanne keeps the monster book, and a hearth that she only lights when she is looking at it.
## She wants to hear about your monsters. She never asks you to leave one with her.

const HANNE := "Hanne"
const SPOT := Vector2(806, 446)
## How many kinds have travelled with you, and what she gives you for telling her about them
const REPORTS := {3: [[1, 3]], 6: [[5, 2], [0, 2]], 10: [[5, 3], [3, 2]], 15: [[4, 3], [5, 3]], 22: [[4, 5], [3, 5]]}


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
	add_interactable(Vector2(950, 416), "Read", _books, 36)
	add_interactable(Vector2(960, 510), "Look", _book, 36)
	add_interactable(Vector2(1036, 424), "Rest", _rest, 38)
	mark(SPOT, func(): return not player.flags.get("hanne", false) or _next_report() > 0)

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

func _hanne() -> void:
	freeze()
	if quests.stage("hanne") == 2:
		player.flags["hanne"] = true
		player.flags["has_book"] = true
		await narrate(["There you are! Shut the door behind you. Not for the cold, I just like a door to be shut.",
			"This is it: the monster book. I've drawn every creature on this road, and most of them have stepped on my foot. After yesterday my knees and I have agreed not to go any further than the gate. So I have to hear about them from people like you.",
			"You don't have to bring me anybody. They're not stamps. Just travel with them for a while, and tell me what they are like."], HANNE)
		await narrate(["Here is a copy of the book. It is mostly empty. That's the best part of it."], HANNE)
		quests.finish("hanne")
		await gift([[1, 3], [0, 2]])
		dialog.toast("Monster book: in the menu, under Monsters")
	elif not player.flags.get("hanne", false):
		player.flags["hanne"] = true
		await narrate(["Shut the door behind you. Not for the cold, I just like a door to be shut. Hanne.",
			"I keep the monster book. I've drawn every creature on this road, and most of them have stepped on my foot. My knees don't go any further than the gate now, so I have to hear about them from people like you.",
			"You don't have to bring me anybody. They're not stamps. Just travel with them for a while, and tell me what they are like."], HANNE)
		await narrate(["Here is a copy of the book. It is mostly empty. That's the best part of it."], HANNE)
		dialog.toast("Monster book: in the menu, under Monsters")
	var n := _next_report()
	if n > 0:
		player.flags["report_%d" % n] = true
		await narrate(["%d kinds already? Sit down. Start with the feet, I always get the feet wrong." % _known(),
			"...", "Well! I shall have to start a new page. Take these, I only had them for the smell of the ink."], HANNE)
		await gift(REPORTS[n])
	else:
		match await dialog.choose(HANNE, "What will it be?", ["About my monster", "Any advice?", "Just passing"]):
			0: await _about_friend()
			1: await narrate([_advice()], HANNE)
			2: await narrate(["That is what the road is for. The bed is free, if you are tired."], HANNE)
	release()

func _about_friend() -> void:
	var party := inv.party()
	if party.is_empty():
		await narrate(["You haven't got anybody with you? Then go and meet somebody. Tire them out a little, hold up a card, and be polite."], HANNE)
		return
	var m: monSlot = party.pick_random()
	var line: String = MonsterBook.LINES.get(m.species.id(), "I have never seen one of those.")
	if m.nickname != "":
		await narrate(["%s! That's a good name for it. Let me see what I have here..." % m.nickname], HANNE)
	await narrate(["\"%s\"" % line, "Is that right? You would know better than I do."], HANNE)

func _advice() -> String:
	if inv.party().is_empty():
		return "Don't go about alone. Weaken a creature, then hold up a capture card. It is easier when it is asleep, frozen or stunned."
	var tips := ["If something big is getting ready to hit you, guard. Or kick it. It is very hard to concentrate when somebody kicks you.",
		"Water puts out fire, and fire burns whatever is green. The book tells you what a creature can't stand, once you have hit one.",
		"You don't get tired from an ordinary blow. You even get some of your breath back."]
	var weak := inv.party().filter(func(m): return m.species.evolution != null and m.species.evo_lvl - m.lvl <= 3 and m.species.evo_lvl > m.lvl)
	if not weak.is_empty():
		return "Keep an eye on %s. It is about to change, I can see it from the ears." % weak[0].shown_name()
	return tips.pick_random()

func _hearth() -> void:
	if not player.flags.get("hanne_hearth", false) or not quests.done("hearths"):
		player.flags["hanne_hearth"] = true
		await narrate(["The hearth is cold, and swept clean. On both sides of it there is enough wood for ten winters."])
		await narrate(["We burn wood here. Gran was strict about it. Wood, and only as long as somebody is watching. If a fire is still burning when it has nothing left to burn, you put it out and you move house."], HANNE)
	if quests.done("hearths"):
		await narrate(["You've been to Saltmere, haven't you? It's in your coat. Then you know why.",
			"There was a rhyme that went with it. Something about knocking. My cousin Maud has the rest of it."], HANNE)

func _books() -> void:
	await narrate([["\"On Wolves, Part One.\" There are eleven parts. In part eleven the writer has moved in with them.",
		"\"The Great War, for Children.\" A brave archer shoots a demon, and everybody goes home. There are no other people in it.",
		"\"A Hundred Ways to Stack Wood.\" It has been read to pieces.",
		"\"Songs of the Three Peoples.\" Somebody has torn out one page, very neatly. In the margin it says: \"Sorry. J.\""].pick_random()])

func _book() -> void:
	await narrate(["The monster book. %s" % ("Every page has a drawing, and next to it a small apology for the feet." if _known() < 10 else "Next to the newest drawings it says \"told to me by %s\"." % player._name)])

func _rest() -> void:
	player.rest()
	await player.choose_moves()
	await dialog.say("", "You sleep under Hanne's patchwork blanket. Everyone is fully healed, and the game is saved.", "green")
