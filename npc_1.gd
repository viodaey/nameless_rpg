extends "res://Global/static_npc.gd"
## A monster that spawned near the player. Wanders around until it notices you.

const DESPAWN_DISTANCE := 950.0
var _time := 0.0
var _wandering := false
var _stuck := 0.0


func _ready() -> void:
	add_to_group("spawned_npc")
	detection_range = 90
	speed = enemy.speed * 4.0
	_animated_sprite.sprite_frames = enemy.map_frames if enemy.map_frames else enemy.animatedSprite
	_animated_sprite.play("idle")
	scale *= enemy.map_scale
	if enemy.map_frames:
		_show_at_real_size()

## Pixel art only looks right at whole sizes, so undo the scale for the picture
## and stand it on the bottom of the collision shape.
func _show_at_real_size() -> void:
	var shape: CollisionShape2D = $CollisionShape2D
	var bottom := shape.position.y + shape.shape.get_rect().end.y
	var height := enemy.map_frames.get_frame_texture("idle", 0).get_height()
	_animated_sprite.scale = Vector2.ONE / scale
	_animated_sprite.position.y = bottom - height * 0.5 / scale.y
	# everybody's feet are 16 pixels below their position, so the map can tell who is in front
	var off := bottom - 16.0 / scale.y
	_animated_sprite.position.y -= off
	shape.position.y -= off
	position.y += off * scale.y

func _idle(delta: float) -> void:
	if position.distance_to(_player_body.position) > DESPAWN_DISTANCE:
		queue_free()
		return
	if Tonight.marching(_map):
		_march(delta)
		return
	_time -= delta
	if _time <= 0:
		_wandering = enemy.can_wander and not _wandering
		_time = randf_range(0.5, 3.0) if _wandering else randf_range(0.4, 4.0)
		velocity = Vector2.from_angle(randf() * TAU) * speed * 0.5 if _wandering else Vector2.ZERO
		_animated_sprite.play("run" if _wandering else "idle")
		if _wandering:
			_animated_sprite.flip_h = velocity.x > 0
			# strolling: slower steps, so the feet don't slide
			_animated_sprite.speed_scale = 0.6
	if _wandering:
		_move(delta)

## On the last evening they all go the same way, and nothing else interests them
func _march(delta: float) -> void:
	var way := Tonight.target(_map) - position
	velocity = way.normalized() * speed * 0.45
	_animated_sprite.play("run")
	_animated_sprite.flip_h = velocity.x > 0
	_animated_sprite.speed_scale = 0.6
	var before := position
	var hit := move_and_collide(velocity * delta)
	if hit:
		move_and_collide(velocity.length() * delta * hit.get_normal().orthogonal() * signf(hit.get_normal().orthogonal().dot(velocity) + 0.01))
	_stuck = _stuck + delta if position.distance_to(before) < speed * 0.1 * delta else maxf(0, _stuck - delta)
	# gone between the trees, or there
	if (_stuck > 2.5 or way.length() < 40) and not is_queued_for_deletion() and modulate.a == 1.0:
		var t := create_tween()
		t.tween_property(self, "modulate:a", 0.0, 0.8)
		t.tween_callback(queue_free)
