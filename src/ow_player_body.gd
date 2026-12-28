extends CharacterBody2D
## The hero on the map: walking, talking to things, and spawning monsters.

const NPC := preload("res://Global/globalNPC.tscn")
const MAX_SPAWNS := 6
## Only while testing: hold Shift to run
const TEST_RUN := 3.0
const FRAMES := preload("res://textures/player/hero_map_frames.tres")

@export var speed := 70
@onready var _animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var map: MapScene = get_parent()

var last_input := "right"
var moved := 0.0
var _to_step := 0.1
var move_dice := randf_range(30, 100)
var disabled_spawn := false
## Set during cutscenes
var frozen := false
var _grace := 0.0
var _prompt := Label.new()
var _near := {}
## Where he was a moment ago, to see when a scene makes him walk
var _was := Vector2.INF
## A scene drags him along or lets him fall: no walking then
var carried := false


func _ready() -> void:
	_animated_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# every map uses the same hero
	_animated_sprite.sprite_frames = FRAMES
	_animated_sprite.scale = Vector2.ONE
	# the order of the map decides who is in front
	_animated_sprite.z_index = 0
	_animated_sprite.position = Vector2(0, -2)
	_animated_sprite.play("idle " + last_input)
	_prompt.z_index = 100
	_prompt.top_level = true
	_prompt.visible = false
	_prompt.scale = Vector2(0.5, 0.5)
	_prompt.add_theme_font_size_override("font_size", 22)
	_prompt.add_theme_constant_override("outline_size", 8)
	_prompt.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.08))
	add_child(_prompt)

func can_move() -> bool:
	return not (frozen or dialog.is_open or sceneManager.busy or Lute.playing)

## A few seconds in which monsters leave you alone
func grace(seconds: float) -> void:
	_grace = seconds

func is_safe() -> bool:
	return _grace > 0 or not can_move()

func facing() -> Vector2:
	return {"up": Vector2.UP, "down": Vector2.DOWN, "left": Vector2.LEFT, "right": Vector2.RIGHT}[last_input]

func _physics_process(delta: float) -> void:
	_grace = maxf(0, _grace - delta)
	modulate.a = 0.6 if _grace > 0 and fmod(_grace, 0.3) < 0.15 else 1.0
	_near = map.nearest_interactable(position) if can_move() else {}
	_prompt.visible = not _near.is_empty()
	if _prompt.visible:
		_prompt.text = "[E] " + _near["prompt"]
		_prompt.global_position = _near["pos"] + Vector2(-_prompt.size.x * 0.25, -48)

	var dir := Input.get_vector("left", "right", "up", "down") if can_move() else Vector2.ZERO
	var pace := TEST_RUN if OS.is_debug_build() and Input.is_physical_key_pressed(KEY_SHIFT) else 1.0
	velocity = dir * speed * pace
	_animated_sprite.speed_scale = minf(pace, 2.0)
	var led := position - _was
	_was = position
	if frozen and visible and not sceneManager.busy and led.length() > 0.2 and led.length() < 12.0 and not carried:
		# a scene moves him: then his legs have to move as well
		_animated_sprite.speed_scale = clampf(led.length() / delta / speed, 0.7, 2.0)
		_face(led)
		_animated_sprite.play("move " + last_input)
		_footstep(delta)
		return
	if dir == Vector2.ZERO:
		_animated_sprite.play("idle " + last_input)
		return
	# keep facing the same way while that key is still part of the movement
	_face(dir)
	_animated_sprite.play("move " + last_input)
	move_and_slide()
	for i in get_slide_collision_count():
		var other := get_slide_collision(i).get_collider()
		if other and other.has_method("initiate_battle"):
			other.initiate_battle()
			return
	_footstep(delta)
	moved += delta * 6
	if moved > move_dice and not disabled_spawn:
		moved = 0
		move_dice = randf_range(25, 60)
		for i in randi_range(1, 2):
			_spawn_npc()

func _face(dir: Vector2) -> void:
	if dir.normalized().dot(facing()) >= 0.5:
		return
	if absf(dir.x) > absf(dir.y):
		last_input = "right" if dir.x > 0 else "left"
	else:
		last_input = "down" if dir.y > 0 else "up"

func _footstep(delta: float) -> void:
	_to_step -= delta
	if _to_step <= 0:
		_to_step = 0.33
		Sfx.step()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and not _near.is_empty() and can_move():
		get_viewport().set_input_as_handled()
		_near["action"].call()

func _spawn_npc() -> void:
	if get_tree().get_nodes_in_group("spawned_npc").size() >= MAX_SPAWNS:
		return
	for attempt in 8:
		var spot := position + Vector2.from_angle(randf() * TAU) * randf_range(map.min_spawn_range, map.max_spawn_range)
		if map.bounds().grow(-24).has_point(spot) and _is_free(spot):
			var kind := Areas.pick(map.zone(spot))
			if kind == null:
				return
			var npc := NPC.instantiate()
			npc.enemy = kind
			npc.position = spot
			map.add_child(npc)
			return

func _is_free(spot: Vector2) -> bool:
	var q := PhysicsShapeQueryParameters2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 14
	q.shape = circle
	q.transform = Transform2D(0, map.to_global(spot))
	return get_world_2d().direct_space_state.intersect_shape(q, 1).is_empty()
