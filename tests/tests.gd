extends Node
## Run with:  godot --headless --path . res://tests/tests.tscn
## or only some parts, which can run side by side:  ... tests.tscn -- maps save
## (parts: formulas species inventory statuses capture maps walking redrawn spawning save story rescue input ride storm murr bones versions song lute chapters crystal title surprise hearths hearthfights morning bedtime order orchard toll minutes areas lesson early areafights secrets habits cursor,
##  balance, or one row of it such as balance:Forest)
## Exit code is the number of failed checks.

const BATTLE := preload("res://Scenes/Battle/battle.tscn")
const MAPS := {
	"overworld": "res://Scenes/Overworld/overworld.tscn",
	"H1": "res://Scenes/H1/H1.tscn",
	"Forest": "res://Scenes/Forest/Forest.tscn",
	"Forest2": "res://Scenes/Forest2/Forest2.tscn",
	"cave_001": "res://Scenes/Cave/cave_001.tscn",
	"cave_00b": "res://Scenes/Cave/cave_00b.tscn",
	"crypt_a": "res://Scenes/Cave/crypt_a.tscn",
	"crypt_b": "res://Scenes/Cave/crypt_b.tscn",
	"Deadland": "res://Scenes/Deadland/Deadland.tscn",
	"river": "res://Scenes/Story/river.tscn",
	"shore": "res://Scenes/Story/shore.tscn",
	"den": "res://Scenes/Story/den.tscn",
	"gate": "res://Scenes/Story/gate.tscn",
	"town": "res://Scenes/Story/town.tscn",
	"skyway": "res://Scenes/Story/skyway.tscn", "lastcity": "res://Scenes/Story/lastcity.tscn",
	"muster": "res://Scenes/Story/muster.tscn",
	"bells": "res://Scenes/Story/bells.tscn",
	"crater": "res://Scenes/Story/crater.tscn",
	"below": "res://Scenes/Story/below.tscn",
	"skyfall": "res://Scenes/Story/skyfall.tscn",
	"undertown": "res://Scenes/Story/undertown.tscn",
	"saltmere": "res://Scenes/Story/saltmere.tscn",
}

const MAP_EXITS := ["H1Entranceback", "H1Exitback"]

var failed := 0
var passed := 0


func _ready() -> void:
	player.save_path = "user://test_save_%d.json" % OS.get_process_id()
	dialog.auto = true
	# this node has to survive the scene changes
	reparent.call_deferred(get_tree().root)
	await get_tree().process_frame
	await get_tree().process_frame
	# otherwise the scene manager would free this node on the first scene change
	sceneManager.current_scene = null
	seed(12345)
	# fades and pauses go faster
	Engine.time_scale = 5
	var parts := OS.get_cmdline_user_args()
	if parts.is_empty():
		parts = ["formulas", "species", "inventory", "statuses", "balance", "capture", "maps", "walking", "redrawn", "spawning", "save", "story", "rescue", "input", "ride", "storm", "murr", "bones", "versions", "song", "lute", "chapters", "crystal", "title", "companions", "surprise", "sound", "hearths", "hearthfights", "morning", "bedtime", "order", "orchard", "toll", "minutes", "areas", "lesson", "early", "areafights", "secrets", "habits", "cursor"]
	for p in parts:
		var t := Time.get_ticks_msec()
		if ":" in p:
			await call("test_" + p.get_slice(":", 0), p.get_slice(":", 1))
		else:
			await call("test_" + p)
		print("%s done in %.1f s" % [p, (Time.get_ticks_msec() - t) / 1000.0])
	print("\n%d checks passed, %d failed" % [passed, failed])
	for f in DirAccess.get_files_at("user://"):
		if f.begins_with(player.save_path.get_file().get_basename()):
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://" + f))
	get_tree().quit(failed)

func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAILED: ", what)

func new_game(level := 1) -> void:
	player.new_game()
	# from the middle of the game on, you have been taught everything
	if level > 1:
		player.know_all()
	while player.lvl < level:
		player.gain_xp(calc.xp_needed(player.lvl))
	player.full_heal()

func all_species() -> Array[Enemy]:
	var list: Array[Enemy] = []
	for f in ResourceLoader.list_directory(Enemy.DIR):
		if f.ends_with(".tres"):
			list.append(load(Enemy.DIR + f))
	return list


func test_formulas() -> void:
	check(calc.mitigation(0) == 0.0, "no armor, no mitigation")
	check(calc.mitigation(100000) < 0.667, "armor never blocks more than two thirds")
	check(calc.element_mult("fire", "ice") == 1.5, "fire beats ice")
	check(calc.element_mult("fire", "water") < 1.0, "fire is weak against water")
	check(calc.element_mult("none", "water") == 1.0, "neutral is neutral")
	check(calc.final_damage(0.1, 500, "none", "none") == 1, "at least 1 damage")
	for a in calc.strong_against:
		for b in calc.strong_against[a]:
			check(not a in calc.strong_against.get(b, []), "%s and %s both beat each other" % [a, b])
	var full: int = calc.capture_chance(80, 1.0, 1.0, 5, 5, false)
	var low: int = calc.capture_chance(80, 0.1, 1.0, 5, 5, false)
	for card in [70, 120]:
		var last := 100
		for lvl in [1, 5, 10, 15, 20]:
			var chance: int = calc.capture_chance(card, 0.25, 1.0, lvl, 30, false)
			check(chance < last, "strong monsters are harder to capture (%d%% at level %d)" % [chance, lvl])
			last = chance
	check(calc.capture_chance(70, 0.25, 1.0, 12, 12, false) < 35, "a basic card is a gamble by level 12")
	for lvl in [1, 5, 10, 15, 20]:
		print("level %2d: %4.1f monsters of your level to the next, capture at a quarter HP: basic %d%%, great %d%%" % [lvl, calc.xp_needed(lvl) / (10 * pow(1.4, lvl - 1)),
				calc.capture_chance(70, 0.25, 1.0, lvl, lvl, false), calc.capture_chance(120, 0.25, 1.0, lvl, lvl, false)])
	check(low > full * 2, "weak monsters are much easier to capture (%d vs %d)" % [low, full])
	check(calc.capture_chance(130, 0.0, 0.0, 1, 50, true) == 0, "bosses can't be captured")

func test_species() -> void:
	var list := all_species()
	check(list.size() >= 25, "species are found")
	for s in list:
		var id := s.id()
		check(s.animatedSprite != null, id + " has sprites")
		for a in ["idle", "run"]:
			check(s.animatedSprite.has_animation(a) and s.animatedSprite.get_frame_count(a) > 0, "%s has a %s animation" % [id, a])
			for i in s.animatedSprite.get_frame_count(a):
				var tex := s.animatedSprite.get_frame_texture(a, i)
				check(tex != null and tex.get_image().get_used_rect().has_area(), "%s %s frame %d is empty" % [id, a, i])
		if s.battle_frames:
			for a in ["idle", "windup", "strike", "hurt"]:
				check(s.battle_frames.has_animation(a), "%s has a painted %s pose" % [id, a])
		if s.map_frames:
			for a in ["idle", "run"]:
				check(s.map_frames.has_animation(a), "%s has a map %s animation" % [id, a])
		for a in s._abilities:
			check(a != null, id + " has a missing ability")
		for f in s.friends:
			check(ResourceLoader.exists(Enemy.DIR + f + ".tres"), "%s has unknown friend %s" % [id, f])
		check(s.element == "none" or calc.strong_against.has(s.element) or s.element == "dark", "%s element %s" % [id, s.element])
		if s.evolution:
			check(s.evo_lvl < 100, id + " can reach its evolution")
			check(s.evolution.max_health_at(s.evo_lvl) >= s.max_health_at(s.evo_lvl), id + " doesn't lose health by evolving")

func test_inventory() -> void:
	new_game()
	var potion: item = inv.item_id[0]
	var n: int = inv.count(potion)
	inv.add_item(potion, 2)
	check(inv.count(potion) == n + 2, "items stack")
	inv.sub_item(potion, n + 2)
	check(inv.count(potion) == 0, "used up items disappear")
	check(MainMenu.item_result(potion, 10, 100, 0, 5) == Vector2i(60, 0), "potion heals 50")
	check(MainMenu.item_result(potion, 0, 100, 0, 5) == Vector2i(0, 0), "potion doesn't revive")
	check(MainMenu.item_result(inv.item_id[4], 0, 100, 0, 5) == Vector2i(50, 0), "herb revives")
	var m := monSlot.create(Enemy.by_id("wolfearth_evo1"), 1)
	m.gain_xp(100000)
	check(m.lvl > 10 and m.hp == m.max_hp(), "monsters level up")
	var before := m.max_hp()
	check(m.can_evolve(), "high level wolf can evolve")
	m.evolve()
	check(m.species.id() == "wolfearth_evo2" and m.max_hp() >= before and m.hp == m.max_hp(), "evolving keeps health full")


## Picks sensible moves for the party
func smart(c: Combatant, b) -> Dictionary:
	var foes: Array = b.living(b.foes)
	foes.sort_custom(func(x, y): return x.hp < y.hp)
	var potion: item = inv.item_id[0]
	if c.hp < c.max_hp * 0.35 and inv.count(potion) > 0:
		return {"type": "item", "item": potion, "targets": [c]}
	if b.rule is RoyRule and b.rule.can_step(c):
		return {"type": "rule", "value": {"front": true}}
	if foes.any(func(f): return f.winding == c) and not (b.rule is RoyRule and b.rule.in_front):
		return {"type": "guard"}
	# whatever does most, on the one that is almost down
	var best := {"type": "attack", "targets": [foes[0]]}
	var most: float = calc.final_damage(c.damage, foes[0].armor, "none", "none")
	for a in c.known:
		if not c.can_use(a) or a.eff_1 != "dmg" or a.eff_2 == "taunt":
			continue
		var at: Array = foes if a.target_amount > 1 else [foes[0]]
		var sum := 0.0
		for f in at:
			sum += minf(f.hp, calc.final_damage(c.power(a), f.armor, a.eff_1_ele, f.element))
		if sum > most * 1.1:
			most = sum
			best = {"type": "ability", "ability": a, "targets": at}
	return best

## Somebody who only ever presses Attack
func simple(c: Combatant, b) -> Dictionary:
	var foes: Array = b.living(b.foes)
	foes.sort_custom(func(x, y): return x.hp < y.hp)
	var potion: item = inv.item_id[0]
	if c.hp < c.max_hp * 0.35 and inv.count(potion) > 0:
		return {"type": "item", "item": potion, "targets": [c]}
	return {"type": "attack", "targets": [foes[0]]}

## Remembers what happened in the last fight, so every fight needs its own
func roy_rule() -> RoyRule:
	return RoyRule.new("Roy", {0.75: [], 0.5: [], 0.2: []}, 1.07)

func fight(setup: Dictionary, choose := smart) -> Node:
	if setup.has("make_rule"):
		setup = setup.duplicate()
		setup["rule"] = setup["make_rule"].call()
	sceneManager.battle_setup = setup
	var b := BATTLE.instantiate()
	b.instant = true
	b.report_result = false
	b.decider = choose
	get_tree().root.add_child(b)
	await b.finished
	await get_tree().process_frame
	return b

func test_statuses() -> void:
	new_game(5)
	var a := Combatant.from_hero()
	var foe := Combatant.from_species(Enemy.by_id("golem"), 5)
	foe.add_status("burn", 2, a)
	foe.add_status("stun", 1, a)
	foe.add_status("taunt", 2, a)
	var events := foe.begin_turn()
	check(events.size() == 2 and events[0].has("damage") and events[1].has("skip"), "burn hurts and stun skips")
	check(foe.taunted_by() == a, "taunt points at the hero")
	foe.end_turn()
	check(foe.statuses.has("burn") and not foe.statuses.has("stun"), "stun ends after one turn")
	foe.end_turn()
	check(foe.statuses.is_empty() and foe.taunted_by() == null, "everything runs out")
	var ab: abilities = load("res://Global/Abilities/rip_1.tres")
	a.mp = ab.mp
	a.pay(ab)
	check(a.mp == 0 and (ab.mp == 0 or not a.can_use(ab)), "abilities cost mp")

const FRIENDS: Array[String] = ["wolfearth_evo1", "PixieWater", "birdman_evo1"]

## Share of fights won, HP left (of the whole party) and turns taken
func rate(amount: int, lvl: int, helpers: int, setup: Dictionary, choose: Callable, friend_lvl := -1) -> Array:
	var won := 0
	var left := 0.0
	var turns := 0
	for i in amount:
		new_game(lvl)
		for h in helpers:
			inv.add_monster(monSlot.create(Enemy.by_id(FRIENDS[h]), lvl if friend_lvl < 0 else friend_lvl))
		var now := setup.duplicate()
		if now.has("from"):
			now["enemies"] = [now["from"][i % now["from"].size()]]
		var b := await fight(now, choose)
		check(b.result in ["won", "lost"], "battle ends properly")
		if b.result == "won":
			won += 1
		var hp := 0.0
		for c in b.party:
			hp += float(c.hp) / c.max_hp / b.party.size()
			turns += c.turns
		left += hp
		b.free()
	return [won * 100 / amount, int(left * 100 / amount), float(turns) / amount]

## Everything that lives on a map
func live_in(map_name: String) -> Array:
	var ids := {}
	for z in Areas.zones(map_name):
		ids.merge(z["who"])
	return ids.keys()

## Levels are fixed per area, and don't grow with you
func test_areas() -> void:
	for map_name in Areas.LIST:
		var zones := Areas.zones(map_name)
		check(MAPS.has(map_name) and not zones.back().has("rect"), "%s: every spot belongs to a zone" % map_name)
		for z in zones:
			check(z["lvl"][0] <= z["lvl"][1], "%s: levels in order" % map_name)
			for id in z["who"]:
				var e := Enemy.by_id(id)
				check(e != null and e.map_frames != null and e.battle_frames != null and e.catch_rate > 0, "%s: %s is complete" % [map_name, id])
	check(not live_in("Forest").any(func(i): return i.begins_with("birdman")), "no chicks in the forest")
	check(not "horseman_evo1" in live_in("overworld"), "no horsemen in the first valley")
	for lvl in [1, 5, 30]:
		new_game(lvl)
		var map := await go(MAPS["Forest"], Vector2(1100, 540))
		map.player_body.disabled_spawn = true
		for i in 60:
			var l := map.random_encounter_level()
			check(l >= 3 and l <= 5, "level %d in the first half of the forest, for a hero of level %d" % [l, lvl])
	# each enemy its own level, and friends only when they live here too
	var b := await fight({"enemies": ["orc_evo2", "orc_evo1", "orc_evo1"], "lvls": Areas.STORY["orcs"], "guests": [Enemy.by_id("PixieFire")], "guest_lvl": 3})
	check(b.foes.map(func(f): return f.lvl) == [5, 3, 3] and b.party[1].lvl == 3, "the orcs are level 5, 3 and 3, and the pixies 3")
	# healing is a share of the HP of whoever gets it
	var hero := Combatant.from_hero()
	var pixie := Combatant.from_species(Enemy.by_id("PixieWater"), 3)
	check(pixie.healing(load("res://Global/Abilities/Heal _1.tres"), hero) == roundi(hero.max_hp * 0.45), "a small pixie heals a big hero just as well")
	b.free()

## Win rates: hero alone, and with one, two and three monsters. Uses the enemies of each map
func test_balance(only := "") -> void:
	# at least this many % won: alone, and with 1, 2 or 3 monsters
	var bands := [60, 85, 88, 88]
	for map_name in ["overworld", "Forest", "Forest2", "cave_001", "Deadland"]:
		if only != "" and only != map_name:
			continue
		var ids := live_in(map_name)
		var lvls := [99, 0]
		for z in Areas.zones(map_name):
			lvls = [mini(lvls[0], z["lvl"][0]), maxi(lvls[1], z["lvl"][1])]
		for lvl in lvls:
			for bot in [smart, simple]:
				var out := "%-9s lvl %2d %-6s" % [map_name, lvl, bot.get_method()]
				for helpers in 4:
					var r: Array = await rate(40, lvl, helpers, {"from": ids, "group": true, "lvl": lvl}, bot)
					out += " | +%d won %3d%% hp %2d%% t%4.1f" % [helpers, r[0], r[1], r[2]]
					if bot == smart:
						check(r[0] >= bands[helpers], "%s lvl %d with %d monsters: %d%% won" % [map_name, lvl, helpers, r[0]])
				print(out)
	for boss in [["orcs", ["orc_evo2", "orc_evo1", "orc_evo1"], [3, 5, 7]], ["Roy", ["roy_the_terrible"], [12, 14, 16]], ["cock", ["weathercock"], [15, 17, 19]]]:
		if only != "" and only != boss[0]:
			continue
		for lvl in boss[2]:
			for bot in [smart, simple]:
				var out := "%-6s hero lvl %2d %-6s" % [boss[0], lvl, bot.get_method()]
				for helpers in 4:
					var setup := {"enemies": boss[1], "lvl": Areas.STORY["roy"] if boss[0] == "Roy" else clampi(lvl, 3, 9), "can_escape": false}
					if boss[0] == "Roy":
						setup["make_rule"] = roy_rule
					if boss[0] == "cock":
						setup["lvl"] = Areas.STORY["cock"]
						setup["make_rule"] = func(): return CockRule.new()
					var r: Array = await rate(30, lvl, helpers, setup, bot, maxi(1, lvl - 1))
					out += " | +%d won %3d%% hp %2d%% t%4.1f" % [helpers, r[0], r[1], r[2]]
				print(out)

func test_capture() -> void:
	new_game(6)
	var card: item = inv.item_id[1]
	inv.add_item(card, 200)
	var throw := func(_c, b): return {"type": "item", "item": card, "targets": [b.living(b.foes)[0]]}
	player.max_health = 100000
	player.health = 100000
	var b := await fight({"enemies": ["wolffire_evo1"], "lvl": 4}, throw)
	check(b.result == "won" and inv.party().size() == 1, "captured monster joins")
	check(inv.party()[0].species.id() == "wolffire_evo1" and inv.party()[0].lvl == 4, "as the same species and level")
	b.free()
	# next battle it fights along
	b = await fight({"enemies": ["wolfearth_evo1"], "lvl": 1})
	check(b.party.size() == 2 and b.party[1].slot == inv.party()[0], "and fights in the next battle")
	b.free()
	var run := func(_c, _b): return {"type": "escape"}
	b = await fight({"enemies": ["wolfearth_evo1"], "lvl": 1}, run)
	check(b.result == "escaped", "escaping works")
	b.free()

func go(path: String, pos := Vector2.INF) -> MapScene:
	while sceneManager.busy:
		await get_tree().process_frame
	await sceneManager.goto_scene(path, pos)
	return sceneManager.map()

func test_maps() -> void:
	new_game(10)
	for s in ["forest", "crypt"]:
		player.scene_progression[s] = 3
	player.scene_progression["overworld"] = 4
	# every exit leads somewhere, and leads back without bouncing
	var routes := [
		["overworld", "CaveEntrance", "cave_001"], ["cave_001", "CaveExit", "overworld"],
		["overworld", "TownRoad", "town"], ["town", "North", "overworld"], ["skyway", "North", "lastcity"], ["lastcity", "South", "skyway"],
		["overworld", "ForestEntrance", "Forest"], ["Forest", "ForestExit", "overworld"],
		["overworld", "H1Entrancefront", "H1"], ["H1", "H1Exitfront", "overworld"],
		["overworld", "H1Entranceback", "H1"], ["H1", "H1Exitback", "overworld"],
		["Forest", "Forest2Entrance", "Forest2"], ["Forest2", "Forest2Exit", "Forest"],
		["cave_001", "CaveRoyEntrance", "crypt_a"], ["crypt_a", "In", "cave_001"], ["crypt_b", "In", "crypt_a"], ["crypt_b", "Out", "cave_00b"], ["cave_00b", "CaveExit", "crypt_b"],
		["Deadland", "Cave_00bEntrance", "cave_00b"],
	]
	for r in routes:
		var map: MapScene = sceneManager.map()
		if map == null or map.scene_file_path != MAPS[r[0]]:
			map = await go(MAPS[r[0]])
		map.player_body.disabled_spawn = true
		var area: Area2D = map.get_node(r[1])
		map.player_body.global_position = area.find_children("*", "CollisionShape2D", true, false)[0].global_position - FEET
		for i in 8:
			await get_tree().physics_frame
		while sceneManager.busy:
			await get_tree().process_frame
		for i in 20:
			await get_tree().physics_frame
		var now: MapScene = sceneManager.map()
		check(now != null and now.scene_file_path == MAPS[r[2]] and not sceneManager.busy, "%s: %s leads to %s and stays there (got %s)" % [r[0], r[1], r[2], now.scene_file_path.get_file() if now else "nothing"])
		if now:
			var p := now.player_body
			check(now.bounds().has_point(p.position), "%s: player arrives inside the map at %s" % [r[1], p.position])
			check(not p.test_move(p.global_transform, Vector2.ZERO), "%s: player arrives stuck at %s" % [r[1], p.position])

func test_walking() -> void:
	new_game(10)
	for s in player.scene_progression:
		player.scene_progression[s] = 3
	# can you walk to everything?
	player.flags["ride"] = true
	player.flags["q_bones"] = 1
	player.flags["q_storm"] = quests.DONE
	player.flags["q_toll"] = 1
	player.flags["q_minutes"] = 1
	player.flags["tunnel_meadow"] = true
	player.flags["burnt_deep"] = true
	for who in Town.COMERS:
		player.flags["town_" + who] = true
	player.flags.merge({"crypt_a_done": true, "crypt_b_done": true}, true)
	for name in ["overworld", "H1", "Forest", "Forest2", "cave_001", "crypt_a", "crypt_b", "cave_00b", "river", "shore", "gate", "muster", "bells", "den", "below", "skyfall", "undertown", "saltmere", "Deadland", "town"]:
		player.flags.merge({"bowls_gate": 7, "bowls_muster": 31, "bowls_bells": 15, "warden_down": true, "halls_open": true}, true)
		var map := await go(MAPS[name])
		map.player_body.disabled_spawn = true
		for n in map.get_children():
			if n is CharacterBody2D and n != map.player_body and n.has_method("initiate_battle"):
				n.free()
		await get_tree().physics_frame
		await get_tree().physics_frame
		var seen := reachable(map)
		var goals := {}
		for i in map.interactables.filter(func(i): return not i.get("away", false)):
			goals[i["prompt"] + str(i["pos"])] = [i["pos"], i["radius"]]
		for n in map.find_children("*", "Area2D", true, false):
			if n.collision_mask > 0:
				var shape: CollisionShape2D = n.find_children("*", "CollisionShape2D", true, false)[0]
				goals[n.name] = [map.global_transform.affine_inverse() * shape.global_transform * shape.shape.get_rect(), 0]
		for g in goals:
			var best := INF
			for s in seen:
				var p := Vector2(s * GRID)
				if goals[g][0] is Rect2:
					# 0 when the feet touch the area
					var r: Rect2 = goals[g][0].grow(5)
					best = minf(best, (p + FEET).distance_to((p + FEET).clamp(r.position, r.end)))
				else:
					best = minf(best, p.distance_to(goals[g][0]))
			check(best <= goals[g][1], "%s: can't walk to %s (closest %d)" % [name, g, best])

## The deep forest and the dead lands were redrawn: whoever saved in the old ones starts at the entrance
func test_redrawn() -> void:
	new_game(10)
	for m in ["Forest2", "Deadland"]:
		var map := await go(MAPS[m])
		var start := map.player_body.position
		check(await until(func(): return not map.player_body.frozen and not sceneManager.busy), "you can walk on")
		for version in [2, 3]:
			map.player_body.position = start + Vector2(-20 if m == "Forest2" else 40, 0)
			player.save_game()
			var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(player.save_path))
			check(int(d["version"]) == player.SAVE_VERSION, "saves have the new version")
			d["version"] = version
			var f := FileAccess.open(player.save_path, FileAccess.WRITE)
			f.store_string(JSON.stringify(d))
			f.close()
			var old := map.get_instance_id()
			player.load_game()
			check(await until(func(): return not sceneManager.busy and sceneManager.map() != null and sceneManager.map().get_instance_id() != old), "%s loads" % m)
			map = sceneManager.map()
			map.player_body.disabled_spawn = true
			check((map.player_body.position.distance_to(start) < 6) == (version == 2), "%s, version %d: in the right place (%s)" % [m, version, map.player_body.position])

func test_spawning() -> void:
	new_game(10)
	for s in player.scene_progression:
		player.scene_progression[s] = 3
	for name in ["overworld", "Forest", "Forest2", "cave_001", "Deadland"]:
		var map := await go(MAPS[name])
		map.player_body.disabled_spawn = false
		await get_tree().physics_frame
		await get_tree().physics_frame
		for i in 30:
			map.player_body._spawn_npc()
		var n := get_tree().get_nodes_in_group("spawned_npc").size()
		check(n > 0 and n <= 6, "%s spawns monsters, but not too many (%d)" % [name, n])

## The hooded figure is attacked, you help, and meet again at the dock
func test_rescue() -> void:
	new_game(1)
	var map := await go(MAPS["overworld"])
	check(map.player_body.disabled_spawn and map.get_node("Rescue").visible, "a new game starts with the rescue")
	# there is no way around the cry for help
	map.player_body.position = map.get_node("RescueTrigger").position - FEET
	for i in 20:
		await get_tree().physics_frame
	check(map.player_body.frozen, "walking out of the camp starts it")
	while not sceneManager.in_battle():
		await get_tree().process_frame
	while not sceneManager.current_scene is Control:
		await get_tree().process_frame
	var b = sceneManager.current_scene
	check(b.party.size() == 2 and b.party[1].is_guest and not b.can_escape, "the hooded figure fights beside you")
	for f in b.foes:
		f.hp = 1
	await real_fight()
	for i in 900:
		await get_tree().process_frame
		if not map.player_body.frozen:
			break
	check(player.scene_progression["overworld"] == 2 and not map.player_body.frozen and not map.player_body.disabled_spawn, "the rescue ends and you can walk on")
	check(inv.itemInventory.list.any(func(s): return s._item == inv.item_id[0] and s.amount >= 2), "you get the potions")
	check(not map.get_node("Rescue").visible and map.get_node("Hooded Figure").visible, "the hooded figure went to the dock")
	await map._hooded_figure()
	check(player.scene_progression["overworld"] == 4 and player.flags.get("hooded_gift", false), "the talk at the dock leads on to the forest")
	# losing: back at the camp, and it can be tried again
	new_game(1)
	map = await go(MAPS["overworld"])
	map._call_for_help()
	while not sceneManager.in_battle() or not sceneManager.current_scene is Control:
		await get_tree().process_frame
	b = sceneManager.current_scene
	for c in b.party:
		c.hp = 1 if c.is_hero else c.hp
	for f in b.foes:
		f.damage = 500
		f.charge = 1.5
	await real_fight()
	map = sceneManager.map()
	check(player.scene_progression["overworld"] == 0 and map.get_node("Rescue").visible and not map.player_body.frozen, "after losing you can try again")
	# how hard is it for a new player?
	var won := 0
	for i in 60:
		new_game(1)
		var r := await fight({"enemies": ["wolfearth_evo1", "wolfnature_evo1"], "lvl": 1, "guest": map.HOODED, "guest_hp": 0.6})
		won += 1 if r.result == "won" else 0
		r.queue_free()
	print("rescue: %d of 60 won" % won)
	check(won >= 54, "a new player nearly always wins the rescue (%d of 60)" % won)

## Saves from before the new overworld
func test_old_save() -> void:
	for met in [false, true]:
		new_game(5)
		player.scene_progression["overworld"] = 1
		player.scene_progression["forest"] = 3 if met else 0
		var map := await go(MAPS["overworld"])
		player.scene_progression["overworld"] = 1
		map.player_body.position = Vector2(20, 300)
		player.save_game()
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(player.save_path))
		d["version"] = 1
		var f := FileAccess.open(player.save_path, FileAccess.WRITE)
		f.store_string(JSON.stringify(d))
		f.close()
		check(player.load_game(), "old saves load")
		while sceneManager.busy:
			await get_tree().process_frame
		check(player.scene_progression["overworld"] == (4 if met else 0), "old saves continue the story in the right place")
		check(sceneManager.map().player_body.position.x > 1300, "old saves start at the new campfire")

func test_save() -> void:
	new_game(7)
	player.scene_progression["overworld"] = 4
	player.flags["chest"] = true
	inv.add_monster(monSlot.create(Enemy.by_id("golem"), 9))
	var map := await go(MAPS["overworld"], Vector2(900, 500))
	map.player_body.position = Vector2(905, 505)
	check(player.save_game(), "saving works")
	var hp := player.max_health
	new_game(1)
	check(player.load_game(), "loading works")
	while sceneManager.busy:
		await get_tree().process_frame
	check(player.lvl == 7 and player.max_health == hp and player.flags.has("chest"), "hero is restored")
	check(typeof(player.lvl) == TYPE_INT, "levels stay whole numbers")
	check(inv.party().size() == 1 and inv.party()[0].species.id() == "golem" and inv.party()[0].lvl == 9, "monsters are restored")
	check(sceneManager.map().player_body.position.distance_to(Vector2(905, 505)) < 3, "position is restored")
	await test_old_save()

## Fights through sceneManager, like in the real game
func real_fight() -> void:
	while not sceneManager.current_scene is Control:
		await get_tree().process_frame
	var b = sceneManager.current_scene
	b.instant = true
	b.decider = smart
	while sceneManager.in_battle() or sceneManager.busy:
		await get_tree().process_frame

func test_story() -> void:
	new_game(12)
	for i in 2:
		inv.add_monster(monSlot.create(Enemy.by_id("wolfearth_evo1"), 10))
	player.scene_progression["overworld"] = 4
	var map := await go(MAPS["Forest"])
	map._on_subscene1_trigger_entered(map.player_body)
	for i in 600:
		await get_tree().process_frame
		if not map.player_body.frozen and i > 10:
			break
	check(player.scene_progression["forest"] == 1 and not map.player_body.frozen, "first forest scene ends")
	map._on_subscene1_trigger_2_body_entered(map.player_body)
	await real_fight()
	check(player.scene_progression["forest"] == 3, "orcs are beaten (%d)" % player.scene_progression["forest"])
	for i in 300:
		await get_tree().process_frame
		if inv.itemInventory.monsterlist.size() == 3 and not map.player_body.frozen:
			break
	check(inv.itemInventory.monsterlist.size() == 3 and inv.itemInventory.monsterlist[2].species.id() == "PixieFire", "a pixie joins")
	check(not map.player_body.frozen, "player can move again")
	map = await go(MAPS["overworld"], Vector2(170, 300))
	await map._hooded_figure()
	check(player.scene_progression["crypt"] == 0 and await until(on_map.bind("river"), 9000), "first he shows you the wall")
	sceneManager.map()._skip = true
	check(await until(on_map.bind("shore"), 3000), "the ride ends")
	await until(func(): return not sceneManager.map().player_body.frozen)
	map = await go(MAPS["overworld"])
	await map._hooded_figure()
	check(player.scene_progression["crypt"] == 1, "then the crypt opens")
	new_game(30)
	player.scene_progression["overworld"] = 4
	player.scene_progression["crypt"] = 1
	for i in 3:
		inv.add_monster(monSlot.create(Enemy.by_id("wolffire_evo1"), 28))
	map = await go(MAPS["cave_00b"])
	var before := map.interactables.size()
	map._meet_roy(map.player_body)
	await real_fight()
	check(player.scene_progression["crypt"] == 2, "Roy is beaten")
	await get_tree().process_frame
	check(map.interactables.size() == before + 2, "the passage opens, and the skull is there")
	# losing brings you back to the campfire, healed
	new_game(1)
	player.scene_progression["overworld"] = 4
	map = await go(MAPS["cave_00b"])
	map._meet_roy(map.player_body)
	await real_fight()
	check(sceneManager.map().scene_file_path == player.START_SCENE and player.health == player.max_health, "losing brings you back healed")

const GRID := 4
## The player only collides with the feet, a little below the middle
const FEET := Vector2(0, 11.5)

## Flood fill with the player's own collision shape. Starts from where the player
## stands and from all exits, since some parts are only reached through a door.
func reachable(map: MapScene) -> Dictionary:
	var body := map.player_body
	var limits := map.bounds()
	var seen := {}
	var todo: Array[Vector2i] = []
	var starts := [body.position]
	for n in map.get_children():
		if n is Area2D and n.name in MAP_EXITS:
			starts.append(map.to_local(n.find_children("*", "CollisionShape2D", true, false)[0].global_position))
	starts.append_array(map.tunnels)
	for s in starts:
		for dx in range(-8, 9):
			for dy in range(-8, 9):
				var p := Vector2i((s / GRID).round()) + Vector2i(dx, dy)
				var t := Transform2D(0, body.global_scale, 0, map.to_global(Vector2(p * GRID)))
				# only the exact spot, except next to doors
				if (s != body.position or (dx == 0 and dy == 0)) and limits.has_point(Vector2(p * GRID)) and not seen.has(p) and not body.test_move(t, Vector2.ZERO):
					seen[p] = true
					todo.append(p)
	while not todo.is_empty():
		var p: Vector2i = todo.pop_back()
		for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var q: Vector2i = p + d
			if seen.has(q) or not limits.has_point(Vector2(q * GRID)):
				continue
			var t := Transform2D(0, body.global_scale, 0, map.to_global(Vector2(p * GRID)))
			if not body.test_move(t, Vector2(d * GRID)):
				seen[q] = true
				todo.append(q)
	return seen

func tap(action: String) -> void:
	for down in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame

## Plays with key presses only: menu, using an item, a fight, a dialog
func test_input() -> void:
	new_game(10)
	player.scene_progression["overworld"] = 4
	var map := await go(MAPS["overworld"], Vector2(1396, 742))
	map.player_body.disabled_spawn = true
	await tap("ui_cancel")
	check(MainMenu.root.visible and get_tree().paused, "Esc opens the menu")
	await tap("interact")
	check(not MainMenu.root.visible and not get_tree().paused, "E on Resume closes it")
	player.health = 20
	dialog.auto = false
	await get_tree().physics_frame
	await get_tree().physics_frame
	await tap("interact")
	check(player.health == player.max_health and dialog.is_open, "E at the campfire rests")
	# whoever is moved by a scene walks, and doesn't float
	var body: CharacterBody2D = map.player_body
	body.frozen = true
	var legs: AnimatedSprite2D = body.get_node("AnimatedSprite2D")
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(body, "position", body.position + Vector2(-60, 0), 0.6)
	await get_tree().create_timer(0.3).timeout
	check(legs.animation == "move left", "a scene that moves him makes him walk (%s)" % legs.animation)
	await t.finished
	for i in 4:
		await get_tree().physics_frame
	check(legs.animation == "idle left", "and then he stands still (%s)" % legs.animation)
	for i in 20:
		await tap("interact")
		if not dialog.is_open:
			break
	check(not dialog.is_open, "E closes the dialog")
	sceneManager.start_battle({"enemies": ["wolfearth_evo1"], "lvl": 1})
	var used_menu := false
	for i in 3000:
		await get_tree().process_frame
		var b = sceneManager.current_scene
		if not sceneManager.in_battle() and not sceneManager.busy:
			break
		if sceneManager.busy or not b is Control:
			continue
		if b.menu.visible or b.result_panel.visible or not b._targets.is_empty():
			used_menu = used_menu or b.menu.visible
			await tap("interact")
	check(used_menu and not sceneManager.in_battle() and player.xp > 0, "a fight can be won with only the E key")
	dialog.choose("Test", "Pick", ["A", "B"])
	for i in 200:
		await get_tree().process_frame
		if dialog.options.get_child_count() > 0:
			break
	await tap("interact")
	check(not dialog.is_open, "E picks an answer")
	dialog.auto = true

## Waits until something is true, or gives up after a while
func until(what: Callable, frames := 6000) -> bool:
	for i in frames:
		if what.call():
			return true
		await get_tree().process_frame
	return false

func on_map(name: String) -> bool:
	var m = sceneManager.map()
	return m != null and m.scene_file_path == MAPS[name] and not sceneManager.busy and not sceneManager.in_battle()

## Nicknames, the monster book, evolution moves and choosing your own
func test_companions() -> void:
	new_game(10)
	for sp in all_species():
		if sp.catch_rate > 0:
			check(MonsterBook.LINES.has(sp.id()), "%s is in the book" % sp.id())
	for id in MonsterBook.LINES:
		check(ResourceLoader.exists("res://enemy_resources/enemy_identityfiles/%s.tres" % id), "%s exists" % id)
	check(player.pending_moves() == [3, 6, 10], "three moves to choose at level 10")
	var before := player._abilities.size()
	await player.choose_moves()
	check(player.pending_moves().is_empty() and player._abilities.size() == before + 3, "each is chosen once")
	var m := monSlot.create(Enemy.by_id("PixieFire"), 20)
	m.nickname = "Smokey"
	m.met = "Forest"
	m.met_lvl = 5
	inv.add_monster(m)
	var learned := m.evolve()
	check(m.shown_name() == "Smokey" and not learned.is_empty(), "evolving keeps the name and teaches a move")
	await go(MAPS["overworld"])
	check(player.save_game() and player.load_game(player.saves()[0]["path"]), "saved and loaded")
	await until(func(): return not sceneManager.busy)
	var again: monSlot = inv.itemInventory.monsterlist[-1]
	check(again.nickname == "Smokey" and again.met == "Forest" and again.met_lvl == 5, "the name is in the save")
	check(player._abilities.size() == before + 3 and player.pending_moves().is_empty(), "and so are your moves")
	var house := await go(MAPS["H1"])
	for id in MonsterBook.LINES.keys().slice(0, 7):
		player.meet(id)["caught"] = true
	check(house._next_report() == 3, "Hanne wants to hear about them")
	await house._hanne()
	await house._hanne()
	check(house._next_report() == 0 and player.flags.has("report_6"), "and gives you something for it, once")
	for what in [house._hanne, house._hearth, house._books, house._book, house._rest]:
		await what.call()
	check(player.camp()[0] == MAPS["H1"], "you can sleep there")
	MainMenu.open()
	for page in [MainMenu.show_monsters, MainMenu.show_book, MainMenu.show_journal]:
		MainMenu._open(page)
		check(MainMenu._focusable().size() > 0, "every page can be walked through with the keys")
	MainMenu.close()

## From the dock through the waterfall, past the wall, into the light
func test_ride() -> void:
	new_game(3)
	player.scene_progression["overworld"] = 4
	var map := await go(MAPS["overworld"], Vector2(160, 300))
	map._offer_ride()
	check(await until(on_map.bind("river"), 9000), "the boat goes behind the waterfall")
	map = sceneManager.map()
	check(map.ferry != null and not map.player_body.visible, "you are in the boat")
	check(await until(on_map.bind("shore"), 60000), "and comes out at the far shore")
	map = sceneManager.map()
	check(await until(func(): return not map.player_body.frozen), "where you can walk around")
	check(player.flags.get("ride", false) and not player.flags.has("ride_now"), "the ride is only shown once")
	check(await until(func(): return is_zero_approx(AudioPlayer.swell)), "the music is back to normal")
	# skipping it
	player.flags["ride_now"] = true
	map = await go(MAPS["river"])
	map._skip = true
	check(await until(on_map.bind("shore"), 3000), "the ride can be skipped")

## Weather Permitting, from start to finish
func test_storm() -> void:
	for keep in [true, false]:
		new_game(5)
		player.scene_progression["overworld"] = 4
		player.flags["ride"] = true
		inv.add_monster(monSlot.create(Enemy.by_id("wolfearth_evo1"), 5))
		var map := await go(MAPS["shore"])
		await map._azuur()
		check(quests.stage("storm") == 1 and map.following, "Azuur comes along")
		map.player_body.disabled_spawn = true
		for gate in ["Gate1", "Gate2", "Top"]:
			if gate == "Gate2":
				await until(func(): return not map.player_body.frozen and not dialog.is_open)
			map._gate(map.player_body, {"Gate1": 1, "Gate2": 2, "Top": 3}[gate])
			if gate == "Gate2":
				await until(func(): return not map.player_body.frozen)
				continue
			await until(func(): return sceneManager.in_battle())
			await until(func(): return sceneManager.current_scene is Control)
			player.max_health = 9999
			sceneManager.current_scene.party[0].max_hp = 9999
			sceneManager.current_scene.party[0].hp = 9999
			check(sceneManager.current_scene.rule is StormRule, "there is a storm")
			await real_fight()
		if not keep:
			player.flags["pup_stays"] = false
		check(await until(func(): return quests.done("storm")), "the storm is over")
	# how hard is it?
	for lvl in [2, 4, 8, 12]:
		for f in [[["birdman_evo1", "birdman_evo1"], 0], [["birdman_Evo2", "birdman_evo1", "birdman_evo1"], 1]]:
			var won := 0
			for i in 40:
				new_game(lvl)
				if lvl > 3:
					inv.add_monster(monSlot.create(Enemy.by_id("wolfearth_evo1"), lvl - 1))
				var r := await fight({"enemies": f[0], "lvl": clampi(lvl + f[1], 2, 14), "guest": Enemy.by_id("azuur"), "rule": StormRule.new()})
				won += int(r.result == "won")
				r.free()
			print("storm lvl %d, fight %d: %d of 40 won" % [lvl, 1 + f[1], won])
			check(won > 26, "the storm can be won at level %d" % lvl)

## Plays the current fight through sceneManager with these choices
func rule_fight(choose: Callable) -> void:
	await until(func(): return sceneManager.in_battle() and sceneManager.current_scene is Control)
	var b = sceneManager.current_scene
	b.instant = true
	b.decider = choose
	await until(func(): return not sceneManager.in_battle() and not sceneManager.busy, 60000)

## Nobody Asked Him: talking, fighting, and not having looked around
func test_murr() -> void:
	for way in ["talk", "fight"]:
		new_game(8)
		player.scene_progression["overworld"] = 4
		player.flags["ride"] = true
		var map := await go(MAPS["river"])
		await map._look_at(2)
		check(quests.stage("murr") == 1, "the painting of the demon starts the quest")
		await map._to_den()
		check(await until(on_map.bind("gate")) and quests.stage("murr") == 2, "behind the crack are the halls")
		player.flags["murr_awake"] = true
		map = await go(MAPS["den"])
		check(map.murr != null, "Murr is at home")
		await map._bell()
		await map._shoe()
		await map._tally()
		check(player.flags.get("clue_bell", false) and player.flags.get("clue_shoe", false) and player.flags.get("clue_tally", false), "there are three things to find")
		if way == "fight":
			player.damage = 5000
		map._murr()
		var lines := ["bell", "wrong0", "shoe", "tally"]
		await rule_fight(func(_c, b):
			if way == "talk" and not lines.is_empty():
				return {"type": "rule", "value": {"say": lines.pop_front()}}
			return {"type": "attack", "targets": [b.living(b.foes)[0]]})
		await until(func(): return quests.done("murr") and not map.player_body.frozen)
		check(quests.done("murr"), "the quest ends (%s)" % way)
		check(player.flags.get("murr_dead", false) == (way == "fight"), "Murr lives if you talk (%s)" % way)
		check(player._abilities.size() == (4 if way == "talk" else 3), "and then he teaches you something (%s)" % way)
	# what you learned is still there after loading
	new_game(8)
	player.learn("keepWarm_1")
	await go(MAPS["overworld"], Vector2(900, 500))
	player.save_game()
	player.forget_all()
	player.load_game()
	await until(func(): return not sceneManager.busy)
	check(player._abilities.size() == 4, "learned abilities are saved")
	var talked := 0
	for lvl in [5, 8, 12, 18]:
		var won := [0, 0]
		for way in 2:
			for i in 30:
				new_game(lvl)
				inv.add_monster(monSlot.create(Enemy.by_id("wolfearth_evo1"), lvl))
				var todo := ["bell", "shoe", "tally"]
				var r := await fight({"enemies": ["murr"], "lvl": clampi(lvl, 5, 18), "rule": SpeakRule.new()}, func(c, b):
					if way == 0 and c.is_hero and not todo.is_empty():
						return {"type": "rule", "value": {"say": todo.pop_front()}}
					return smart(c, b) if way == 1 else {"type": "rule", "value": {"wait": true}})
				won[way] += int(r.result == "won")
				r.free()
		print("murr lvl %d: talking %d, fighting %d of 30" % [lvl, won[0], won[1]])
		check(won[0] >= 28, "talking to Murr nearly always works at level %d" % lvl)

func after_storm_and_murr(lvl: int) -> void:
	new_game(lvl)
	for i in 3:
		inv.add_monster(monSlot.create(Enemy.by_id("wolfwater_evo2"), lvl))
	for s in player.scene_progression:
		player.scene_progression[s] = 3
	player.scene_progression["overworld"] = 4
	player.scene_progression["crypt"] = 2
	player.flags["ride"] = true
	player.flags["q_storm"] = quests.DONE
	player.flags["q_murr"] = quests.DONE

## Every chapter in the testing menu starts where it should
func test_chapters() -> void:
	new_game(1)
	await go(MAPS["overworld"])
	inv.add_monster(monSlot.create(Enemy.by_id("wolffire_evo1"), 2))
	for c in quests.CHAPTERS:
		quests.jump(c)
		check(inv.party().all(func(m): return m.lvl >= c["lvl"] and m.hp == m.max_hp()), "your friends grow with you")
		var where: String = {"roy": "cave_00b", "dock": "overworld"}.get(c.get("scene", "river"), c.get("scene", "river"))
		check(await until(on_map.bind(where)), "%s starts in %s" % [c["title"], where])
		var map := sceneManager.map()
		if c["title"].begins_with("The boat"):
			check(map._riding, "the ride starts")
			map._skip = true
			await until(on_map.bind("shore"))
		if c["title"].begins_with("5"):
			check(quests.stage("song") == 1, "the finale can begin")

## Whose Bones
func test_bones() -> void:
	after_storm_and_murr(17)
	var map := await go(MAPS["cave_00b"])
	await map._skull()
	check(quests.stage("bones") == 1, "the skull asks for help")
	map = await go(MAPS["overworld"], Vector2(440, 230))
	check(map.interactables.any(func(i): return i["prompt"] == "Dig"), "you can dig in the graveyard")
	map._dig()
	await rule_fight(smart)
	check(await until(func(): return quests.stage("bones") == 2 and not map.player_body.frozen), "the bones are found")
	map = await go(MAPS["river"])
	await map._look_at(5)
	check(quests.done("bones"), "everyone has their own bones back")
	# a mistake: a fight, and then you can go on
	quests.jump({"lvl": 17, "done": ["storm", "murr"], "scene": "river"})
	await until(on_map.bind("river"))
	player.flags["q_bones"] = 2
	player.flags["bones_wrong"] = true
	map = sceneManager.map()
	sceneManager.start_battle({"enemies": ["skellywarrior_evo1"], "lvl": 12, "can_escape": false})
	await rule_fight(smart)
	check(await until(func(): return quests.done("bones")), "a mistake can be put right")

## Three Versions of the Same Fight
func test_versions() -> void:
	after_storm_and_murr(18)
	player.flags["q_bones"] = quests.DONE
	var map := await go(MAPS["river"])
	map._look_at(7)
	await until(on_map.bind("crater"))
	check(quests.stage("versions") == 1, "Roy's version")
	map = sceneManager.map()
	await until(func(): return not map.player_body.frozen)
	map._fight("roy")
	await rule_fight(func(_c, b): return {"type": "attack", "targets": [b.living(b.foes)[0]]})
	await until(on_map.bind("river"))
	check(quests.stage("versions") == 2 and on_map("river"), "Roy wins, of course")
	map = sceneManager.map()
	map._look_at(7)
	await until(on_map.bind("crater"))
	map = sceneManager.map()
	await until(func(): return not map.player_body.frozen)
	var hp := player.health
	map._fight("wenna")
	await rule_fight(func(_c, b): return {"type": "attack", "targets": [b.living(b.foes)[0]]})
	await until(func(): return not map.player_body.frozen)
	check(quests.stage("versions") == 2 and on_map("crater") and player.health == hp, "attacking is not what happened")
	map._fight("wenna")
	await rule_fight(func(_c, _b): return {"type": "rule", "value": {"stand": true}})
	await until(on_map.bind("river"))
	check(quests.stage("versions") == 3 and on_map("river"), "standing still is")
	map = sceneManager.map()
	map._look_at(7)
	await until(on_map.bind("crater"))
	map = sceneManager.map()
	await until(func(): return not map.player_body.frozen)
	map._boat()
	await until(on_map.bind("river"))
	check(quests.stage("versions") == 4, "three people stood at the crossing")
	map = await go(MAPS["overworld"], Vector2(150, 300))
	await map._hooded_figure()
	check(quests.done("versions") and quests.stage("song") == 1 and quests.ferryman() == "Joris", "Joris tells the truth")

## The Wrong Note, up to the last picture on the wall
func test_song() -> void:
	after_storm_and_murr(19)
	for q in ["bones", "versions"]:
		player.flags["q_" + q] = quests.DONE
	player.flags["q_song"] = 1
	var map := await go(MAPS["shore"])
	await map._azuur()
	map = await go(MAPS["den"])
	await map._bell()
	map = await go(MAPS["river"])
	await map._look_at(5)
	check(quests.stage("song") == 2, "the three parts are learned (%s)" % [player.flags])
	check(map.painted_song() != Array(quests.SONG), "the painted song is wrong")
	await map._look_at(9)
	check(quests.stage("song") == 3, "the wrong note is found")
	await map._shrine()
	check(await until(on_map.bind("skyfall")), "the stairs go to the fallen city")
	map = await go(MAPS["below"], Vector2(480, 940))
	await until(func(): return map.player_body.can_move())
	map.player_body.position = Vector2(480, 620)
	await until(sceneManager.in_battle)
	await rule_fight(choir.bind(1.0))
	check(await until(func(): return quests.stage("song") == 4 and not map.player_body.frozen), "the Caller sleeps")
	check(player.lvl >= 19 and "lullaby_1" in player.flags["learned"], "you learn the lullaby")
	map = await go(MAPS["river"])
	await map._blank()
	check(quests.done("song") and map.get_node("Murals/Last") != null, "the last picture is painted")
	check(map.painted_song() == Array(quests.SONG), "and the song on the wall is right")
	map = await go(MAPS["overworld"], Vector2(900, 500))
	var wolf = load("res://Global/globalNPC.tscn").instantiate()
	wolf.enemy = Enemy.by_id("wolffire_evo1")
	wolf.position = map.player_body.position + Vector2(60, 0)
	map.add_child(wolf)
	map.player_body.grace(0)
	for i in 30:
		await get_tree().physics_frame
	check(wolf._calm() and wolf.state == 0, "wolves leave you alone")

## Somebody who has understood how the last stand works
func choir(c: Combatant, b, score := 1.0) -> Dictionary:
	var r: ChoirRule = b.rule
	if c.hp < c.max_hp * 0.35 and inv.count(inv.item_id[0]) > 0:
		return {"type": "item", "item": inv.item_id[0], "targets": [c]}
	var lost: int = r.voices.count(0)
	if r.fallen_hero():
		return {"type": "rule", "value": {"help": true}}
	if c.is_hero:
		if r.can_steady() and lost > 0 and not r.ready_to_end():
			return {"type": "rule", "value": {"steady": true}}
		return {"type": "rule", "value": {"play": true, "score": score}}
	if r.can_steady():
		return {"type": "rule", "value": {"steady": true}}
	var todo := smart(c, b)
	if todo.has("targets") and todo["targets"][0] == r.caller():
		return {"type": "rule", "value": {"hum": true}}
	return todo

## What the crystal does to the dead lands
func test_crystal() -> void:
	for friend in ["PixieFire", "PixieWater", "wolffire_evo1"]:
		new_game(17)
		inv.add_monster(monSlot.create(Enemy.by_id(friend), 16))
		var map := await go(MAPS["Deadland"])
		check(await until(func(): return not map.player_body.frozen), "you can walk on")
		var body: CharacterBody2D = map.player_body
		body.disabled_spawn = true
		var settle := func() -> void:
			await get_tree().create_timer(1.5).timeout
			await until(func(): return not body.frozen)
		var pixie_here: bool = friend.begins_with("Pixie")
		await settle.call()
		player.max_health = 9999
		player.full_heal()
		check(map.nearest_interactable(map.get_node("Fire").position).get("prompt", "") == "Look", "the camp is empty at first")
		body.position = Vector2(700, 646)
		await settle.call()
		check(player.flags.get("pixie_rows", false) and not player.flags.get("pixie_sang", false) and not map.met(), "first only the rows")
		if pixie_here:
			body.position = Vector2(960, 720)
			await settle.call()
			check(player.flags.get("pixie_sang", false) and map._white().size() == 1 and not map.met(), "then she sings, and doesn't understand it")
		body.position = Vector2(740, 760) if pixie_here else Vector2(960, 720)
		await quest_fight("the orcs who heard her")
		await until(func(): return map.met() and not body.frozen)
		check(map.met() and map._white().size() == (4 if pixie_here else 0), "they stop fighting, and more trees are white")
		check(map.nearest_interactable(map.get_node("Fire").position).get("prompt", "") == "Rest", "now there is a fire to rest at")
		body.position = Vector2(480, 860)
		await settle.call()
		check(not player.flags.get("crystal_truth", false), "she needs to hear the elder first")
		await map._elder()
		check(player.flags.get("pixie_heard", false) == pixie_here and not player.flags.get("crystal_truth", false), "and then a walk")
		body.position = Vector2(300, 640)
		await settle.call()
		var knows: bool = player.flags.get("crystal_truth", false)
		check(knows == friend.begins_with("Pixie"), "a pixie finds out where the life comes from (%s)" % friend)
		await map._stone()
		map = await go(MAPS["river"])
		await map._look_at(8)
	check(not sceneManager.map()._pixie_news().is_empty(), "Joris has something to say about it")
	player.flags["q_song"] = quests.DONE
	var after := await go(MAPS["Deadland"])
	check(after.interactables.any(func(i): return i["pos"].distance_to(after.STONE) < 60 and i["pos"] != after.interactables[0]["pos"]), "something grows after the finale")

# --- the side quests in the older areas ---------------------------------------

## A strong hero, so that the test is about the quest and not about the fights
func hero() -> void:
	after_storm_and_murr(14)
	player.max_health = 9999
	player.health = 9999
	player.damage = 900

## The fight that should start now, and back to the map
func quest_fight(who: String) -> void:
	check(await until(func(): return sceneManager.in_battle() and sceneManager.current_scene is Control), "%s fights" % who)
	await real_fight()
	check(await until(func(): return not sceneManager.in_battle() and not sceneManager.busy and not sceneManager.map().player_body.frozen), "after %s you can walk on" % who)

func test_morning() -> void:
	hero()
	var map := await go(MAPS["Forest"])
	await map._flower(0)
	check(quests.stage("morning") == 0 and not player.flags.has("morning_0"), "a flower only teaches you once you have been asked")
	await map._little()
	check(quests.stage("morning") == 1, "the little pixie asks for help")
	await map._little()
	check(quests.stage("morning") == 1, "and needs all three pieces")
	for i in 3:
		await map._flower(i)
	map = await go(MAPS["Forest"])
	await map._little()
	check(quests.done("morning"), "the morning song is complete")
	var den: Vector2 = map.BEAR
	await map._bear()
	await quest_fight("the bear")
	check(await until(func(): return player.flags.get("bear_chest", false) and not sceneManager.busy), "the chest is yours")
	check(not sceneManager.map().interactables.any(func(i): return i["pos"].distance_to(den) < 20), "and the bear is gone")

func test_bedtime() -> void:
	hero()
	var map := await go(MAPS["Forest2"])
	await map._gnome()
	check(quests.stage("bedtime") == 1, "Bartel asks for help")
	# the ring can be solved from every position, so nobody can get stuck
	for start in 32:
		var ways := 0
		for way in 32:
			var now := start
			for i in 5:
				if way >> i & 1:
					now ^= 1 << i | 1 << (i + 1) % 5 | 1 << (i + 4) % 5
			ways += int(now == 31)
		check(ways == 1, "the ring can be solved from %d" % start)
	for way in 32:
		var now: int = map.RING_START
		for i in 5:
			if way >> i & 1:
				now ^= 1 << i | 1 << (i + 1) % 5 | 1 << (i + 4) % 5
		if now == 31:
			for i in 5:
				if way >> i & 1:
					await map._touch(i)
	await quest_fight("Grandfather Ent")
	check(await until(func(): return quests.stage("bedtime") == 2), "he falls asleep")
	map = await go(MAPS["Forest2"])
	check(map.lit() == 31, "the lights stay on")
	await map._gnome()
	check(quests.done("bedtime"), "Bartel is happy")

func test_order() -> void:
	hero()
	var map := await go(MAPS["cave_001"])
	await map._digger()
	check(quests.stage("order") == 1, "Obe asks for help")
	await map._grave(map.GRAVES[1])
	await quest_fight("a wrong candle")
	check(map._burning.is_empty() and quests.stage("order") == 1, "and you start again")
	for who in map.ORDER:
		await map._grave(map.GRAVES.filter(func(g): return g[0] == who)[0])
	check(quests.stage("order") == 2, "the right order brings peace")
	await map._digger()
	check(quests.done("order"), "Obe is happy")

func test_orchard() -> void:
	hero()
	player.flags["orcs_met"] = true
	var map := await go(MAPS["Deadland"])
	check(await until(func(): return not map.player_body.frozen), "you can walk on")
	await map._elder()
	check(quests.stage("orchard") == 1, "Grakk asks for help")
	check(map.get_node("Flow0").visible and not map.get_node("Flow1").visible, "the water stops at the first gate")
	var good := 0
	for way in 8:
		var open: int = map.GATES_START
		for i in 3:
			if way >> i & 1:
				open ^= map.LEVERS[i]
		good += int(open == 7)
	check(good == 1, "there is one right position of the levers (%d)" % good)
	await map._pull(2)
	check(map.get_node("Flow1").visible and not map.get_node("Flow2").visible, "one lever moves the water on")
	await map._pull(2)
	await map._pull(0)
	await map._pull(1)
	await quest_fight("the oldest tree")
	check(await until(func(): return quests.stage("orchard") == 2 and not map.player_body.frozen), "the tree calms down")
	check(map.get_node("Flow3").visible and map.get_node("Alive").visible and not map.get_node("Dead").visible, "the orchard has leaves")
	map = await go(MAPS["Deadland"])
	check(map.get_node("Green").visible and map.get_node("Flow3").visible, "and keeps them")
	await until(func(): return not map.player_body.frozen)
	await map._elder()
	check(quests.done("orchard"), "Grakk is happy")

func test_toll() -> void:
	hero()
	var map := await go(MAPS["river"])
	await map._fisher()
	check(quests.stage("toll") == 1, "Wim asks for help")
	map = await go(MAPS["river"])
	for i in 3:
		var there: Array = map.interactables.filter(func(k): return k["pos"].distance_to(map.SHARDS[i]) < 1)
		check(there.size() == 1, "piece %d is there" % i)
		there[0]["action"].call()
		if i == 1:
			await quest_fight("the drowned")
		check(await until(func(): return player.flags.get("shard_%d" % i, false)), "piece %d is picked up" % i)
	check(await until(func(): return quests.stage("toll") == 2), "the slate is complete")
	await map._fisher()
	check(quests.done("toll"), "Wim is happy")

func test_minutes() -> void:
	hero()
	var map := await go(MAPS["shore"])
	map.player_body.disabled_spawn = true
	await map._quill()
	check(quests.stage("minutes") == 1 and map._pages.size() == 3, "three pages lie around")
	for i in 3:
		for spot in 2:
			map.player_body.position = map.PAGES[i][spot]
			check(await until(func(): return map._pages[i]["spot"] == spot + 1 and not map._pages[i]["flying"]), "page %d flies up" % i)
		check(map._pages[i]["sprite"].position.distance_to(map.PAGES[i][2]) < 1, "and comes down in its last place")
		await map._catch(i)
	check(quests.stage("minutes") == 2, "all pages caught")
	await map._quill()
	check(quests.done("minutes") and player.flags.has("minutes_read"), "Quill has decided")

## How hard the new fights are
func test_areafights(only := "") -> void:
	for f in [["elder_ent", [], [7, 10, 14]], ["old_orchard", [], [14, 18, 24]], ["warbear_evo1", ["warbear_evo1"], [4, 7, 10]],
			["cantor", ["skellywarrior_evo1"], [6, 10, 15]], ["drowned", ["drowned"], [5, 10, 16]]]:
		if only != "" and only != f[0]:
			continue
		var out := "%-13s" % f[0]
		for lvl in f[2]:
			var won := 0
			for i in 30:
				new_game(lvl)
				for h in 2:
					inv.add_monster(monSlot.create(Enemy.by_id("wolfearth_evo1"), lvl))
				var b := await fight({"enemies": [f[0]] + f[1], "lvl": lvl})
				won += int(b.result == "won")
				b.free()
			out += "  | lvl %2d: %2d of 30" % [lvl, won]
			check(won >= 18, "%s can be won at level %d (%d of 30)" % [f[0], lvl, won])
		print(out)

## No Wood Needed, walking up to the hearths with real keys, with Murr alive and dead, with and without Roy
func test_hearths() -> void:
	for dead in [false, true]:
		after_storm_and_murr(10)
		player.flags["murr_dead"] = dead
		if dead:
			player.flags["q_bones"] = 2
		var map := await go(MAPS["saltmere"])
		check(await until(func(): return not map.player_body.frozen), "you can walk around in Saltmere")
		check(quests.stage("hearths") == 1 and map.fires.size() == 3, "three hearths burn")
		if not dead:
			await _hearth_rhythm(map)
		for i in 3:
			map.player_body.position = map.hearth(i) + Vector2(0, 20)
			map.beat = 0.0
			if i == 2:
				player.max_health = 9999
				player.health = 9999
				player.damage = 900
			await map._touch(i)
			if i == 2:
				check(await until(func(): return sceneManager.in_battle() and sceneManager.current_scene is Control), "the last chimney fights")
				check(sceneManager.current_scene.rule is HearthRule, "by its own rule")
				await real_fight()
				await until(func(): return quests.stage("hearths") == 2 and not map.player_body.frozen)
			check(player.flags.get("hearth_%d" % i, false) and not map.player_body.frozen, "hearth %d goes out" % i)
			check(map._cast.is_empty() and not map.get_node("Then").visible and map.get_node("Now").modulate.a == 1.0, "and the ruins are back")
		check(quests.stage("hearths") == 2, "all three are out")
		await map._maud()
		for k in ["smith", "baker", "nets"]:
			await map._chimney(k)
		check(map._knocked.size() == 3 and not player.flags.has("chimneys"), "three chimneys sound")
		if dead:
			await map._chimney("nets")
			check(await until(func(): return sceneManager.in_battle() and sceneManager.current_scene is Control), "a wrong chimney wakes something up")
			await real_fight()
			await until(func(): return not sceneManager.in_battle() and not sceneManager.busy)
			check(map._knocked.is_empty(), "and you start again")
			for k in ["smith", "baker", "nets"]:
				await map._chimney(k)
		await map._chimney("home")
		check(player.flags.get("chimneys", false), "the rhyme opens the hollow")
		map = await go(MAPS["den"])
		await map._shoe()
		check(quests.stage("hearths") == 3 and not map.get_node("Shoe").visible, "you have the shoe")
		map = await go(MAPS["saltmere"])
		check(map.fires.is_empty(), "the hearths stay out")
		await map._doorpost()
		check(quests.done("hearths"), "the shoe is home")
		check(player.flags.get("roy_home", false) == dead, "Roy only hears about it when he is there")
		if not dead:
			player.flags["q_bones"] = 2
			await map._doorpost()
			check(player.flags.get("roy_home", false), "or later")
			map = await go(MAPS["den"])
			await map._after()
			check(player.flags.get("murr_shoe", false), "Murr hears about it")
			player.flags["q_song"] = quests.DONE
			var before: int = map.interactables.size()
			map = await go(MAPS["saltmere"])
			check(before > 0 and map.interactables.any(func(i): return i["pos"].distance_to(Vector2(418, 374)) < 1), "and builds a wall in the end")
## How hard the fights in Saltmere are
func test_hearthfights() -> void:
	for lvl in [7, 10, 14, 18]:
		var won := [0, 0, 0]
		for way in 3:
			for i in 30:
				new_game(lvl)
				for h in 2:
					inv.add_monster(monSlot.create(Enemy.by_id("wolfearth_evo1"), lvl))
				var rule := HearthRule.new()
				var setup := {"enemies": ["hearth_golem"], "lvl": lvl, "rule": rule}
				if way == 2:
					setup = {"enemies": [["cinderwraith", "wolffire_evo1", "wolffire_evo2"][i % 3]], "group": true, "lvl": lvl}
				var r := await fight(setup, func(c, b):
					return {"type": "rule", "value": {"wait": true}} if way == 0 and rule.left == 1 else smart(c, b))
				won[way] += int(r.result == "won")
				r.free()
		print("saltmere lvl %d: the chimney %d, without listening %d, in the ash %d of 30" % [lvl, won[0], won[1], won[2]])
		check(won[0] >= 20 and won[2] >= 18, "Saltmere can be won at level %d" % lvl)

## Walks to a hearth: straight on is punished, waiting works
func _hearth_rhythm(map: MapScene) -> void:
	var body := map.player_body
	Engine.time_scale = 1
	for patient in [false, true]:
		var thrown := false
		var close := false
		body.position = map.hearth(0) + Vector2(0, 225)
		map.beat = 0.0
		for f in 1500:
			var go_on: bool = not patient or map.beat < map.QUIET + 0.1
			if go_on and not map._throwing:
				Input.action_press("up")
			else:
				Input.action_release("up")
			await get_tree().physics_frame
			thrown = thrown or map._throwing
			if body.position.distance_to(map.hearth(0) + Vector2(0, 10)) < 30:
				close = true
				break
			if thrown and not patient:
				break
		Input.action_release("up")
		if patient:
			check(close and not thrown, "whoever waits gets there (close %s, thrown %s)" % [close, thrown])
		else:
			check(thrown, "whoever comes when it calls is thrown back (at %s, beat %.2f, close %s)" % [body.position, map.beat, close])
		await until(func(): return not map._throwing and not body.frozen)
	Engine.time_scale = 5

## The lute with real key presses
func test_lute() -> void:
	new_game(5)
	await go(MAPS["overworld"], Vector2(900, 500))
	dialog.auto = false
	Engine.time_scale = 10
	var got := []
	var ask := func(): got.append(await Lute.learn("Test", [1, 3, 0]))
	ask.call()
	var lute := func() -> Lute:
		for c in get_tree().root.get_children():
			if c is Lute and not c.is_queued_for_deletion():
				return c
		return null
	# the direction keys are for the notes now
	await until(func(): return lute.call() != null)
	var walker: CharacterBody2D = (await go(MAPS["Forest"])).player_body if sceneManager.map() == null else sceneManager.map().player_body
	var stood: Vector2 = walker.position
	Input.action_press("right")
	for i in 30:
		await get_tree().physics_frame
	Input.action_release("right")
	check(walker.position == stood and not walker.frozen, "nobody walks while playing")
	for attempt in [["left", "up"], ["left", "right", "up"]]:
		for key in attempt:
			await until(func(): return lute.call()._listening)
			await tap(key)
			await until(func(): return lute.call() == null or lute.call()._listening or not got.is_empty())
	check(await until(func(): return got == [true]), "a phrase is learned, also after a mistake (%s)" % [got])
	ask.call()
	await until(func(): return lute.call()._listening)
	await tap("ui_cancel")
	check(await until(func(): return got == [true, false]), "Esc stops")
	got.clear()
	var find := func(): got.append(await Lute.find_mistake("Test", [1, 3, 0, 3], [1, 3, 2, 3]))
	find.call()
	for i in 20:
		await get_tree().process_frame
	await tap("ui_up")
	var f := get_viewport().gui_get_focus_owner()
	check(f is Button and f.get_parent() == lute.call()._row, "the notes can be reached with the keys")
	await tap("interact")
	check(await until(func(): return got.size() == 1) and got[0] >= 0, "and chosen with E (%s)" % [got])
	dialog.auto = true
	Engine.time_scale = 5

## The first screen, the automatic save, and waking up at the campfire where you rested
func test_title() -> void:
	new_game(1)
	dialog.auto = false
	sceneManager.goto_scene("res://Scenes/Title/title.tscn")
	await until(func(): return not sceneManager.busy and sceneManager.current_scene is Control)
	var title = sceneManager.current_scene
	check(title.buttons.get_child(0).text == "New game" and title.buttons.get_child_count() == 3, "without a save there is nothing to continue")
	check(not MainMenu.root.visible, "no pause menu here")
	await tap("interact")
	check(await until(on_map.bind("overworld")), "a new game starts")
	check(await until(func(): return dialog.is_open), "with an explanation")
	check(not player.has_save(), "nothing is saved in the middle of a scene")
	for i in 60:
		await tap("interact")
		if not dialog.is_open:
			break
	dialog.auto = true
	check(await until(func(): return player.has_save()), "after that the game saves itself")
	check(player.saves()[0]["path"] == player.auto_path(), "next to your own save")
	# the arrow keys walk
	var before: Vector2 = sceneManager.map().player_body.position
	var e := InputEventKey.new()
	e.physical_keycode = KEY_LEFT
	e.pressed = true
	Input.parse_input_event(e)
	for i in 10:
		await get_tree().physics_frame
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	check(sceneManager.map().player_body.position.x < before.x - 2, "the arrow keys walk")
	# your own save, then further on, and back to the title
	player.scene_progression["overworld"] = 4
	var map := await go(MAPS["Deadland"])
	await until(func(): return not map.player_body.frozen and not sceneManager.busy)
	map.player_body.disabled_spawn = true
	map.player_body.position = map.get_node("Fire").position + Vector2(0, 26)
	await map._rest()
	var camp := map.player_body.position
	check(player.saves()[0]["path"] == player.save_path, "resting saves the game")
	map = await go(MAPS["overworld"], Vector2(900, 500))
	map.player_body.disabled_spawn = true
	check(await until(func(): return player.saves()[0]["path"] == player.auto_path()), "and arriving somewhere saves next to it")
	map.player_body.frozen = true
	check(not player.save_game() and not player.can_save(), "no saving during a scene")
	await tap("ui_cancel")
	check(not MainMenu.root.visible, "and no menu")
	map.player_body.frozen = false
	sceneManager.goto_scene("res://Scenes/Title/title.tscn")
	await until(func(): return not sceneManager.busy and sceneManager.current_scene is Control)
	title = sceneManager.current_scene
	check(title.buttons.get_child(0).text == "Continue" and title.buttons.get_child_count() == 5, "now you can continue")
	check(title.buttons.get_children().map(func(x): return x.text).slice(0, 3) == ["Continue", "Load", "New game"], "in this order")
	title.show_load()
	check(title.buttons.get_child_count() == 1 + player.saves().size(), "every save can be loaded")
	title.show_settings()
	check(title.buttons.get_child_count() == 1 + settings.values.size(), "there are settings")
	title.show_main()
	await get_tree().process_frame
	await get_tree().process_frame
	await tap("interact")
	check(await until(on_map.bind("overworld")), "and it goes on where you were")
	map = sceneManager.map()
	check(map.player_body.position.distance_to(Vector2(900, 500)) < 8 and player.camp()[0] == MAPS["Deadland"], "in the same spot")
	map.player_body.disabled_spawn = true
	sceneManager.start_battle({"enemies": ["old_orchard"], "lvl": 30})
	await real_fight()
	check(await until(on_map.bind("Deadland")), "after losing you wake up where you rested")
	check(sceneManager.map().player_body.position.distance_to(camp) < 8 and player.health == player.max_health, "next to that fire, healed")
	# running away with nothing left
	new_game(5)
	player.health = 1
	inv.add_monster(monSlot.create(Enemy.by_id("golem"), 5))
	var b := await fight({"enemies": ["wolfearth_evo1"], "lvl": 1}, func(_c, x):
		x.party[0].hp = 0
		x.result = "escaped"
		return {"type": "attack", "targets": [x.foes[0]]})
	check(player.health > 0, "the hero gets up again after running away")
	b.free()
	# messages wait for each other, also while the menu is open
	await until(func(): return not dialog._toasting)
	get_tree().paused = true
	dialog.toast("one")
	dialog.toast("two")
	check(dialog.toast_label.text == "one", "one message at a time")
	for i in 400:
		await get_tree().create_timer(0.05).timeout
		if dialog.toast_label.text == "two" and dialog._toasts.is_empty():
			break
	check(dialog.toast_label.text == "two" and dialog.toast_label.modulate.a < 0.1, "and the last one goes away in a paused game")
	get_tree().paused = false

## Walking into a monster that hasn't seen you
func test_surprise() -> void:
	new_game(8)
	player.scene_progression["overworld"] = 4
	var map := await go(MAPS["overworld"], Vector2(900, 500))
	map.player_body.disabled_spawn = true
	for way in ["behind", "ahead"]:
		map.player_body.position = Vector2(900, 500)
		var wolf = load("res://Global/globalNPC.tscn").instantiate()
		wolf.enemy = Enemy.by_id("wolffire_evo1")
		wolf.position = map.player_body.position + Vector2(60, 0)
		map.add_child(wolf)
		wolf._animated_sprite.flip_h = way == "behind"
		wolf._time = 100
		map.player_body.grace(0)
		await get_tree().physics_frame
		await get_tree().physics_frame
		check((wolf.state != 0) == (way == "ahead"), "a wolf sees you when you are %s" % way)
		if way == "behind":
			wolf.initiate_battle()
			check(player.engagement == 1, "and can be surprised from behind")
			await real_fight()
		else:
			check(await until(func(): return wolf.state == 2 or sceneManager.in_battle(), 200), "then it comes")

## Every sound and track exists, and the right ones play at the right moment
func test_sound() -> void:
	new_game(8)
	for n in Sfx.NAMES:
		check(ResourceLoader.exists(Sfx.FOLDER + n + ".wav"), "sound " + n)
	for p in Sfx.PLACES:
		check(ResourceLoader.exists(Sfx.FOLDER + Sfx.PLACES[p][0] + ".ogg") and quests.PLACES.has(p), "place " + p)
	for t in AudioPlayer.TRACKS:
		check(ResourceLoader.exists("res://musig/%s.ogg" % AudioPlayer.TRACKS[t][0]), "track " + t)
	for sp in all_species():
		check(sp.music in AudioPlayer.TRACKS, "%s has music" % sp.id())
	for bus in ["Music", "Sounds", "Around"]:
		check(AudioServer.get_bus_index(bus) > 0, "bus " + bus)
	player.scene_progression["overworld"] = 4
	for m in {"Forest": "forest", "Deadland": "deadland", "saltmere": "", "overworld": "fieldOverworld"}.keys():
		player.scene_progression["forest"] = 4
		var map := await go(MAPS[m])
		check(AudioPlayer.track == {"Forest": "forest", "Deadland": "deadland", "saltmere": "", "overworld": "fieldOverworld"}[m], "music in %s (%s)" % [m, AudioPlayer.track])
		map.player_body.disabled_spawn = true
	for i in 60:
		await get_tree().process_frame
	var playing := AudioPlayer._players.filter(func(p): return p.playing)
	check(playing.size() == 1 and playing[0].stream.loop, "one track plays, and it repeats")
	Sfx.played.clear()
	inv.add_monster(monSlot.create(Enemy.by_id("golem"), 20))
	sceneManager.start_battle({"enemies": ["wolfearth_evo1"], "lvl": 1})
	await until(sceneManager.in_battle)
	check(AudioPlayer.track == "battle01", "battle music")
	sceneManager.current_scene.decider = smart
	await until(func(): return not is_instance_valid(sceneManager.current_scene) or not sceneManager.in_battle() or sceneManager.current_scene.result_panel.visible, 6000)
	await tap("interact")
	await until(on_map.bind("overworld"))
	check(AudioPlayer.track == "fieldOverworld", "and the map goes on after it")
	for n in ["battle_start", "hit_blade", "faint", "jingle_won"]:
		check(n in Sfx.played, "heard " + n)
	AudioPlayer.calling = 1.0
	check(AudioPlayer._muffle.cutoff_hz < 400, "the voice below pushes the music away")
	AudioPlayer.calling = 0.0
	check(AudioPlayer._muffle.cutoff_hz > 15000, "and lets go of it")

## Before anybody has taught you anything
func beginner(level: int) -> void:
	new_game(level)
	player.flags = {}
	player.forget_all()
	player.scene_progression["overworld"] = 4

## Capturing is for later: Hanne has to be found first, and shows how it is done
func test_lesson() -> void:
	beginner(4)
	check(player._abilities.size() == 1 and inv.count(inv.item_id[1]) == 0 and not player.can_capture(), "you start with one move and no cards")
	inv.drops = {0: 100, 1: 100, 5: 100}
	check(inv.roll_drops(2).all(func(i): return i == inv.item_id[0]), "monsters don't drop cards yet")
	var map := await go(MAPS["overworld"])
	map.player_body.disabled_spawn = true
	for door in ["H1Entrancefront", "H1Entranceback"]:
		map.player_body.global_position = map.get_node(door).find_children("*", "CollisionShape2D", true, false)[0].global_position - FEET
		for i in 20:
			await get_tree().physics_frame
		check(sceneManager.map() == map and not sceneManager.busy, "Hanne isn't home (%s)" % door)
		check(not map.player_body.test_move(map.player_body.global_transform, Vector2.ZERO), "and you aren't stuck in her door")
		await until(func(): return not dialog.is_open)
	check(quests.stage("hanne") == 1, "her note tells you where she went")
	var b := await fight({"enemies": ["wolfearth_evo1"], "lvl": 1})
	check(not b.can_catch, "no capturing yet")
	b.free()
	# the orcs
	player.full_heal()
	map = await go(MAPS["Forest"])
	map.player_body.disabled_spawn = true
	player.scene_progression["forest"] = 2
	inv.add_item(inv.item_id[0], 4)
	sceneManager.start_battle({"enemies": ["orc_evo1"], "lvl": 1, "can_escape": false})
	await real_fight()
	check(await until(func(): return player.scene_progression["forest"] == 3 and not map.player_body.frozen and not dialog.is_open), "the pixies are safe")
	check(player.health == player.max_health, "and they heal you")
	check("Fireball_1" in player.flags.get("learned", []) and inv.party().size() == 1, "one of them comes along, and you learn Fireball")
	check(quests.main_objective().contains("old woman"), "the journal sends you to Hanne")
	player.full_heal()
	map._hanne()
	await until(sceneManager.in_battle)
	await real_fight()
	# the second fight starts by itself: hold up a card
	check(await until(func(): return sceneManager.in_battle() and sceneManager.current_scene is Control), "one of the wolves comes back")
	check(player.can_capture() and inv.count(inv.item_id[1]) == 5, "she explains the cards")
	b = sceneManager.current_scene
	check(b.can_catch and b.foes.size() == 1 and b.foes[0].hp < b.foes[0].max_hp * 0.4, "it is tired")
	b.instant = true
	b.decider = func(_c, x): return {"type": "item", "item": inv.item_id[1], "targets": [x.living(x.foes)[0]]}
	await until(func(): return not sceneManager.in_battle() and not sceneManager.busy)
	check(await until(func(): return quests.stage("hanne") == 2 and not map.player_body.frozen), "she goes home")
	check(inv.party().any(func(m): return m.species.id() == "wolfnature_evo1"), "and the first card always works")
	check(not map.interactables.any(func(i): return i["pos"].distance_to(map.HANNE_AT) < 10), "nobody is left there")
	var house := await go(MAPS["H1"])
	await house._hanne()
	check(quests.done("hanne") and player.flags.get("has_book", false), "at home she gives you the book")
	map = await go(MAPS["overworld"])
	check(map._is_home(Vector2.ZERO), "and her door is open")
	# everything that has a name fits on its button
	new_game(8)
	for it in inv.item_id:
		inv.add_item(it, 12)
	sceneManager.battle_setup = {"enemies": ["golem"], "lvl": 5}
	b = BATTLE.instantiate()
	b.report_result = false
	b.decider = func(_c, _x): return {}
	get_tree().root.add_child(b)
	b.set_process(false)
	b._pick("Items", inv.itemInventory.list.map(b._item_option))
	await get_tree().process_frame
	await get_tree().process_frame
	for button in b.menu_grid.get_children():
		var letters: int = button.get_theme_font_size("font_size")
		var width: float = button.get_theme_font("font").get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
		check(width <= button.size.x - (64 if button.icon else 24) and letters >= 12, "%s fits (%d wide, letters of %d)" % [button.text, width, letters])
	b.queue_free()
	# who stands lower is in front, also when it is a tree
	for m in ["overworld", "Forest"]:
		map = await go(MAPS[m])
		var wolf = load("res://Global/globalNPC.tscn").instantiate()
		wolf.enemy = Enemy.by_id("wolffire_evo1")
		wolf.position = Vector2(300, 300)
		map.add_child(wolf)
		check(map.y_sort_enabled and wolf.z_index == 0 and wolf._animated_sprite.z_index == 0 and map.player_body._animated_sprite.z_index == 0, "%s: nobody is always on top" % m)
	check(sceneManager.map().get_node("TileMapLayer_2").y_sort_enabled, "and you can walk behind the trees")

## Without other moves and without monsters: the first hours have to be possible alone
func test_early() -> void:
	var ids := live_in("overworld")
	var fights := [["valley", {"from": ids, "group": true}, 80], ["orcs", {"enemies": ["orc_evo2", "orc_evo1", "orc_evo1"], "can_escape": false, "lvls": Areas.STORY["orcs"],
			"guest_lvl": Areas.STORY["pixies"], "guests": [Enemy.by_id("PixieFire"), Enemy.by_id("PixieWater")]}, 80], ["Hanne's wolves", {"enemies": ["wolfnature_evo1", "wolfnature_evo1"]}, 80]]
	for f in fights:
		for lvl in [2, 3, 4, 6]:
			var won := 0
			var left := 0.0
			for i in 40:
				beginner(lvl)
				var now: Dictionary = f[1].duplicate()
				now["lvl"] = Areas.STORY["hanne"] if f[0] == "Hanne's wolves" else mini(lvl, 4)
				if now.has("from"):
					now["enemies"] = [now["from"][i % now["from"].size()]]
				if f[0] == "Hanne's wolves":
					player.learn("Fireball_1")
					inv.add_monster(monSlot.create(Enemy.by_id("PixieWater"), Areas.STORY["pixies"]))
				var b := await fight(now)
				won += 1 if b.result == "won" else 0
				left += float(player.health) / player.max_health
				b.free()
			print("early, %s, lvl %d: %d%% won, %d%% hp left" % [f[0], lvl, won * 100 / 40, left * 100 / 40])
			if lvl >= 3:
				check(won * 100 / 40 >= f[2], "%s, level %d, alone: %d%% won" % [f[0], lvl, won * 100 / 40])

## A riddle monster: catches it (or beats it), and goes back to the map
func secret_fight(id: String, catch_it := true) -> void:
	if not await until(func(): return sceneManager.in_battle() and sceneManager.current_scene is Control and not sceneManager.busy, 3000):
		check(false, "%s: nobody shows up" % id)
		return
	var b = sceneManager.current_scene
	var s: Dictionary = Secrets.LIST[id]
	var move: abilities = load("res://Global/Abilities/%s.tres" % s["knows"])
	check(b.foes.size() == 1 and b.foes[0].species.id() == s["who"] and move in b.foes[0].known and not move in b.foes[0].species._abilities, "%s: it knows something its kind doesn't" % id)
	check(b.can_catch, "%s: it can be caught" % id)
	sceneManager.battle_setup["sure_catch"] = catch_it
	b.instant = true
	b.decider = func(_c, x): return {"type": "item", "item": inv.item_id[1], "targets": [x.living(x.foes)[0]]} if catch_it else {"type": "attack", "targets": [x.living(x.foes)[0]]}
	await until(func(): return not sceneManager.in_battle() and not sceneManager.busy and not sceneManager.map().player_body.frozen)
	# the scene behind the fight has to end as well before the next map comes
	for i in 5:
		await get_tree().process_frame

func test_secrets() -> void:
	hero()
	inv.itemInventory.monsterlist.clear()
	inv.add_item(inv.item_id[1], 30)
	check(Secrets.count() == 0 and not Secrets.news(), "nothing found yet")
	# the old wolf: signposts, from east to west
	var map = await go(MAPS["overworld"])
	map.player_body.disabled_spawn = true
	await map._stone()
	check(Secrets.known("valley"), "the riddle is on the stone")
	for n in [2, 1, 0, 2, 1]:
		await map._signpost("...", n)
	check(not sceneManager.busy and not sceneManager.in_battle(), "any other order does nothing")
	for n in [0, 1, 2]:
		await map._signpost("...", n)
	await secret_fight("valley", false)
	check(not Secrets.found("valley"), "beating it isn't catching it")
	for n in [0, 1, 2]:
		await map._signpost("...", n)
	await secret_fight("valley")
	check(Secrets.found("valley") and inv.itemInventory.monsterlist[-1].extra == ["tailwind_1"], "the second time it comes along, with its move")
	# it keeps that move, also in a save and when it evolves
	var m := monSlot.from_dict(JSON.parse_string(JSON.stringify(inv.itemInventory.monsterlist[-1].to_dict())))
	check(m.moves().size() == m.species._abilities.size() + 1, "saved with its move")
	m.evolve()
	check(load("res://Global/Abilities/tailwind_1.tres") in Combatant.from_slot(m).known, "and it can use it in a fight")
	# the seventh lamp
	map = await go(MAPS["Forest"])
	map.player_body.disabled_spawn = true
	check(not map.interactables.any(func(i): return i["prompt"] == "Put it out"), "nobody touches the lamps for no reason")
	await Secrets.read("lamp")
	map._lamps_can_go_out()
	check(map.interactables.filter(func(i): return i["prompt"] == "Put it out").size() == 12, "twelve lamps")
	await map._put_out(5)
	check(not sceneManager.busy and map._lamps[5].get_child(0).visible, "the sixth lights itself again")
	await map._put_out(6)
	await secret_fight("lamp")
	# the one on the cliff
	map = await go(MAPS["shore"])
	map.player_body.disabled_spawn = true
	await map._lone_post()
	check(not sceneManager.busy, "it doesn't come for these two")
	inv.itemInventory.monsterlist.push_front(monSlot.create(Enemy.by_id("wolfwind_evo1"), 8))
	await map._lone_post()
	await secret_fight("shore")
	# the swept seat
	map = await go(MAPS["bells"])
	map.player_body.disabled_spawn = true
	Halls.coal = 100.0
	await map._seat()
	check(not sceneManager.busy and Halls.coal > 0, "nobody sits there in the light")
	Halls.coal = 0.0
	await map._seat()
	check(not sceneManager.busy and not sceneManager.in_battle(), "and nobody attacks you before you have read about him")
	Halls.coal = 100.0
	await Secrets.read("seat")
	await map._seat()
	check(Halls.coal == 0, "you can blow out the coal")
	await secret_fight("seat")
	# sit still
	map = await go(MAPS["Forest2"])
	map.player_body.disabled_spawn = true
	map.player_body.position = map.SIT + Vector2(0, 20)
	map._sit()
	await until(func(): return map._sitting)
	map.player_body.position += Vector2(12, 0)
	await until(func(): return not map._sitting)
	check(not sceneManager.busy and not sceneManager.in_battle(), "whoever moves is no stone")
	map._sit()
	await secret_fight("stone")
	# the choir mistress
	map = await go(MAPS["cave_001"])
	map.player_body.disabled_spawn = true
	player.full_heal()
	await map._mistress()
	check(not sceneManager.busy, "she doesn't sing for the healthy")
	player.health = roundi(player.max_health * 0.4)
	await map._mistress()
	await secret_fight("mistress")
	# one apple
	player.flags["deadland_seen"] = true
	map = await go(MAPS["Deadland"])
	map.player_body.disabled_spawn = true
	while inv.count(inv.item_id[2]) > 0:
		inv.sub_item(inv.item_id[2])
	await map._stump()
	check(not sceneManager.busy, "no apple, no tree")
	inv.add_item(inv.item_id[2])
	await map._stump()
	await secret_fight("apple")
	check(inv.count(inv.item_id[2]) == 0 and Secrets.count() == Secrets.LIST.size(), "all of them found")
	# and home to Hanne
	map = await go(MAPS["H1"])
	player.flags["has_book"] = true
	check(Secrets.news(), "Hanne wants to hear about them")
	await map._hanne()
	check(not Secrets.news() and "gale_1" in player.flags["learned"], "she tells you how to whistle for the wind")
	# they are gone from the maps
	for name in ["Forest", "shore", "Forest2", "cave_001", "Deadland"]:
		map = await go(MAPS[name])
		check(not map.interactables.any(func(i): return i["prompt"] == "Put it out" or (name == "Deadland" and i["pos"].distance_to(map.STUMP) < 10)), "%s: nothing left to solve" % name)

## Every family has something you can play against, and small things that make a fight go smoothly
func test_habits() -> void:
	new_game(6)
	inv.add_monster(monSlot.create(Enemy.by_id("wolfearth_evo1"), 6))
	var nothing := func(_c, _b): return {"type": "guard"}
	# wolves stumble over a guard
	sceneManager.battle_setup = {"enemies": ["wolfnature_evo1"], "lvl": 4}
	var b = BATTLE.instantiate()
	b.instant = true
	b.report_result = false
	b.decider = nothing
	b.set_process(false)
	get_tree().root.add_child(b)
	var hero_: Combatant = b.party[0]
	var foe: Combatant = b.foes[0]
	b._deal(foe, hero_, 5, "none")
	check(not foe.stumbles, "a hit is a hit")
	hero_.guarding = true
	b._deal(foe, hero_, 5, "none")
	check(foe.stumbles, "a wolf stumbles over a guard")
	b.result = "escaped"
	b.queue_free()
	# thorns, but not for a move
	sceneManager.battle_setup = {"enemies": ["Ent"], "lvl": 4}
	b = BATTLE.instantiate()
	b.instant = true
	b.report_result = false
	b.decider = nothing
	get_tree().root.add_child(b)
	hero_ = b.party[0]
	var hp := hero_.hp
	await b._attack(hero_, b.foes[0])
	check(hero_.hp < hp, "thorns scratch whoever hits them")
	hp = hero_.hp
	await b._use_ability(hero_, load("res://Global/Abilities/Fireball_1.tres"), [b.foes[0]])
	check(hero_.hp == hp, "a move doesn't touch them")
	hero_.hp = 1
	await b._attack(hero_, b.foes[0])
	check(hero_.hp == 1, "and thorns never knock you out")
	b.result = "escaped"
	b.queue_free()
	# the dead show whom they are after
	sceneManager.battle_setup = {"enemies": ["skellywarrior_evo1", "skellywarrior_evo1"], "lvl": 4}
	b = BATTLE.instantiate()
	b.instant = true
	b.report_result = false
	b.decider = nothing
	get_tree().root.add_child(b)
	b._prey = b.party[1]
	b._mark_prey()
	check(b.party[1].hunted and not b.party[0].hunted, "you can see whom the pack is after")
	b.result = "escaped"
	b.queue_free()
	check(Enemy.by_id("warbear_evo1").winds_up and "warbear_evo1" in Areas.zones("Forest")[0]["who"], "the first forest has something with a heavy blow")
	for sp in all_species():
		if sp.catch_rate > 0:
			check(MonsterBook.habit(sp) != "", "%s has a habit" % sp.id())
	# a turn of waiting
	var sweep: abilities = load("res://Global/Abilities/Multistrike_1.tres")
	var c := Combatant.from_hero()
	c.mp = 10
	c.pay(sweep)
	c.begin_turn()
	check(not c.can_use(sweep), "Multistrike has to wait a turn")
	c.begin_turn()
	check(c.can_use(sweep), "and no more than one")

## The cursor remembers, and the battle speed only counts while nobody chooses
func test_cursor() -> void:
	new_game(6)
	var before := Engine.time_scale
	var old: String = settings.values["Battle speed"]
	settings.values["Battle speed"] = "Very fast"
	sceneManager.battle_setup = {"enemies": ["golem", "golem"], "lvl": 5}
	var b = BATTLE.instantiate()
	b.report_result = false
	get_tree().root.add_child(b)
	check(is_equal_approx(Engine.time_scale, before * 2.25), "a very fast battle")
	check(await until(func(): return b.menu.visible), "your turn")
	check(is_equal_approx(Engine.time_scale, before), "nobody hurries you")
	var at := func(): return get_viewport().gui_get_focus_owner().text
	check(at.call() == "Attack", "it starts at Attack")
	b._choice.emit("ability")
	await until(func(): return b.menu.visible and b.menu_title.text == "Abilities")
	var ball: abilities = load("res://Global/Abilities/Fireball_1.tres")
	b._choice.emit(ball)
	await until(func(): return not b._targets.is_empty())
	await get_tree().process_frame
	await get_tree().process_frame
	var second: Combatant = b._targets[1]
	b._show_target(1)
	b._confirm_target()
	check(await until(func(): return b.menu.visible and b.menu_title.text != "Abilities"), "your turn again")
	check(at.call() == "Abilities", "the cursor is where you left it")
	b._choice.emit("ability")
	await until(func(): return b.menu_title.text == "Abilities" and b.menu.visible)
	check(at.call().begins_with("Fireball"), "also in the moves (%s)" % at.call())
	b._choice.emit(ball)
	await until(func(): return not b._targets.is_empty())
	check(b._targets[b._target_index] == second, "and on the same enemy")
	b.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	check(is_equal_approx(Engine.time_scale, before), "outside a battle time goes on as always")
	settings.values["Battle speed"] = old
	# the journal follows the levels: the shore, the mountain, and only then the crypt
	beginner(6)
	player.scene_progression["forest"] = 3
	player.flags["capture"] = true
	player.flags["ride"] = true
	for i in 2:
		player.scene_progression["crypt"] = i
		player.flags.erase("q_storm")
		player.flags.erase("q_murr")
		check("shore" in quests.main_objective(), "first the far shore")
		player.flags["q_storm"] = quests.DONE
		check("red demon" in quests.main_objective(), "then the mountain")
		player.flags["q_murr"] = quests.DONE
		check("crypt" in quests.main_objective(), "then the crypt")
	player.scene_progression["crypt"] = 2
	var said := {}
	for id in ["bones", "versions", "song"]:
		said[quests.main_objective()] = true
		player.flags["q_" + id] = quests.DONE
	check(said.size() == 3, "and after Roy it says something new every time")

## Presses E at the interactable that is closest to a spot
func press_at(map: MapScene, pos: Vector2) -> void:
	var list := map.interactables.duplicate()
	list.sort_custom(func(a, b): return a["pos"].distance_to(pos) < b["pos"].distance_to(pos))
	await list[0]["action"].call()

func test_field() -> void:
	hero()
	var team := inv.itemInventory.monsterlist
	team.clear()
	team.append(monSlot.create(Enemy.by_id("PixieWater"), 5))
	var hill := Vector2(262, 200)
	var road := Vector2(1064, 412)
	var map = await go(MAPS["overworld"], Vector2(262, 215))
	map.player_body.disabled_spawn = true
	var potions := inv.count(inv.item_id[0])
	await press_at(map, road)
	await press_at(map, hill)
	check(inv.count(inv.item_id[0]) == potions and map.player_body.position.x > 200, "nobody here can dig")
	# a wolf digs things up, but doesn't fit through the tunnel
	team.append(monSlot.create(Enemy.by_id("wolfearth_evo1"), 5))
	await press_at(map, road)
	check(inv.count(inv.item_id[0]) == potions + 2, "the wolf digs up the bottles")
	check(not map.interactables.any(func(i): return i["pos"] == road), "only once")
	await press_at(map, hill)
	check(not player.flags.get("tunnel_meadow", false), "the wolf is too big for the tunnel")
	# the mole opens it, also when it only travels along
	for i in 3:
		team.append(monSlot.create(Enemy.by_id("PixieWater"), 5))
	team.append(monSlot.create(Enemy.by_id("mole"), 5))
	await press_at(map, hill)
	check(player.flags.get("tunnel_meadow", false) and map.player_body.position.distance_to(Vector2(68, 136)) < 8, "out in the meadow")
	check(not map.player_body.frozen, "and he can walk")
	await press_at(map, Vector2(50, 252))
	check(player.flags.get("dug_box", false), "Hanne's box")
	var seen := reachable(map)
	for p in [Vector2(98, 100), Vector2(50, 252)]:
		check(seen.keys().any(func(c): return Vector2(c * GRID).distance_to(p) < 34), "you can walk to %s in the meadow" % p)
	await press_at(map, Vector2(68, 130))
	check(map.player_body.position.distance_to(Vector2(262, 206)) < 8, "and back again")
	# it stays open without the mole
	team.clear()
	map = await go(MAPS["overworld"], Vector2(262, 215))
	map.player_body.disabled_spawn = true
	check(not map.interactables.any(func(i): return i["pos"] == road), "still dug up")
	await press_at(map, hill)
	check(map.player_body.position.x < 100, "the tunnel stays open")
	# Hanne knows the box
	map = await go(MAPS["H1"])
	await map._hanne()
	check(player.flags.get("told_box", false), "Hanne hears about her box")

	# a fire burns the brambles, and behind them is a chest
	map = await go(MAPS["Forest2"])
	map.player_body.disabled_spawn = true
	await get_tree().physics_frame
	await get_tree().physics_frame
	var behind := func() -> bool: return reachable(map).keys().any(func(c): return Vector2(c * GRID).distance_to(Vector2(1420, 114)) < 34)
	check(not behind.call(), "the brambles are in the way")
	var thorns := Vector2(1408, 188)
	await press_at(map, thorns)
	check(not player.flags.get("burnt_deep", false), "nobody here can burn them")
	team.append(monSlot.create(Enemy.by_id("wolffire_evo2"), 9))
	await press_at(map, thorns)
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(behind.call(), "the way to the chest is free")
	# the turtle: to the island and back, also after loading
	map = await go(MAPS["shore"])
	map.player_body.disabled_spawn = true
	var beach := Vector2(158, 440)
	await press_at(map, beach)
	check(map.player_body.position.distance_to(map.ISLET) > 60, "no turtle, no ride")
	team.append(monSlot.create(Enemy.by_id("turtle"), 6))
	await press_at(map, beach)
	check(map.player_body.position.distance_to(map.ISLET) < 30 and not map.player_body.frozen, "on the island")
	player.save_game()
	var old: int = map.get_instance_id()
	player.load_game()
	await until(func(): return not sceneManager.busy and sceneManager.map() != null and sceneManager.map().get_instance_id() != old)
	map = sceneManager.map()
	map.player_body.disabled_spawn = true
	await get_tree().physics_frame
	await get_tree().physics_frame
	seen = reachable(map)
	check(seen.size() > 30 and seen.keys().all(func(c): return Vector2(c * GRID).distance_to(map.ISLET) < 60), "he can walk around on it, but not off it (%d)" % seen.size())
	await press_at(map, map.ISLET + Vector2(20, 2))
	check(map.player_body.position.distance_to(beach) < 2 and map.player_body.collision_mask == 1, "back on the beach")
	map = await go(MAPS["overworld"], Vector2(230, 172))
	await press_at(map, Vector2(230, 172))
	check(map.player_body.position.x < 100, "the turtle knows the way to the meadow too")
	# the moth lights up a hole, and a fire monster doesn't solve the mountain
	map = await go(MAPS["river"])
	await press_at(map, Vector2(553, 290))
	check(not player.flags.get("seen_paint", false), "too dark")
	team = inv.itemInventory.monsterlist
	team.append(monSlot.create(Enemy.by_id("moth"), 6))
	await press_at(map, Vector2(553, 290))
	check(player.flags.get("seen_paint", false), "with a light you see the paint")
	map = await go(MAPS["gate"])
	await map._touch(1)
	check(not map.lit(1), "the bowls want a coal, not a fire")

func test_field_words() -> void:
	for what in Field.WHO:
		check(Field.WORDS.has(what) and all_species().any(func(s): return Field.WORDS[what] in Field.can(s)), "the book tells who can " + what)
	check(Field.can(Enemy.by_id("orc_evo1")) == "", "an orc can do nothing special")

## Can he walk to this spot from where he is?
func can_walk_to(map: MapScene, spot: Vector2, near := 12.0) -> bool:
	await get_tree().physics_frame
	await get_tree().physics_frame
	return reachable(map).keys().any(func(c): return Vector2(c * GRID).distance_to(spot) < near)

## Walks to a grave if he can get there, on the side of that chamber (column, row from below), and does whatever E does
func at_grave(map: Crypt, i: int, column := 0, row := 0) -> bool:
	var from := Vector2([188, 556][column], [764, 484, 210][row])
	var at: Vector2 = map.graves[i]["at"]
	await get_tree().physics_frame
	await get_tree().physics_frame
	var best := Vector2.INF
	for c in reachable(map):
		var p := Vector2(c * GRID)
		if p.distance_to(at) < 40 and (best == Vector2.INF or p.distance_to(from) < best.distance_to(from)):
			best = p
	if best == Vector2.INF:
		return false
	map.player_body.position = best
	await map._use(i)
	return true

func test_candles() -> void:
	hero()
	inv.itemInventory.monsterlist.clear()
	player.scene_progression["crypt"] = 1
	# the first room: every beat on its own
	var map: Crypt = await go(MAPS["crypt_a"])
	map.player_body.disabled_spawn = true
	var out := Vector2(130, 112)
	check(not await can_walk_to(map, Vector2(188, 484)), "a: the first doorway is blocked")
	for step in [[0, 0, 0], [1, 0, 0], [1, 0, 1], [2, 0, 1]]:
		check(await at_grave(map, step[0], step[1], step[2]), "a: he gets to grave %d" % step[0])
	check(await can_walk_to(map, Vector2(188, 210)), "a: up to the last chamber")
	check(not map.gate_open() and not await can_walk_to(map, out), "a: the gate is shut")
	check(await at_grave(map, 4, 0, 2), "a: the grave on the plate")
	check(map.gate_open() and await can_walk_to(map, out), "a: he stands on the plate, and the gate opens")
	check(await at_grave(map, 3, 0, 1) and await can_walk_to(map, Vector2(640, 500)), "a: the candle that is left opens the alcove")
	# the second room: the long way, both sides
	map = await go(MAPS["crypt_b"])
	map.player_body.disabled_spawn = true
	for step in [[1, 0, 0], [4, 0, 0], [4, 0, 1], [3, 0, 1], [0, 0, 2], [3, 0, 1], [4, 0, 1], [1, 0, 0], [1, 1, 0], [2, 1, 0]]:
		check(await at_grave(map, step[0], step[1], step[2]), "b: he gets to grave %d" % step[0])
	check(map.gate_open() and await can_walk_to(map, Vector2(620, 112)), "b: up the other side and out")
	# half way: a save keeps the candles, a door doesn't
	map = await go(MAPS["crypt_b"])
	map.player_body.disabled_spawn = true
	await at_grave(map, 1)
	check(map.has() == 1, "one in the hand")
	player.save_game()
	var old := map.get_instance_id()
	player.load_game()
	await until(func(): return not sceneManager.busy and sceneManager.map() != null and sceneManager.map().get_instance_id() != old)
	map = sceneManager.map()
	check(map.has() == 1 and not map.lit(1), "still in the hand after loading")
	map = await go(MAPS["crypt_b"])
	check(map.has() == 0 and map.lit(1), "whoever comes in through the door finds it as it was")
	# no combination of candles gets you stuck: try everything there is
	for room in Crypt.ROOMS:
		check(_stuck(Crypt.ROOMS[room], room) == 0, room + ": you can always get out")
	# once Roy is down, nobody has to solve it again
	player.scene_progression["crypt"] = 2
	for room in ["crypt_a", "crypt_b"]:
		map = await go(MAPS[room])
		check(await can_walk_to(map, Vector2(130 if room == "crypt_a" else 620, 112)), room + ": free to walk through")

## Counts the situations from which there is no way out any more. Chambers are numbered column + 2 * row, from below
func _stuck(room: Dictionary, name: String) -> int:
	var g: Array = room["graves"]
	var chamber := func(p: Vector2) -> int: return (0 if p.x < 372 else 1) + 2 * (0 if p.y > 624 else 1 if p.y > 344 else 2)
	var links := []
	for i in g.size():
		if g[i]["kind"] == "door":
			var side := Vector2(60, 0) if g[i].get("side", false) else Vector2(0, 80)
			links.append([chamber.call(g[i]["at"] + side), chamber.call(g[i]["at"] - side), i, true])
	var goal := 6 if name == "crypt_a" else 5
	links.append([4, 6, room["opens"], false] if name == "crypt_a" else [3, 5, room["opens"], false])
	var flood := func(from: int, lit: int) -> int:
		var seen := 1 << from
		for n in 8:
			for l in links:
				if (lit >> l[2] & 1 == 1) == l[3] and (seen >> l[0] & 1) != (seen >> l[1] & 1):
					seen |= 1 << l[0] | 1 << l[1]
		return seen
	var start := [flood.call(0, room["lit"]), room["lit"], 0]
	var next := {start: []}
	var todo := [start]
	while not todo.is_empty():
		var s: Array = todo.pop_back()
		for i in g.size():
			var from := [chamber.call(g[i]["at"])]
			for l in links:
				if l[2] == i and l[3]:
					from = [l[0], l[1]]
			for c in from:
				if s[0] >> c & 1 == 0 or (s[1] >> i & 1 == 0 and s[2] == 0):
					continue
				var on: bool = s[1] >> i & 1 == 0
				var t := [flood.call(c, s[1] ^ 1 << i), s[1] ^ 1 << i, s[2] + (-1 if on else 1)]
				next[s].append(t)
				if not next.has(t):
					next[t] = []
					todo.append(t)
	var good := {}
	for s in next:
		if s[0] >> goal & 1 == 1:
			good[s] = true
	for n in next.size():
		var more := false
		for s in next:
			if not good.has(s) and next[s].any(func(t): return good.has(t)):
				good[s] = true
				more = true
		if not more:
			break
	return next.size() - good.size() if not good.is_empty() else -1

## Roy aims at one of you, and can't let go when somebody else steps in front
func test_roy_rule() -> void:
	for brave in [true, false]:
		new_game(15)
		player.max_health = 3000
		player.health = 3000
		inv.add_monster(monSlot.create(Enemy.by_id("wolfearth_evo1"), 15))
		var seen := {"steps": 0, "aimed": 0}
		var last := [null]
		var b := await fight({"enemies": ["roy_the_terrible"], "lvl": 15, "can_escape": false, "make_rule": roy_rule}, func(c, f):
			var at: Combatant = f.foes[0].winding
			if at and at != last[0]:
				seen["aimed"] += 1
			last[0] = at
			var menu: Array = f.rule.options(c, [{"value": "attack"}])
			if at == c:
				check(menu.size() == 1, "you can't step in front of yourself")
			if brave and menu.size() > 1:
				seen["steps"] += 1
				return {"type": "rule", "value": menu[0]["value"]}
			return {"type": "guard"} if seen["aimed"] < 4 else {"type": "attack", "targets": f.living(f.foes)})
		check(b.result in ["won", "lost"], "the fight ends")
		check(seen["aimed"] > 0, "Roy aims")
		check((b.rule.times > 0) == brave, "he hesitates only when somebody steps in front (%d, %s)" % [b.rule.times, seen])
		b.free()

## The town: who comes when, and what each of them changes
func test_town() -> void:
	new_game(12)
	check(Town.next_comer() == "", "nobody lives there before you saved somebody from the wolves")
	player.scene_progression["overworld"] = 2
	check(Town.next_comer() == "tove", "Tove is first")
	player.flags["q_storm"] = quests.DONE
	var map: Town = await go(MAPS["town"])
	await until(func(): return Town.lives("tove") and not map.player_body.frozen)
	check(quests.stage("town") == 1 and Town.next_comer() == "", "Tove is there, and Kite waits until Rafe can build")
	check(sceneManager.map() == map, "nobody else came")
	# soup: five fights in which everybody starts wide awake
	dialog.auto = true
	await map._tove()
	check(int(player.flags["soup"]) == Town.SOUP, "soup")
	var b := await fight({"enemies": ["wolfearth_evo1"], "lvl": 1})
	b.free()
	check(int(player.flags["soup"]) == Town.SOUP - 1, "one fight less")
	await map._tove()
	check(int(player.flags["soup"]) == Town.SOUP, "a second bowl fills it up, not more")
	# everybody else, one at a time
	player.scene_progression["forest"] = 3
	player.scene_progression["crypt"] = 2
	player.flags.merge({"q_order": quests.DONE, "q_orchard": quests.DONE, "q_song": quests.DONE, "feast": 2, "warden_down": true, "chimney_down": true}, true)
	for who in ["rafe", "kite", "obe", "urga", "bell"]:
		check(Town.next_comer() == who, "next: " + who)
		var old := sceneManager.map().get_instance_id()
		if who == "rafe":
			await go(MAPS["town"])
			old = sceneManager.map().get_instance_id()
		else:
			sceneManager.map()._arrive(who)
		await until(func(): return not sceneManager.busy and sceneManager.map() != null and sceneManager.map().get_instance_id() != old and Town.lives(who))
		if who != "bell":
			# the next one is already standing there: stop that, and let the loop call it
			await get_tree().physics_frame
	map = sceneManager.map()
	await until(func(): return Town.people() == 6 and not sceneManager.busy)
	map = await go(MAPS["town"])
	check(Town.next_comer() == "" and quests.stage("town") == 2, "everybody is here")
	inv.sub_item(inv.item_id[0], 99)
	await map._well()
	check(inv.count(inv.item_id[0]) == Town.BOTTLES, "the well fills your bottles")
	await map._well()
	check(inv.count(inv.item_id[0]) == Town.BOTTLES, "but not more than that")
	check(Town.flights().size() >= 3 and Town.old_fights().size() == 4, "flights and old fights")
	await map._bell()
	check(player.flags.get("lamp_answers", false), "somebody up there answers the bell")
	await map._sign()
	check(player.flags["town_name"] == "Emberwick" and quests.done("town"), "the town has a name")
	check(quests.place(MAPS["town"]) == "Emberwick", "and it is on the map")
	# practice costs nothing
	player.health = 31
	var xp := player.xp
	map._urga()
	await until(func(): return sceneManager.in_battle() and not sceneManager.busy)
	sceneManager.current_scene.result = "lost"
	await until(func(): return not sceneManager.in_battle() and not sceneManager.busy and not sceneManager.map().player_body.frozen)
	check(sceneManager.map() == map and player.health == 31 and player.xp == xp, "practice: nothing lost, nothing won")
	# and there is a way there and back
	map = await go(MAPS["town"])
	var valley := await go(MAPS["overworld"])
	valley.player_body.disabled_spawn = true
	check(await can_walk_to(valley, valley.get_node("TownRoad").position, 24.0), "you can walk to the road south")

## The climb: there is a way up, nobody can get stuck, and the clouds do on the map what the plan says
func test_skyway() -> void:
	new_game(17)
	player.flags["q_lamp"] = 1
	player.flags["skyway_seen"] = true
	var plan := Skyway.read()
	var land: Dictionary = plan["land"]
	var start: Array[Vector2i] = []
	start.assign(plan["clouds"])
	var south: Vector2i = land.keys().filter(func(at): return land[at] == "S")[0]
	# look at everything that can happen, one gust at a time. A state is where the clouds are, and what you can walk to
	var key := func(now, can): return str([now, can.min()])
	var first := Skyway.reach(land, start, south)
	var seen := {key.call(start, first): []}
	var todo := [[start, first]]
	var way := []
	var falls := 0
	while not todo.is_empty() and way.is_empty():
		var s: Array = todo.pop_front()
		var now: Array[Vector2i] = s[0]
		var can: Array[Vector2i] = s[1]
		for w in Skyway.WINDS:
			var to := Skyway.blow(land, now, Skyway.WINDS[w])
			for at in can:
				# standing on ground, or on a cloud that goes along
				var i := now.find(at)
				var ends: Vector2i = to[i] if i >= 0 else at
				var next := Skyway.reach(land, to, ends)
				if not next.any(func(c): return land.has(c)):
					falls += 1
					continue
				var k: String = key.call(to, next)
				if seen.has(k):
					continue
				seen[k] = seen[key.call(now, can)] + [[w, at]]
				todo.append([to, next])
				if next.any(func(c): return land.get(c, "") == "G") and way.is_empty():
					way = seen[k]
	check(way.size() >= 5 and way.size() <= 9, "there is a way up: %s" % [way])
	check(falls > 0, "and you can go wrong")
	# now for real
	var map: Skyway = await go(MAPS["skyway"])
	var walks := true
	for step in way:
		walks = walks and await can_walk_to(map, Skyway.middle(step[1]) + Vector2(8, 4), 30.0)
		map.player_body.position = Skyway.middle(step[1]) + Vector2(8, 4)
		map._wind = Skyway.WINDS[step[0]]
		await map._gust()
	check(walks, "you can walk to every cloud on the way")
	check(await can_walk_to(map, map.get_node("North").position, 24.0), "and up to the city")
	# falling costs nothing but the climb
	map.back()
	map._safe = south
	var hp := player.health
	map.player_body.position = Skyway.middle(map.clouds[0])
	map._wind = Vector2i.RIGHT
	await map._gust()
	map.player_body.position = Skyway.middle(map.clouds[0])
	if not Skyway.reach(land, map.clouds, map.clouds[0]).any(func(c): return land.has(c)):
		check(false, "a cloud was left without falling")
	check(player.health == hp and not map.player_body.frozen, "you are fine")
	map = null
	# and it can be reached from below
	player.flags["q_storm"] = quests.DONE
	var shore := await go(MAPS["shore"])
	shore.player_body.disabled_spawn = true
	check(await can_walk_to(shore, Skyway.CHAIN + Vector2(0, 24), 24.0), "you can walk to the chain")

func test_lastcity() -> void:
	new_game(17)
	dialog.auto = true
	player.flags["q_lamp"] = 1
	var map: LastCity = await go(MAPS["lastcity"], Vector2(640, 1000))
	await until(func(): return quests.stage("lamp") == 2 and not map.player_body.frozen)
	check(not map.get_node("Clear").visible, "the clouds are shut")
	for at in [LastCity.IVO_AT + Vector2(0, 28), LastCity.COCK_AT + Vector2(0, 34), Vector2(150, 590), LastCity.FOUNTAIN + Vector2(0, 36), Vector2(96, 726), Vector2(1160, 546)]:
		check(await can_walk_to(map, at, 26.0), "you can walk to %s" % at)
	await map._meet_cock()
	check(not sceneManager.in_battle(), "nobody has told you yet what it is")
	await map._talk()
	check(quests.stage("lamp") == 3, "Ivo has told you")
	map._meet_cock()
	await until(func(): return sceneManager.in_battle() and not sceneManager.busy)
	sceneManager.end_battle("won")
	await until(func(): return quests.done("lamp") and not sceneManager.busy and sceneManager.map() and sceneManager.map().get_node("Clear").visible and not sceneManager.map().player_body.frozen, 4000)
	check(quests.done("lamp") and Town.flights().any(func(f): return f[0] == "The last city"), "Kite knows the way")
	map = await go(MAPS["lastcity"])
	player.health = 1
	await map._fountain()
	check(player.health == player.max_health, "the fountain works again")
	await map._talk()
	check(player.flags.get("ivo_supper", false), "supper")

func test_cock_rule() -> void:
	# whoever holds the key gets twice the time, and a blow counts double while it stands still
	for hold in [false, true]:
		new_game(17)
		player.max_health = 9000
		player.health = 9000
		var seen := {"still": 0, "wound": 0, "open": [], "shut": []}
		var b := await fight({"enemies": ["weathercock"], "lvl": 18, "can_escape": false, "make_rule": func(): return CockRule.new()}, func(c, f):
			var rule: CockRule = f.rule
			var foe: Combatant = f.foes[0]
			seen["still"] = maxi(seen["still"], int(rule.stopped))
			if rule.held:
				seen["wound"] += 1
			if hold and rule.stopped and not rule.held:
				return {"type": "rule", "value": {"hold": true}}
			return {"type": "attack", "targets": [foe]})
		check(b.result == "won", "it can be beaten")
		check(seen["still"] == 1, "it runs down")
		check((seen["wound"] > 0) == hold, "the key was held: %s" % hold)
		b.free()
