extends StoryMap
class_name LastCity
## The one city that never answered the order. Everybody got out, except for the man who counts:
## there was one too few, so he lit a lamp. He has never called anybody. He only leaves the light on.

const SKYWAY := "res://Scenes/Story/skyway.tscn"
const IVO := "Ivo"
const KITE := "Kite"
const IVO_AT := Vector2(700, 268)
const COCK_AT := Vector2(1080, 590)
const FOUNTAIN := Vector2(640, 626)

var _ivo: Sprite2D
var _cock: AnimatedSprite2D


func _setup() -> void:
	y_sort_enabled = true
	player_body.disabled_spawn = true
	add_exit($South, SKYWAY, Vector2(0, -44))
	$Clear.visible = quests.done("lamp")
	_solid("sky_lighthouse", Vector2(640, 262), Vector2(56, 12))
	_lamp(Vector2(640, 118))
	_ivo = _solid("sky_ivo", IVO_AT, Vector2(14, 8))
	add_interactable(IVO_AT + Vector2(0, 6), "Talk", _talk, 40)
	mark(IVO_AT, func(): return quests.stage("lamp") == 2)
	_solid("sky_telescope", Vector2(560, 262), Vector2(20, 8))
	_look(Vector2(560, 268), _telescope)
	_solid("sky_fountain", FOUNTAIN, Vector2(84, 26))
	_look(FOUNTAIN + Vector2(0, 14), _fountain, 52)
	_solid("sky_winch", Vector2(730, 1000), Vector2(74, 14))
	_look(Vector2(730, 1008), _winch, 46)
	# the houses, and what you can see from the street
	_house("sky_house", Vector2(500, 420), "door_a", ["There is a note on the door. \"Key is under the mat. We won't need it.\""])
	_house("sky_house", Vector2(790, 420), "door_b", ["You look through the window. The table is laid for four. There is no dust on the plates."])
	_house("sky_dome", Vector2(470, 548), "door_c", ["A clock ticks behind the door. Somebody winds it."])
	_house("sky_dome", Vector2(812, 548), "door_d", ["The beds are made. There is a small pair of shoes next to one of them."])
	_house("sky_dome", Vector2(150, 560), "linnet", ["A blue ribbon is tied to the door. There is a note under it.", "\"Father, they voted, and nobody is going to tell them down there. So I will. Back by supper. Linnet.\""])
	if quests.done("lamp"):
		_after_the_wind()
	else:
		_cock = actor("weathercock", COCK_AT)
		_cock.z_index = 0
		add_interactable(COCK_AT + Vector2(0, 14), "Look", _meet_cock, 56)
		mark(COCK_AT + Vector2(0, -44), func(): return quests.stage("lamp") == 3)
	chest("ChestGarden", Vector2(96, 700), inv.item_id[5], 2)
	chest("ChestCity", Vector2(1160, 520), inv.item_id[3], 2)
	for m in [["cloudsheep", Vector2(230, 690)], ["cloudsheep", Vector2(300, 540)], ["skyray", Vector2(560, 960)], ["skyray", Vector2(980, 690)]]:
		monster(m[0], m[1])

func _solid(file: String, at: Vector2, foot: Vector2) -> Sprite2D:
	var s := prop(file, at)
	var b := StaticBody2D.new()
	var c := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = foot
	c.shape = r
	c.position = Vector2(0, 16 - foot.y / 2)
	b.add_child(c)
	s.add_child(b)
	return s

func _look(at: Vector2, what: Callable, radius := 36.0) -> void:
	add_interactable(at, "Look", what, radius)

func _house(file: String, at: Vector2, seen: String, lines: Array) -> void:
	_solid(file, at, Vector2(texture(file).get_width() - 6, 22))
	add_interactable(at + Vector2(0, 22), "Look", func():
		player.flags["city_" + seen] = true
		await narrate(lines), 34)

func _lamp(at: Vector2) -> void:
	var l := PointLight2D.new()
	l.texture = texture("light")
	l.texture_scale = 2.4
	l.color = Color("ffd98a")
	l.energy = 0.9
	l.position = at
	add_child(l)
	var t := l.create_tween().set_loops()
	t.tween_property(l, "energy", 0.7, 1.6).set_trans(Tween.TRANS_SINE)
	t.tween_property(l, "energy", 0.95, 1.6).set_trans(Tween.TRANS_SINE)

func _enter() -> void:
	if quests.stage("lamp") >= 2 or Tonight.now():
		return
	freeze()
	quests.advance("lamp", 2)
	await arrived()
	await narrate(["A street, and houses with their doors shut. Nobody is here.", "But somebody has swept."])
	await pan(Vector2(640, 220), 2.4)
	await narrate(["The lamp is on."])
	await pan(Vector2.INF, 1.4)
	release()


# --- what stands around ------------------------------------------------------

func _telescope() -> void:
	if quests.done("lamp"):
		await narrate(["You can see the valley, and a thread of smoke. That must be the soup."])
	else:
		await narrate(["It points straight down. You see clouds."])

func _fountain() -> void:
	if quests.done("lamp"):
		player.full_heal()
		await narrate(["The water is cold, and tastes of rain. Everybody is healed."])
	else:
		await narrate(["A dry fountain. The basin has been scrubbed clean."])

func _winch() -> void:
	await narrate(["The anchor chain. There is a lever next to it that says \"LET GO\".", "The handle is worn, but only in one spot. As if somebody has held it for a whole night, and never pulled."])


# --- Ivo ---------------------------------------------------------------------

func _talk() -> void:
	freeze()
	look_at_point(IVO_AT)
	match quests.stage("lamp"):
		2: await _first()
		3: await narrate(["It's on the east side. It runs on a spring. When it has run down it stands still, but never for long.", "If somebody holds the key, it can't wind itself up."], IVO)
		_: await _later()
	release()

func _first() -> void:
	await narrate(["You're late. I kept a plate..."], IVO)
	await narrate(["He puts his glasses straight."])
	await narrate(["Oh. You're not her."], IVO)
	await narrate(["I'm Ivo. I count people. When the order came, I stood at the bridge and counted everybody out. Then I had to let go of the chain."], IVO)
	await narrate(["There was one missing. My daughter Linnet had gone down to warn the towns.", "You can't drop a house when somebody still has to come home. So I lit the lamp."], IVO)
	if await dialog.choose(IVO, "And I didn't answer. What should I have said?", ["Didn't you call her?", "How long ago was that?"]) == 0:
		await narrate(["No. There was so much calling that night. I only left the light on."], IVO)
	else:
		await narrate(["I stopped counting that. I only count people."], IVO)
	await narrate(["I don't think she can see it. There is a weathercock on the east side. It was built to keep the clouds shut around us, so that the war couldn't find us.",
		"It never stopped. I had it tied down for a while. Then somebody rang a bell, and it tore itself loose."], IVO)
	await narrate(["It runs on a spring. If somebody holds the key, it can't wind itself up. My hands are too old."], IVO)
	quests.advance("lamp", 3)

func _later() -> void:
	if not player.flags.get("ivo_supper", false):
		player.flags["ivo_supper"] = true
		await narrate(["Kite comes up for supper now. He eats for three.", "I asked him if he counts as one. He says his grandmother always said so."], IVO)
		return
	if await dialog.choose(IVO, "There's a bed in every house. Do you want to lie down?", ["Yes", "Not now"]) == 0:
		await sceneManager.fade(1.0, 0.6)
		player.rest()
		await pause(0.4)
		await sceneManager.fade(0.0, 0.6)
		await narrate(["You slept well. Everybody is healed, and the game is saved."])


# --- the weathercock ---------------------------------------------------------

static func fight() -> Dictionary:
	return {"enemies": ["weathercock"], "lvl": Areas.STORY["cock"], "can_escape": true, "catch": false, "rule": CockRule.new()}

func _meet_cock() -> void:
	freeze()
	if quests.stage("lamp") < 3:
		await narrate(["A brass cock, as tall as a house. Torn ropes hang from its neck. It ticks.", "Wherever it looks, the clouds close."])
		release()
		return
	if await dialog.choose("", "The weathercock turns its head and looks at you. The key in its back goes round and round.", ["Stop it", "Not yet"]) == 1:
		release()
		return
	Sfx.play("howl", 0, 1.6)
	shake(4.0, 0.7)
	release()
	fight_then(fight(), _stopped)

func _stopped() -> void:
	freeze()
	await arrived()
	await narrate(["The last tick. It lowers its head to the ground, and doesn't move any more.", "The wind drops."])
	$Clear.modulate.a = 0.0
	$Clear.show()
	pan(Vector2(640, 420), 2.6)
	await create_tween().tween_property($Clear, "modulate:a", 1.0, 3.2).finished
	await narrate(["The clouds open. For the first time since the war you can see this city from below, and the lamp in it."])
	await pan(IVO_AT + Vector2(0, 40), 1.6)
	var kite := actor("birdman_evo1", IVO_AT + Vector2(-300, -160), true, false)
	kite.z_index = 30
	kite.play("run")
	await create_tween().tween_property(kite, "position", IVO_AT + Vector2(-36, 30), 2.2).set_trans(Tween.TRANS_SINE).finished
	kite.play("idle")
	kite.z_index = 0
	await narrate(["There IS a lamp!", "My grandmother always said there was one. She sat at the window every evening and looked up. All we ever saw was clouds."], KITE)
	await narrate(["What was her name?"], IVO)
	await narrate(["Linnet. She said that if I ever got up here, I had to tell somebody that she's sorry she's late."], KITE)
	await pause(1.6)
	await narrate(["..."], IVO)
	await pause(0.8)
	await narrate(["Did she get to them? The towns?"], IVO)
	await narrate(["To one of them. She said they rang a bell, and people came out with their children."], KITE)
	await narrate(["Good.", "Then sit down. There's a plate."], IVO)
	player.flags["cock_down"] = true
	await gift([[4, 2], [2, 3]])
	quests.finish("lamp")
	dialog.toast("Kite knows the way up here now")
	await pan(Vector2.INF, 1.2)
	release()
	reload_here()

func _after_the_wind() -> void:
	var asleep := _solid("sky_cock_asleep", COCK_AT, Vector2(40, 10))
	asleep.name = "Asleep"
	_look(COCK_AT + Vector2(0, 14), func(): await narrate(["It stands still, with its head down. Ivo has taken the ropes off."]), 50)
	if player.flags.get("ivo_supper", false):
		actor("birdman_Evo2", Vector2(560, 700), true)
		_look(Vector2(560, 700), func(): await narrate(["My grandmother's house has a blue roof. I found it. The key was under the mat."], "One of the flock"))
		actor("birdman_evo1", Vector2(740, 690))
		_look(Vector2(740, 690), func(): await narrate(["I'm not looking down. Is it far down? Don't tell me."], "One of the flock"))
