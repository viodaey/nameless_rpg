extends "res://tests/murr_tests.gd"
## Plays the whole game as one long row of fights, from the first morning to the finale: xp, potions, cards
## and captured monsters carry over. It shows how high you are when you get somewhere, and where you get stuck.
##   godot --headless --path . res://tests/play_tests.tscn -- run            (or run:0.5 for somebody in a hurry)
## The number of ordinary fights per area is a guess at what you meet on the way through.
## Whoever loses goes back to the camp, does EXTRA more fights around there, and tries again.

const EXTRA := 2
const GIVE_UP := 12
const RUNS := 12
## [what, map, zone, amount]  ["story", name]  ["do", what]
const ROUTE := [
	["walk", "overworld", 0, 3], ["story", "wolves"], ["do", "rescued"],
	["walk", "overworld", 2, 4], ["walk", "overworld", 1, 3], ["do", "camp"],
	["walk", "overworld", 2, 2], ["walk", "Forest", 0, 3], ["story", "orcs"], ["do", "fireball"],
	["walk", "Forest", 0, 2], ["story", "hanne"], ["do", "cards"], ["walk", "Forest", 1, 4], ["story", "bear"], ["do", "bear"],
	["do", "home"], ["walk", "shore", 1, 4], ["story", "storm1"], ["walk", "shore", 0, 3], ["story", "storm2"], ["do", "storm"],
	["walk", "muster", 0, 5], ["walk", "bells", 0, 3], ["story", "warden"], ["do", "camp"], ["story", "murr"], ["do", "murr"],
	["story", "drowned"], ["do", "toll"], ["walk", "Forest2", 0, 6], ["story", "ent"], ["do", "ent"],
	["walk", "saltmere", 0, 6], ["story", "chimney"], ["do", "saltmere"],
	["walk", "cave_001", 0, 7], ["story", "graves"], ["do", "order"], ["story", "roy"], ["do", "roy"],
	["story", "bones"], ["do", "bones"], ["walk", "Deadland", 0, 7], ["story", "raid"], ["do", "camp"], ["story", "orchard"], ["do", "orchard"], ["story", "flock"], ["story", "voices"], ["story", "caller"],
]

var _potions := 0
var _cards := 0
var _trips := 0
var _below: MapScene


func story(name: String) -> Dictionary:
	var s := Areas.STORY
	match name:
		"wolves": return {"enemies": ["wolfearth_evo1", "wolfnature_evo1"], "lvl": 1, "guest": Enemy.by_id("hooded_figure"), "guest_hp": 0.6}
		"orcs": return {"enemies": ["orc_evo2", "orc_evo1", "orc_evo1"], "lvls": s["orcs"], "guests": [Enemy.by_id("PixieFire"), Enemy.by_id("PixieWater")], "guest_lvl": s["pixies"], "guest_hp": 0.7, "rule": BossRule.new("Orc", {0.5: []}, 1.1)}
		"hanne": return {"enemies": ["wolfnature_evo1", "wolfnature_evo1"], "lvl": s["hanne"]}
		"bear": return {"enemies": ["warbear_evo1", "warbear_evo1"], "lvl": s["bear"]}
		"storm1": return {"enemies": ["birdman_evo1", "birdman_evo1"], "lvl": s["storm"][0], "guest": Enemy.by_id("azuur"), "rule": StormRule.new()}
		"storm2": return {"enemies": ["birdman_Evo2", "birdman_evo1", "birdman_evo1"], "lvl": s["storm"][1], "guest": Enemy.by_id("azuur"), "rule": StormRule.new()}
		"warden": return {"enemies": ["warden"] + ["cinderwraith", "cinderwraith"].slice(0, inv.itemInventory.monsterlist.size()), "lvls": s["warden"], "rule": WardenRule.new()}
		"murr": return {"enemies": ["murr"], "lvl": s["murr"], "rule_new": true}
		"drowned": return {"enemies": ["drowned", "drowned"], "lvl": s["drowned"]}
		"ent": return {"enemies": ["elder_ent"], "lvl": s["ent"], "rule": BossRule.new("", {0.75: [], 0.5: [], 0.25: []}, 0.88, true)}
		"chimney": return {"enemies": ["hearth_golem"], "lvl": s["chimney"], "rule": HearthRule.new()}
		"graves": return {"enemies": ["cantor", "skellywarrior_evo1"], "lvl": s["graves"]}
		"roy": return {"enemies": ["roy_the_terrible"], "lvl": s["roy"], "rule": BossRule.new("", {0.75: [], 0.5: [], 0.2: []}, 1.07)}
		"flock": return {"enemies": ["birdman_Evo2", "birdman_evo3", "birdman_Evo2"], "lvl": s["flock"]}
		"voices": return {"enemies": ["cinderwraith", "cinderwraith", "cinderwraith"], "lvl": s["voices"]}
		"bones": return {"enemies": ["skellywarrior_evo1", "skellywarrior_evo1"], "lvl": s["bones"]}
		"raid": return {"enemies": ["orc_evo3", "orc_evo2", "orc_evo2"], "lvls": s["raid"], "rule": BossRule.new("Orc", {0.6: [], 0.3: []}, 1.05)}
		"orchard": return {"enemies": ["old_orchard"], "lvl": s["orchard"], "rule": BossRule.new("", {0.7: [], 0.4: []}, 0.85, true)}
		"caller": return _below.setup_fight()
	return {}

## What you are given along the way
func deed(name: String) -> void:
	match name:
		"rescued":
			player.full_heal()
			got([[0, 4], [2, 2]])
		"fireball": player.learn("Fireball_1")
		"cards":
			player.flags["capture"] = true
			got([[1, 5]])
			inv.add_monster(monSlot.create(Enemy.by_id("wolfnature_evo1"), Areas.STORY["hanne"]))
		"bear": got([[5, 1], [3, 1], [2, 3], [0, 2]])
		"home":
			quests.finish("hanne")
			quests.finish("morning")
			got([[1, 3], [0, 2]])
			player.learn("Multistrike_1")
		"storm":
			quests.finish("storm")
			quests.finish("minutes")
			got([[0, 3], [1, 3]])
		"murr":
			quests.finish("murr")
			player.learn("keepWarm_1")
			got([[5, 3], [4, 2]])
		"toll":
			quests.finish("toll")
			got([[5, 2], [0, 3]])
		"ent":
			quests.finish("bedtime")
			got([[5, 2], [0, 3], [4, 1]])
		"saltmere":
			quests.finish("hearths")
			got([[0, 3], [4, 4]])
		"order":
			quests.finish("order")
			got([[4, 4], [0, 3]])
		"roy": quests.finish("bones")
		"bones": quests.finish("versions")
		"orchard":
			quests.finish("orchard")
			got([[4, 2], [2, 10]])
	rest()

func got(things: Array) -> void:
	for t in things:
		inv.add_item(inv.item_id[t[0]], t[1])

func rest() -> void:
	player.full_heal()
	for l in player.pending_moves():
		player.flags["move_%d" % l] = player.CHOICES[l][l % 2]
		player.learn(player.CHOICES[l][l % 2])
	# the strongest ones fight
	inv.itemInventory.monsterlist.sort_custom(func(a, b): return a.damage() * a.max_hp() > b.damage() * b.max_hp())

## Somebody who plays well, but not perfectly
func decent(c: Combatant, b) -> Dictionary:
	if b.rule is WardenRule:
		var w: Combatant = b.rule.warden()
		if w.alive() and b.living(b.foes).size() == 1 and b.rule.hot == 0:
			return {"type": "rule", "value": {"coal": true}}
	if b.rule is SpeakRule:
		return _drink(c, careful(c, b))
	if b.rule is HearthRule and b.rule.left == 1:
		return {"type": "rule", "value": {"wait": true}}
	if b.rule is ChoirRule:
		return _drink(c, choir(c, b, [0.75, 0.75, 1.0].pick_random()))
	var foes: Array = b.living(b.foes)
	if foes.size() == 1 and player.can_capture() and b.rule == null and inv.itemInventory.monsterlist.size() < 4 and foes[0].species.catch_rate > 0:
		for card in [inv.item_id[5], inv.item_id[1]]:
			if inv.count(card) > 0 and b.capture_chance(card, foes[0]) >= 35:
				_cards += 1
				return {"type": "item", "item": card, "targets": [foes[0]]}
	return _drink(c, smart(c, b) if randf() < 0.7 else simple(c, b))

func _drink(_c: Combatant, todo: Dictionary) -> Dictionary:
	if todo["type"] == "item" and todo["item"] == inv.item_id[0]:
		_potions += 1
	return todo

func ordinary(map: String, zone: int) -> bool:
	var z: Dictionary = Areas.zones(map)[zone]
	# nobody walks on with half a party
	if player.health < player.max_health * 0.45 or inv.party().any(func(m): return m.hp < m.max_hp() * 0.3):
		_trips += 1
		rest()
	var b := await fight({"enemies": [Areas.pick(z).id()], "group": true, "lvl": randi_range(z["lvl"][0], z["lvl"][1])}, decent)
	var won: bool = b.result == "won"
	b.free()
	if not won:
		rest()
	return won

func test_run(pace := "1") -> void:
	inv.drops = {0: 7, 1: 14, 2: 12, 3: 5, 4: 3}
	_below = load(MAPS["below"]).instantiate()
	var table := []
	for r in RUNS:
		new_game(1)
		player.forget_all()
		inv.drops = {0: 7, 1: 14, 2: 12, 3: 5, 4: 3}
		var last := ["", 0]
		for i in ROUTE.size():
			var step: Array = ROUTE[i]
			if table.size() <= i:
				table.append({"won": 0, "tries": 0, "stuck": 0, "lvl": 0.0, "team": 0.0, "hp": 0.0, "turns": 0.0, "potions": 0.0, "used": 0.0, "trips": 0.0, "n": 0})
			var row: Dictionary = table[i]
			_potions = 0
			_trips = 0
			if step[0] == "do":
				deed(step[1])
				continue
			row["lvl"] += player.lvl
			row["team"] += _team()
			row["potions"] += inv.count(inv.item_id[0])
			if step[0] == "walk":
				last = [step[1], step[2]]
				for n in maxi(1, roundi(step[3] * float(pace))):
					row["n"] += 1
					row["won"] += int(await ordinary(step[1], step[2]))
			else:
				rest()
				var tries := 0
				while true:
					tries += 1
					var b := await fight(story(step[1]), decent)
					var won: bool = b.result == "won"
					row["turns"] += b.party[0].turns
					if tries == 1:
						row["won"] += int(won)
						row["hp"] += float(b.party[0].hp) / b.party[0].max_hp
					b.free()
					rest()
					if won or tries >= GIVE_UP:
						row["stuck"] += int(not won)
						break
					for n in EXTRA:
						await ordinary(last[0], last[1])
				row["tries"] += tries
				row["n"] += 1
			row["used"] += _potions
			row["trips"] += _trips
	print("pace %s, %d runs" % [pace, RUNS])
	for i in ROUTE.size():
		var row: Dictionary = table[i]
		var s: Array = ROUTE[i]
		if s[0] == "walk":
			print("  %-14s lvl %4.1f team %4.1f   won %3d%%   potions %4.1f used %.1f   back to camp %.1f" % ["%s %d" % [s[1], s[2]], row["lvl"] / RUNS, row["team"] / RUNS,
				row["won"] * 100 / row["n"], row["potions"] / RUNS, row["used"] / RUNS, row["trips"] / RUNS])
		elif s[0] == "story":
			print("* %-14s lvl %4.1f team %4.1f   won %3d%%   first try, %.1f tries, %d stuck, %d%% hp left, %.0f turns, potions used %.1f" % [s[1], row["lvl"] / RUNS, row["team"] / RUNS,
				row["won"] * 100 / RUNS, float(row["tries"]) / RUNS, row["stuck"], row["hp"] * 100 / RUNS, row["turns"] / row["tries"], row["used"] / RUNS])
			check(row["stuck"] == 0, "nobody gets stuck at %s" % s[1])
	print("  end: level %d" % player.lvl)
	_below.free()

func _team() -> float:
	var p := inv.party()
	return 0.0 if p.is_empty() else p.reduce(func(sum, m): return sum + m.lvl, 0.0) / p.size()
