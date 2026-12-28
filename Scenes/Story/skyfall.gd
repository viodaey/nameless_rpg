extends StoryMap
## On the way down, the first part: what is left of the cities that Azuur dropped on the fire.
## The call comes up in waves and pulls you to the edge. Near a wind bell that has been rung it can't reach you.
## When all six bells ring, it is quiet here for good.

const BELL_NAMES := 6
## How far a bell protects, in pixels
const REACH := 96.0
const CALM := 5.0
const WARNING := 1.3
const PULL := 1.9
const FORCE := 118.0
const FLOCK := ["birdman_Evo2", "birdman_evo3", "birdman_Evo2"]

## Seconds until the next call, or how far we are in one
var _time := 2.0
enum { QUIET, WARNED, CALLING }
var _state := QUIET
var _bells: Array[Sprite2D] = []
var _pit: Image
var _azuur: AnimatedSprite2D
var _flock: Array[AnimatedSprite2D] = []
var _falling := false


func _setup() -> void:
	_pit = texture("skyfall_pit").get_image()
	if _pit.is_compressed():
		_pit.decompress()
	player_body.disabled_spawn = true
	add_exit($Up, RIVER, Vector2(46, 0))
	add_exit($Down, UNDERTOWN, Vector2(0, -44), "", _way_down)
	for i in BELL_NAMES:
		_add_bell(i)
	add_interactable($Slab.position, "Look", func(): await narrate(["A slab of marble with a list of names. Next to the last one it says: \"Everybody is out. Let go.\""]), 40)
	chest("ChestSky", $ChestA.position, inv.item_id[4], 2)
	if Tonight.now():
		_azuur = actor("azuur", $Azuur.position, true)
		add_interactable($Azuur.position + Vector2(0, 6), "Talk", _talk, 40)
		if player.flags.get("sky_seen", false) and not player.flags.get("sky_flock", false):
			_add_flock()
	if sceneManager.last_scene == UNDERTOWN and arrive_at == Vector2.INF:
		player_body.position = $Down.position + Vector2(0, -50)

func _enter() -> void:
	if not Tonight.now() or player.flags.get("sky_seen", false):
		return
	player.flags["sky_seen"] = true
	freeze()
	await arrived()
	await narrate(["Stairs, and more stairs. Then they stop, and you stand on a street."])
	await pan($Bell2.position, 2.2)
	await narrate(["Towers lie on their sides, all the way down."])
	await pan(Vector2.INF, 1.0)
	look_at_point(_azuur.position)
	await narrate(["This was Highwater. I lived behind that blue roof.", "I gave the order to drop it. I never went to look."], "Azuur")
	_add_flock()
	await _call_now()
	await narrate(["You feel your feet move. It pulls you towards the edge."])
	await narrate(["That's the call. We always hung bells for the wind. It hates them.", "Ring one and stay close to it. There are six. If they all ring, it's quiet here."], "Azuur")
	release()
	_time = CALM

func rung() -> int:
	return int(player.flags.get("sky_bells", 0))

func count() -> int:
	return range(BELL_NAMES).filter(func(i): return rung() >> i & 1).size()

func quiet() -> bool:
	return count() == BELL_NAMES or not Tonight.now()

func _way_down() -> bool:
	if player_body.frozen:
		return false
	if quiet():
		return true
	player_body.position.y -= 26
	narrate(["The voice is too strong here. You would only be walking towards it.", "%d of the 6 bells ring." % count()])
	return false

func _talk() -> void:
	if quiet():
		await narrate(["Listen to that. That's what a windy day sounded like.", "Go on. I'll fly down along the wall."], "Azuur")
	else:
		await narrate(["Go from bell to bell. When it starts to hum, stand still next to one, or walk uphill.", "%d of the 6 ring." % count()], "Azuur")


# --- the bells ---------------------------------------------------------------

func _add_bell(i: int) -> void:
	var at: Vector2 = get_node("Bell%d" % i).position + Vector2(0, -16)
	var s := prop("sky_bell", at)
	var body := StaticBody2D.new()
	var c := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(12, 8)
	c.shape = r
	c.position = Vector2(-10, 11)
	body.add_child(c)
	s.add_child(body)
	_bells.append(s)
	if quiet() or rung() >> i & 1:
		_shine(i)
	else:
		add_interactable(at + Vector2(0, 8), "Ring", _ring.bind(i), 36)

## A ring on the floor shows how far it reaches
func _shine(i: int) -> void:
	var s := _bells[i]
	s.texture = texture("sky_bell_on")
	var l := PointLight2D.new()
	l.texture = texture("light")
	l.texture_scale = 2.0
	l.color = Color("ffe3a0")
	l.energy = 0.8
	l.position = Vector2(0, -8)
	s.add_child(l)
	if quiet() and not Tonight.now():
		return
	var ring := Line2D.new()
	ring.width = 1.5
	ring.default_color = Color(1, 0.88, 0.55, 0.55)
	ring.closed = true
	for k in 48:
		ring.add_point(Vector2.from_angle(k * TAU / 48) * REACH * Vector2(1, 1))
	ring.position = s.position + Vector2(0, 8)
	ring.z_index = -4
	add_child(ring)
	var t := ring.create_tween().set_loops()
	t.tween_property(ring, "modulate:a", 0.4, 0.9)
	t.tween_property(ring, "modulate:a", 1.0, 0.9)

func _ring(i: int) -> void:
	player.flags["sky_bells"] = rung() | 1 << i
	player.autosave_soon()
	_remove_interactable(_bells[i].position + Vector2(0, 8))
	Sfx.play("bell", 0, 1.5 + 0.12 * i)
	_shine(i)
	if count() < BELL_NAMES:
		dialog.toast("%d of 6 bells ring" % count())
		return
	freeze()
	AudioPlayer.calling = 0.0
	_state = QUIET
	for k in BELL_NAMES:
		await pause(0.25)
		Sfx.play("bell", -4, 1.5 + 0.12 * k)
	await narrate(["All six bells ring. The voice breaks off in the middle of a word."])
	release()

func safe() -> bool:
	var feet := player_body.position + Vector2(0, 8)
	for i in BELL_NAMES:
		if rung() >> i & 1 and feet.distance_to(_bells[i].position + Vector2(0, 8)) < REACH:
			return true
	return false


# --- the call ----------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if quiet() or _falling:
		return
	_meet_flock()
	if not player_body.can_move():
		return
	_time -= delta
	match _state:
		QUIET:
			if _time <= 0:
				_state = WARNED
				_time = WARNING
				Sfx.play("el_wind", -6, 0.6)
				_word("...")
		WARNED:
			AudioPlayer.calling = move_toward(AudioPlayer.calling, 0.7, delta)
			if _time <= 0:
				_state = CALLING
				_time = PULL
				Sfx.play("call")
				_word("COME")
				shake(2.0, 0.5)
		CALLING:
			AudioPlayer.calling = 1.0
			if safe():
				player_body.modulate = Color(1.15, 1.1, 0.9)
			else:
				_pull(delta)
			if _time <= 0:
				_state = QUIET
				_time = CALM
				player_body.modulate = Color.WHITE
				create_tween().tween_property(AudioPlayer, "calling", 0.0, 0.6)

func over_pit(at: Vector2) -> bool:
	var p := Vector2i(at / 4.0)
	return Rect2i(Vector2i.ZERO, _pit.get_size()).has_point(p) and _pit.get_pixelv(p).r > 0.5

func _pull(delta: float) -> void:
	player_body.move_and_collide(Vector2(0, FORCE * delta))
	if over_pit(player_body.position + Vector2(0, 24)):
		_fall()

func _fall() -> void:
	_falling = true
	player_body.carried = true
	freeze()
	Sfx.play("card_throw", 0, 0.6)
	var t := create_tween().set_parallel()
	t.tween_property(player_body, "position:y", player_body.position.y + 40, 0.45).set_ease(Tween.EASE_IN)
	t.tween_property(hero, "modulate:a", 0.0, 0.45)
	await t.finished
	await sceneManager.fade(1.0, 0.25)
	# back to the last bell that rings, or to the start
	var last := -1
	for i in BELL_NAMES:
		if rung() >> i & 1:
			last = i
	player_body.position = _bells[last].position + Vector2(24, 6) if last >= 0 else Vector2(130, 220)
	hero.modulate.a = 1.0
	player_body.modulate = Color.WHITE
	camera.reset_smoothing()
	_state = QUIET
	_time = CALM
	AudioPlayer.calling = 0.0
	await sceneManager.fade(0.0, 0.25)
	dialog.toast("You catch a ledge and climb back up")
	_falling = false
	player_body.carried = false
	release()

## A word that floats up from below
func _word(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.material = CanvasItemMaterial.new()
	l.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	l.scale = Vector2(0.5, 0.5)
	l.z_index = 60
	l.add_theme_font_size_override("font_size", 44)
	l.add_theme_color_override("font_color", Color("ff9d6b"))
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.08))
	l.add_theme_constant_override("outline_size", 12)
	l.position = player_body.position + Vector2(-32, 50)
	add_child(l)
	var t := l.create_tween()
	t.tween_property(l, "position:y", l.position.y - 26, 1.4)
	t.parallel().tween_property(l, "modulate:a", 0.0, 1.4).set_ease(Tween.EASE_IN)
	t.tween_callback(l.queue_free)

## The first time, during the scene
func _call_now() -> void:
	Sfx.play("call")
	_word("COME")
	AudioPlayer.calling = 1.0
	shake(3.0, 0.8)
	player_body.carried = true
	var t := create_tween()
	t.tween_property(player_body, "position:y", player_body.position.y + 26, 1.0)
	await t.finished
	player_body.carried = false
	create_tween().tween_property(AudioPlayer, "calling", 0.0, 0.8)


# --- the ones who listened ---------------------------------------------------

func _add_flock() -> void:
	for i in 3:
		var f := actor(FLOCK[i], $Flock.position + Vector2(-34 + i * 34, 8 * (i % 2)), true, false)
		f.modulate = Color(0.75, 0.7, 0.95)
		_flock.append(f)

func _meet_flock() -> void:
	if _flock.is_empty() or not player_body.can_move() or player_body.position.distance_to($Flock.position) > 74:
		return
	freeze()
	AudioPlayer.calling = 0.0
	look_at_point($Flock.position)
	await narrate(["Three of Azuur's flock stand at the edge. They must have flown here in the dark.", "You touch one of them on the shoulder. All three turn around at once."])
	await narrate(["Come."], "The flock")
	player_body.frozen = false
	fight_then({"enemies": FLOCK, "lvl": Areas.STORY["flock"], "catch": false}, _awake, func(): _time = CALM)

func _awake() -> void:
	player.flags["sky_flock"] = true
	freeze()
	await arrived()
	for f in _flock:
		f.modulate = Color.WHITE
	await narrate(["Where... why are my feet wet?", "I heard my mother. She's upstairs, asleep. I KNOW she's asleep."], "The flock")
	for f in _flock:
		create_tween().tween_property(f, "position", f.position + Vector2(randf_range(-60, 60), -420), 1.6).set_ease(Tween.EASE_IN)
	await pause(1.6)
	for f in _flock:
		f.queue_free()
	_flock.clear()
	_time = CALM
	release()
