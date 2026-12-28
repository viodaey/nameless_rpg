extends StoryMap
class_name Town
## The burnt town south of the valley. It starts with one woman and a pot. Somebody new comes to live here whenever
## you have made a part of the world safer, and each of them opens something or changes a rule.
## The ground and the trees are drawn by tools/town_map.py. The story is in docs/lore.md, "The town".

const TOVE := "Tove"
const RAFE := "Rafe"
const PIM := "Pim"
const KITE := "Kite"
const OBE := "Obe"
const URGA := "Urga"
## In the order in which they come, when more than one is ready. Flag: town_<who>
const COMERS: Array[String] = ["tove", "rafe", "kite", "obe", "urga", "bell"]
## How many fights a bowl of soup lasts
const SOUP := 5
const BOTTLES := 5
const MEADOW := Rect2(830, 610, 360, 250)
const POND := Vector2(1090, 790)
const FENCE_GATE := Vector2(822, 735)
const FRAME := Vector2(640, 634)
const SIGN := Vector2(704, 106)
const POT := Vector2(476, 464)
const RING := Vector2(420, 786)
const HOME := Vector2(500, 219)

var _meadow: Array[Dictionary] = []


## Is somebody ready to come and live here?
static func ready_for(who: String) -> bool:
	match who:
		"tove": return player.scene_progression["overworld"] >= 2
		"rafe": return player.scene_progression["forest"] >= 3
		"kite": return quests.done("storm")
		"obe": return quests.done("order") and player.scene_progression["crypt"] >= 2
		"urga": return quests.done("orchard")
		"bell": return quests.done("song") and int(player.flags.get("feast", 0)) >= 2
	return false

static func lives(who: String) -> bool:
	return player.flags.get("town_" + who, false)

## The next one to arrive, or "". Rafe builds what the others need, so nobody comes before he does
static func next_comer() -> String:
	if Tonight.now():
		return ""
	for who in COMERS:
		if not lives(who):
			if ready_for(who):
				return who
			if who in ["tove", "rafe"]:
				return ""
	return ""

static func people() -> int:
	return COMERS.filter(lives).size()


func _setup() -> void:
	player_body.disabled_spawn = true
	add_exit($North, OVERWORLD, Vector2(0, 44), "town")
	$Lived.visible = people() >= 3
	_build()
	_put_people()
	mark(POT + Vector2(26, -4), func(): return next_comer() != "" and lives("tove"))

func _enter() -> void:
	if next_comer() == "":
		return
	freeze()
	await arrived()
	await _arrive(next_comer())


# --- what stands where -------------------------------------------------------

func _solid(file: String, feet: Vector2, size: Vector2) -> Sprite2D:
	var s := prop(file, feet - Vector2(0, 16))
	var body := StaticBody2D.new()
	var c := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	c.shape = r
	c.position = Vector2(0, 16 - size.y / 2)
	body.add_child(c)
	s.add_child(body)
	return s

func _glow(at: Vector2, size := 1.4) -> void:
	var l := PointLight2D.new()
	l.texture = texture("light")
	l.texture_scale = size
	l.color = Color("ffc27a")
	l.energy = 0.35
	l.position = at
	add_child(l)

func _look(at: Vector2, lines: Array, radius := 40.0) -> void:
	add_interactable(at, "Look", func(): await narrate(lines), radius)

func _build() -> void:
	var rafe := lives("rafe")
	# the bakery
	if rafe:
		_solid("home_bakery", Vector2(400, 400), Vector2(140, 26))
		_look(Vector2(384, 412), ["The bakery. It smells of bread, and a little of fresh paint."], 30)
	else:
		_solid("town_now_house0", Vector2(400, 400), Vector2(120, 22))
		_look(Vector2(440, 412), ["A cold hearth. Somebody has swept it."], 30)
	_solid("home_pot", POT + Vector2(0, 16), Vector2(30, 10))
	_glow(POT)
	Sfx.put("amb_fire", get_child(-1), 150)
	# the workshop
	if rafe:
		_solid("home_workshop", Vector2(880, 390), Vector2(108, 24))
		_look(Vector2(880, 402), ["Planks, a saw, and a long list of what still has to be built. The last line says \"rest\"."], 34)
	else:
		_solid("town_now_house1", Vector2(880, 390), Vector2(120, 22))
		_look(Vector2(920, 402), ["The walls are gone. The chimney is still standing."], 34)
	# somewhere high
	if lives("kite"):
		_solid("home_tower", Vector2(1130, 340), Vector2(56, 14))
	else:
		_solid("town_now_shack2", Vector2(1130, 340), Vector2(62, 18))
	if lives("obe"):
		_solid("home_burrow", Vector2(170, 350), Vector2(98, 24))
	else:
		_solid("town_now_shack0", Vector2(170, 350), Vector2(62, 18))
	if lives("urga"):
		_solid("home_tent", Vector2(230, 720), Vector2(112, 22))
		for at in [Vector2(110, 790), Vector2(150, 820), Vector2(190, 790), Vector2(110, 850), Vector2(190, 850), Vector2(230, 820)]:
			prop("shoot", at - Vector2(0, 16))
		_look(Vector2(150, 806), ["Six small apple trees, in two rows. One of them already has a leaf."], 34)
	else:
		_solid("town_now_shack1", Vector2(230, 720), Vector2(62, 18))
	_look(RING + Vector2(0, -40), ["An old threshing floor. The sand is still soft."] if not lives("urga") else ["Footprints. Most of them are Urga's, and all of the deep ones are."], 30)
	# the well
	_solid("town_then_well" if lives("obe") else "town_now_well", Vector2(640, 480), Vector2(28, 10))
	add_interactable(Vector2(640, 474), "The well", _well, 40)
	# the bell
	if rafe:
		_solid("home_bell" if lives("bell") else "home_frame", FRAME + Vector2(0, 16), Vector2(54, 10))
		add_interactable(FRAME, "Ring the bell" if lives("bell") else "Look", _bell, 42)
		_fence()
		# whoever comes next needs a roof
		_solid("town_then_shack", HOME + Vector2(0, 16), Vector2(62, 18))
		add_interactable(HOME + Vector2(0, 20), "Rest" if lives("bell") else "Look", _home, 34)
	if lives("urga"):
		_solid("town_then_shack", Vector2(790, 225), Vector2(62, 18))
		_look(Vector2(790, 238), ["An empty house. Rafe says you have to build them before you need them."], 34)
	# what gathers around a house that somebody lives in
	var bits := {"rafe": [["crates", 960, 398], ["barrel", 310, 402]], "kite": [["pumpkin", 300, 446], ["pumpkin", 322, 452], ["pumpkin", 344, 446], ["barrel", 1010, 392]],
			"obe": [["crates", 744, 232], ["barrel", 548, 236]], "urga": [["net", 300, 560], ["pumpkin", 310, 470], ["pumpkin", 332, 474]], "bell": [["crates", 470, 246]]}
	for who in bits:
		if lives(who):
			for b in bits[who]:
				_solid("town_then_" + b[0], Vector2(b[1], b[2]), Vector2(texture("town_then_" + b[0]).get_width() - 4, 7))
	if people() >= 3:
		for at in [Vector2(560, 420), Vector2(724, 540)]:
			_solid("town_then_lamp", at, Vector2(8, 6))
			_glow(at + Vector2(6, -30), 1.0)
	# the way in
	_solid("town_then_crates" if lives("kite") else "town_now_crates", Vector2(560, 120), Vector2(32, 9))
	prop("home_sign", SIGN)
	add_interactable(SIGN, "Read", _sign, 40)

func _fence() -> void:
	var r := MEADOW
	for x in range(int(r.position.x), int(r.end.x) + 1, 16):
		for y in [r.position.y, r.end.y]:
			prop("home_fence", Vector2(x, y))
	for y in range(int(r.position.y) + 14, int(r.end.y), 14):
		for x in [r.position.x - 6, r.end.x + 6]:
			if x > r.position.x or absf(y - FENCE_GATE.y) > 22:
				prop("home_post", Vector2(x, y))
	for side in [[Vector2(r.get_center().x, r.position.y + 12), Vector2(r.size.x + 16, 6)], [Vector2(r.get_center().x, r.end.y + 12), Vector2(r.size.x + 16, 6)],
			[Vector2(r.end.x + 6, r.get_center().y + 12), Vector2(6, r.size.y)],
			[Vector2(r.position.x - 6, (r.position.y + FENCE_GATE.y - 22) / 2 + 12), Vector2(6, FENCE_GATE.y - 22 - r.position.y)],
			[Vector2(r.position.x - 6, (r.end.y + FENCE_GATE.y + 22) / 2 + 12), Vector2(6, r.end.y - FENCE_GATE.y - 22)]]:
		var body := StaticBody2D.new()
		var c := CollisionShape2D.new()
		var s := RectangleShape2D.new()
		s.size = side[1]
		c.shape = s
		body.position = side[0]
		body.add_child(c)
		add_child(body)
	_fill_meadow()


# --- who is there ------------------------------------------------------------

## Somebody who stands and works in turns
func villager(file: String, at: Vector2, right := false, busy := true) -> Sprite2D:
	var s := _solid("home_" + file, at + Vector2(0, 16), Vector2(16, 8))
	s.flip_h = right
	if busy:
		var t := s.create_tween().set_loops()
		for pose in ["2", ""]:
			t.tween_interval(randf_range(2.5, 4.5))
			t.tween_callback(func():
				s.texture = texture("home_" + file + pose)
				s.offset = Vector2(-(s.texture.get_width() / 2), 16 - s.texture.get_height()))
	return s

func _put_people() -> void:
	if lives("tove"):
		villager("tove", POT + Vector2(26, -4))
		add_interactable(POT + Vector2(14, 0), "Tove", _tove, 40)
	if lives("rafe"):
		villager("rafe", Vector2(820, 414), true)
		add_interactable(Vector2(820, 414), "Talk", _rafe, 36)
		villager("pim", Vector2(720, 462))
		add_interactable(Vector2(720, 462), "Talk", _pim, 34)
	if lives("kite"):
		actor("birdman_evo1", Vector2(1084, 350))
		add_interactable(Vector2(1084, 350), "Talk", _kite, 40)
	if lives("obe"):
		actor("skellywarrior_evo1", Vector2(236, 356), true)
		add_interactable(Vector2(236, 356), "Talk", _obe, 38)
	if lives("urga"):
		villager("urga", Vector2(338, 742), true)
		add_interactable(Vector2(338, 742), "Talk", _urga, 38)
	if lives("bell") and not player.flags.get("murr_dead", false):
		actor("murr", Vector2(772, 128))
		add_interactable(Vector2(772, 128), "Talk", _murr, 44)


# --- arrivals ----------------------------------------------------------------

func _arrive(who: String) -> void:
	freeze()
	var before := people()
	match who:
		"tove": await _tove_comes()
		"rafe": await _rafe_comes()
		"kite": await _kite_comes()
		"obe": await _obe_comes()
		"urga": await _urga_comes()
		"bell": await _bell_comes()
	player.flags["town_" + who] = true
	player.autosave_soon()
	if who == "tove":
		quests.advance("town", 1)
		_put_people()
		release()
		return
	if who == "bell":
		quests.advance("town", 2)
		player.flags["bell_new"] = true
	if before < 3 and people() >= 3:
		player.flags["town_grew"] = true
	await sceneManager.fade(1.0, 0.8)
	for i in 5:
		Sfx.play("knock", -6, 1.2 + 0.1 * (i % 2))
		await pause(0.35)
	reload_here()

func _tove_comes() -> void:
	await narrate(["Old walls, with trees growing in between. This was a town once."])
	await pan(POT, 1.2)
	var her := villager("tove", POT + Vector2(26, -4), false, false)
	await pause(0.4)
	await narrate(["Mind the pot! ...Oh. You're not a wolf."], TOVE)
	await narrate(["I'm Tove. That broken cart on the road is mine. I ran when they came, and I didn't look back.",
		"The wheel is gone, so I'm staying. People used to live here. It can't be that bad."], TOVE)
	await narrate(["Sit down. There's soup."], TOVE)
	her.queue_free()
	await pan(Vector2.INF, 0.7)

func _rafe_comes() -> void:
	villager("rafe", Vector2(580, 446), false, false)
	villager("pim", Vector2(608, 456), false, false)
	await pan(Vector2(540, 450), 1.2)
	await narrate(["The orcs are off the forest road, so I can get wood again. I'm Rafe. This is Pim. He talks."], RAFE)
	await narrate(["We're staying because of the soup!"], PIM)
	await narrate(["She can't live in half a cart. I'll start with a roof.",
		"And there's a meadow over there. Your monsters might like it. I'll put a fence around it. It won't stop anybody, but it's nice to lean on."], RAFE)

func _kite_comes() -> void:
	actor("birdman_evo1", Vector2(700, 470))
	await pan(Vector2(690, 460), 1.2)
	await narrate(["Is this a town? I've never seen one from the ground.", "I'm Kite. I hatched on the cliff, across the water. The storm is gone, so we can fly again."], KITE)
	await narrate(["Is there something high here, to stand on?"], KITE)
	await narrate(["Give me an hour."], RAFE)

func _obe_comes() -> void:
	actor("skellywarrior_evo1", Vector2(590, 470))
	await pan(Vector2(560, 460), 1.2)
	await narrate(["Good evening. Nobody gets up any more, so nobody needs me down there.", "I can still dig."], OBE)
	await narrate(["Do you eat soup?"], TOVE)
	await narrate(["It falls through. But I like to sit with it."], OBE)
	await narrate(["That well of yours is full of stones. Somebody did that on purpose. I'll start there."], OBE)

func _urga_comes() -> void:
	villager("urga", SIGN + Vector2(28, 10), false, false)
	await narrate(["An orc is sitting by the sign. The grass around her is flat. She has been there all night."])
	await narrate(["Urga. Grakk is my grandfather. We have apple trees again, and I brought some small ones.", "Nobody said I could come in."], URGA)
	await dialog.choose("", "What do you say?", ["Come in.", "Are you hungry?"])
	var her := villager("tove", Vector2(640, 200), false, false)
	var t := create_tween()
	t.tween_property(her, "position", Vector2(690, 130), 1.4)
	await t.finished
	await narrate(["It was orcs who took my flour, last winter."], TOVE)
	await narrate(["Yes."], URGA)
	await narrate(["..."], TOVE)
	await narrate(["Well, take it. It's getting cold."], TOVE)
	await narrate(["She has brought a bowl of soup."])

func _bell_comes() -> void:
	var alive: bool = not player.flags.get("murr_dead", false)
	if alive:
		villager("pim", Vector2(640, 130), false, false)
		await narrate(["There's somebody very big behind the trees! He says he isn't coming in."], PIM)
		var him := actor("murr", Vector2(800, 60), false, false)
		pan(Vector2(740, 100), 1.0)
		await walk(him, Vector2(772, 128), 40.0)
		await narrate(["This belongs here."], quests.demon())
		prop("den_bell", Vector2(744, 140))
		Sfx.play("bell", -14, 0.9)
		await narrate(["A girl rang it every evening. I was above the town, and I was supposed to burn it. I heard this instead.",
			"It burned all the same, later. I went back for the bell."], quests.demon())
		await narrate(["Hang it up. Don't tell them who brought it."], quests.demon())
		await narrate(["Does he eat soup?"], TOVE)
	else:
		actor("hooded_figure", Vector2(640, 150))
		prop("den_bell", Vector2(668, 158))
		await narrate(["This hung at the end of the halls. Nobody rings it there any more.", "It says Emberwick. I used to hear it from the boat, in the evening. This is where it hung."], quests.ferryman())
	await pan(Vector2.INF, 0.6)


# --- Tove, and the soup ------------------------------------------------------

func _tove() -> void:
	freeze()
	if Tonight.now():
		await narrate(["Every fire around here lit itself, did you see that? I poured the soup over ours.", "I made new soup. On wood."], TOVE)
	elif next_comer() != "":
		await narrate(["Somebody was asking for you. Sit down first."], TOVE)
	elif not player.flags.get("tove_patch", false):
		player.flags["tove_patch"] = true
		await narrate(["That yellow piece in your blanket is from Oldford. My grandmother had curtains like that.",
			"And I don't know the grey one."], TOVE)
	var i := await dialog.choose(TOVE, "Soup?", ["A bowl of soup", "Sleep by the fire", "Not now"])
	if i == 0:
		if int(player.flags.get("soup", 0)) >= SOUP:
			await narrate(["You've had two bowls already. Go and do something."], TOVE)
		else:
			player.flags["soup"] = SOUP
			Sfx.play("heal")
			await narrate(["It's hot, and there are far too many carrots in it."])
			dialog.toast("For %d fights, everybody starts wide awake" % SOUP)
	elif i == 1:
		await sceneManager.fade(1.0, 0.6)
		player.rest()
		await pause(0.4)
		await sceneManager.fade(0.0, 0.6)
		await narrate(["You slept well. Everybody is healed, and the game is saved."])
		if next_comer() != "":
			await _arrive(next_comer())
			return
	release()


# --- Rafe, Pim and the meadow ------------------------------------------------

func _rafe() -> void:
	if not lives("bell"):
		await narrate(["I've built a frame for a bell. There isn't any bell. But a town needs one, so you start with the frame."] if people() < 5
				else ["Every time you come back, I need more wood. Keep going."], RAFE)
		return
	await narrate(["That little house on the left of the road is yours. The door sticks. You'll get used to it." if player.flags.has("town_name")
			else "A town needs a name before it gets visitors. The board by the road is empty. Go and write something on it."], RAFE)

func _pim() -> void:
	var lines := ["I'm going to live here for a hundred years."]
	if lives("urga"):
		lines = ["Urga lets me hold the stick. She says I'm not terrible.", "Were you ever scared of orcs? I was. When I was little."]
	elif lives("obe"):
		lines = ["Obe can take his head off! He says it's rude to do it at the table."]
	elif lives("kite"):
		lines = ["Kite says from up there you can see where all the roads go. I asked if one goes home. He said this one."]
	if lives("bell"):
		lines = ["I ring it when you're not here. Nobody told me to."]
	await narrate(lines, PIM)

## What your monsters do in the meadow, by the first letters of their name
const PLAY := {
	"wolf": "%s brings you a stick. It is a whole branch.", "orc": "%s is asleep on its back, and snoring.", "birdman": "%s has made a nest out of Rafe's rope.",
	"Pixie": "%s sings something, and the grass stands up.", "Ent": "%s stands very still. There is a bird on it.", "warbear": "%s wants its ears scratched. Both of them.",
	"skelly": "%s has buried its own hand, and is looking for it.", "golem": "%s is stacking stones. It won't say why.", "kabout": "%s has started to grow mushrooms around the fence.",
	"mole": "%s puts its head out of the ground, and looks pleased.", "turtle": "%s hasn't moved since last time.", "salamander": "%s has found the warmest stone.",
	"cloudsheep": "%s smells of rain. Your hand gets a small shock.", "skyray": "%s swims one round above your head.",
	"moth": "%s sits down on your shoulder. It is very soft.", "horseman": "%s nods at you, very politely.", "cinder": "%s is trying not to burn the grass.", "Shadow": "%s has found some shade, and is in it.",
}

func _fill_meadow() -> void:
	add_interactable(FENCE_GATE + Vector2(-16, 0), "The meadow", _gate, 30)
	var all := inv.itemInventory.monsterlist
	for i in mini(all.size(), 14):
		var m: monSlot = all[i]
		var at := _meadow_spot()
		var who := actor(m.species.id(), at, randf() < 0.5, false)
		var spot := add_interactable(at, m.shown_name(), _play_with.bind(m), 26)
		spot["away"] = true
		_meadow.append({"who": who, "spot": spot, "wait": randf_range(0.5, 5.0), "to": at})

func _meadow_spot() -> Vector2:
	while true:
		var p := Vector2(randf_range(MEADOW.position.x + 24, MEADOW.end.x - 24), randf_range(MEADOW.position.y + 30, MEADOW.end.y - 24))
		if p.distance_to(POND) > 90:
			return p
	return MEADOW.get_center()

func _process(delta: float) -> void:
	for m in _meadow:
		var who: AnimatedSprite2D = m["who"]
		if m["wait"] > 0:
			m["wait"] -= delta
			if m["wait"] <= 0:
				m["to"] = who.position + (_meadow_spot() - who.position).limit_length(90)
				# around the pond, not through it
				if Geometry2D.get_closest_point_to_segment(POND, who.position, m["to"]).distance_to(POND) < 76:
					m["to"] = who.position
				who.flip_h = m["to"].x > who.position.x
				who.play("run")
			continue
		who.position = who.position.move_toward(m["to"], 26 * delta)
		m["spot"]["pos"] = who.position
		if who.position == m["to"]:
			who.play("idle")
			m["wait"] = randf_range(2.0, 7.0)

func _play_with(m: monSlot) -> void:
	for k in PLAY:
		if m.species.id().begins_with(k):
			await narrate([PLAY[k] % m.shown_name()])
			return
	await narrate(["%s is happy to see you." % m.shown_name()])

func _gate() -> void:
	if inv.itemInventory.monsterlist.is_empty():
		await narrate(["The meadow is empty. Whoever travels with you can run around here."])
		return
	if await dialog.choose("", "All your monsters are here. The ones who don't walk with you stay in the meadow.", ["Choose who comes along", "Leave them"]) == 0:
		MainMenu.open()
		MainMenu._open(MainMenu.show_monsters)


# --- Kite --------------------------------------------------------------------

## Where Kite can take you: name, scene, spot, and whether you have been there
static func flights() -> Array:
	var p := player.scene_progression
	return [
		["The forest", "res://Scenes/Forest/Forest.tscn", p["forest"] >= 1],
		["The deep forest", "res://Scenes/Forest2/Forest2.tscn", quests.stage("bedtime") > 0],
		["The far shore", SHORE, true],
		["The crypt", "res://Scenes/Cave/cave_001.tscn", p["crypt"] >= 1],
		["Saltmere", SALTMERE, player.flags.get("saltmere_seen", false)],
		["The dead lands", "res://Scenes/Deadland/Deadland.tscn", player.flags.get("deadland_seen", false)],
		["The last city", "res://Scenes/Story/lastcity.tscn", quests.done("lamp")],
	].filter(func(f): return f[2])

func _kite() -> void:
	freeze()
	if Tonight.now():
		await narrate(["The wind is pulling at everything tonight. I'm not going up in that."], KITE)
		release()
		return
	var to := flights()
	var i := await dialog.choose(KITE, "I know the way to everywhere you have been. Where to?", to.map(func(f): return f[0]) + ["Stay here"])
	if i < to.size():
		await narrate(["Hold on to my legs, and don't look down."], KITE)
		Sfx.play("el_wind")
		sceneManager.goto_scene(to[i][1])
		return
	release()


# --- Obe, and the well -------------------------------------------------------

func _obe() -> void:
	await narrate(["I found a board under the stones. It was burnt, but you can read the end of it: \"...WICK\".", "I put it by the road."] if not player.flags.has("town_name")
			else ["It's strange to dig a hole, and have somebody put a tree in it."], OBE)

func _well() -> void:
	if not lives("obe"):
		await narrate(["The well is full of stones. They were put in one by one."])
		return
	var have := inv.count(inv.item_id[0])
	if have >= BOTTLES:
		await narrate(["Clear, cold water. Your bottles are full."])
		return
	inv.add_item(inv.item_id[0], BOTTLES - have)
	Sfx.play("heal")
	await narrate(["You fill your empty bottles. Tove throws in some herbs."])
	dialog.toast("You have %d potions again" % BOTTLES)


# --- Urga --------------------------------------------------------------------

## The fights you can do again: what you call it, whether you have won it, and how it goes
static func old_fights() -> Array:
	var s := Areas.STORY
	return [
		["The three orcs", player.scene_progression["forest"] >= 3, {"enemies": ["orc_evo2", "orc_evo1", "orc_evo1"]}, s["orcs"][0], func(): return BossRule.new("Orc", {0.5: []}, 1.1)],
		["The bronze guard", player.flags.get("warden_down", false), {"enemies": ["warden"]}, s["warden"][0], func(): return WardenRule.new()],
		["The chimney that walked", player.flags.get("chimney_down", false), {"enemies": ["hearth_golem"]}, s["chimney"], func(): return HearthRule.new()],
		["The weathercock", player.flags.get("cock_down", false), {"enemies": ["weathercock"]}, s["cock"], func(): return CockRule.new()],
		["Roy", player.scene_progression["crypt"] >= 2, {"enemies": ["roy_the_terrible"]}, s["roy"], func(): return RoyRule.new("Roy", {0.5: ["HOLD STILL!"]}, 1.07)],
	].filter(func(f): return f[1])

func _urga() -> void:
	freeze()
	if not player.flags.get("urga_met", false):
		player.flags["urga_met"] = true
		await narrate(["You fight like somebody who had to find it all out alone.", "Tell me about a fight you have won, and we do it again. Nobody gets hurt."], URGA)
	var all := old_fights()
	var i := await dialog.choose(URGA, "Which one?", all.map(func(f): return f[0]) + ["Not today"])
	if i >= all.size():
		release()
		return
	var hurt := [player.health, player.mp, inv.itemInventory.monsterlist.map(func(m): return [m.hp, m.mp])]
	var setup: Dictionary = all[i][2].duplicate()
	setup.merge({"lvl": maxi(all[i][3], player.lvl), "rule": all[i][4].call(), "can_escape": true, "catch": false, "quiet": true, "no_defeat": true})
	player.full_heal()
	var after := func(line: String):
		# it was only practice
		player.health = hurt[0]
		player.mp = hurt[1]
		for n in hurt[2].size():
			var m: monSlot = inv.itemInventory.monsterlist[n]
			m.hp = hurt[2][n][0]
			m.mp = hurt[2][n][1]
		await arrived()
		await narrate([line], URGA)
		release()
	fight_then(setup, after.bind("Good. I saw what you did there. I'm going to steal that."), after.bind("Again some other time. You drop your shoulder before you swing."))


# --- the bell, the sign and the house ----------------------------------------

func _bell() -> void:
	if not lives("bell"):
		await narrate(["A frame for a bell. There is no bell in it."])
		return
	freeze()
	var tint := CanvasModulate.new()
	tint.color = Color.WHITE
	add_child(tint)
	await create_tween().tween_property(tint, "color", Tonight.DUSK, 1.6).finished
	for i in 3:
		Sfx.play("bell")
		await pause(1.3)
	if player.flags.get("bell_new", false):
		player.flags.erase("bell_new")
		await narrate(["It rings for nobody in particular."])
		await narrate(["High above the clouds the light goes out. Then it comes back.", "Out. And back."])
		await narrate(["It's waving! Somebody up there is WAVING!"], PIM)
		await narrate(["Far away, on the other side of the water, something long comes down out of the clouds. Then it stops."])
		player.flags["lamp_answers"] = true
		quests.advance("lamp", 1)
		player.autosave_soon()
	elif player.flags.get("lamp_answers", false):
		await narrate(["The light above the clouds goes out, and comes back."])
	await create_tween().tween_property(tint, "color", Color.WHITE, 1.2).finished
	tint.queue_free()
	release()

func _sign() -> void:
	if player.flags.has("town_name"):
		await narrate(["The board says: \"%s\"." % player.flags["town_name"], "Under it, in smaller letters: \"There is soup.\""])
		return
	if quests.stage("town") < 2:
		await narrate(["A signpost. The board is burnt. You can only read the last letters: \"...WICK\"."] if lives("obe") else ["A signpost. The board is missing."])
		return
	var i := await dialog.choose("", "A new board, still empty. Rafe has left a pot of paint next to it.", ["Write \"Emberwick\"", "Write something else", "Later"])
	if i == 2:
		return
	var called := "Emberwick"
	if i == 1:
		called = await dialog.ask("", "What do you write?", "Nameless")
	player.flags["town_name"] = called
	await narrate(["You write \"%s\". One of the letters is a bit crooked. It stays like that." % called])
	quests.finish("town")
	dialog.where(called)

func _home() -> void:
	if not lives("bell"):
		await narrate(["A small new house. Rafe won't say who it is for."])
		return
	if not player.flags.get("own_door", false):
		player.flags["own_door"] = true
		if player.flags.get("chimney_seen", false):
			await narrate(["It says \"%s\" on the door. That is the name you gave yourself." % player._name,
				"Inside are a bed, a table, and a pair of dry boots. Beside the hearth there is an empty hook."])
		else:
			await narrate(["Your name is on the door. Inside are a bed, a table, and a pair of dry boots.", "You still don't remember where you came from. But you know where you live."])
	freeze()
	await sceneManager.fade(1.0, 0.6)
	player.rest()
	await pause(0.4)
	await sceneManager.fade(0.0, 0.6)
	await narrate(["You slept well. Everybody is healed, and the game is saved."])
	release()

func _murr() -> void:
	if player.flags.get("banner_broken", false) and not player.flags.get("glaive", false):
		await Glaive.from_murr()
		return
	await narrate(["I'm not staying. I'm only sitting here.", "She brings me soup. She doesn't ask who I am. I think she knows."], quests.demon())
