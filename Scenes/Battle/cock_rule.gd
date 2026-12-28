extends BossRule
class_name CockRule
## The weathercock runs on a spring. After a few turns it has run down, and stands still: then every blow counts double.
## After that it winds itself up again, a bit tighter every time, unless somebody holds the key.

const TURNS := 4
const OPEN := 2
const TIGHTER := 1.1
## More health and force than its level says
const THICK := 1.7
const FORCE := 1.2
const STILL := Color(0.72, 0.76, 0.86)

var spring := TURNS
var stopped := false
## Whoever holds the key. That works once each time it stands still
var holder: Combatant
var held := false


func _init() -> void:
	super("The Weathercock", {})

func cock() -> Combatant:
	return battle.foes[0]

func begin() -> void:
	super()
	cock().max_hp = roundi(cock().max_hp * THICK)
	cock().hp = cock().max_hp
	cock().damage = roundi(cock().damage * FORCE)
	cock().unit.refresh(false)
	battle.say("[color=#ffb84d]Something ticks inside it. The key in its back is turning.[/color]")
	_tell()

func _tell() -> void:
	if not cock().alive():
		show_sign("")
		return
	cock().unit.modulate = STILL if stopped else Color.WHITE
	if not stopped:
		show_sign("The spring runs down in %d turn%s" % [spring, "" if spring == 1 else "s"])
	elif holder:
		show_sign("%s holds the key. It can't wind itself up" % holder.name)
	else:
		show_sign("It stands still. Every blow counts double")
	_sign.modulate = Color("8cf07a") if stopped else Color("ffd76b")

func options(_c: Combatant, main: Array) -> Array:
	if stopped and not held and cock().alive():
		main.insert(1, {"text": "Hold the key", "value": {"hold": true}, "hint": "It can't wind itself up on its next turn, but it shakes you off."})
	return main

func perform(c: Combatant, value: Dictionary) -> void:
	if value.has("hold"):
		holder = c
		held = true
		battle.say("%s grabs the key with both hands." % c.name)
		c.unit.popup("Holds the key", Color("9fd0ff"))
	elif holder and holder.alive():
		battle.say("The key turns, and stops. %s is thrown off." % holder.name)
		battle.sound("hit_big")
		battle._hurt(holder, maxi(1, roundi(c.damage * 0.6)), Color.WHITE)
		holder = null
	else:
		holder = null
		held = false
		stopped = false
		spring = TURNS
		c.damage = roundi(c.damage * TIGHTER)
		battle.say("[color=#ffb84d]The key turns by itself, a bit further than last time.[/color]")
		battle.announce("It winds itself up!")
		battle.sound("lever")
	_tell()
	await battle.wait(0.9)

func own_choice(c: Combatant) -> Dictionary:
	return {"type": "rule", "value": {"wind": true}} if c == cock() and stopped else {}

func takes_hit(_by: Combatant, target: Combatant, damage: int) -> bool:
	if target != cock() or not stopped:
		return false
	battle._hurt(target, damage * OPEN, Color("8cf07a"), true)
	return true

func after_turn(c: Combatant) -> void:
	if c == cock() and c.alive() and not stopped and spring > 0:
		spring -= 1
		if spring == 0:
			stopped = true
			held = false
			if c.winding:
				var at := c.winding
				c.winding = null
				battle._refresh(at)
				battle._refresh(c)
			battle.say("[color=#8cf07a]Tick. Tick. ... It stands still, with one foot in the air.[/color]")
			battle.announce("It has run down!")
			await battle.wait(1.0)
	_tell()

