extends BattleRule
class_name WardenRule
## The last soldier of the mountain. Cold bronze hardly feels anything. Throw a coal at it, and it glows for three
## turns of its own: then you can hurt it, and it hurts you more.

const TURNS := 3
const COLD := 0.25
const ANGER := 1.3
## More health than its level says
const THICK := 1.15
const GLOW := Color(1.5, 0.95, 0.6)

var hot := 0
var _damage := 0
var _tired := false


func warden() -> Combatant:
	for f in battle.foes:
		if f.species.id() == "warden":
			return f
	return null

func begin() -> void:
	heavy_blows = true
	_damage = warden().damage
	warden().max_hp = roundi(warden().max_hp * THICK)
	warden().hp = warden().max_hp
	warden().unit.refresh(false)
	battle.say("[color=#ffb84d]Bronze, as thick as your arm. Behind you a bowl is burning.[/color]")
	_tell()

func _tell() -> void:
	if not warden().alive():
		show_sign("")
		return
	show_sign("The bronze glows for %d more turn%s" % [hot, "" if hot == 1 else "s"] if hot > 0 else "The bronze is cold")
	_sign.modulate = Color("ff9d4a") if hot > 0 else Color("9fb4d8")
	warden().unit.modulate = GLOW if hot > 0 else Color.WHITE

func options(_c: Combatant, main: Array) -> Array:
	if warden().alive():
		# second, so that it is always in view
		main.insert(1, {"text": "Throw coal", "value": {"coal": true}, "hint": "Heats the bronze for three of its turns. Hot bronze can be hurt, but it also hits harder."})
	return main

func perform(c: Combatant, _value: Dictionary) -> void:
	battle.say("%s throws a coal. [color=#ff9d4a]The bronze begins to glow.[/color]" % c.name)
	battle.sound("el_fire")
	hot = TURNS
	warden().damage = roundi(_damage * ANGER)
	warden().unit.popup("Hot!", Color("ff9d4a"), true)
	_tell()
	await battle.wait(0.8)

func takes_hit(_by: Combatant, target: Combatant, damage: int) -> bool:
	if target != warden() or hot > 0:
		return false
	battle.say("It rings like a bell. Cold bronze hardly feels anything.")
	battle._hurt(target, maxi(1, roundi(damage * COLD)), Color("9fb4d8"))
	return true

func after_turn(c: Combatant) -> void:
	if not warden().alive():
		_tell()
		return
	if c == warden() and hot > 0:
		hot -= 1
		if hot == 0:
			c.damage = _damage
			battle.say("The bronze is cold again.")
		_tell()
	if not _tired and warden().hp < warden().max_hp * 0.5:
		_tired = true
		battle.say("[color=#ffb07a]The Warden: HOLD THE GATE.[/color]")
		battle.announce("HOLD THE GATE.")
		await battle.wait(1.2)
