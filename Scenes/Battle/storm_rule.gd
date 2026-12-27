extends BattleRule
class_name StormRule
## Weather Permitting: every fourth turn, lightning hits whoever just did something.
## Waiting doesn't count, so you can pass the lightning on.

const TURNS := 4
var left := TURNS
var _waited := false


func begin() -> void:
	_tell()
	battle.say("[color=#ffe95c]The storm is right above you. Every fourth turn, lightning hits whoever moved last.[/color]")

func _tell() -> void:
	show_sign("The next one to act is struck by lightning!" if left == 1 else "Lightning strikes in %d turns" % left)
	_sign.modulate = Color("ffe95c") if left == 1 else Color.WHITE

func options(_c: Combatant, main: Array) -> Array:
	# second, so that it is always in view
	main.insert(1, {"text": "Wait", "value": {"wait": true}, "hint": "Do nothing. The storm doesn't notice you, and someone else gets the lightning."})
	return main

func perform(c: Combatant, _value: Dictionary) -> void:
	_waited = true
	battle.say("%s stands very still." % c.name)
	await battle.wait(0.4)

func after_turn(c: Combatant) -> void:
	if _waited:
		_waited = false
		return
	left -= 1
	if left > 0:
		_tell()
		return
	left = TURNS
	if c.alive():
		await _strike(c)
	_tell()

func _strike(c: Combatant) -> void:
	battle.say("[color=#ffe95c]Lightning strikes %s![/color]" % c.name)
	battle.sound("bolt")
	if not battle.instant:
		var b := Sprite2D.new()
		b.texture = load("res://textures/story/bolt.png")
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		b.scale = Vector2(6, 9)
		b.position = c.unit.position + Vector2(0, -290)
		b.z_index = 40
		battle.field.add_child(b)
		battle._shake_screen()
		var t := b.create_tween()
		t.tween_property(b, "modulate:a", 0.0, 0.45).set_delay(0.12)
		t.tween_callback(b.queue_free)
	# the captain of the storm is a little used to it
	var share := 0.12 if c.is_guest else 0.25
	battle._hurt(c, maxi(1, roundi(c.max_hp * share * calc.element_mult("elec", c.element))), Color("ffe95c"), true)
	await battle.wait(0.7)
