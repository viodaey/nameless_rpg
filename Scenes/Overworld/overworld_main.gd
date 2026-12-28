extends StoryMap
## Story here, in scene_progression["overworld"]:
## 0 start, 1 fighting beside the hooded figure, 2 rescued, 3 knows your name,
## 4 agreed to help

## His name, once you know it
var WHO: String:
	get:
		return quests.ferryman()
const HOODED: Enemy = preload("res://enemy_resources/npcs/hooded_figure.tres")
## The stone with two hollows, in the graveyard
const GRAVE := Vector2(440, 204)
## In the clearing with the broken cart, next to the hooded figure
const RESCUE_SPOT := Vector2(1042, 624)
## Top left of the road to the town
const ROAD := Vector2(790, 562)

@onready var _camera: Camera2D = $Player/Camera2D
@onready var _hero: AnimatedSprite2D = $Player/AnimatedSprite2D
@onready var _figure: AnimatedSprite2D = $"Hooded Figure"


func _setup() -> void:
	add_exit($CaveEntrance, "res://Scenes/Cave/cave_001.tscn", Vector2(0, 26), "", func(): return player.scene_progression["crypt"] > 0)
	add_exit($ForestEntrance, "res://Scenes/Forest/Forest.tscn", Vector2(34, -10))
	add_exit($H1Entrancefront, "res://Scenes/H1/H1.tscn", Vector2(0, 22), "south", _is_home.bind(Vector2(0, 14)))
	add_exit($H1Entranceback, "res://Scenes/H1/H1.tscn", Vector2(-24, -8), "west", _is_home.bind(Vector2(-14, 0)))
	_road_south()
	add_interactable($Campfire.position, "Rest", _rest, 40)
	Sfx.put("amb_fire", $Campfire)
	var fall := Node2D.new()
	fall.position = Vector2(200, 100)
	add_child(fall)
	Sfx.put("amb_fall", fall, 420)
	add_interactable($Knight.position, "Talk", _knight, 40)
	add_interactable(_tile(71, 13), "Read", _stone, 40)
	add_interactable(_tile(51, 28), "Read", _signpost.bind("North: the crypt.  West: the dock.\nSouthwest, over the bridge: the forest.  East: the camp.", 1), 28)
	add_interactable(_tile(72, 39), "Read", _signpost.bind("West: the crossroads.  East: the camp.", 0), 28)
	add_interactable(_tile(29, 39), "Read", _signpost.bind("Forest ahead. Travel in company.", 2), 28)
	add_chest($ChestCircle, inv.item_id[1], 2)
	add_chest($ChestLake, inv.item_id[0], 2)
	add_chest($ChestNorth, inv.item_id[2], 2)
	# the meadow behind the lake: you see it from the dock on your first day
	Field.tunnel(self, "meadow", Vector2(262, 192), Vector2(68, 122))
	chest("ChestMeadow", Vector2(98, 100), inv.item_id[5], 3)
	Field.buried(self, "box", Vector2(50, 244), ["A tin box. There is a drawing in it, of a mole with a scarf.", "On the back it says: \"Hanne, 6 years old.\""], [],
		func(): dialog.toast("Hanne should see this"))
	Field.ferry(self, Vector2(230, 172), Vector2(84, 146))
	Field.brambles(self, "valley", Vector2(815, 716), 40, func():
		await narrate(["There is a picnic basket under the ashes. Somebody left it here in a hurry."])
		await gift([[4, 1], [3, 1], [2, 3]]))
	Field.buried(self, "road", Vector2(1064, 404), ["Two bottles, wrapped in an old shirt."], [[0, 2]])
	Field.buried(self, "south", Vector2(692, 624), ["A card with a silver edge. There are tooth marks in it."], [[5, 1]])
	if player.scene_progression["crypt"] > 0:
		$Knight.position.x += 40
	for w in [[$Rescue/WolfEarth, "wolfearth_evo1"], [$Rescue/WolfNature, "wolfnature_evo1"]]:
		_dress(w[0], Enemy.by_id(w[1]))
	$RescueTrigger.body_entered.connect(func(body):
		if body == player_body and player.scene_progression["overworld"] < 2 and not player_body.frozen:
			_call_for_help())
	_show_rescue(player.scene_progression["overworld"] < 2)
	if player.scene_progression["overworld"] >= 2:
		add_interactable(_figure.position, "Talk", _hooded_figure, 40)
	mark(_figure.position, func(): return _figure.visible and _has_news())

	# behind the waterfall, once you have been there
	if player.flags.get("ride", false):
		var door := Sprite2D.new()
		door.texture = load("res://textures/story/cave_door.png")
		door.texture_filter = TEXTURE_FILTER_NEAREST
		door.position = Vector2(200, 78)
		door.z_index = -1
		add_child(door)
		add_interactable(Vector2(200, 100), "Behind the waterfall", func(): sceneManager.goto_scene(StoryMap.RIVER), 32)
		add_interactable(Vector2(208, 306), "Boat", _boat, 30)
	if int(player.flags.get("feast", 0)) == 1:
		_figure.hide()
		_remove_interactable(_figure.position)
		_feast()
	elif Tonight.now():
		# nobody put any wood on it
		$Campfire.scale = Vector2(1.7, 1.7)
	if quests.stage("bones") == 1:
		add_interactable(GRAVE, "Dig", _dig, 34)

func _enter() -> void:
	if player.scene_progression["overworld"] >= 2:
		return
	# also after losing the first fight: the cry for help comes again
	player.scene_progression["overworld"] = 0
	player_body.disabled_spawn = true
	if player.flags.get("intro", false):
		return
	player.flags["intro"] = true
	await get_tree().create_timer(0.8).timeout
	await dialog.say("", "You wake up beside a campfire. Your boots are wet. You don't remember how you got here.")
	await dialog.say("", "There is a blanket around your shoulders, made of a lot of small pieces. Somebody has tied three knots in it. A fire poker hangs from your belt.")
	await dialog.say("", "Move with WASD or the arrow keys, press E to interact and Esc for the menu. Rest at the campfire whenever you are hurt.", "blue")

## The road to the burnt town, see town.gd
func _road_south() -> void:
	var road := Sprite2D.new()
	road.texture = texture("road_down")
	road.texture_filter = TEXTURE_FILTER_NEAREST
	road.centered = false
	road.position = ROAD
	road.z_index = -1
	add_child(road)
	var area := Area2D.new()
	area.name = "TownRoad"
	var c := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(44, 8)
	c.shape = r
	area.add_child(c)
	area.position = Vector2(ROAD.x + 74, bounds().end.y - 3)
	add_child(area)
	add_exit(area, "res://Scenes/Story/town.tscn", Vector2(0, -44), "town", func(): return player.scene_progression["overworld"] >= 2)
	prop("home_sign", ROAD + Vector2(14, 34))
	add_interactable(ROAD + Vector2(14, 34), "Read", func():
		await narrate(["North: the crossroads.  South: somebody has scratched out the name." if not player.flags.has("town_name")
				else "North: the crossroads.  South: %s." % player.flags["town_name"]]), 28)
	mark(ROAD + Vector2(48, 60), func(): return Town.next_comer() == "tove")

func _has_news() -> bool:
	var p := player.scene_progression
	return p["overworld"] in [2, 3] or (p["forest"] >= 3 and p["crypt"] == 0) or quests.stage("versions") == 4

func _tile(x: int, y: int) -> Vector2:
	return Vector2(x * 16 + 8, y * 16)

## Wolves look the same here as the ones that roam the map
func _dress(s: AnimatedSprite2D, e: Enemy) -> void:
	s.sprite_frames = e.map_frames if e.map_frames else e.animatedSprite
	s.scale = Vector2.ONE if e.map_frames else Vector2.ONE * e.map_scale
	s.centered = false
	var used := Rect2(s.sprite_frames.get_frame_texture("idle", 0).get_image().get_used_rect())
	s.offset = Vector2(-used.get_center().x, 16 / s.scale.y - used.end.y)
	s.flip_h = true
	s.play("idle")

## Before the rescue the hooded figure is at the broken cart, afterwards at the dock
func _show_rescue(on: bool) -> void:
	$Rescue.visible = on
	$Rescue/HoodedFigure/Body/Shape.set_deferred("disabled", not on)
	_figure.visible = not on


# --- the rescue --------------------------------------------------------------

func _call_for_help() -> void:
	player_body.frozen = true
	await dialog.say("???", "Hey! You there!")
	_look("left")
	await dialog.say("???", "Over here! Help me!")
	var away: Vector2 = $Rescue/HoodedFigure.position - player_body.position
	var t := create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(_camera, "position", away, 1.4)
	await t.finished
	await dialog.say("???", "I can't hold them off much longer...")
	t = create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(_camera, "position", Vector2.ZERO, 0.6)
	await t.finished
	# run to them, along the path
	for spot in [Vector2(1140, 660), RESCUE_SPOT]:
		t = create_tween()
		t.tween_property(player_body, "position", spot, player_body.position.distance_to(spot) / 130.0)
		await t.finished
	_look("left")
	player.scene_progression["overworld"] = 1
	player.engagement = 0
	sceneManager.start_battle({
		"enemies": ["wolfearth_evo1", "wolfnature_evo1"],
		"lvl": 1,
		"can_escape": false,
		"guest": HOODED,
		"guest_hp": 0.6,
	})

func _look(dir: String) -> void:
	player_body.last_input = dir
	_hero.play("idle " + dir)

func after_battle(result: String) -> void:
	super(result)
	if player.flags.get("digging", false):
		player.flags.erase("digging")
		if result == "won":
			_dug()
		return
	if player.scene_progression["overworld"] != 1:
		return
	if result == "won":
		player.scene_progression["overworld"] = 2
		_thanks()
	else:
		player.scene_progression["overworld"] = 0

func _thanks() -> void:
	player_body.frozen = true
	$Rescue/WolfEarth.hide()
	$Rescue/WolfNature.hide()
	while sceneManager.busy:
		await get_tree().process_frame
	await get_tree().create_timer(0.5).timeout
	await dialog.say(WHO, "*panting* ...That was the last of them.")
	await dialog.say(WHO, "The wolves here never used to attack people. Something has changed.")
	await dialog.say(WHO, "Thank you, stranger. I couldn't have done that alone.")
	await dialog.say(WHO, "You fight well. We could use someone like you.")
	await dialog.say(WHO, "I live at the dock, northwest of here, where the river comes down from the mountains. Come and see me.")
	await dialog.say(WHO, "But let me look at those wounds first. And take these.")
	player.full_heal()
	inv.add_item(inv.item_id[0], 2)
	await dialog.say("", "You are fully healed. Got Potion x2!", "green")
	await sceneManager.fade(1.0, 0.6)
	_show_rescue(false)
	add_interactable(_figure.position, "Talk", _hooded_figure, 40)
	await sceneManager.fade(0.0, 0.6)
	await dialog.say("", "When an enemy prepares a heavy blow, guard. When you are hurt, rest at the campfire.", "blue")
	player_body.disabled_spawn = false
	player_body.frozen = false
	player_body.grace(3.0)
	dialog.toast("Visit the hooded figure at the dock")


# --- people and things -------------------------------------------------------

func _rest() -> void:
	if Tonight.now():
		await dialog.say("", "The fire burns much too high. Nobody has put wood on it. You sit down with your back to it.")
	player.rest()
	await player.choose_moves()
	await dialog.say("", "You rest by the fire. Everyone is fully healed, and the game is saved.", "green")

## Nobody opens until Hanne is back
func _is_home(away: Vector2) -> bool:
	if quests.stage("hanne") >= 2:
		return true
	player_body.position += away
	_note()
	return false

func _note() -> void:
	await dialog.say("", "The door is locked. There is a note on it: \"Gone to the forest to draw. Back for supper. Hanne.\"")
	await dialog.say("", "Through the window you see a table, set for one. The food has gone cold.")
	player.flags["hanne_note"] = true
	quests.advance("hanne", 1)

## How many signposts you have read from east to west, the way the sun goes
var _with_the_sun := 0

## number: counted from the east
func _signpost(text: String, number: int) -> void:
	await dialog.say("Signpost", text)
	_with_the_sun = number + 1 if number == _with_the_sun else int(number == 0)
	if _with_the_sun == 3:
		_with_the_sun = 0
		if Secrets.around("valley"):
			await Secrets.meet(self, "valley", _tile(29, 39) + Vector2(20, -4))

func _stone() -> void:
	await dialog.say("", "Most of the runes have worn away.")
	await dialog.say("", "\"...laid to rest below the mountain, and may no one wake them.\"")
	if not Secrets.found("valley"):
		await dialog.say("", "Lower down, somebody has scratched something with a nail. It is much newer.")
		await Secrets.read("valley")

func _hooded_figure() -> void:
	if quests.stage("versions") == 4:
		await _confession()
		return
	if player.scene_progression["overworld"] == 2:
		await _introduce()
	if player.scene_progression["forest"] < 3:
		if player.scene_progression["overworld"] == 3:
			await _ask_for_help()
		else:
			await dialog.say(WHO, "The forest is southwest of here, over the bridge. Be careful.")
			await _offer_healing()
		return
	player.scene_progression["overworld"] = 4
	if player.scene_progression["crypt"] == 0:
		if not player.flags.get("forest_told", false):
			player.flags["forest_told"] = true
			await dialog.say(WHO, "You're back, %s. What happened out there?" % player._name)
			await dialog.say(WHO, "Orcs, after the crystal... So it's starting again.")
		if await _offer_ride():
			return
		await dialog.say(WHO, "There is trouble at the crypt, too. The dead are getting up.")
		await dialog.say(WHO, "You handled those orcs. Will you go down there and see what woke them?")
		if not "Multistrike_1" in player.flags.get("learned", []):
			await dialog.say(WHO, "There will be more than one of them. Let me teach you something first. Give me your sword.")
			player.learn("Multistrike_1")
			await dialog.say("", "You learned Multistrike! It hits every enemy.", "green")
		await dialog.say(WHO, "Tell the knight that I sent you.")
		player.scene_progression["crypt"] = 1
		create_tween().tween_property($Knight, "position:x", $Knight.position.x + 40, 1.0)
	elif player.scene_progression["crypt"] == 1:
		await dialog.say(WHO, "The crypt is north of here. Don't go in there alone.")
		await _offer_healing()
	else:
		for l in _what_now():
			await dialog.say(WHO, l)
		await _ask_about_the_boat()
		await _offer_healing()
	await _offer_ride()

# --- the boat ----------------------------------------------------------------

## What he has to say depends on what you have been up to
func _what_now() -> Array:
	if quests.done("song"):
		return ["The wolves sounded different last night. I cried a little.", "That light is still up there. Don't look at me, I only have a boat."]
	if quests.stage("song") == 3:
		return ["Tonight, then. At the bottom, below the shrine. Ask whoever you like to come along."]
	if quests.done("versions"):
		return ["You're still talking to me. I didn't expect that.", "Azuur has the first part of the song, the bell in Murr's den the second, and Roy the last. When you have all three, look at the painting of the lute."]
	if quests.stage("versions") > 0:
		return ["You keep going back to that painting of the three friends. ...It's only paint."]
	if player.flags.get("murr_dead", false):
		return ["So the demon is dead. I thought I would feel better about it."]
	if quests.done("murr"):
		return ["You TALKED to the demon? What did he say? ...No. Don't tell me."]
	if quests.done("bones"):
		return ["You dug them up? Roy and the girl? ...Good. They deserved better than that grave."]
	return ["Roy is at rest, and still the wolves howl. So it wasn't him."]

## Once, when you know what he did, and before the last evening
func _ask_about_the_boat() -> void:
	if not quests.done("versions") or quests.done("song") or player.flags.get("joris_paid", false):
		return
	if await dialog.choose("", "He is looking at your boots.", ["You brought me here too, didn't you?", "Say nothing"]) == 1:
		return
	player.flags["joris_paid"] = true
	await dialog.say(WHO, "You paid me not to answer that.")
	await dialog.say(WHO, "You said you would ask. You said it twice.")

## Returns true if you get in
func _offer_ride() -> bool:
	if player.flags.get("ride", false) or player.scene_progression["overworld"] < 4:
		return false
	await dialog.say(WHO, "Mad wolves. Orcs in the forest. The dead walking. I've seen this before.")
	if await dialog.choose(WHO, "There are old paintings behind the waterfall. You should see them. I can row you there.", ["Get in the boat", "Another time"]) == 1:
		await dialog.say(WHO, "Another time, then. They aren't going anywhere.")
		return false
	_ride()
	return true

## Into the waterfall. The rest of the trip is in river.gd
func _ride() -> void:
	player_body.frozen = true
	player_body.disabled_spawn = true
	await sceneManager.fade(1.0, 0.5)
	var ferry := Ferry.new()
	ferry.position = Vector2(212, 262)
	add_child(ferry)
	ferry.z_index = 0
	ferry.light.hide()
	player_body.hide()
	player_body.position = ferry.position
	_camera.reset_smoothing()
	_figure.hide()
	$Rowboat.hide()
	ferry.head(Vector2.LEFT)
	await sceneManager.fade(0.0, 0.5)
	var t := create_tween()
	t.tween_property(ferry, "position", Vector2(150, 190), 2.2)
	t.parallel().tween_property(player_body, "position", Vector2(150, 190), 2.2)
	t.tween_callback(ferry.head.bind(Vector2.UP))
	t.tween_property(ferry, "position", Vector2(144, 138), 1.6)
	t.parallel().tween_property(player_body, "position", Vector2(144, 138), 1.6)
	dialog.caption(WHO, "Sit still. This boat is older than it looks.", 3.4)
	await t.finished
	create_tween().tween_property(ferry, "modulate:a", 0.0, 0.4)
	await get_tree().create_timer(0.3).timeout
	player.flags["ride_now"] = true
	sceneManager.goto_scene(StoryMap.RIVER)

func _boat() -> void:
	await StoryMap.sail("dock")

# --- Whose Bones, and what the ferryman did ----------------------------------

func _dig() -> void:
	await dialog.say("", "One stone, two hollows. There are no names on it, only a small painted boat.")
	await dialog.say("", "You start to dig. Something below you starts to dig too.", "red")
	player.flags["digging"] = true
	sceneManager.start_battle({"enemies": ["skellywarrior_evo1", "skellywarrior_evo1"], "lvl": Areas.STORY["bones"], "catch": false})

func _dug() -> void:
	player_body.frozen = true
	while sceneManager.busy:
		await get_tree().process_frame
	_remove_interactable(GRAVE)
	quests.advance("bones", 2)
	await dialog.say("", "You find bones, a boot and a shawl. These are too many bones for one person.", "blue")
	await dialog.say("Roy's skull", "Wenna is in there with me. Take us both to the wall, to the painting of the two of us. I want this done right.")
	player_body.frozen = false

func _confession() -> void:
	player_body.frozen = true
	await dialog.say(WHO, "You know, don't you?")
	await dialog.choose(WHO, "Say it.", ["You rowed him there.", "Three coins. One man, one bow."])
	await dialog.say(WHO, "...Yes.")
	await dialog.say(WHO, "I saw the bow. He paid me triple, and I took the money.")
	await dialog.say(WHO, "No. That's not all of it. The demon burned my town, too. I knew what that bow was for, and I wanted him to do it.")
	await dialog.say(WHO, "Then the song went wrong. You've seen the rest on the wall. I painted all of it, except my own boat.")
	await dialog.say(WHO, "I opened the crypt as well. I wanted to tell Roy. He woke up before I could.")
	match await dialog.choose(WHO, "Say something.", ["You didn't shoot the bow.", "You could have said something.", "What is your name?"]):
		0: await dialog.say(WHO, "No. But I brought it there.")
		1: await dialog.say(WHO, "Yes. I could have.")
		2: await dialog.say(WHO, "Nobody has asked me that in three hundred years.")
	quests.finish("versions")
	await dialog.say("Joris", "Joris. My name is Joris. Pleased to meet you, %s." % player._name)
	await dialog.say("Joris", "That song was meant to lock something away, and it never did. Learn it from the ones who sang it. Then look at the wall again.")
	quests.advance("song", 1)
	await dialog.say("Joris", "Azuur has the beginning. Murr had the middle, and the bell in his den still remembers it. Roy has the end.")
	player_body.frozen = false

func _introduce() -> void:
	await dialog.say(WHO, "You came. Good.")
	await dialog.say(WHO, "I owe you my life.")
	var said: String = await dialog.ask(WHO, "What is your name?", "")
	if said == "":
		await dialog.say("", "You open your mouth, and nothing comes.")
		await dialog.say(WHO, "No? You didn't say in the boat, either.")
	else:
		player._name = said
		await dialog.say("", "It is the first name that comes to mind.")
		await dialog.say(WHO, "%s. You didn't say, in the boat." % player._name)
	await dialog.choose(WHO, "...", ["What boat?"])
	await dialog.say(WHO, "Hm? Nothing. Nice to meet you%s." % ("" if said == "" else ", " + said))
	player.scene_progression["overworld"] = 3

func _ask_for_help() -> void:
	await dialog.say(WHO, "At night I hear shouting from the forest. It used to be quiet there.")
	if await dialog.choose(WHO, "Will you go and see what is going on?", ["Most certainly!", "Not right now"]) == 1:
		await dialog.say(WHO, "Come back if you change your mind.")
		return
	player.scene_progression["overworld"] = 4
	await dialog.say(WHO, "Thank you. It's southwest of here, over the bridge.")
	if not player.flags.get("hooded_gift", false):
		player.flags["hooded_gift"] = true
		await dialog.say(WHO, "Take these with you.")
		inv.add_item(inv.item_id[0], 3)
		await dialog.say("", "Got Potion x3!", "green")
	await _heal("And let me look at your wounds before you go.")

func _offer_healing() -> void:
	if await dialog.choose(WHO, "Shall I look at your wounds?", ["Yes", "Not right now"]) == 0:
		await _heal("Let me see.")

func _heal(line: String) -> void:
	await dialog.say(WHO, line)
	player.full_heal()
	await dialog.say("", "You are fully healed.", "green")

func _knight() -> void:
	if player.scene_progression["crypt"] == 0:
		await dialog.say("Knight", "Halt! Nobody enters the crypt. Talk to the hooded one at the dock first.")
	else:
		var words := "You may pass. May the light go with you."
		if player.scene_progression["crypt"] >= 2:
			words = "You came back. Nobody ever comes back."
		elif player.lvl < 9:
			words = "You may pass. But I wouldn't go down there yet, if I were you."
		await dialog.say("Knight", words)


# --- after the song ----------------------------------------------------------

## Everybody sits around the fire where you woke up on the first morning
var _guests: Array[Node2D] = []

func _feast() -> void:
	var at: Vector2 = $Campfire.position
	var seats := [Vector2(-70, -34), Vector2(52, -14), Vector2(-104, 6), Vector2(44, 32), Vector2(84, 10), Vector2(-40, -62), Vector2(-76, 48), Vector2(10, 52), Vector2(-128, -36)]
	var here := [["azuur", "Azuur", ["The young ones want to know if I can teach them that song. All three parts. I said I'd ask."]],
		["hooded_figure", "Joris", ["Sit. You've walked enough."]]]
	if not player.flags.get("murr_dead", false):
		here.append(["murr", "Murr", ["It's a small fire. It doesn't want anything. I like it."]])
	here.append(["town_old", "Hanne", ["I brought supper. And my pencils. Nobody move."]])
	var says := {
		"pixie": ["I'm not even tired! I'm not even... *yawns*"],
		"quill": ["\"Item one: it is over. In favour: everybody.\""],
		"gnome": ["Everybody is awake, and I was the one who had to put it to bed. Typical."],
		"grakk": ["The wind smells different this morning. Like rain."],
		"maud": ["Hanne knows the same rhyme, with two words different. We have been arguing about it since the sun came up."],
	}
	for f in Tonight.coming():
		here.append([Tonight.FRIENDS[f][1] if f != "maud" else "town_maud", Tonight.FRIENDS[f][2], says[f]])
	for i in mini(here.size(), seats.size()):
		var spot: Vector2 = at + seats[i]
		var g: Node2D = prop(here[i][0], spot) if here[i][0].begins_with("town_") else actor(here[i][0], spot, seats[i].x < 0, false)
		_guests.append(g)
		var lines: Array = here[i][2]
		var called: String = here[i][1]
		add_interactable(spot + Vector2(0, 6), "Talk", func(): await narrate(lines, called), 22)
	_guests.append(prop("skull", at + Vector2(24, 4)))
	for i in interactables:
		if i["pos"] == at:
			i["prompt"] = "Sit down"
			i["action"] = _sit_down
	mark(at + Vector2(0, -10), func(): return int(player.flags.get("feast", 0)) == 1)
	player_body.disabled_spawn = true

## The banner broke in the gap
func _new_pole() -> void:
	if player.flags.get("glaive", false):
		return
	if not player.flags.get("murr_dead", false):
		await Glaive.from_murr()
		return
	await narrate(["You've still got the cloth. Give it here."], "Joris")
	await narrate(["He ties it to an oar. It looks almost the same."])
	await narrate(["There used to be a whole hall full of spears up there. This is an oar. Be nice to it."], "Joris")

func _sit_down() -> void:
	freeze()
	player.full_heal()
	await narrate(["You sit down. Somebody hands you a bowl of soup."])
	await narrate(["This is where I'd put the last painting, if there was a wall here."], "Joris")
	await narrate(["I brought you across that week. I put you down here, in the grass. But I didn't light the fire. I thought you did."], "Joris")
	await narrate(["Nobody says anything for a while. The fire is just a fire."])
	await _new_pole()
	await narrate(["What's that?"], "Hanne")
	await pan(player_body.position + Vector2(0, -120), 1.6)
	await narrate(["High above the clouds, where the star came to rest, there is a second light. It goes off, and on again. Off, and on."])
	await narrate(["That isn't a star. That's a lamp in a window.", "I gave the order to every city. Drop everything. I counted them as they fell. One of them never answered."], "Azuur")
	await narrate(["How would you get up there?"], "Roy's skull")
	await narrate(["I have no idea.", "Eat your soup."], "Azuur")
	await pan(Vector2.INF, 1.0)
	await sceneManager.fade(1.0, 1.2)
	player.flags["feast"] = 2
	for g in _guests:
		g.queue_free()
	_guests.clear()
	player.save_game()
	await sceneManager.fade(0.0, 1.6)
	release()
	reload_here()
