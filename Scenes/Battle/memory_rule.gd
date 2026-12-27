extends BattleRule
class_name MemoryRule
## Three Versions of the Same Fight. In "roy" everything you do is a triumph. In "wenna" you
## can't win by fighting: stand in front of Murr until Roy lowers the bow.

const STANDS := 3

var version := "roy"
## Wenna attacked. That is not what happened
var broken := false
var _stood := 0
var _boasts := 0


static func of(v: String) -> MemoryRule:
	var r := MemoryRule.new()
	r.version = v
	return r

func begin() -> void:
	battle.can_escape = false
	if version == "roy":
		battle.party[0].name = "Roy (very handsome)"
		# he never asked what the demon is called
		for i in battle.foes.size():
			battle.foes[i].name = "Demon " + "ABCD"[i]
			battle.foes[i].unit.name_label.text = "Demon %s  Lv %d" % ["ABCD"[i], battle.foes[i].lvl]
		show_sign("The way Roy tells it")
		battle.say("\"There were three of them,\" says Roy. \"Each one as big as a house.\"")
	else:
		show_sign("The way Wenna remembers it")
		# he is what this is all about, but he isn't fighting
		var murr := Combatant.from_species(Enemy.by_id("murr"), 8)
		murr.is_foe = false
		murr.name = quests.demon()
		battle._add_unit(murr, Vector2(330, 500))
		battle.say("It is cold. Behind you %s is bleeding, and singing on. In front of you Roy has another arrow on his bow. The song isn't finished." % quests.demon(false))

func options(_c: Combatant, main: Array) -> Array:
	if version == "roy":
		return [main[0]]
	return [
		{"text": "Stand", "value": {"stand": true}, "hint": "Stay where you are, between the bow and the song. Do nothing else."},
		main[0],
	]

func perform(c: Combatant, value: Dictionary) -> void:
	if value.has("aim"):
		battle.say(["Roy pulls the bow. \"Move, Wenna!\"", "Roy pulls the bow again. His hands are shaking.", "Roy pulls the bow, and looks at you for a long time."][mini(_stood, 2)])
		await battle.wait(1.3)
		var t: Combatant = battle.party[0]
		if _stood < 2:
			battle.say("The arrow only just misses. It scratches your arm.")
			battle._hurt(t, maxi(1, t.max_hp / 5), Color("ff9d6b"))
		else:
			battle.say("He doesn't let go.")
		await battle.wait(0.9)
		return
	_stood += 1
	battle.say("%s stands still. %s" % [c.name, ["\"You promised to leave that thing in the boat.\"", "\"I don't forgive Murr either, Roy. We need his voice.\"", "She doesn't say anything any more. She starts to sing his four notes."][mini(_stood, 3) - 1]])
	show_sign("The way Wenna remembers it  %s" % ("●".repeat(mini(_stood, STANDS)) + "○".repeat(maxi(0, STANDS - _stood))))
	await battle.wait(1.6)
	if _stood >= STANDS:
		battle.say("[color=#8cf07a]Roy lowers the bow.[/color]")
		await battle.wait(1.6)
		make_peace()

func takes_hit(by: Combatant, target: Combatant, _damage: int) -> bool:
	if version == "wenna":
		broken = true
		battle.say("The snow stops in the air. [color=#ff9d6b]That is not what happened.[/color]")
		battle.result = "lost"
		return true
	if by.is_foe:
		target.unit.popup("Missed!", Color.WHITE)
		battle.say("\"It missed, of course,\" says Roy.")
		return true
	battle.say(["\"BAM! Nine thousand damage!\"", "\"And then I did it again, with my eyes closed.\"", "\"The last one was crying. Out of respect.\""][mini(_boasts, 2)])
	_boasts += 1
	battle._hurt(target, 9999, Color("ffd76b"), true)
	return true

func own_choice(c: Combatant) -> Dictionary:
	return {"type": "rule", "value": {"aim": true}} if version == "wenna" and c.is_foe else {}
