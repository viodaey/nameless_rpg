extends BossRule
class_name RoyRule
## Roy aims at one of you, with a bow that isn't there any more. When somebody else steps in front of that one,
## he can't let go. Nobody says why. You find out in Three Versions of the Same Fight, see memory_rule.gd.

const CHANCE := 0.4
const SHOT := 2.0
const MOVE := ["MOVE!", "MOVE! ...PLEASE.", "...NOT AGAIN."]

## Whoever stands between Roy and the one he aims at
var in_front: Combatant
var times := 0


func _init(name_ := "", lines_ := {}, change_ := 1.0) -> void:
	super(name_, lines_, change_)
	heavy_blows = false

func begin() -> void:
	super()
	roy().blow = "Aims at"

func roy() -> Combatant:
	return battle.foes[0]

## Somebody else is being aimed at, and nobody has done anything about it
func can_step(c: Combatant) -> bool:
	var at := roy().winding
	return at != null and at.alive() and at != c and (in_front == null or not in_front.alive())

func options(c: Combatant, main: Array) -> Array:
	if can_step(c):
		return [{"text": "Step in front", "value": {"front": true}, "hint": "Stand between Roy and %s." % roy().winding.name}] + main
	return main

func own_choice(c: Combatant) -> Dictionary:
	if c != roy():
		return {}
	if c.winding:
		return {"type": "rule", "value": {"shoot": true}}
	if c.turns > 1 and c.taunted_by() == null and randf() < CHANCE:
		return {"type": "rule", "value": {"aim": battle.living(battle.party).pick_random()}}
	return {}

func perform(c: Combatant, value: Dictionary) -> void:
	if value.has("front"):
		in_front = c
		battle.say("%s steps in front of %s." % [c.name, roy().winding.name])
		c.unit.popup("In front", Color("9fd0ff"))
		show_sign("%s stands in front of %s" % [c.name, roy().winding.name])
		await battle.wait(0.8)
	elif value.has("aim"):
		c.winding = value["aim"]
		in_front = null
		battle.say("[color=#ffb84d]Roy lifts his hands, as if there is a bow in them. He aims at %s![/color]" % c.winding.name)
		battle.sound("notice")
		battle.announce("He aims at %s!" % c.winding.name)
		battle._refresh(c)
		battle._refresh(c.winding)
		await battle.wait(1.0)
	else:
		await _shoot(c)

func _shoot(c: Combatant) -> void:
	var at := c.winding
	var brave := in_front
	c.winding = null
	in_front = null
	show_sign("")
	battle._refresh(at)
	battle._refresh(c)
	if brave and brave.alive() and at.alive():
		var line: String = MOVE[mini(times, MOVE.size() - 1)]
		times += 1
		battle.say("[color=#ffb07a]%s: %s[/color]" % [who, line])
		battle.announce(line)
		await battle.wait(1.4)
		battle.say("[color=#8cf07a]His hands are shaking. He doesn't let go.[/color]")
		await battle.wait(1.2)
		return
	if not at.alive():
		at = battle.living(battle.party).pick_random()
	battle.say("Roy lets go. You can't see an arrow, but %s is hit." % at.name)
	battle.sound("hit_big")
	battle._play_fx("gash", at)
	battle._deal(c, at, c.damage * SHOT, "none")
	await battle.wait(0.8)
