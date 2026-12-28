class_name Tonight
## The last evening, from the moment the wrong note is found until the song is over, and the world after it.
## Outside it gets dark, every hearth lights itself and the monsters walk towards the mountain.

## Where they are all going: map name and the way to the mountain
const TOWARDS := {
	"overworld": Vector2(230, 150), "Forest": Vector2(1140, 200), "Forest2": Vector2(1500, 500), "shore": Vector2(330, 1000),
	"saltmere": Vector2(600, 790), "town": Vector2(640, 0), "Deadland": Vector2(60, 60),
}
const DUSK := Color(0.5, 0.46, 0.72)
## Everybody who can come and sing along: the quest that makes them a friend, their picture on the map, their name
const FRIENDS := {
	"pixie": ["morning", "PixieWater", "Little Pixie"],
	"quill": ["minutes", "birdman_Evo2", "Quill"],
	"gnome": ["bedtime", "kabout", "Bartel"],
	"grakk": ["orchard", "orc_evo3", "Grakk"],
	"maud": ["hearths", "", "Maud"],
}


static func now() -> bool:
	return quests.stage("song") == 3

static func over() -> bool:
	return quests.stage("song") >= 4

static func _name(map: Node) -> String:
	return map.scene_file_path.get_file().get_basename()

## The monsters outside don't care about you tonight
static func marching(map: Node) -> bool:
	return now() and TOWARDS.has(_name(map))

static func target(map: Node) -> Vector2:
	return TOWARDS.get(_name(map), Vector2.ZERO)

## The friends who said they would come
static func coming() -> Array:
	return FRIENDS.keys().filter(func(f): return player.flags.get("comes_" + f, false))

## Is this somebody you can ask tonight?
static func can_ask(id: String) -> bool:
	return now() and quests.done(FRIENDS[id][0]) and not player.flags.get("comes_" + id, false)

## Asks them. Returns false when there is nothing to ask
static func ask(id: String, lines: Array, color := "black") -> bool:
	if not can_ask(id):
		return false
	for l in lines:
		await dialog.say(FRIENDS[id][2], l, color)
	player.flags["comes_" + id] = true
	player.autosave_soon()
	var n := coming().size()
	dialog.toast("%s will be there. (%d extra voice%s)" % [FRIENDS[id][2], n, "" if n == 1 else "s"])
	return true

## Puts the evening over a map
static func dress(map: Node) -> void:
	if not marching(map):
		return
	var found := map.find_children("*", "CanvasModulate", true, false)
	var tint: CanvasModulate = found[0] if not found.is_empty() else null
	if tint == null:
		tint = CanvasModulate.new()
		map.add_child(tint)
	tint.color = tint.color * DUSK
	var light := PointLight2D.new()
	light.texture = load("res://textures/story/light.png")
	light.texture_scale = 2.4
	light.color = Color("ffdca8")
	light.energy = 0.55
	map.get_node("Player").add_child(light)
	if not player.flags.get("tonight_seen", false):
		player.flags["tonight_seen"] = true
		_first_look.call_deferred(map)

static func _first_look(map: Node) -> void:
	while sceneManager.busy:
		await map.get_tree().process_frame
	map.player_body.frozen = true
	await dialog.say("", "It is evening. Over the mountain a star is moving. You can see it move.")
	await dialog.say("", "Everything that has legs is walking towards it. Nothing looks at you.")
	map.player_body.frozen = false

## Leaves that turn, and some that fall
static func autumn(map: Node, layers: Array) -> void:
	var paint := ShaderMaterial.new()
	paint.shader = load("res://Scenes/Forest/autumn.gdshader")
	for l in layers:
		l.material = paint
	var leaves := CPUParticles2D.new()
	leaves.amount = 26
	leaves.lifetime = 7.0
	leaves.preprocess = 7.0
	leaves.local_coords = false
	leaves.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	leaves.emission_rect_extents = Vector2(340, 10)
	leaves.position = Vector2(0, -190)
	leaves.direction = Vector2(-0.4, 1)
	leaves.spread = 20.0
	leaves.gravity = Vector2.ZERO
	leaves.initial_velocity_min = 30.0
	leaves.initial_velocity_max = 60.0
	leaves.scale_amount_min = 2.0
	leaves.scale_amount_max = 3.0
	leaves.color = Color("e08a34")
	leaves.hue_variation_min = -0.05
	leaves.hue_variation_max = 0.04
	leaves.z_index = 40
	map.get_node("Player").add_child(leaves)
