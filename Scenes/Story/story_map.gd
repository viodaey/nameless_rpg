extends MapScene
class_name StoryMap
## What the maps of the painted river have in common: people who stand and walk around,
## and a few words for cutscenes.

const RIVER := "res://Scenes/Story/river.tscn"
const SHORE := "res://Scenes/Story/shore.tscn"
const DEN := "res://Scenes/Story/den.tscn"
const CRATER := "res://Scenes/Story/crater.tscn"
const BELOW := "res://Scenes/Story/below.tscn"
const SALTMERE := "res://Scenes/Story/saltmere.tscn"
const OVERWORLD := "res://Scenes/Overworld/overworld.tscn"
const FIGURE := "res://enemy_spriteframes/hooded_figure_map.tres"

## What happens after the fight that was started with fight_then
var _if_won := Callable()
var _if_not := Callable()

@onready var camera: Camera2D = $Player/Camera2D
@onready var hero: AnimatedSprite2D = $Player/AnimatedSprite2D


## Every boat goes to the same places. here: the one you don't have to ask for
static func sail(here: String) -> void:
	var places := []
	for p in [["river", "The painted river", RIVER, Vector2.INF if here == "shore" else Vector2(2300, 322)], ["shore", "The far shore", SHORE, Vector2.INF],
			["dock", "The dock", OVERWORLD, Vector2(208, 300)], ["saltmere", "Saltmere", SALTMERE, Vector2.INF]]:
		if p[0] != here and (p[0] != "saltmere" or quests.done("murr")):
			places.append(p)
	var i := await dialog.choose("", "Where do you want to go?", places.map(func(p): return p[1]) + ["Stay here"])
	if i < places.size():
		sceneManager.goto_scene(places[i][2], places[i][3])

func texture(file: String) -> Texture2D:
	return load("res://textures/story/%s.png" % file)

## Puts the feet 16 pixels below the position, like everyone else on the map
static func stand(s: AnimatedSprite2D) -> void:
	s.texture_filter = TEXTURE_FILTER_NEAREST
	s.centered = false
	var used := Rect2(s.sprite_frames.get_frame_texture("idle", 0).get_image().get_used_rect())
	s.offset = Vector2(-roundf(used.get_center().x), 16 - used.end.y)
	s.play("idle")

## id: a file in enemy_resources (npcs or not), or "hooded_figure"
func actor(id: String, pos: Vector2, face_right := false, solid := true) -> AnimatedSprite2D:
	var s := AnimatedSprite2D.new()
	if id == "hooded_figure":
		s.sprite_frames = load(FIGURE)
	else:
		var e := Enemy.by_id(id)
		s.sprite_frames = e.map_frames if e.map_frames else e.animatedSprite
		if e.map_frames == null:
			s.scale = Vector2.ONE * e.map_scale
	stand(s)
	s.position = pos
	s.flip_h = face_right
	if solid:
		var body := StaticBody2D.new()
		var c := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(16, 8)
		c.shape = r
		c.position = Vector2(0, 12)
		body.add_child(c)
		s.add_child(body)
	add_child(s)
	return s

func prop(file: String, pos: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = texture(file)
	s.texture_filter = TEXTURE_FILTER_NEAREST
	s.centered = false
	s.offset = Vector2(-(s.texture.get_width() / 2), 16 - s.texture.get_height())
	s.position = pos
	add_child(s)
	return s

## A chest that stays empty once it has been opened
func chest(id: String, pos: Vector2, contents: item, amount := 1) -> void:
	var s := Sprite2D.new()
	s.name = id
	s.texture = load("res://textures/Tilesets/overworld/chest.png")
	s.texture_filter = TEXTURE_FILTER_NEAREST
	s.centered = false
	s.offset = Vector2(-10, -2)
	s.position = pos
	add_child(s)
	add_chest(s, contents, amount)

func gift(things: Array) -> void:
	var words := []
	for t in things:
		inv.add_item(inv.item_id[t[0]], t[1])
		words.append("%s x%d" % [inv.item_id[t[0]]._name, t[1]])
	await dialog.say("", "Got %s!" % " and ".join(words), "green")

## A monster that walks around, like the ones that appear by themselves
func monster(id: String, pos: Vector2) -> void:
	var n := preload("res://Global/globalNPC.tscn").instantiate()
	n.enemy = Enemy.by_id(id)
	n.position = pos
	add_child(n)

func fight_then(setup: Dictionary, won: Callable, not_won := Callable()) -> void:
	_if_won = won
	_if_not = not_won
	sceneManager.start_battle(setup)

func after_battle(result: String) -> void:
	super(result)
	var next := _if_won if result == "won" else _if_not
	_if_won = Callable()
	_if_not = Callable()
	if next.is_valid():
		next.call()

func walk(who: AnimatedSprite2D, to: Vector2, speed := 60.0) -> void:
	who.flip_h = to.x > who.position.x
	who.play("run")
	var t := create_tween()
	t.tween_property(who, "position", to, who.position.distance_to(to) / speed)
	await t.finished
	who.play("idle")

func look(dir: String) -> void:
	player_body.last_input = dir
	hero.play("idle " + dir)

func look_at_point(p: Vector2) -> void:
	var d := p - player_body.position
	if absf(d.x) > absf(d.y):
		look("right" if d.x > 0 else "left")
	else:
		look("down" if d.y > 0 else "up")

## Moves the camera to a spot on the map. INF goes back to the player.
func pan(to: Vector2, time := 1.0) -> void:
	var t := create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(camera, "position", Vector2.ZERO if to == Vector2.INF else to - player_body.position, time)
	await t.finished

func freeze() -> void:
	player_body.frozen = true

func release() -> void:
	player_body.frozen = false
	player_body.grace(1.5)

func pause(time: float) -> void:
	await get_tree().create_timer(time).timeout

## Waits until the fade into this map is over
func arrived() -> void:
	while sceneManager.busy:
		await get_tree().process_frame

func narrate(lines: Array, who := "", color := "black") -> void:
	for l in lines:
		await dialog.say(who, l, color)

## A "!" above whoever has something for you
func mark(pos: Vector2) -> Label:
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
	return l

## The level of story enemies: they grow with you, within limits
func fair_lvl(low: int, high: int, off := 0) -> int:
	return clampi(player.lvl + off, low, high)

## The map as it is now, from the start. Used after something big has changed
func reload_here() -> void:
	sceneManager.goto_scene(scene_file_path, player_body.position)
