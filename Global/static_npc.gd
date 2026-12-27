extends CharacterBody2D
## A monster on the map. Used for the ones placed by hand (Ents in the forest)
## and, through npc_1.gd, for the ones that spawn while you walk.

@export var enemy: Enemy
@export var detection_range: float = 140
@export var activation_chance: int = 100
@export var speed: float = 30

@onready var _animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var _map: MapScene = get_parent()
@onready var _player_body: CharacterBody2D = _map.get_node("Player")

enum State { IDLE, WAKING, CHASING }
## How long it looks up before it comes for you. Whoever walks into it now surprises it
const LOOK_UP := 0.45
var state := State.IDLE
var started := false


func _ready() -> void:
	# some placed monsters never wake up, so you can't tell which are real
	if randi_range(1, 100) > activation_chance:
		set_physics_process(false)

func _physics_process(delta: float) -> void:
	var to_player := _player_body.position - position
	match state:
		State.IDLE:
			if to_player.length() < sight(to_player) and not _player_body.is_safe() and not _calm():
				if _animated_sprite.sprite_frames.has_animation("initiate"):
					state = State.WAKING
					_animated_sprite.play("initiate")
					get_tree().create_timer(3.0, false).timeout.connect(_wake)
				else:
					state = State.WAKING
					velocity = Vector2.ZERO
					_animated_sprite.play("idle")
					_exclaim()
					Sfx.play("notice", -4)
					get_tree().create_timer(LOOK_UP, false).timeout.connect(_wake)
			else:
				_idle(delta)
		State.CHASING:
			if to_player.length() > detection_range * 1.3 or _player_body.is_safe():
				state = State.IDLE
				_animated_sprite.play("idle")
				velocity = Vector2.ZERO
				return
			velocity = to_player.normalized() * speed
			_animated_sprite.speed_scale = 1.0
			_animated_sprite.play("run")
			_animated_sprite.flip_h = velocity.x > 0
			_move(delta)

## Nobody has eyes in the back of their head
func sight(to_player: Vector2) -> float:
	var ahead := 1.0 if _animated_sprite.flip_h else -1.0
	return detection_range * (0.45 if to_player.x * ahead < -8 else 1.0)

func _exclaim() -> void:
	var l := Label.new()
	l.text = "!"
	l.top_level = true
	l.scale = Vector2(0.5, 0.5)
	l.z_index = 60
	l.add_theme_font_size_override("font_size", 36)
	l.add_theme_color_override("font_color", Color("ff8a6b"))
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.08))
	l.add_theme_constant_override("outline_size", 10)
	add_child(l)
	l.global_position = global_position + Vector2(-4, -52)
	var t := l.create_tween()
	t.tween_property(l, "global_position:y", l.global_position.y - 8, 0.15)
	t.tween_interval(0.5)
	t.tween_callback(l.queue_free)

## Once the song is right again, wolves leave you alone unless you walk into them
func _calm() -> bool:
	return Tonight.marching(_map) or quests.stage("song") >= 4 and enemy.id().begins_with("wolf")

func _wake() -> void:
	if state == State.WAKING or state == State.IDLE:
		state = State.CHASING

func _idle(_delta: float) -> void:
	pass

func _move(delta: float) -> void:
	var hit := move_and_collide(velocity * delta)
	if hit == null:
		return
	if hit.get_collider() == _player_body:
		initiate_battle()
	else:
		# slide along trees instead of getting stuck on them
		move_and_collide(hit.get_remainder().slide(hit.get_normal()) * 1.0)

func initiate_battle() -> void:
	if started or sceneManager.busy or sceneManager.in_battle() or _player_body.is_safe():
		return
	started = true
	player.engagement = 0
	if state != State.CHASING:
		player.engagement = 1
	elif _player_body.facing().dot((position - _player_body.position).normalized()) < -0.4:
		player.engagement = -1
	sceneManager.start_battle({"enemies": [enemy.id()], "group": true}, self)

func _enter_tree() -> void:
	# back from a battle we escaped from
	started = false
	state = State.IDLE

func _on_animated_sprite_2d_animation_finished() -> void:
	if state == State.WAKING:
		_wake()
