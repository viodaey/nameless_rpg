extends BattleRule
class_name HearthRule
## No Wood Needed: every third turn of your side, the hearth calls. Whoever does something then, obeys, and it heals.
## Whoever waits leaves it with nothing, and it gets weaker.

const TURNS := 3
var left := TURNS
var _waited := false


func begin() -> void:
	_tell()
	battle.say("[color=#ffb84d]The chimney gets up. The fire is still in it. Every third turn it calls. Don't come.[/color]")

func _tell() -> void:
	AudioPlayer.calling = 0.6 if left == 1 and not battle.instant else 0.0
	show_sign("It calls: \"come\". Wait!" if left == 1 else "It calls in %d turns" % (left - 1))
	_sign.modulate = Color("ff8fb0") if left == 1 else Color.WHITE

func options(_c: Combatant, main: Array) -> Array:
	# second, so that it is always in view
	main.insert(1, {"text": "Wait", "value": {"wait": true}, "hint": "Do nothing. When the fire calls and nobody comes, it burns lower."})
	return main

func perform(c: Combatant, _value: Dictionary) -> void:
	_waited = true
	battle.say("%s stays where they are." % c.name)
	await battle.wait(0.4)

func after_turn(c: Combatant) -> void:
	if c.is_foe:
		return
	left -= 1
	var waited := _waited
	_waited = false
	if left > 0:
		_tell()
		return
	left = TURNS
	battle.sound("call")
	for f in battle.living(battle.foes):
		if waited:
			battle.say("[color=#ffb84d]It calls, and nobody comes. The fire shrinks.[/color]")
			battle._hurt(f, maxi(1, roundi(f.max_hp * 0.1)), Color("ffb84d"), true)
		else:
			battle.say("[color=#ff8fb0]It calls, and %s comes. The fire grows.[/color]" % c.name)
			battle._heal(f, roundi(f.max_hp * 0.16))
	await battle.wait(0.8)
	_tell()
