extends StoryMap
class_name Skyway
## The way up to the last city: islands, and clouds that carry you. Every island has a vane. Turn it, and after a
## moment all clouds blow that way at once, until something stops them. Whoever ends up beside nothing falls,
## and climbs back up the chain. Then the clouds are back where they were, so nobody can get stuck.

const CITY := "res://Scenes/Story/lastcity.tscn"
## A letter is an island, a number a cloud. tools/sky_maps.py draws the map from this
const LAYOUT := [
	"...GG..",
	"aa.....",
	"...b...",
	"...1...",
	"...cc..",
	".......",
	"..d....",
	".......",
	"f...e..",
	".......",
	"..SS0..",
]
const CELL := Vector2(128, 108)
const EDGE := Vector2(48, 60)
const WAIT := 4.0
const WINDS := {"North": Vector2i.UP, "East": Vector2i.RIGHT, "South": Vector2i.DOWN, "West": Vector2i.LEFT}

var land := {}
var clouds: Array[Vector2i] = []
var _start: Array[Vector2i] = []
var _sprites: Array[Sprite2D] = []
var _walls := {}
var _vanes: Array[Sprite2D] = []
var _left := 0.0
var _wind := Vector2i.ZERO
## Where to climb back to after a fall
var _safe := Vector2i.ZERO


static func read() -> Dictionary:
	var out := {"land": {}, "clouds": []}
	for y in LAYOUT.size():
		for x in LAYOUT[y].length():
			var c: String = LAYOUT[y][x]
			if c.is_valid_int():
				out["clouds"].append(Vector2i(x, y))
			elif c != ".":
				out["land"][Vector2i(x, y)] = c
	return out

static func size() -> Vector2i:
	return Vector2i(LAYOUT[0].length(), LAYOUT.size())

static func middle(c: Vector2i) -> Vector2:
	return EDGE + (Vector2(c) + Vector2(0.5, 0.5)) * CELL

static func cell(at: Vector2) -> Vector2i:
	return Vector2i(((at + Vector2(0, 11) - EDGE) / CELL).floor())

## Where the clouds are once the wind has blown
static func blow(on: Dictionary, from: Array[Vector2i], dir: Vector2i) -> Array[Vector2i]:
	var order := range(from.size())
	order.sort_custom(func(a, b): return from[a].x * dir.x + from[a].y * dir.y > from[b].x * dir.x + from[b].y * dir.y)
	var to: Array[Vector2i] = from.duplicate()
	var there := {}
	for i in order:
		var at := from[i]
		while Rect2i(Vector2i.ZERO, size()).has_point(at + dir) and not on.has(at + dir) and not there.has(at + dir):
			at += dir
		to[i] = at
		there[at] = true
	return to

## Everything you can walk to from here
static func reach(on: Dictionary, now: Array[Vector2i], from: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = [from]
	var i := 0
	while i < out.size():
		for d in WINDS.values():
			var n: Vector2i = out[i] + d
			if (on.has(n) or n in now) and not n in out:
				out.append(n)
		i += 1
	return out

func _setup() -> void:
	player_body.disabled_spawn = true
	var map := read()
	land = map["land"]
	_start.assign(map["clouds"])
	clouds = _start.duplicate()
	for y in size().y:
		for x in size().x:
			var at := Vector2i(x, y)
			if not land.has(at):
				_walls[at] = _wall(middle(at))
	for i in clouds.size():
		var s := Sprite2D.new()
		s.texture = texture("sky_cloud")
		s.texture_filter = TEXTURE_FILTER_NEAREST
		s.position = middle(clouds[i])
		s.z_index = -5
		add_child(s)
		_sprites.append(s)
	_open()
	var seen := {}
	for at: Vector2i in land:
		if not seen.has(land[at]):
			seen[land[at]] = true
			_vane(middle(at) + Vector2(-34, -16))
	var south := middle(_of("S"))
	var north := middle(_of("G"))
	_safe = _of("S")
	add_interactable(south + Vector2(10, 22), "Climb down", func(): sceneManager.goto_scene(SHORE, CHAIN + Vector2(0, 26)), 28)
	add_exit($North, CITY, Vector2(0, 44))
	if sceneManager.last_scene == CITY and arrive_at == Vector2.INF:
		_safe = _of("G")
	if quests.stage("lamp") >= 2:
		add_interactable(south + Vector2(160, -8), "Chain", _ride.bind(north + Vector2(20, 10), "G"), 30)
		add_interactable(north + Vector2(160, 0), "Chain", _ride.bind(south + Vector2(20, 0), "S"), 30)
	chest("ChestSkyway", middle(_of("d")) + Vector2(26, -8), inv.item_id[4], 2)

## Where the chain hangs down on the shore
const CHAIN := Vector2(930, 150)

func _of(island: String) -> Vector2i:
	for at in land:
		if land[at] == island:
			return at
	return Vector2i.ZERO

func _wall(at: Vector2) -> CollisionShape2D:
	var b := StaticBody2D.new()
	var c := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = CELL
	c.shape = r
	b.add_child(c)
	b.position = at
	add_child(b)
	return c

## You can walk where there is a cloud, and nowhere else
func _open() -> void:
	for at in _walls:
		_walls[at].set_deferred("disabled", at in clouds)

func _vane(at: Vector2) -> void:
	var v := prop("sky_vane", at)
	var b := StaticBody2D.new()
	var c := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(20, 8)
	c.shape = r
	c.position = Vector2(0, 11)
	b.add_child(c)
	v.add_child(b)
	_vanes.append(v)
	add_interactable(at + Vector2(0, 10), "Turn the vane", _turn, 34)

func _enter() -> void:
	if quests.stage("lamp") >= 2 or player.flags.get("skyway_seen", false):
		return
	player.flags["skyway_seen"] = true
	freeze()
	await arrived()
	await narrate(["You climb until your arms hurt. Then there is something under your feet again."])
	await pan(middle(_of("c")), 1.4)
	await narrate(["Pieces of a road, with nothing in between. Only clouds."])
	await pan(Vector2.INF, 1.0)
	await narrate(["You put one foot on the cloud next to you. It holds."])
	release()

func _turn() -> void:
	if _left > 0:
		return
	var names := WINDS.keys()
	var i := await dialog.choose("", "The arrow shows where the clouds will go. Turn it to:", names + ["Leave it"])
	if i >= names.size():
		return
	_wind = WINDS[names[i]]
	_left = WAIT
	Sfx.play("lever")
	for v in _vanes:
		v.flip_h = _wind.x < 0
	dialog.toast("The wind turns to the %s. In a moment the clouds go." % names[i].to_lower())

func _physics_process(delta: float) -> void:
	for i in _sprites.size():
		_sprites[i].offset.y = sin(Time.get_ticks_msec() / 800.0 + i * 2.0) * 1.5
	if _left <= 0 or not player_body.can_move():
		return
	_left -= delta
	if _left <= 0:
		_gust()

func _gust() -> void:
	freeze()
	_left = 0.0
	Sfx.play("el_wind")
	_streaks()
	var here := cell(player_body.position)
	var on := clouds.find(here)
	if land.has(here):
		_safe = here
	else:
		for at in reach(land, clouds, here):
			if land.has(at):
				_safe = at
				break
	var to := blow(land, clouds, _wind)
	var longest := 0.0
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for i in clouds.size():
		var time := 0.25 * Vector2(to[i] - clouds[i]).length()
		longest = maxf(longest, time)
		if time > 0:
			t.tween_property(_sprites[i], "position", middle(to[i]), time)
			if i == on:
				player_body.carried = true
				t.tween_property(player_body, "position", player_body.position + middle(to[i]) - middle(clouds[i]), time)
	t.tween_interval(longest + 0.1)
	await t.finished
	player_body.carried = false
	clouds = to
	_open()
	await get_tree().physics_frame
	if on >= 0 and not reach(land, clouds, clouds[on]).any(func(at): return land.has(at)):
		await _fall()
	release()

func _fall() -> void:
	await narrate(["There is nothing here to step on. The cloud gets thinner and thinner."])
	Sfx.play("card_throw", 0, 0.6)
	player_body.carried = true
	var t := create_tween().set_parallel()
	t.tween_property(player_body, "position:y", player_body.position.y + 40, 0.45).set_ease(Tween.EASE_IN)
	t.tween_property(hero, "modulate:a", 0.0, 0.45)
	await t.finished
	await sceneManager.fade(1.0, 0.25)
	back()
	hero.modulate.a = 1.0
	await sceneManager.fade(0.0, 0.25)
	player_body.carried = false
	dialog.toast("You catch the chain and climb back up. The clouds are back too.")

## Everything as it was, and you on the last island you stood on
func back() -> void:
	clouds = _start.duplicate()
	for i in clouds.size():
		_sprites[i].position = middle(clouds[i])
	_open()
	player_body.position = middle(_safe) + Vector2(10, 10)
	camera.reset_smoothing()

## Once you have found the way yourself
func _ride(to: Vector2, island: String) -> void:
	freeze()
	await sceneManager.fade(1.0, 0.4)
	_safe = _of(island)
	back()
	player_body.position = to
	camera.reset_smoothing()
	await sceneManager.fade(0.0, 0.4)
	release()

func _streaks() -> void:
	var p := CPUParticles2D.new()
	p.amount = 40
	p.lifetime = 0.9
	p.one_shot = true
	p.explosiveness = 0.4
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(420, 260)
	p.direction = Vector2(_wind)
	p.spread = 3
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 300
	p.initial_velocity_max = 460
	p.scale_amount_max = 3
	p.color = Color(1, 1, 1, 0.6)
	p.position = player_body.position
	p.z_index = 40
	p.emitting = true
	add_child(p)
	p.create_tween().tween_callback(p.queue_free).set_delay(2.0)
