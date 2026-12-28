extends StoryMap
class_name Crypt
## The two rooms between the graves and Roy. The dead lie still while a candle burns for them. Without one they get up.
## Somebody who is up blocks the doorway he was buried in; somebody buried on a plate weighs it down, and that opens
## a gate. There are fewer candles than graves. The rooms are drawn by tools/crypt_rooms.py.

const FIRST := "res://Scenes/Cave/cave_001.tscn"
const A := "res://Scenes/Cave/crypt_a.tscn"
const B := "res://Scenes/Cave/crypt_b.tscn"
const ROY := "res://Scenes/Cave/cave_00b.tscn"

## The graves of both rooms. kind: "door" (he stands in a doorway), "plate" (he stands on a plate) or "stand" (only a candle)
const ROOMS := {
	"crypt_a": {
		"graves": [
			{"kind": "stand", "at": Vector2(250, 760)},
			{"kind": "door", "at": Vector2(130, 616)},
			{"kind": "door", "at": Vector2(250, 336)},
			{"kind": "door", "at": Vector2(372, 516), "side": true},
			{"kind": "plate", "at": Vector2(284, 200)},
		],
		"lit": 0b10001, "gate": Vector2(130, 100), "opens": 4,
	},
	"crypt_b": {
		"graves": [
			{"kind": "plate", "at": Vector2(96, 200)},
			{"kind": "door", "at": Vector2(372, 796), "side": true},
			{"kind": "door", "at": Vector2(610, 616)},
			{"kind": "door", "at": Vector2(250, 336)},
			{"kind": "door", "at": Vector2(130, 616)},
		],
		"lit": 0b00011, "gate": Vector2(500, 380), "opens": 0,
	},
}
const GLOW := Color("ffc27a")

var graves: Array = []
var _parts: Array[Dictionary] = []
var _gate: Sprite2D
var _gate_wall: CollisionShape2D
var _hand: Label


func here() -> String:
	return scene_file_path.get_file().get_basename()

func _setup() -> void:
	graves = ROOMS[here()]["graves"]
	var first := here() == "crypt_a"
	add_exit($In, FIRST if first else A, Vector2(0, -36))
	add_exit($Out, B if first else ROY, Vector2(0, 26))
	# whoever comes in through a door finds everything as it was
	if arrive_at == Vector2.INF or not player.flags.has(here()):
		player.flags[here()] = {"lit": ROOMS[here()]["lit"], "has": 0, "down": 0}
	if sceneManager.last_scene == (B if first else ROY) or player.scene_progression["crypt"] >= 2:
		player.flags[here() + "_done"] = true
	$Out.body_entered.connect(func(body):
		if body == player_body:
			player.flags[here() + "_done"] = true)
	_hand = Label.new()
	_hand.add_theme_font_size_override("font_size", 24)
	_hand.add_theme_color_override("font_color", Color("ffe2a8"))
	_hand.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.08))
	_hand.add_theme_constant_override("outline_size", 10)
	_hand.position = Vector2(24, 18)
	var layer := CanvasLayer.new()
	layer.add_child(_hand)
	add_child(layer)
	_gate = prop("portcullis_shut", ROOMS[here()]["gate"])
	_gate_wall = _wall(ROOMS[here()]["gate"] + Vector2(0, 18), Vector2(48, 32))
	for i in graves.size():
		_add_grave(i)
	if first:
		chest("ChestAlcove", Vector2(640, 470), inv.item_id[5], 3)
		add_interactable(Vector2(60, 690), "Read", func(): await narrate(["Scratched into the wall: \"He sleeps while his candle burns.\""]), 40)
	else:
		chest("ChestTop", Vector2(320, 190), inv.item_id[4], 3)
		add_interactable(Vector2(60, 690), "Read", func(): await narrate(["Scratched into the wall: \"There were never enough candles. We took turns.\""]), 40)
	_show(false)

func _wall(at: Vector2, size: Vector2) -> CollisionShape2D:
	var body := StaticBody2D.new()
	var c := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	c.shape = r
	body.position = at
	body.add_child(c)
	add_child(body)
	return c

func _add_grave(i: int) -> void:
	var g: Dictionary = graves[i]
	var at: Vector2 = g["at"]
	var p := {"light": PointLight2D.new()}
	if g["kind"] == "stand":
		p["stand"] = prop("stand_off", at)
		_wall(at + Vector2(0, 12), Vector2(10, 6))
	else:
		if g["kind"] == "plate":
			p["plate"] = prop("plate_up", at + Vector2(38, 4))
			p["plate"].z_index = -2
		p["coffin"] = prop("coffin_empty", at + Vector2(0, 16))
		p["coffin"].z_index = -1
		p["dead"] = actor(["skellywarrior_evo1", "skellymage_evo1"][i % 2], at + (Vector2(38, -12) if g["kind"] == "plate" else Vector2(0, -4)), i % 2 == 0, false)
		if g["kind"] == "door":
			p["wall"] = _wall(at + Vector2(0, 8), Vector2(12, 60) if g.get("side", false) else Vector2(48, 12))
		else:
			p["wall"] = _wall(at + Vector2(38, 0), Vector2(16, 8))
	var l: PointLight2D = p["light"]
	l.texture = texture("light")
	l.texture_scale = 1.9
	l.color = GLOW
	l.position = at + Vector2(0, -26)
	add_child(l)
	p["spot"] = add_interactable(at, "Look", _use.bind(i), 42)
	_parts.append(p)


# --- candles -----------------------------------------------------------------

func state() -> Dictionary:
	return player.flags[here()]

func done() -> bool:
	return player.flags.get(here() + "_done", false)

func has() -> int:
	return int(state()["has"])

func lit(i: int) -> bool:
	return int(state()["lit"]) >> i & 1 == 1

## Does he lie in his coffin? Once the room is behind you they all do
func asleep(i: int) -> bool:
	return lit(i) or int(state()["down"]) >> i & 1 == 1 or (done() and graves[i]["kind"] == "door")

func gate_open() -> bool:
	return done() or not asleep(ROOMS[here()]["opens"])

func _show(sounds := true) -> void:
	for i in graves.size():
		var p := _parts[i]
		var burning := lit(i)
		p["light"].energy = 0.9 if burning else 0.0
		p["spot"]["prompt"] = "Look" if done() else "Take the candle" if burning else "Light a candle" if has() > 0 else "Look" if graves[i]["kind"] == "stand" or asleep(i) else "Talk"
		if p.has("stand"):
			p["stand"].texture = texture("stand_on" if burning else "stand_off")
			continue
		p["coffin"].texture = texture("coffin_sleep" if asleep(i) else "coffin_empty")
		p["dead"].visible = not asleep(i)
		p["wall"].set_deferred("disabled", asleep(i))
		if p.has("plate"):
			p["plate"].texture = texture("plate_up" if asleep(i) else "plate_down")
	var open := gate_open()
	var changed: bool = _gate_wall.disabled != open
	_gate.texture = texture("portcullis_open" if open else "portcullis_shut")
	_gate_wall.disabled = open
	if changed and sounds:
		await _watch_gate()
	_hand.text = "" if done() or has() == 0 else "Candles in your hand: %d" % has()

## The gate is somewhere else, so look at it when it moves
func _watch_gate() -> void:
	freeze()
	var far := player_body.position.distance_to(_gate.position) > 160
	if far:
		await pan(_gate.position, 0.7)
	Sfx.play("lever", 0, 0.6)
	shake(2.0, 0.4)
	await pause(0.7)
	if far:
		await pan(Vector2.INF, 0.7)
	release()

func _use(i: int) -> void:
	var s := state()
	if done():
		await narrate(["The candle is gone, but he sleeps." if graves[i].kind != "stand" else "An iron candle stand."])
		return
	if lit(i):
		s["lit"] = int(s["lit"]) & ~(1 << i)
		s["has"] = has() + 1
		if graves[i]["kind"] != "stand":
			_step_aside(i)
			Sfx.play("knock", -4, 0.7)
		else:
			Sfx.play("ui_ok")
	elif has() > 0:
		s["lit"] = int(s["lit"]) | 1 << i
		s["has"] = has() - 1
		s["down"] = int(s["down"]) & ~(1 << i)
		Sfx.play("el_fire", -10, 1.4)
	elif graves[i]["kind"] == "stand":
		await narrate(["An iron candle stand, without a candle."])
		return
	else:
		await _talk_to(i)
		return
	player.autosave_soon()
	await _show()

## Nobody gets up while you are standing on him
func _step_aside(i: int) -> void:
	var at: Vector2 = graves[i]["at"]
	var d := player_body.position - at
	if graves[i]["kind"] == "door" and graves[i].get("side", false):
		if absf(d.x) < 24:
			player_body.position.x = at.x + (24 if d.x >= 0 else -24)
	elif graves[i]["kind"] == "door" and absf(d.y) < 24:
		player_body.position.y = at.y + (24 if d.y >= 0 else -24)

func _talk_to(i: int) -> void:
	const WHO := "Somebody"
	if asleep(i):
		await narrate(["He lies still, for now."])
		return
	var bright := Field.helper("light")
	if bright == null:
		bright = Field.helper("burn")
	if graves[i]["kind"] == "plate":
		await narrate(["It's so dark. I'll wait here until somebody brings me a candle."], WHO)
		return
	await narrate(["It's dark. I can't sleep when it's dark."], WHO)
	if bright:
		await narrate(["%s shines on him. He shakes his head. It has to be a candle." % bright.shown_name()])
	if await dialog.choose("", "He stands in the doorway and doesn't let you through.", ["Leave him", "Fight him"]) == 1:
		fight_then({"enemies": ["skellymage_evo1", "skellywarrior_evo1"] if i % 2 else ["skellywarrior_evo1", "skellywarrior_evo1"], "lvl": Areas.STORY["candle"]}, func():
			state()["down"] = int(state()["down"]) | 1 << i
			await _show(false)
			dialog.toast("He lies down. That won't last if you leave the room"))
