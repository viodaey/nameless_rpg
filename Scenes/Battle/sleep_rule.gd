extends BattleRule
class_name SleepRule
## The Wrong Note: the thing below the world must not wake up. Hitting it wakes it, playing the
## lullaby puts it back to sleep. The feral wolves around it can be fought as usual.

const START := 35.0
const PER_PHRASE := 15.0

var sleep := START
## Murr holds the crack, so everything hurts half as much
var murr_helps := true
var _phrase := 0


func sleeper() -> Combatant:
	for f in battle.foes:
		if f.species.id() == "sleeper":
			return f
	return null

func begin() -> void:
	# burning or poison must never finish it off
	sleeper().max_hp = 999999
	sleeper().hp = 999999
	sleeper().unit.hp_bar.hide()
	battle.say("Something as big as the world turns over in its sleep. The wolves have come down here to listen, and the song they know is wrong.")
	if murr_helps:
		battle.say("[color=#ffb07a]Murr puts his back against the crack and holds it. You take half the damage.[/color]")
	_tell()

func _tell() -> void:
	var n := int(sleep / 5.0)
	show_sign("Asleep  [%s%s]  %d%%" % ["|".repeat(n), ".".repeat(20 - n), int(sleep)])

func _change(by: float) -> void:
	sleep = clampf(sleep + by, 0, 100)
	var s := sleeper()
	if s and s.unit:
		s.unit.popup(("+%d zzz" if by > 0 else "%d zzz") % roundi(by), Color("8cf07a") if by > 0 else Color("ff9d6b"), by > 0)
	_tell()
	if sleep >= 100 and battle.result == "":
		battle.say("[color=#8cf07a]One long breath out. Then it is asleep, and so are the wolves.[/color]")
		await battle.wait(2.0)
		make_peace()

func options(c: Combatant, main: Array) -> Array:
	if c.is_hero:
		return [{"text": "Play", "value": {"play": true}, "hint": "Play the next part of the lullaby on the lute. Every right note makes it sleepier."}] + main
	return [{"text": "Hum", "value": {"hum": true}, "hint": "Hum along. Helps a little."}] + main

func perform(c: Combatant, value: Dictionary) -> void:
	if value.has("play"):
		var right: float = value.get("score", -1.0)
		if right < 0:
			right = await Lute.play("Part %d of the lullaby" % (_phrase % 3 + 1), quests.SONG.slice(_phrase % 3 * 4, _phrase % 3 * 4 + 4))
		_phrase += 1
		battle.say("%s plays. %s" % [c.name, "Every note is right." if right >= 1 else "It is almost right." if right > 0.4 else "The Sleeper frowns."])
		await _change(PER_PHRASE * right if right > 0 else -5.0)
		await battle.wait(0.6)
	elif value.has("hum"):
		battle.say("%s hums along." % c.name)
		await _change(4)
		await battle.wait(0.5)
	elif value.has("stir"):
		battle.say("[color=#ff9d6b]The Sleeper stirs, and the whole room moves.[/color]")
		await _change(-10)
		if not battle.instant:
			battle._shake_screen()
			c.unit.pose("strike", 0.6)
		for t in battle.living(battle.party):
			battle._deal(c, t, c.damage * 1.8, "fire")
		await battle.wait(0.8)

func takes_hit(by: Combatant, target: Combatant, damage: int) -> bool:
	if target == sleeper():
		battle.say("[color=#ff9d6b]%s wakes it up a little![/color]" % by.name)
		_change(-12)
		return true
	if murr_helps and by.is_foe:
		battle._hurt(target, maxi(1, damage / 2), Color("ff9d6b"))
		return true
	return false

func can_target(c: Combatant) -> bool:
	return c != sleeper()

func own_choice(c: Combatant) -> Dictionary:
	if c == sleeper():
		return {"type": "rule", "value": {"stir": true}}
	# nobody left to fight: sing along
	if c.is_guest and battle.living(battle.foes).size() == 1:
		return {"type": "rule", "value": {"hum": true}}
	return {}
