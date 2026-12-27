extends BattleRule
class_name ChoirRule
## The last stand. Three voices hold the song together: the sky (Azuur), the mountain (Murr) and the towns (Roy).
## The hero plays, and every steady voice makes that count for more. The Caller pulls the voices apart and calls
## your monsters over. Somebody has to steady them. Hitting it only makes it stronger.

const NAMES := ["sky", "mountain", "towns"]
const SINGERS := ["Azuur", "Murr", "Roy"]
const STATES := ["silent", "wavers", "steady"]
const COLORS := ["ff7a5a", "ffd76b", "8cf07a"]
const START := 8.0
const PER_FRIEND := 3.0
## What a perfect phrase is worth by itself, and for each steady voice (half for one that wavers)
const PLAY := 3.5
const PER_VOICE := 3.0
const HUM := 1.5
const HIT := -6.0
## Damage of the scream, in blows
const FIRE := 2.3
## How well the last four notes have to be played
const LAST_NOTES := 0.75

var harmony := START
var voices: Array[int] = [2, 2, 2]
## Without Murr nobody really knows the middle part
var murr_sings := true
## Friends who came along because you asked them
var friends := 0
var _phrase := 0
var _act := 0
var _part := 0


func caller() -> Combatant:
	for f in battle.foes:
		if f.species.id() == "caller":
			return f
	return null

func begin() -> void:
	# burning or poison must never finish it off
	caller().max_hp = 999999
	caller().hp = 999999
	caller().unit.info.hide()
	harmony = START + PER_FRIEND * friends
	if not murr_sings:
		voices[1] = 1
	battle.say("[color=#ff9d6b]\"COME.\"[/color] You can't beat it. Play the song, and keep the three voices together.")
	if friends > 0:
		battle.say("[color=#8cf07a]Behind you %d more voice%s join%s in.[/color]" % [friends, "" if friends == 1 else "s", "s" if friends == 1 else ""])
	if not murr_sings:
		battle.say("[color=#ffb07a]Nobody here knows the mountain's part. You hum what you remember of it.[/color]")
	_tell()

func highest(i: int) -> int:
	return 1 if i == 1 and not murr_sings else 2

func _tell() -> void:
	var n := int(harmony / 5.0)
	var parts := []
	for i in 3:
		parts.append("%s: %s" % [NAMES[i].capitalize(), STATES[voices[i]]])
	show_sign("The song  [%s%s]  %d%%\n%s" % ["|".repeat(n), ".".repeat(20 - n), int(harmony), "     ".join(parts)])
	# its head is on the right
	_sign.position.x = 130
	_sign.modulate = Color(COLORS[voices.min()])

func _change(by: float) -> void:
	harmony = clampf(harmony + by, 0, 100)
	var c := caller()
	if c and c.unit:
		c.unit.popup("%+d" % roundi(by), Color("8cf07a") if by > 0 else Color("ff9d6b"), by > 0)
	_tell()

func ready_to_end() -> bool:
	return harmony >= 100

## What a perfect phrase is worth now
func worth() -> float:
	return PLAY + PER_VOICE * (voices[0] + voices[1] + voices[2]) / 2.0

func can_steady() -> bool:
	return range(3).any(func(i): return voices[i] < highest(i)) or battle.living(battle.party).any(func(p): return p.statuses.has("listen"))

func fallen_hero() -> Combatant:
	for p in battle.party:
		if p.is_hero and not p.alive():
			return p
	return null

func _help_up(c: Combatant) -> void:
	var hero := fallen_hero()
	if hero == null:
		return
	battle.say("%s pulls %s up. \"Keep playing!\"" % [c.name, hero.name] if c.slot == null else "%s pushes %s back up." % [c.name, hero.name])
	hero.hp = maxi(1, roundi(hero.max_hp * 0.35))
	hero.unit.revive()
	battle._refresh(hero)
	await battle.wait(0.6)

func options(c: Combatant, main: Array) -> Array:
	var mine := []
	if c.is_hero:
		mine.append({"text": "Play", "value": {"play": true}, "hint": "The four notes that went wrong that night." if ready_to_end()
				else "Counts for more when the voices are steady."})
	else:
		mine.append({"text": "Hum", "value": {"hum": true}, "hint": "Hum along. Helps a little."})
	var hero := fallen_hero()
	if hero:
		# without the hero there is nobody to play
		mine.push_front({"text": "Help up", "value": {"help": true}, "hint": "Get %s back on their feet." % hero.name})
	mine.append({"text": "Steady", "value": {"steady": true}, "disabled": not can_steady(),
			"hint": "Help the weakest voice. Wakes your monsters." if can_steady() else "Every voice is steady."})
	return mine + main.filter(func(o): return not o["value"] is String or o["value"] != "escape")

func perform(c: Combatant, value: Dictionary) -> void:
	if value.has("play"):
		await _play(c, value.get("score", -1.0))
	elif value.has("steady"):
		await _steady(c)
	elif value.has("help"):
		await _help_up(c)
	elif value.has("hum"):
		battle.say("%s hums along." % c.name)
		_change(HUM)
		await battle.wait(0.5)
	elif value.has("pull"):
		await _pull()
	elif value.has("lure"):
		await _lure()
	elif value.has("fire"):
		await _fire(c)

func _play(c: Combatant, score: float) -> void:
	if ready_to_end():
		if score < 0:
			score = await Lute.play("The four notes that went wrong", quests.SONG.slice(4, 8))
		if score >= LAST_NOTES:
			battle.say("[color=#8cf07a]Every voice hits the note. This time nobody shoots.[/color]")
			battle.announce("...")
			await battle.wait(2.4)
			make_peace()
			return
		battle.say("%s plays. Not quite. The voices lose each other for a moment." % c.name)
		_change(-20)
		await battle.wait(0.8)
		return
	if score < 0:
		score = await Lute.play(["The part of the sky", "The part of the mountain", "The part of the towns"][_phrase % 3], quests.SONG.slice(_phrase % 3 * 4, _phrase % 3 * 4 + 4))
	_phrase += 1
	battle.say("%s plays. %s" % [c.name, "Every note is right." if score >= 1 else "It is almost right." if score > 0.4 else "The Caller smiles."])
	_change(worth() * score if score > 0 else -4.0)
	if voices[2] == 2:
		# the towns: warmth without a fire
		for p in battle.living(battle.party):
			if p.hp < p.max_hp:
				battle._heal(p, maxi(1, roundi(p.max_hp * 0.05)))
	await _next_part()
	await battle.wait(0.6)

func _steady(c: Combatant) -> void:
	var awake := []
	for p in battle.living(battle.party):
		if p.statuses.has("listen"):
			p.statuses.erase("listen")
			battle._refresh(p)
			awake.append(p.name)
	if not awake.is_empty():
		battle.say("%s calls %s back." % [c.name, " and ".join(awake)])
	var worst := -1
	for i in 3:
		if voices[i] < highest(i) and (worst < 0 or voices[i] < voices[worst]):
			worst = i
	if worst >= 0:
		voices[worst] += 1
		battle.sound("bell", -8)
		battle.say("%s sings along with the %s. [color=#%s]It %s.[/color]" % [c.name, NAMES[worst], COLORS[voices[worst]], "is steady again" if voices[worst] == 2 else "wavers, but it is there"])
	_tell()
	await battle.wait(0.5)

## The further the song gets, the harder it tries
func _next_part() -> void:
	var now := 0 if harmony < 40 else 1 if harmony < 75 else 2
	if now <= _part:
		if ready_to_end():
			battle.say("[color=#8cf07a]All the voices are together. Only the four notes are left.[/color]")
		return
	_part = now
	battle.sound("call")
	if now == 1:
		battle.announce("It remembers their names")
		battle.say("[color=#ff9d6b]\"ROY. SHE IS HERE. %sAZUUR, THEY ARE STILL FALLING.\"[/color]" % ("MURR, MY GENERAL. " if murr_sings else ""))
	else:
		battle.announce("Everything calls at once")
		battle.say("[color=#ff9d6b]Every hearth in the world opens its mouth.[/color]")
	await battle.wait(1.4)
	if ready_to_end():
		battle.say("[color=#8cf07a]All the voices are together. Only the four notes are left.[/color]")

func _scream(c: Combatant) -> void:
	battle.sound("call")
	if battle.instant:
		return
	AudioPlayer.calling = 1.0
	battle.create_tween().tween_property(AudioPlayer, "calling", 0.0, 1.5).set_delay(0.6)
	c.unit.pose("strike", 0.7)

func _pull() -> void:
	_scream(caller())
	for n in (2 if _part == 2 else 1):
		var up := range(3).filter(func(i): return voices[i] > 0)
		if up.is_empty():
			break
		# whoever sings best is what it can stand least
		up.shuffle()
		up.sort_custom(func(a, b): return voices[a] > voices[b])
		var i: int = up[0]
		voices[i] -= 1
		var who: String = SINGERS[i] if i != 1 or murr_sings else "Your humming"
		battle.say("[color=#ff9d6b]%s[/color] %s %s." % [["\"FLY HOME.\"", "\"OBEY.\"", "\"ROY? IT'S ME.\""][i], who, "falls silent" if voices[i] == 0 else "falters"])
	_tell()
	await battle.wait(0.9)

func _lure() -> void:
	_scream(caller())
	var monsters: Array = battle.living(battle.party).filter(func(p): return p.slot != null and not p.statuses.has("listen"))
	if monsters.is_empty():
		await _fire(caller())
		return
	if voices[0] == 2:
		battle.say("It calls your monsters. [color=#8cf07a]Azuur sings over it, and they stay.[/color]")
		await battle.wait(0.8)
		return
	battle._inflict(caller(), monsters.pick_random(), "listen", 2)
	await battle.wait(0.8)

func _fire(c: Combatant) -> void:
	battle.say("[color=#ff9d6b]The Caller screams, and the ground burns.[/color]")
	_scream(c)
	if voices[1] == 2:
		battle.say("[color=#ffb07a]Murr holds the crack. Half of it gets through.[/color]")
	if not battle.instant:
		battle._shake_screen()
	for t in battle.living(battle.party):
		battle._deal(c, t, c.damage * (FIRE + 0.2 * _part), "fire")
	await battle.wait(0.8)

func takes_hit(by: Combatant, target: Combatant, damage: int) -> bool:
	if target == caller():
		battle.say("[color=#ff9d6b]%s hits it, and it grows![/color]" % by.name)
		_change(HIT)
		return true
	if by.is_foe and voices[1] == 2:
		battle._hurt(target, maxi(1, damage / 2), Color("ff9d6b"))
		return true
	return false

func can_target(c: Combatant) -> bool:
	return c != caller()

func own_choice(c: Combatant) -> Dictionary:
	if c == caller():
		var plan: Array = [["pull", "fire"], ["pull", "lure", "fire"], ["pull", "fire", "lure"]][_part]
		_act += 1
		return {"type": "rule", "value": {plan[(_act - 1) % plan.size()]: true}}
	# nobody left to fight: sing along
	if c.is_guest and battle.living(battle.foes).size() == 1:
		return {"type": "rule", "value": {"hum": true}}
	return {}
