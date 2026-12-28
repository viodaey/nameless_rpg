extends StoryMap
## On the way down, the second part: a burned town, and a voice in every chimney. All but one are the Caller.
## It can sound like anybody, but it always wants the same thing: that you come. Go where nobody asks you to.

const PATHS := ["Left", "Up", "Right", "Down"]
const START := Vector2(480, 640)
## The one chimney that never says anything
const SILENT := Vector2(640, 504)
const SKULL := "Roy's skull"

var _labels: Array[Label] = []
var _moving := false
## While you see what the square was like once
var _then := false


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
	_cold_light(SILENT + Vector2(0, 6))
	add_interactable(SILENT + Vector2(0, 26), "Look", _silent, 34)
	mark(SILENT + Vector2(0, -44), func(): return not _then and Tonight.now() and _all_quiet() and not player.flags.get("chimney_seen", false))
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
		"Up":
			if Tonight.now() and not player.flags.get("chimney_seen", false):
				await _turn_back()
			else:
				sceneManager.goto_scene(BELOW)
		"Down": sceneManager.goto_scene(SKYFALL)
		_:
			await _step_back(p)
			await narrate(["Only ash that way."])

func _all_quiet() -> bool:
	return round_now() >= rounds().size()


# --- the one that says nothing -----------------------------------------------

func _cold_light(at: Vector2) -> void:
	var l := PointLight2D.new()
	l.texture = texture("light")
	l.position = at
	l.color = Color("9fc4ff")
	l.energy = 0.55
	l.texture_scale = 0.7
	add_child(l)

func _silent() -> void:
	if player.flags.get("chimney_seen", false):
		await narrate(["The poker hangs on its hook. The chimney says nothing."])
		return
	if not _all_quiet():
		await narrate(["This one says nothing."])
		return
	freeze()
	await _long_ago()
	release()

## He can't walk past it
func _turn_back() -> void:
	freeze()
	await narrate(["You are almost at the light. Then you turn around. You don't know why."])
	await sceneManager.fade(1.0, 0.6)
	player_body.position = SILENT + Vector2(0, 40)
	look("up")
	camera.reset_smoothing()
	await sceneManager.fade(0.0, 0.8)
	await _long_ago()
	release()

func _long_ago() -> void:
	look_at_point(SILENT)
	await narrate(["The fire in this hearth went out a long time ago. The ash is cold.", "There is an empty hook beside it."])
	await dialog.choose("", "", ["Hang the poker on it"])
	Sfx.play("bell", -14, 2.2)
	await narrate(["It fits."])
	await _winter()
	player.flags["chimney_seen"] = true
	player.autosave_soon()
	await narrate(["The square is empty again. You have snow on your boots. It melts."])
	await narrate(["You went very quiet.", "...I won't ask."], SKULL)
	await dialog.choose("", "The poker hangs on its hook.", ["Leave it there"])

## What the square was like once. Nobody says whose memory this is
func _winter() -> void:
	var gone: Array = find_children("*", "Sprite2D", false, false) + find_children("*", "PointLight2D", false, false) \
			+ find_children("*", "CPUParticles2D", false, false) + find_children("*", "Label", false, false)
	gone = gone.filter(func(n): return n.visible and n.name != "Background")
	var dark: CanvasModulate = find_children("*", "CanvasModulate", false, false)[0]
	var before := dark.color
	await sceneManager.fade(1.0, 1.2)
	_then = true
	for n in gone:
		n.hide()
	player_body.hide()
	var then := Node2D.new()
	then.y_sort_enabled = true
	then.z_index = 1
	add_child(then)
	var snow := Sprite2D.new()
	snow.texture = texture("undertown_then")
	snow.texture_filter = TEXTURE_FILTER_NEAREST
	snow.centered = false
	snow.z_index = -1
	then.add_child(snow)
	for h in [["house", 640, 520], ["shack", 300, 300], ["shack", 660, 290], ["house", 330, 512], ["shack", 420, 226]]:
		_put(then, "town_snow_" + h[0], Vector2(h[1], h[2]))
	var flakes := _snowfall()
	then.add_child(flakes)
	dark.color = Color(0.74, 0.8, 1.0)
	var fire := PointLight2D.new()
	fire.texture = texture("light")
	fire.color = Color("ff9a5a")
	fire.energy = 0.9
	fire.texture_scale = 0.6
	var man := _put(then, "town_man2", Vector2(480, 690))
	fire.position = Vector2(0, -14)
	man.add_child(fire)
	var flame := Sprite2D.new()
	flame.texture = texture("town_hearth_fire")
	flame.hframes = 4
	flame.scale = Vector2(0.6, 0.6)
	flame.position = Vector2(-10, -1)
	flame.texture_filter = TEXTURE_FILTER_NEAREST
	flame.create_tween().set_loops().tween_property(flame, "frame", 3, 0.5).from(0)
	man.add_child(flame)
	camera.position = Vector2(520, 560) - player_body.position
	camera.reset_smoothing()
	await sceneManager.fade(0.0, 1.6)

	await narrate(["Snow. A man comes up the road, with a small fire in his hands."])
	await _step(man, Vector2(500, 580), 3.0)
	var old := _put(then, "town_old", Vector2(600, 548))
	var woman := _put(then, "town_woman", Vector2(560, 540), true)
	await narrate(["You're back! We thought..."], "Woman")
	await narrate(["What is it burning on?"], "Old man")
	await narrate(["Nothing."], "Man")
	await _step(man, Vector2(638, 546), 2.2)
	man.hide()
	var warm := fire.duplicate()
	warm.position = Vector2(640, 490)
	warm.texture_scale = 1.3
	then.add_child(warm)
	Sfx.play("el_fire", -10)
	await pause(0.8)
	await narrate(["The house lights up from inside. Somebody is laughing. Somebody is crying."])
	man.show()
	man.flip_h = false
	flame.position.x = -10
	await narrate(["He comes out again. He has taken the poker from the hook, and carries a coal in front of him."])
	await narrate(["Where are you going? You've only just come home!"], "Woman")
	await narrate(["To the next town. They're cold as well."], "Man")
	pan(Vector2(400, 420), 3.0)
	await _step(man, Vector2(500, 440), 1.8)
	await _step(man, Vector2(250, 400), 3.0)
	await pause(0.8)
	await narrate(["At the end of the road he looks back."])
	var girl := _put(then, "town_girl", Vector2(520, 556), true)
	pan(Vector2(560, 500), 2.0)
	for p in [old, woman, girl]:
		p.flip_h = false
	warm.energy = 1.5
	await pause(1.6)
	await narrate(["Lovely evening. Come and sit."], "Woman")
	await narrate(["Lovely evening. Come and sit."], "Everyone")
	AudioPlayer.calling = 0.6
	await pan(Vector2(250, 400), 2.0)
	AudioPlayer.calling = 0.0
	await pause(0.6)
	await narrate(["He puts the fire down in the snow, and it goes out."])
	fire.hide()
	flame.hide()
	await pause(0.8)
	await narrate(["He doesn't go back."])
	await _step(man, Vector2(60, 400), 3.0)

	await sceneManager.fade(1.0, 1.2)
	then.queue_free()
	_then = false
	for n in gone:
		n.show()
	player_body.show()
	dark.color = before
	camera.position = Vector2.ZERO
	camera.reset_smoothing()
	await sceneManager.fade(0.0, 1.2)

## at: where the feet are
func _put(parent: Node2D, file: String, at: Vector2, right := false) -> Sprite2D:
	var s := prop(file, at - Vector2(0, 16))
	s.reparent(parent)
	s.flip_h = right
	return s

## The townspeople have only one picture: they bob a little while they walk
func _step(who: Sprite2D, feet: Vector2, time: float) -> void:
	var to := feet - Vector2(0, 16)
	who.flip_h = to.x > who.position.x
	for held in who.find_children("*", "Sprite2D", false, false):
		held.position.x = 10 if who.flip_h else -10
	var base := who.offset.y
	var bob := who.create_tween().set_loops()
	bob.tween_property(who, "offset:y", base - 1.5, 0.14)
	bob.tween_property(who, "offset:y", base, 0.14)
	await create_tween().tween_property(who, "position", to, time).finished
	bob.kill()
	who.offset.y = base

func _snowfall() -> CPUParticles2D:
	var f := CPUParticles2D.new()
	f.position = Vector2(480, 60)
	f.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	f.emission_rect_extents = Vector2(560, 20)
	f.amount = 260
	f.lifetime = 9.0
	f.preprocess = 9.0
	f.direction = Vector2(-0.3, 1)
	f.spread = 12
	f.gravity = Vector2.ZERO
	f.initial_velocity_min = 60
	f.initial_velocity_max = 95
	f.scale_amount_min = 1.0
	f.scale_amount_max = 2.0
	f.color = Color(1, 1, 1, 0.85)
	f.z_index = 50
	return f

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
		if not player.flags.get("chimney_seen", false):
			await narrate(["One of them hasn't said a word all this time."])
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
