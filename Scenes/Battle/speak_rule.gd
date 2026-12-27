extends BattleRule
class_name SpeakRule
## Nobody Asked Him: you can fight Murr, but talking works better. Three things are true,
## and you only know them if you looked around in his den first.

## clue: [button, what you say, what he does]
const TRUE := {
	"bell": ["About the bell", "\"The bell never rang. That was not your job. It was somebody else's.\"", "Murr stops. \"...It had a crack in it. I heard them say so. All winter.\""],
	"shoe": ["About the shoe", "\"You went back. After they shot you, you went back to look for them.\"", "Murr looks at the little shoe. \"I was too slow. I had an arrow in me.\""],
	"tally": ["About the marks", "\"Fifty-seven. You counted everyone who lived there. You still do.\"", "\"Fifty-seven,\" says Murr. \"Fifty-five got out. I check it every night, and it's always fifty-five.\""],
}
const WRONG := [
	["\"I've come to finish it\"", "\"Yes,\" says Murr. \"That's usually why people come.\""],
	["\"You should have shared\"", "\"I KNOW THAT,\" roars Murr, and the cave shakes."],
]
const NEEDED := 3

var said: Array[String] = []
## Ended by talking
var peace := false
var _hits := 0


func begin() -> void:
	battle.say("The big red demon stands up. He doesn't look angry. He looks tired.")
	_tell()

func _tell() -> void:
	show_sign("Murr is listening  %s" % ("●".repeat(said.size()) + "○".repeat(NEEDED - said.size())))

func options(c: Combatant, main: Array) -> Array:
	if not c.is_hero:
		return main + [{"text": "Wait", "value": {"wait": true}, "hint": "Do nothing."}]
	return [{"text": "Speak", "value": {"speak": true}, "hint": "Say something. What you can say depends on what you have seen in his den."}] + main

func perform(c: Combatant, value: Dictionary) -> void:
	if value.has("wait"):
		battle.say("%s waits." % c.name)
		await battle.wait(0.4)
		return
	if value.has("hold"):
		battle.say(["Murr lifts his claws, and lowers them again.", "Murr looks at the bell.", "Murr sighs. It smells of smoke."].pick_random())
		await battle.wait(0.7)
		return
	var line: String = value.get("say", "")
	if line == "":
		var list := []
		for k in TRUE:
			if player.flags.get("clue_" + k, false) and not k in said:
				list.append({"text": TRUE[k][0], "value": k, "hint": TRUE[k][1]})
		for i in WRONG.size():
			list.append({"text": WRONG[i][0], "value": "wrong%d" % i, "hint": "You could say that."})
		line = await battle._pick("What do you say?", list, false)
	if TRUE.has(line):
		said.append(line)
		battle.say("%s: %s" % [c.name, TRUE[line][1]])
		await battle.wait(1.4)
		battle.say("[color=#ffb07a]%s[/color]" % TRUE[line][2])
		await battle.wait(1.8)
		_tell()
		if said.size() >= NEEDED:
			battle.say("[color=#8cf07a]Murr sits down. \"You looked around first,\" he says. \"Nobody ever looks around first.\"[/color]")
			await battle.wait(2.2)
			peace = true
			make_peace()
	else:
		battle.say("%s: %s" % [c.name, WRONG[int(line.right(1))][0]])
		await battle.wait(0.9)
		battle.say("[color=#ff9d6b]%s[/color]" % WRONG[int(line.right(1))][1])
		_angrier(1.15)
		await battle.wait(1.4)

func _angrier(by: float) -> void:
	for f in battle.living(battle.foes):
		f.damage = roundi(f.damage * by)

func takes_hit(by: Combatant, _target: Combatant, _damage: int) -> bool:
	if not by.is_foe:
		_hits += 1
		_angrier(1.05)
		if _hits in [1, 4, 8]:
			battle.say("\"%s\"" % {1: "Of course", 4: "Go on, then", 8: "I would have moved, if you had asked"}[_hits])
	return false

## The more he listens, the less he fights
func own_choice(c: Combatant) -> Dictionary:
	if c.is_foe and randf() < 0.15 + 0.3 * said.size():
		return {"type": "rule", "value": {"hold": true}}
	return {}
