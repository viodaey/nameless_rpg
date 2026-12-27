extends StoryMap
## The deep forest. Past Bedtime: the oldest ent can't sleep, because there hasn't been an autumn here for three
## hundred years. Five mushrooms are his night lights; each one also switches its two neighbours.

const GNOME := "Bartel"
const ENT := "Grandfather Ent"
## Which mushrooms are lit at the start, one bit each
const RING_START := 0b01001

var ring: Array[Sprite2D] = []
var sleeper: AnimatedSprite2D


func _setup() -> void:
	add_exit($Forest2Exit, "res://Scenes/Forest/Forest.tscn", Vector2(-34, -16))
	add_chest($item_1, inv.item_id[5], 2)
	add_chest($Item_2, inv.item_id[4], 1)
	add_chest($ChestDeep, inv.item_id[3], 3)
	actor("kabout", $Gnome.position, false)
	add_interactable($Gnome.position, "Talk", _gnome, 40)
	mark($Gnome.position + Vector2(0, -10), func(): return quests.stage("bedtime") in [0, 2])
	sleeper = actor("elder_ent", $Sleeper.position)
	add_interactable($Sleeper.position + Vector2(0, 10), "Talk", _ent, 48)
	if quests.stage("bedtime") >= 2:
		_sleep()
	for i in 5:
		var at: Vector2 = get_node("Ring%d" % i).position
		var s := prop("shroom_off", at)
		var l := PointLight2D.new()
		l.name = "Light"
		l.texture = texture("light")
		l.texture_scale = 1.3
		l.color = Color("5fe0f0")
		s.add_child(l)
		ring.append(s)
		add_interactable(at, "Touch", _touch.bind(i), 34)
	_show_ring()

func lit() -> int:
	return int(player.flags.get("ring", RING_START))

func _show_ring() -> void:
	for i in 5:
		var on := lit() >> i & 1 == 1
		ring[i].texture = texture("shroom_on" if on else "shroom_off")
		ring[i].get_node("Light").visible = on

func _touch(i: int) -> void:
	if quests.stage("bedtime") >= 2:
		await narrate(["The mushroom hums softly. Best to leave it on."])
		return
	var now := lit()
	for j in [i, (i + 1) % 5, (i + 4) % 5]:
		now ^= 1 << j
	player.flags["ring"] = now
	_show_ring()
	if now == 0b11111:
		await _goodnight()

func _goodnight() -> void:
	freeze()
	await pan(sleeper.position + Vector2(0, 20), 1.2)
	await narrate(["All five lights are burning. In the clearing, something very large yawns."])
	await narrate(["BEDTIME? I'M NOT TIRED. I HAVEN'T BEEN TIRED FOR THREE HUNDRED YEARS. I'LL SHOW YOU HOW TIRED I'M NOT."], ENT)
	await pan(Vector2.INF, 0.5)
	release()
	fight_then({"enemies": ["elder_ent"], "lvl": fair_lvl(7, 15), "can_escape": true, "rule": BossRule.new("Grandfather Ent", {
		0.75: ["I'M NOT TIRED."],
		0.5: ["I WAS ONLY RESTING MY LEAVES."],
		0.25: ["ONE MORE STORY. THEN I'LL... THEN I..."]}, 0.88, true)}, _asleep,
		# lost or ran away: the lights go out again
		func():
			player.flags["ring"] = RING_START
			_show_ring())

func _asleep() -> void:
	freeze()
	await arrived()
	quests.advance("bedtime", 2)
	_sleep()
	await narrate(["All right... perhaps a little... tired..."], ENT)
	await narrate(["He turns orange from top to bottom, and he is asleep before he has finished. One leaf comes down. It must be the first one in three hundred years."])
	release()

func _sleep() -> void:
	sleeper.pause()
	sleeper.modulate = Color(0.8, 0.8, 0.95)

func _ent() -> void:
	if quests.stage("bedtime") >= 2:
		await narrate(["He is fast asleep. Every time he breathes out, a few leaves blow across the clearing."])
	else:
		await narrate(["IS IT AUTUMN YET? NO? THEN I DON'T HAVE TO GO TO BED."], ENT)

func _gnome() -> void:
	freeze()
	if quests.stage("bedtime") == 2:
		await narrate(["Listen! Snoring! I had forgotten what it sounds like. It's awful. It's wonderful.",
			"Trees need an autumn, you know. My grandfather told me about it. Everything lets go for a while. Here it has always just been green, green, green. As if somebody else was paying for it."], GNOME)
		await narrate(["My grandfather also had a story, for the difficult cases. It is about moss. I have never heard the end of it, and neither has anybody else."], GNOME)
		quests.finish("bedtime")
		player.learn("bedtimeStory_1")
		await dialog.say("", "You learned Bedtime Story! It puts one enemy to sleep.", "green")
		inv.add_item(inv.item_id[5], 2)
		inv.add_item(inv.item_id[0], 3)
		await dialog.say("", "Got %s x2 and %s x3!" % [inv.item_id[5]._name, inv.item_id[0]._name], "green")
	elif quests.done("bedtime"):
		await narrate(["Shh! He's asleep. You can rest here if you like. Everybody rests here now."], GNOME)
		player.full_heal()
		await dialog.say("", "You are fully healed.", "green")
	elif quests.stage("bedtime") == 0:
		await narrate(["You wouldn't happen to be good at putting people to bed?",
			"Grandfather Ent, in the clearing in the north. He has been awake for three hundred years, and it hasn't made him any nicer. All the young ents get it from him."], GNOME)
		await narrate(["There used to be five lights in a ring, on the big clearing. When all five were on, it was bedtime, and that was that. But when you touch one, the ones next to it change as well. I always end up with two."], GNOME)
		quests.advance("bedtime", 1)
	else:
		await narrate(["All five lights on, that's how it was. A mushroom switches itself and both its neighbours. Don't look at me like that, I didn't plant them."], GNOME)
	release()
