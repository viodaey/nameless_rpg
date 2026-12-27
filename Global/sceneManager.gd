extends CanvasLayer
## Moves between maps and in and out of battle, with a fade.
## During a battle the map is only taken out of the tree, not freed, so
## everything on it is exactly where you left it afterwards.

const BATTLE := "res://Scenes/Battle/battle.tscn"

var last_scene: String = ""
var current_scene: Node
var held_map: Node
var held_npc: Node
var busy := false
## Set this to run a scripted fight: {"enemies": [ids], "lvl": n, "can_escape": bool}
## More for the story: "guests": [species that fight beside you], "as": species you play instead
## of the hero, "rule": a BattleRule, "quiet": no rewards, "no_defeat": losing doesn't send you to the camp
var battle_setup: Dictionary = {}

var _fade := ColorRect.new()

signal scene_changed


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	current_scene = get_tree().current_scene
	if current_scene == null:
		await get_tree().process_frame
		current_scene = get_tree().current_scene

## The current map, also while a battle is running
func map() -> Node:
	if held_map:
		return held_map
	return current_scene if current_scene is MapScene else null

func in_battle() -> bool:
	return held_map != null

func fade(to: float, time := 0.3) -> void:
	var t := create_tween()
	t.tween_property(_fade, "color:a", to, time)
	await t.finished

## Go to another map. Give a position to put the player somewhere specific
func goto_scene(path: String, pos: Vector2 = Vector2.INF, color := Color.BLACK) -> void:
	if busy:
		return
	busy = true
	_fade.color = Color(color, _fade.color.a)
	await fade(1.0)
	last_scene = current_scene.scene_file_path if current_scene else ""
	if held_map:
		held_map.free()
		held_map = null
		held_npc = null
	if current_scene:
		current_scene.free()
	current_scene = load(path).instantiate()
	if current_scene is MapScene:
		current_scene.arrive_at = pos
	get_tree().root.add_child(current_scene)
	get_tree().current_scene = current_scene
	scene_changed.emit()
	await fade(0.0)
	busy = false

func start_battle(setup: Dictionary, npc: Node = null) -> void:
	if busy or held_map:
		return
	busy = true
	Sfx.play("battle_start")
	battle_setup = setup
	held_npc = npc
	# a quick double flash, so you know a fight is coming
	_fade.color = Color(1, 1, 1, 0)
	await fade(0.6, 0.08)
	await fade(0.0, 0.08)
	_fade.color = Color(0, 0, 0, 0)
	await fade(1.0, 0.25)
	held_map = current_scene
	get_tree().root.remove_child(held_map)
	current_scene = load(BATTLE).instantiate()
	get_tree().root.add_child(current_scene)
	get_tree().current_scene = current_scene
	scene_changed.emit()
	await fade(0.0)
	busy = false

## result: "won", "escaped" or "lost"
func end_battle(result: String) -> void:
	busy = true
	await fade(1.0)
	current_scene.free()
	current_scene = held_map
	held_map = null
	get_tree().root.add_child(current_scene)
	get_tree().current_scene = current_scene
	scene_changed.emit()
	if result == "won" and is_instance_valid(held_npc):
		held_npc.queue_free()
	held_npc = null
	current_scene.after_battle(result)
	if result == "won":
		player.autosave_soon()
	if result == "lost" and not battle_setup.get("no_defeat", false):
		player.full_heal()
		busy = false
		var camp := player.camp()
		goto_scene(camp[0], camp[1])
		return
	await fade(0.0)
	busy = false

## Closing the game during a battle: the map is outside the tree, so it has to be
## freed by hand or Godot crashes on the way out
func _exit_tree() -> void:
	if is_instance_valid(held_map) and not held_map.is_inside_tree():
		held_map.free()
