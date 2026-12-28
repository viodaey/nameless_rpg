extends StoryMap
class_name Halls
## The Hollow Mountain: what its three halls have in common. It is dark there. You carry a live coal from one
## bowl to the next. It burns down by walking, never by waiting, so nobody has to hurry.
## Every map has bowls (markers Bowl0, Bowl1...), and doors that open when the right ones burn.

## How far a coal gets you, in pixels
const RANGE := 480.0
## Drafts eat it this many times as fast
const DRAFT := 3.0
const FADING := 0.25
const MAPS: Array[String] = [GATE, MUSTER, BELLS]
const EMBER := Color("ff9a4a")
const DUSK := Color("8f9bc4")

## How far the coal in your hand still goes, 0 without one. Static, so that it is still there after a fight or in the next hall
static var coal := 0.0

var bowls: Array[Sprite2D] = []
var _bowl_spots: Array[Dictionary] = []
var _drafts: Array[Area2D] = []
var _open := {}
var _last := Vector2.INF
var _time := 0.0
var _light := PointLight2D.new()
var _ember := ColorRect.new()


func _setup() -> void:
	# whoever comes from outside, wakes up here or loads a game has empty hands
	if not sceneManager.last_scene in MAPS or arrive_at != Vector2.INF:
		coal = 0.0
	_light.texture = texture("light")
	player_body.add_child(_light)
	_ember.color = Color("ffd08a")
	_ember.size = Vector2(3, 3)
	_ember.mouse_filter = Control.MOUSE_FILTER_IGNORE
	player_body.add_child(_ember)
	for n in find_children("Draft*", "Area2D"):
		_drafts.append(n)
		Sfx.put("amb_wind", n, 220)
	while has_node("Bowl%d" % bowls.size()):
		_add_bowl(bowls.size())
	_halls()

## Override: doors, and what there is to see
func _halls() -> void:
	pass

func _enter() -> void:
	_last = player_body.position
	_show_coal()

func after_battle(result: String) -> void:
	super(result)
	if result == "lost":
		coal = 0.0

func here() -> String:
	return scene_file_path.get_file().get_basename()


# --- the bowls ---------------------------------------------------------------

## The first bowl of every hall always burns
func lit(i: int) -> bool:
	return i == 0 or int(player.flags.get("bowls_" + here(), 0)) >> i & 1 == 1

func _add_bowl(i: int) -> void:
	# the marker is where it stands, and everybody is 16 pixels above that
	var at: Vector2 = get_node("Bowl%d" % i).position + Vector2(0, -16)
	var s := prop("bowl_cold", at)
	var body := StaticBody2D.new()
	var c := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(20, 8)
	c.shape = r
	c.position = Vector2(0, 11)
	body.add_child(c)
	s.add_child(body)
	var light := PointLight2D.new()
	light.name = "Light"
	light.texture = texture("light")
	light.texture_scale = 3.4
	light.color = EMBER
	light.position = Vector2(0, -26)
	light.energy = 0.0
	s.add_child(light)
	bowls.append(s)
	_bowl_spots.append(add_interactable(at + Vector2(0, 8), "Look", _touch.bind(i), 36))
	if lit(i):
		_burn(i, 0.0)

func _burn(i: int, time := 0.8) -> void:
	bowls[i].texture = texture("bowl_fire")
	bowls[i].hframes = 4
	Sfx.put("amb_fire", bowls[i], 150)
	bowls[i].create_tween().tween_property(bowls[i].get_node("Light"), "energy", 1.0, time)

func _touch(i: int) -> void:
	if lit(i):
		if coal <= 0:
			take_coal()
	elif coal > 0:
		await _light_bowl(i)
	else:
		await narrate(["The bowl is cold. There is still something in it that would burn."])
		var who := Field.helper("burn")
		if who:
			Sfx.play("el_fire", -6, 1.2)
			await narrate(["%s breathes fire on it. It flares up, and goes out again. It needs a coal from a bowl that burns." % who.shown_name()])

func take_coal() -> void:
	coal = RANGE
	Sfx.play("el_fire", -8, 1.3)
	_show_coal()
	if int(player.flags.get("bowls_gate", 1)) == 1:
		dialog.toast("The coal lights your way. It burns down as you walk.")

func _light_bowl(i: int) -> void:
	player.flags["bowls_" + here()] = int(player.flags.get("bowls_" + here(), 1)) | 1 | 1 << i
	player.autosave_soon()
	coal = RANGE
	Sfx.play("el_fire", 0, 0.7)
	_burn(i)
	await _bowl_lit(i)

## Override: something happens because this bowl burns
func _bowl_lit(_i: int) -> void:
	pass


# --- the coal ----------------------------------------------------------------

func in_draft() -> bool:
	return _drafts.any(func(d): return d.overlaps_body(player_body))

func _physics_process(delta: float) -> void:
	_time += delta
	var step := player_body.position.distance_to(_last)
	_last = player_body.position
	# being put somewhere else is not walking
	if coal > 0 and step > 0 and step < 30 and player_body.can_move():
		coal = maxf(0, coal - step * (DRAFT if in_draft() else 1.0))
		if coal == 0:
			Sfx.play("el_wind", -8, 0.8)
			dialog.toast("The coal goes out.")
	for i in bowls.size():
		var spot := _bowl_spots[i]
		if lit(i):
			bowls[i].frame = (int(_time * 7) + i) % 4
			spot["prompt"] = "Take a coal"
			spot["radius"] = 0.0 if coal > 0 else 36.0
			if coal > 0 and player_body.position.distance_to(spot["pos"]) < 36.0:
				if coal < RANGE * 0.7:
					Sfx.play("el_fire", -14, 1.3)
				coal = RANGE
		else:
			spot["prompt"] = "Light it" if coal > 0 else "Look"
	_show_coal()

## Without a coal you still see the ground at your feet
func _show_coal() -> void:
	var share := coal / RANGE
	_ember.visible = coal > 0 and player_body.last_input != "up"
	_ember.position = Vector2(-8 if player_body.last_input == "left" else 5, 3)
	if coal <= 0:
		# a lantern moth shows you a bit more, but it lights no bowls
		var moth := Field.helper("light") != null
		_light.color = Color("d9c9a0") if moth else DUSK
		_light.texture_scale = 2.6 if moth else 1.6
		_light.energy = 0.6 if moth else 0.45
		return
	var restless := 0.22 if share < FADING or in_draft() else 0.05
	_light.color = EMBER
	_light.texture_scale = lerpf(1.6, 3.8, sqrt(share))
	_light.energy = 1.0 + sin(_time * 11.0) * restless * 0.6 + sin(_time * 23.0) * restless * 0.4

func _specks(color: Color, amount: int) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.amount = amount
	p.color = color
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	p.z_index = 40
	return p


# --- doors -------------------------------------------------------------------

## part: "Door" or "Side". leads to a scene, and "way" is where you stand when you come out of it.
## shut_text: what you see while it is shut
func add_door(part: String, scene: String, way: Vector2, is_open: bool, shut_text: String) -> void:
	_open[part] = is_open
	add_exit(get_node(part + "Area"), scene, way, "", func(): return _open[part] and not player_body.frozen)
	if is_open:
		door(part).texture = _opened(part)
		get_node(part + "Body").queue_free()
		_door_light(part, 0.0)
	else:
		if part == "Door":
			$DoorLight.energy = 0.3
		add_interactable(get_node(part + "Spot").position, "Look", func(): await narrate([shut_text]), 40)

func door(part: String) -> Sprite2D:
	return $Door if part == "Door" else $SideDoor

func _opened(part: String) -> Texture2D:
	return load(door(part).texture.resource_path.replace("_shut", "_open"))

func _door_light(part: String, time: float) -> void:
	if part == "Door":
		$DoorLight.create_tween().tween_property($DoorLight, "energy", 1.1, time)
		return
	var light := PointLight2D.new()
	light.texture = texture("light")
	light.texture_scale = 1.8
	light.color = Color("ffc27a")
	light.energy = 0.0
	light.position = get_node(part + "Spot").position
	add_child(light)
	light.create_tween().tween_property(light, "energy", 0.7, time)

## The two halves grind apart. You can only watch
func open_door(part: String, time := 3.5) -> void:
	freeze()
	var d := door(part)
	var great := part == "Door"
	await pan(get_node(part + "Spot").position + Vector2(0, -60 if great else -20), 1.4)
	if great:
		zoom(0.86, time)
	Sfx.play("lever", 0, 0.5)
	shake(2.0, 0.4)
	await pause(0.9)
	var dust := _specks(Color(0.62, 0.56, 0.5, 0.8), 70 if great else 25)
	dust.emission_rect_extents = Vector2(d.texture.get_width() * 0.5, 4)
	dust.position = d.position + d.get_rect().position + Vector2(d.get_rect().size.x * 0.5, 0)
	dust.gravity = Vector2(0, 160)
	dust.lifetime = 1.3
	add_child(dust)
	_door_light(part, time)
	var gap := _gap(part)
	var t := create_tween()
	t.tween_method(func(share: float): _widen(gap, share), 0.0, 1.0, time).set_trans(Tween.TRANS_SINE)
	shake(5.0 if great else 2.0, time)
	while t.is_running():
		Sfx.play("stomp", 0 if great else -8, 0.5)
		await pause(0.45)
	Sfx.play("hit_big", 0, 0.5)
	shake(7.0 if great else 3.0, 0.6)
	d.texture = _opened(part)
	gap.queue_free()
	dust.emitting = false
	get_node(part + "Body").queue_free()
	_remove_interactable(get_node(part + "Spot").position)
	_open[part] = true
	refresh_music()
	await pause(1.0)
	if great:
		zoom(1.0, 1.0)

## What is behind the door, seen through a gap that gets wider
func _gap(part: String) -> Sprite2D:
	var d := door(part)
	var s := Sprite2D.new()
	s.texture = _opened(part)
	s.texture_filter = TEXTURE_FILTER_NEAREST
	s.centered = false
	s.offset = d.get_rect().position
	s.region_enabled = true
	d.add_child(s)
	s.set_meta("left", s.offset.x)
	_widen(s, 0.0)
	return s

func _widen(s: Sprite2D, share: float) -> void:
	var size := s.texture.get_size()
	var wide := roundf(size.x * share * 0.5) * 2.0
	s.visible = wide > 0
	s.region_rect = Rect2((size.x - wide) * 0.5, 0, wide, size.y)
	s.offset.x = s.get_meta("left") + (size.x - wide) * 0.5

## Back to the player after something big
func let_go() -> void:
	await pan(Vector2.INF, 1.0)
	release()

func look_here(marker: String, lines: Array, radius := 44.0) -> void:
	add_interactable(get_node(marker).position, "Look", func(): await narrate(lines), radius)

## Like every other chest, but its flag belongs to the halls
func hall_chest(marker: String, flag: String, contents: item, amount: int) -> void:
	var c: Node2D = get_node(marker)
	if player.flags.get(flag, false):
		c.modulate = Color(0.55, 0.55, 0.55)
		return
	add_interactable(c.position, "Open", func():
		player.flags[flag] = true
		c.modulate = Color(0.55, 0.55, 0.55)
		_remove_interactable(c.position)
		Sfx.play("chest")
		await gift([[inv.item_id.find(contents), amount]]))
