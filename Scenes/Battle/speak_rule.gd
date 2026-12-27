extends BattleRule
class_name SpeakRule
## Nobody Asked Him: you can fight the demon, but talking works better. Three things are true,
## and you only know them if you looked around in his den first.
## Four fires burn around him. Now and then he breathes in, and a turn later there is fire everywhere:
## the more fires burn, the worse. Anybody can smother one, and something true puts one out as well.

## clue: [button, what you say, what he does]
const TRUE := {
	"bell": ["About the bell", "\"It says Emberwick. You carried it here.\"", "He lowers his claws. \"It was just a bell,\" he says. \"It didn't want anything from me.\""],
	"shoe": ["About the shoe", "\"There's a child's shoe on a clean cloth.\"", "He looks at it for a long time. \"I knocked,\" he says."],
	"tally": ["About the marks", "\"Fifty-seven towns. You burned them.\"", "\"Yes,\" he says. \"All of them.\""],
}
const WRONG := [
	["\"Die, demon!\"", "\"Yes,\" he says. \"That's why people come.\""],
	["\"You had no choice\"", "\"I HAD A CHOICE!\" he roars, and the mountain shakes. \"I HAD IT FIFTY-SEVEN TIMES!\""],
]
const NEEDED := 3
const FIRES := 4
## He breathes in on every third turn that he is free to choose
const EVERY := 3
## How hard his breath hits everybody, for every number of fires. One fire is only warm
const BREATH: Array[float] = [0.0, 0.35, 1.2, 1.65, 2.1]
## Every hit makes him a little stronger: what lies below him likes a fight
const ANGER := 1.03
## Where the fires stand, from him
const SPOTS: Array[Vector2] = [Vector2(-270, 10), Vector2(-165, -95), Vector2(190, -100), Vector2(290, 5)]

var said: Array[String] = []
## Ended by talking
var peace := false
var fires := FIRES
## He is holding his breath: the fire comes on his next turn
var holding := false
var _turns := 0
var _hits := 0
var _roared := false
var _low := false
var _flames: Array[Node2D] = []


func begin() -> void:
	for f in battle.foes:
		f.name = quests.demon()
		f.unit.name_label.text = "%s  Lv %d" % [f.name, f.lvl]
	_light_fires()
	battle.say("The demon gets up. It takes a while. His horns disappear into the dark.")
	battle.say("Four fires burn around him.")
	_tell()

func _tell() -> void:
	show_sign("%sFires  %s      True words  %s" % ["He holds his breath!      " if holding else "", _dots(fires, FIRES), _dots(said.size(), NEEDED)])
	_sign.modulate = Color("ffa75c") if holding else Color.WHITE
	for i in _flames.size():
		_flames[i].get_node("Flame").emitting = i < fires
		_flames[i].get_node("Glow").visible = i < fires
		_flames[i].get_node("Glow").modulate.a = 0.75 if holding else 0.4

func _dots(n: int, of: int) -> String:
	return "●".repeat(n) + "○".repeat(of - n)

func options(c: Combatant, main: Array) -> Array:
	var list := main.duplicate()
	if fires > 0:
		# second, so that it is always in view
		list.insert(1, {"text": "Smother", "value": {"smother": true}, "hint": "Put out one fire. Fewer fires, less fire in his breath."})
	if c.is_hero:
		list.push_front({"text": "Speak", "value": {"speak": true}, "hint": "Say something about what you have seen in his hall."})
	return list

func perform(c: Combatant, value: Dictionary) -> void:
	if value.has("wait"):
		battle.say("%s waits." % c.name)
		await battle.wait(0.4)
	elif value.has("hold"):
		battle.say(["He lifts his claws, and lowers them again.", "He looks at the bell.", "He sighs. It smells of smoke."].pick_random())
		await battle.wait(0.7)
	elif value.has("inhale"):
		await _breathe_in()
	elif value.has("breathe"):
		await _breathe_fire(c)
	elif value.has("smother"):
		await _smother(c)
	else:
		await _speak(c, value.get("say", ""))

func _speak(c: Combatant, line: String) -> void:
	if line == "":
		var list := []
		for k in TRUE:
			if player.flags.get("clue_" + k, false) and not k in said:
				list.append({"text": TRUE[k][0], "value": k, "hint": TRUE[k][1]})
		var hint := "You could say that." if not list.is_empty() or not said.is_empty() else "You know nothing about him. Look around in his hall first."
		for i in WRONG.size():
			list.append({"text": WRONG[i][0], "value": "wrong%d" % i, "hint": hint})
		line = await battle._pick("What do you say?", list, false)
	if TRUE.has(line):
		if not line in said:
			said.append(line)
		if line == "bell":
			battle.sound("bell")
		battle.say("%s: %s" % [c.name, TRUE[line][1]])
		await battle.wait(1.4)
		battle.say("[color=#ffb07a]%s[/color]" % TRUE[line][2])
		if holding:
			holding = false
			battle.say("He forgets to breathe out.")
		fires = maxi(0, fires - 1)
		_tell()
		await battle.wait(1.8)
		if said.size() >= NEEDED:
			battle.say("[color=#8cf07a]He sits down. \"The others never looked around,\" he says.[/color]")
			fires = 0
			_tell()
			await battle.wait(2.2)
			peace = true
			make_peace()
	else:
		battle.say("%s: %s" % [c.name, WRONG[int(line.right(1))][0]])
		await battle.wait(0.9)
		battle.say("[color=#ff9d6b]%s[/color]" % WRONG[int(line.right(1))][1])
		_angrier(1.15)
		if fires < FIRES:
			fires += 1
			battle.say("One of the fires flares up again.")
		battle.sound("el_fire")
		_shake()
		_tell()
		await battle.wait(1.4)

func _smother(c: Combatant) -> void:
	if fires == 0:
		battle.say("%s looks for a fire, but they are all out." % c.name)
	else:
		fires -= 1
		battle.say("%s smothers one of the fires. %s" % [c.name, ["It is dark now.", "One is left.", "Two are left.", "Three are left."][fires]])
		battle.sound("el_water", -6)
	_tell()
	await battle.wait(0.7)

func _breathe_in() -> void:
	holding = true
	battle.say("[color=#ffb84d]He breathes in. The fires lean towards him.[/color]")
	battle.sound("el_wind")
	battle.announce("Fire is coming! Smother, guard or speak")
	_tell()
	await battle.wait(1.0)

func _breathe_fire(c: Combatant) -> void:
	holding = false
	if fires == 0:
		battle.say("He breathes out. Only smoke.")
		_tell()
		await battle.wait(0.7)
		return
	battle.say("[color=#ff9d6b]He breathes out, and %s.[/color]" % ("it gets warm" if fires == 1 else "everything burns"))
	battle.sound("el_fire")
	if not battle.instant:
		c.unit.pose("strike", 0.7)
		_flash()
	if fires > 1:
		_shake()
	for t in battle.living(battle.party):
		battle._deal(c, t, c.damage * BREATH[fires], "fire")
	_tell()
	await battle.wait(0.9)

func _angrier(by: float) -> void:
	for f in battle.living(battle.foes):
		f.damage = ceili(f.damage * by)

func takes_hit(by: Combatant, _target: Combatant, _damage: int) -> bool:
	if not by.is_foe:
		_hits += 1
		_angrier(ANGER)
		if _hits in [1, 5]:
			battle.say("\"%s,\" he says." % {1: "Of course", 5: "Go on, then"}[_hits])
	return false

func after_turn(_c: Combatant) -> void:
	for f in battle.living(battle.foes):
		if f.hp <= f.max_hp * 0.5 and not _roared:
			_roared = true
			fires = mini(FIRES, fires + 2)
			battle.say("[color=#ff9d6b]He roars. The whole mountain roars back, and the fires flare up.[/color]")
			battle.sound("el_fire")
			battle.sound("hit_big")
			_shake()
			_tell()
			await battle.wait(1.4)
		if f.hp <= f.max_hp * 0.25 and not _low:
			_low = true
			battle.say("[color=#ffb07a]\"It likes this,\" he says. \"The thing below us.\"[/color]")
			await battle.wait(1.6)

## The more he listens, the less he fights
func own_choice(c: Combatant) -> Dictionary:
	if not c.is_foe:
		return {}
	if holding:
		return {"type": "rule", "value": {"breathe": true}}
	_turns += 1
	if _turns % EVERY == 0 and fires > 0:
		return {"type": "rule", "value": {"inhale": true}}
	if randf() < 0.15 + 0.3 * said.size():
		return {"type": "rule", "value": {"hold": true}}
	return {}


# --- what you see of it ------------------------------------------------------

func _shake() -> void:
	if not battle.instant:
		battle._shake_screen()

func _light_fires() -> void:
	if battle.instant:
		return
	var soft: Texture2D = load("res://textures/story/light.png")
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for at in SPOTS:
		var n := Node2D.new()
		n.position = battle.foes[0].unit.position + at
		var near := remap(at.y, -100, 10, 0.8, 1.1)
		var glow := Sprite2D.new()
		glow.name = "Glow"
		glow.texture = soft
		glow.material = add
		glow.position.y = -30
		glow.scale = Vector2.ONE * 300.0 / soft.get_width()
		glow.modulate = Color(1, 0.5, 0.2, 0.4)
		n.add_child(glow)
		var p := CPUParticles2D.new()
		p.name = "Flame"
		p.texture = soft
		p.material = add
		p.amount = 60
		p.lifetime = 0.8
		p.preprocess = 0.8
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = Vector2(17, 3)
		p.direction = Vector2.UP
		p.spread = 8
		p.gravity = Vector2(0, -130)
		p.initial_velocity_min = 40
		p.initial_velocity_max = 130
		p.scale_amount_min = 22.0 / soft.get_width()
		p.scale_amount_max = 50.0 / soft.get_width()
		var shrink := Curve.new()
		shrink.add_point(Vector2(0, 1))
		shrink.add_point(Vector2(1, 0.15))
		p.scale_amount_curve = shrink
		var ramp := Gradient.new()
		ramp.set_color(0, Color(1, 0.55, 0.16, 0.5))
		ramp.set_color(1, Color(0.8, 0.12, 0.03, 0))
		p.color_ramp = ramp
		n.add_child(p)
		n.scale = Vector2.ONE * near
		battle.field.add_child(n)
		_flames.append(n)

## For a moment everything is orange
func _flash() -> void:
	var r := ColorRect.new()
	r.color = Color(1, 0.45, 0.12, 0.12 + 0.13 * fires)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	battle.hud.add_child(r)
	battle.hud.move_child(r, 0)
	var t := r.create_tween()
	t.tween_property(r, "color:a", 0.0, 0.9)
	t.tween_callback(r.queue_free)
