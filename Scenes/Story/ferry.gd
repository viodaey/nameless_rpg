extends Node2D
class_name Ferry
## Joris' boat with you in it. "In medias res": he rows at the back, you stand in front.

const HERO := preload("res://textures/player/hero_map_frames.tres")
const FIGURE := preload("res://enemy_spriteframes/hooded_figure_map.tres")

var hero := AnimatedSprite2D.new()
var figure := AnimatedSprite2D.new()
var _all := Node2D.new()
var _oar := Sprite2D.new()
var light := PointLight2D.new()
var _time := 0.0


func _ready() -> void:
	z_index = -8
	texture_filter = TEXTURE_FILTER_NEAREST
	add_child(_all)
	hero.sprite_frames = HERO
	hero.position = Vector2(14, -14)
	figure.sprite_frames = FIGURE
	StoryMap.stand(figure)
	figure.position = Vector2(-15, -14)
	var boat := Sprite2D.new()
	boat.texture = load("res://textures/story/boat.png")
	_oar.texture = load("res://textures/story/oar.png")
	_oar.offset = Vector2(0, 8)
	_oar.position = Vector2(-22, -6)
	var lantern := Sprite2D.new()
	lantern.texture = load("res://textures/story/lantern.png")
	lantern.position = Vector2(29, -16)
	for s in [figure, hero, boat, _oar, lantern]:
		_all.add_child(s)
	light.texture = load("res://textures/story/light.png")
	light.texture_scale = 3.2
	light.color = Color("ffc880")
	light.energy = 1.0
	light.position = lantern.position
	add_child(light)
	head(Vector2.RIGHT)

## Which way the boat is going
func head(dir: Vector2) -> void:
	if absf(dir.x) > 0.55:
		_all.scale.x = signf(dir.x)
		hero.play("idle right")
	else:
		hero.play("idle up" if dir.y < 0 else "idle down")

func _process(delta: float) -> void:
	# once for every stroke
	if floori((_time + delta) * 2.2 / TAU) != floori(_time * 2.2 / TAU) and is_visible_in_tree():
		Sfx.play("oar")
	_time += delta
	_oar.rotation = 0.35 + sin(_time * 2.2) * 0.4
	# whole pixels, or the picture shivers
	_all.position.y = roundf(sin(_time * 1.7) * 1.2)
