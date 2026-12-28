extends Node2D
class_name MapScene
## Base for every walkable map. A map script only has to say which exits it
## has and what there is to interact with; the rest is handled here.

@export var battle_bg: Texture2D
## Item number (see invManager) : chance in percent, rolled per defeated enemy
@export var drops: Dictionary = {0: 7, 1: 14, 2: 12, 3: 5, 4: 3}
@export var min_spawn_range: int = 350
@export var max_spawn_range: int = 450
@export var music: String = "dungeon"

var arrive_at := Vector2.INF
var interactables: Array[Dictionary] = []
## Places you can get to in another way than on foot, see field.gd
var tunnels: Array[Vector2] = []
@onready var player_body: CharacterBody2D = $Player


func _ready() -> void:
	if battle_bg == null:
		battle_bg = load("res://Scenes/Cave/cave_bg_1.png")
	_add_borders()
	_setup()
	Tonight.dress(self)
	if arrive_at != Vector2.INF:
		player_body.position = arrive_at
	player_body.get_node("Camera2D").reset_smoothing()
	_enter()
	if not player.flags.has("arriving") and not player.flags.has("ride_now") and not player_body.frozen and not get("_riding"):
		_say_where()
	player.autosave_soon()
	await get_tree().physics_frame
	_unstick()

## Never leave the player standing inside a tree or wall
func _unstick() -> void:
	for r in range(0, 120, 6):
		for i in 12:
			var spot := player_body.position + Vector2.from_angle(i * TAU / 12) * r
			if bounds().grow(-10).has_point(spot) and not player_body.test_move(Transform2D(player_body.global_rotation, player_body.global_scale, 0, to_global(spot)), Vector2.ZERO):
				player_body.position = spot
				return

## Nobody walks off the edge of the map
func _add_borders() -> void:
	var b := bounds().grow(4)
	var body := StaticBody2D.new()
	for side in [[Vector2.RIGHT, b.position], [Vector2.DOWN, b.position], [Vector2.LEFT, b.end], [Vector2.UP, b.end]]:
		var shape := WorldBoundaryShape2D.new()
		shape.normal = side[0]
		shape.distance = side[0].dot(side[1])
		var c := CollisionShape2D.new()
		c.shape = shape
		body.add_child(c)
	add_child(body)

func _enter_tree() -> void:
	# also runs when we come back from a battle
	inv.drops = drops
	refresh_music()
	Sfx.around(scene_file_path.get_file().get_basename())

func _exit_tree() -> void:
	AudioPlayer.calling = 0.0

func refresh_music() -> void:
	AudioPlayer.play_music_level(music_now())

## Override: silence can also be music
func music_now() -> String:
	return music

## Override: add exits and interactables
func _setup() -> void:
	pass

## Override: things to do once the player is in place
func _enter() -> void:
	pass

## Override: called when a battle that started here is over
func after_battle(_result: String) -> void:
	player_body.grace(2.0)

## Walking into this area goes to another map. When arriving from that map,
## the player is placed next to the area, at the given offset.
func add_exit(area: Area2D, scene: String, offset: Vector2, exit_name := "", when := Callable()) -> void:
	var shape: CollisionShape2D = area.find_children("*", "CollisionShape2D", true, false)[0]
	var centre := to_local(shape.global_position)
	if sceneManager.last_scene == scene and arrive_at == Vector2.INF:
		if exit_name == "" or player.flags.get("exit", "") == exit_name:
			player_body.position = centre + offset
	area.body_entered.connect(func(body):
		if body != player_body or sceneManager.busy or dialog.is_open:
			return
		if when.is_valid() and not when.call():
			return
		if exit_name != "":
			player.flags["exit"] = exit_name
		sceneManager.goto_scene(scene))

## Something the player can press E on. "action" may be a coroutine.
func add_interactable(pos: Vector2, prompt: String, action: Callable, radius := 34.0) -> Dictionary:
	var i := {"pos": pos, "prompt": prompt, "action": action, "radius": radius}
	interactables.append(i)
	return i

func nearest_interactable(pos: Vector2) -> Dictionary:
	var best := {}
	var best_d := INF
	for i in interactables:
		var d: float = pos.distance_to(i["pos"])
		if d < i["radius"] and d < best_d:
			best = i
			best_d = d
	return best

func add_chest(node: Node2D, contents: item, amount: int = 1) -> void:
	var key := "%s/%s" % [scene_file_path.get_file(), node.name]
	if player.flags.get(key, false):
		node.modulate = Color(0.55, 0.55, 0.55)
		return
	add_interactable(node.position, "Open", func():
		player.flags[key] = true
		node.modulate = Color(0.55, 0.55, 0.55)
		_remove_interactable(node.position)
		var got := inv.useful(contents)
		inv.add_item(got, amount)
		Sfx.play("chest")
		await dialog.say("", "Got %s x%d!" % [got._name, amount], "green"))

## A "!" above whoever has something for you. With "when" it comes and goes by itself
func mark(pos: Vector2, when := Callable()) -> Label:
	var l := Label.new()
	l.text = "!"
	l.scale = Vector2(0.5, 0.5)
	l.add_theme_font_size_override("font_size", 40)
	l.add_theme_color_override("font_color", Color("ffd76b"))
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.08))
	l.add_theme_constant_override("outline_size", 10)
	l.position = pos + Vector2(-4, -58)
	l.z_index = 60
	add_child(l)
	var t := l.create_tween().set_loops()
	t.tween_property(l, "position:y", l.position.y - 4, 0.5).set_trans(Tween.TRANS_SINE)
	t.tween_property(l, "position:y", l.position.y, 0.5).set_trans(Tween.TRANS_SINE)
	if when.is_valid():
		l.visible = when.call()
		t.tween_callback(func(): l.visible = when.call())
	return l

## Where you are, and a warning if you are early
func _say_where() -> void:
	var here := zone()
	var min_lvl: int = here["lvl"][0] if here else 0
	var early: bool = here and player.lvl < min_lvl - 1 and not here["who"].is_empty() and not player_body.disabled_spawn
	dialog.where(quests.place(scene_file_path) + (". Monsters here are level %d and up. You are level %d." % [min_lvl, player.lvl] if early else ""))

func _remove_interactable(pos: Vector2) -> void:
	for i in interactables:
		if i["pos"] == pos:
			interactables.erase(i)
			return

## Map edges, taken from the camera limits
func bounds() -> Rect2:
	var c: Camera2D = player_body.get_node("Camera2D")
	return Rect2(c.limit_left, c.limit_top, c.limit_right - c.limit_left, c.limit_bottom - c.limit_top)

## What lives around a spot on this map, see areas.gd. Without a spot: around the player
func zone(pos := Vector2.INF) -> Dictionary:
	return Areas.zone_at(scene_file_path.get_file().get_basename(), player_body.position if pos == Vector2.INF else pos)

func random_encounter_level() -> int:
	var here := zone()
	return randi_range(here["lvl"][0], here["lvl"][1]) if here else player.lvl
