extends StoryMap
## On the way down, the second part: a burned town, and a voice in every chimney. All but one are the Caller.
## It can sound like anybody, but it always wants the same thing: that you come. Go where nobody asks you to.

const PATHS := ["Left", "Up", "Right", "Down"]
const START := Vector2(480, 640)

var _labels: Array[Label] = []
var _moving := false


func _setup() -> void:
	player_body.disabled_spawn = true
	for p in PATHS:
		var area: Area2D = get_node(p + "Area")
		area.body_entered.connect(func(body):
			if body == player_body and not _moving and not sceneManager.busy and not dialog.is_open and not player_body.frozen:
				_go(p))
		var l := Label.new()
		l.scale = Vector2(0.5, 0.5)
		l.size = Vector2(420, 60)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		l.material = CanvasItemMaterial.new()
		l.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		l.z_index = 60
		l.add_theme_font_size_override("font_size", 24)
		l.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.08))
		l.add_theme_constant_override("outline_size", 10)
		add_child(l)
		_labels.append(l)
	chest("ChestTown", $ChestA.position, inv.item_id[3], 3)
	if sceneManager.last_scene == BELOW and arrive_at == Vector2.INF:
		player_body.position = Vector2(480, 70)
	_show_voices()

func music_now() -> String:
	return "" if Tonight.now() else "deadland"

func round_now() -> int:
	return int(player.flags.get("voices", 0)) if Tonight.now() else rounds().size()

## For every round: what you hear at the left, up, right and down, and which one is right.
## The way you came from is "Down". Nobody calls you there, until the last round
func rounds() -> Array:
	var murr: Array = ["Murr", "You can still turn around. I wouldn't think less of you."]
	if player.flags.get("murr_dead", false):
		murr = ["Roy", "You don't owe me anything, you know."]
	return [
		{"says": [["Hanne", "There you are! Come in, supper is on the table."], ["Joris", "This way, quick. Get in the boat, I'll take you home."],
			["Hanne", "Did you eat something today? Mind your step."], []], "right": "Right"},
		{"says": [murr, ["Azuur", "Over here. That is an order."], ["Little Pixie", "I know the way! Follow me!"], []], "right": "Left"},
		{"says": [["Wenna", "I'm so cold. Will you hold my hand?"], ["", "*a small bell rings*"], ["Roy", "I've found her! Hurry!"], []], "right": "Up"},
		{"says": [["Your own voice", "It's this way."], ["Your own voice", "It's this way."], ["Your own voice", "It's this way."],
			["", "*somebody hums four notes, behind you*"]], "right": "Down"},
	]

func _show_voices() -> void:
	var n := round_now()
	var says: Array = rounds()[n]["says"] if n < rounds().size() else [[], [], [], []]
	for i in 4:
		var l := _labels[i]
		l.text = "" if says[i].is_empty() else says[i][1] if says[i][0] == "" else "%s:\n\"%s\"" % says[i]
		l.modulate = Color("ffd9b0") if not says[i].is_empty() and says[i][0] != "" else Color("cfe0ff")
		var at: Vector2 = get_node("Chimney" + PATHS[i]).position
		# under the mouth of the chimney, and the one behind you on the path
		l.position = at + Vector2(-105, 20) if i != 3 else Vector2(375, 560)
		get_node("Light" + PATHS[i]).energy = 0.9 if not says[i].is_empty() else 0.15

func _process(_delta: float) -> void:
	for i in 4:
		var d: float = player_body.position.distance_to(get_node("Chimney" + PATHS[i]).position)
		_labels[i].self_modulate.a = 1.0 - smoothstep(320.0, 400.0, d)

func _enter() -> void:
	if not Tonight.now() or player.flags.get("town_seen", false):
		return
	player.flags["town_seen"] = true
	freeze()
	await arrived()
	await narrate(["A town. It must have stood right on the crack when the world broke.", "Only the chimneys are left. They are talking."])
	await narrate(["I know that trick. It can sound like anyone you like. But it's still the same thing, and it only ever wants one thing from you.", "So listen to what they WANT."], "Roy's skull")
	await narrate(["You have him under your arm. Joris thought you could use the company."])
	release()

func _go(p: String) -> void:
	_moving = true
	var n := round_now()
	if n >= rounds().size():
		await _through(p)
	elif p == rounds()[n]["right"]:
		await _right(n)
	elif p == "Down":
		sceneManager.goto_scene(SKYFALL)
		return
	else:
		await _wrong(p)
	_moving = false

## It is quiet: up is the way on, down is the way back
func _through(p: String) -> void:
	match p:
		"Up": sceneManager.goto_scene(BELOW)
		"Down": sceneManager.goto_scene(SKYFALL)
		_:
			await _step_back(p)
			await narrate(["Only ash that way."])

func _step_back(p: String) -> void:
	player_body.position += {"Left": Vector2(30, 0), "Right": Vector2(-30, 0), "Up": Vector2(0, 30), "Down": Vector2(0, -30)}[p]

func _right(n: int) -> void:
	freeze()
	Sfx.play("bell", -10, 1.8)
	await sceneManager.fade(1.0, 0.5)
	player.flags["voices"] = n + 1
	player.autosave_soon()
	var last := n + 1 >= rounds().size()
	player_body.position = START
	look("up")
	camera.reset_smoothing()
	_show_voices()
	await sceneManager.fade(0.0, 0.5)
	if last:
		await narrate(["The same square again. But every chimney is silent, and to the north you see light."])
	elif n == 0:
		await narrate(["The same square. Or one that looks just like it. The voices are different."])
	elif n == 2 and player.flags.has("hands_together"):
		# what you did with their hands, in Whose Bones
		await narrate(["That wasn't Wenna. She doesn't have to ask for my hand. You left it with her."] if player.flags["hands_together"]
				else ["That wasn't Wenna. I asked her about that hand myself. She would have answered me first."], "Roy's skull")
	release()

func _wrong(p: String) -> void:
	freeze()
	var i := PATHS.find(p)
	await narrate(["You follow the voice. There is nobody there, only a hearth, and it burns."])
	Sfx.play("call")
	shake(4.0, 0.6)
	await narrate(["Good. Come."], rounds()[round_now()]["says"][i][0])
	player_body.position = START
	player_body.frozen = false
	fight_then({"enemies": ["cinderwraith", "cinderwraith", "cinderwraith"], "lvl": Areas.STORY["voices"], "catch": false}, _again, _again)

func _again() -> void:
	await arrived()
	dialog.toast("Back in the square. The Caller always wants you to come")
