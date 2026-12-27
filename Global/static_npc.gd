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
			if to_player.length() < detection_range and not _player_body.is_safe() and not _calm():
				if _animated_sprite.sprite_frames.has_animation("initiate"):
					state = State.WAKING
					_animated_sprite.play("initiate")
					get_tree().create_timer(3.0, false).timeout.connect(_wake)
				else:
					_wake()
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

## Once the song is right again, wolves leave you alone unless you walk into them
func _calm() -> bool:
	return quests.done("song") and enemy.id().begins_with("wolf")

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
