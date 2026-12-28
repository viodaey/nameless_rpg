extends StoryMap
## Used by both cave rooms: cave_001 (entrance) and cave_00b (Roy)

const FIRST := "res://Scenes/Cave/cave_001.tscn"
const ROY := "res://Scenes/Cave/cave_00b.tscn"
const CANDLES_A := "res://Scenes/Cave/crypt_a.tscn"
const CANDLES_B := "res://Scenes/Cave/crypt_b.tscn"

const DIGGER := "Obe"
## In Order of Arrival: three graves, left to right, and what is on them
const GRAVES := [
	["hanna", Vector2(288, 262), "\"Hanna. She dug Piet's grave.\""],
	["jans", Vector2(416, 262), "\"Jans. Buried with Hanna's spade.\""],
	["piet", Vector2(545, 262), "\"Piet. It is very quiet here.\""],
]
const ORDER: Array[String] = ["piet", "hanna", "jans"]

var _roy_spot: Vector2
var _candles := {}
var _burning: Array[String] = []

func _setup() -> void:
	if has_node("CaveRoyEntrance"):
		add_exit($CaveExit, "res://Scenes/Overworld/overworld.tscn", Vector2(0, -34))
		add_exit($CaveRoyEntrance, CANDLES_A, Vector2(-34, 0))
		_graves()
		return
	chest("ChestBones", Vector2(236, 92), inv.item_id[4], 2)
	chest("ChestShelf", Vector2(780, 580), inv.item_id[3], 2)
	add_exit($CaveExit, CANDLES_B, Vector2(34, 0))
	_open_arches()
	if player.scene_progression["crypt"] >= 2:
		_open_passage()
	else:
		$Boss_R.body_entered.connect(_meet_roy)

## The arches in the corridor are wall tiles. Lift them above the player, so you
## walk underneath instead of bumping into them.
func _open_arches() -> void:
	var walls: TileMapLayer = $TileMapLayer_1
	var above := TileMapLayer.new()
	above.tile_set = walls.tile_set
	above.collision_enabled = false
	above.z_index = 5
	add_child(above)
	for x in range(34, 37):
		for y in range(13, 30):
			var c := Vector2i(x, y)
			if walls.get_cell_source_id(c) != -1:
				above.set_cell(c, walls.get_cell_source_id(c), walls.get_cell_atlas_coords(c), walls.get_cell_alternative_tile(c))
				walls.erase_cell(c)

func _meet_roy(body: Node2D) -> void:
	if body != player_body or player_body.is_safe():
		return
	await dialog.say("ROY THE TERRIBLE", "WHO DARES?! I AM ROY! ROY THE TERRIBLE!", "red")
	if player.lvl < 13 and inv.party().filter(func(m): return m.hp > 0).size() < 2:
		if await dialog.choose("", "He looks much stronger than you. There is no way back once the fight starts.", ["Fight him", "Step back"], "red") == 1:
			player_body.position += Vector2(0, 40)
			player_body.grace(3.0)
			return
	var rule := RoyRule.new("Roy", {
		0.75: ["HOLD STILL!"],
		0.5: ["MY ELBOW! THAT ISN'T MY ELBOW!", "ENOUGH! IT IS CALLING ME, AND YOU ARE IN THE WAY!"],
		0.2: ["WHY DOES IT KEEP SAYING COME? I AM HERE!"]}, 1.07)
	sceneManager.start_battle({"enemies": ["roy_the_terrible"], "lvl": Areas.STORY["roy"], "can_escape": false, "rule": rule}, $Boss_R)

func after_battle(result: String) -> void:
	super(result)
	if result == "won" and sceneManager.battle_setup["enemies"] == ["roy_the_terrible"]:
		player.scene_progression["crypt"] = 2
		_open_passage()
		await get_tree().create_timer(0.6).timeout
		await dialog.say("", "Behind Roy a passage leads further down. The air is cold.", "blue")

func _open_passage() -> void:
	_roy_spot = $Boss_R.position
	var spot: Vector2 = _roy_spot + Vector2(0, 24)
	$Boss_R.queue_free()
	add_interactable(spot, "Enter the passage", func(): sceneManager.goto_scene("res://Scenes/Deadland/Deadland.tscn"), 60)
	if sceneManager.last_scene == "res://Scenes/Deadland/Deadland.tscn" and arrive_at == Vector2.INF:
		player_body.position = spot
	_add_skull()

## What is left of Roy still talks. Starts Whose Bones
func _add_skull() -> void:
	if quests.stage("bones") >= 2:
		return
	var skull := Sprite2D.new()
	skull.texture = load("res://textures/story/skull.png")
	skull.texture_filter = TEXTURE_FILTER_NEAREST
	skull.position = _roy_spot + Vector2(-74, 40)
	add_child(skull)
	add_interactable(skull.position, "Talk", _skull, 40)

func _skull() -> void:
	const WHO := "Roy's skull"
	if quests.stage("bones") == 1:
		await dialog.say(WHO, "The graveyard, outside. The stone with two hollows. I'd come along, but I'm a skull.")
		return
	await dialog.say(WHO, "Hey. HEY. Down here.")
	await dialog.say(WHO, "Good fight. No hard feelings. I'm Roy, the archer. I ended the great war.")
	await dialog.say(WHO, "A voice woke me up. And whoever put me back together did a terrible job. That wasn't my elbow.")
	if await dialog.choose(WHO, "The rest of me is in the graveyard outside, under a stone with two hollows. Will you get it?", ["I'll dig you up", "I'm not touching that"]) == 0:
		quests.advance("bones", 1)
		await dialog.say(WHO, "There's someone else in there with me. Be careful with her.")
	else:
		await dialog.say(WHO, "Take your time. I'm not going anywhere.")


# --- In Order of Arrival -----------------------------------------------------

func _graves() -> void:
	y_sort_enabled = true
	chest("ChestNorth", Vector2(90, 90), inv.item_id[5], 1)
	chest("ChestEast", Vector2(1100, 130), inv.item_id[0], 3)
	# later he lives in the town
	if not player.flags.get("town_obe", false):
		actor("skellywarrior_evo1", Vector2(486, 590), true)
		add_interactable(Vector2(486, 594), "Talk", _digger, 40)
	mark(Vector2(486, 590), func(): return quests.stage("order") in [0, 2])
	for g in GRAVES:
		var c := prop("candle_off", g[1])
		var l := PointLight2D.new()
		l.name = "Light"
		l.texture = texture("light")
		l.texture_scale = 1.6
		l.color = Color("ffb870")
		c.add_child(l)
		_candles[g[0]] = c
		add_interactable(g[1] + Vector2(0, 8), "Read", _grave.bind(g), 36)
	_show_candles()
	if Secrets.around("mistress"):
		prop("grave3", MISTRESS)
		add_interactable(MISTRESS + Vector2(0, 8), "Read", _mistress, 36)

## A secret, in the corridor to Roy: she sings when you have less than half of your health left
const MISTRESS := Vector2(1080, 420)

func _mistress() -> void:
	await Secrets.read("mistress")
	if not Secrets.around("mistress"):
		return
	if player.health >= player.max_health * 0.5:
		await narrate(["Nobody sings. You are much too healthy."])
		return
	await Secrets.meet(self, "mistress", MISTRESS + Vector2(-34, 6))

func _show_candles() -> void:
	for k in _candles:
		var on: bool = quests.done("order") or quests.stage("order") == 2 or k in _burning
		_candles[k].texture = texture("candle_on" if on else "candle_off")
		_candles[k].get_node("Light").energy = 1.0 if on else 0.25

func _grave(g: Array) -> void:
	if quests.stage("order") != 1 or g[0] in _burning:
		await narrate([g[2]])
		return
	if await dialog.choose("", g[2], ["Light the candle", "Leave it"]) == 1:
		return
	if ORDER[_burning.size()] != g[0]:
		_burning.clear()
		_show_candles()
		await narrate(["The candle goes out, and so do the others. The walls whisper: \"I was here FIRST.\""])
		sceneManager.start_battle({"enemies": ["cantor", "skellywarrior_evo1"], "lvl": Areas.STORY["graves"]})
		return
	_burning.append(g[0])
	_show_candles()
	if _burning.size() == ORDER.size():
		quests.advance("order", 2)
		await narrate(["The three flames burn quietly. The whispering stops."])

func _digger() -> void:
	freeze()
	match quests.stage("order"):
		0:
			await narrate(["Don't be afraid. I'm not like the others. I'm Obe. I used to dig graves here.",
				"The dead can't sleep any more. They argue all night about who was here first."], DIGGER)
			await narrate(["It started with the three over there. Someone should light their candles in the right order. They don't listen to me."], DIGGER)
			quests.advance("order", 1)
		1:
			await narrate(["Whoever died first comes first. Read the stones."], DIGGER)
		2:
			await narrate(["Hear that? Nothing. Thank you.", "Take these. They were buried with me, and I never needed them."], DIGGER)
			quests.finish("order")
			await gift([[4, 2], [5, 1]])
		_:
			if player.scene_progression["crypt"] < 2 and not player.flags.get("crypt_b_done", false):
				await narrate(["The ones down the stairs were buried in the doorways. There wasn't any room left.", "They only sleep when a candle burns for them, and there aren't enough candles."], DIGGER)
				release()
				return
			await narrate(["Be careful further down. Someone shouts there all night." if player.scene_progression["crypt"] < 2 else "Even Roy is quiet now. Thank you."], DIGGER)
	release()
