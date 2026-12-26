extends Node
## Run with:  godot --headless --path . res://tests/tests.tscn
## or only some parts, which can run side by side:  ... tests.tscn -- maps save
## (parts: formulas species inventory statuses capture maps walking spawning save story rescue input,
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
	"Deadland": "res://Scenes/Deadland/Deadland.tscn",
}

const MAP_EXITS := ["H1Entranceback", "H1Exitback"]

var failed := 0
var passed := 0
var _hero_start := {}


func _ready() -> void:
	player.save_path = "user://test_save_%d.json" % OS.get_process_id()
	dialog.auto = true
	for k in player.SAVED:
		_hero_start[k] = player.get(k)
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
		parts = ["formulas", "species", "inventory", "statuses", "balance", "capture", "maps", "walking", "spawning", "save", "story", "rescue", "input"]
	for p in parts:
		var t := Time.get_ticks_msec()
		if p.begins_with("balance"):
			await test_balance(p.get_slice(":", 1) if ":" in p else "")
		else:
			await call("test_" + p)
		print("%s done in %.1f s" % [p, (Time.get_ticks_msec() - t) / 1000.0])
	print("\n%d checks passed, %d failed" % [passed, failed])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(player.save_path))
	get_tree().quit(failed)

func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAILED: ", what)

func new_game(level := 1) -> void:
	for k in _hero_start:
		player.set(k, _hero_start[k])
	inv.reset()
	player.flags = {}
	player.engagement = 0
	for k in player.scene_progression:
		player.scene_progression[k] = 0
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
	for a in c.known:
		if c.can_use(a) and a.eff_1 == "dmg" and a.eff_2 != "taunt":
			return {"type": "ability", "ability": a, "targets": foes if a.target_amount > 1 else [foes[0]]}
	return {"type": "attack", "targets": [foes[0]]}

func fight(setup: Dictionary, choose := smart) -> Node:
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

## Win rates: hero alone, and with monsters. Uses the enemies of each map
func test_balance(only := "") -> void:
	for map_name in ["overworld", "Forest", "Forest2", "cave_001", "Deadland"]:
		if only != "" and only != map_name:
			continue
		var map: MapScene = load(MAPS[map_name]).instantiate()
		var ids := map.world_enemies.map(func(e): return e.id())
		var lvls := [map.min_lvl, map.max_lvl]
		map.free()
		for lvl in lvls:
			var out := "%-10s lvl %2d" % [map_name, lvl]
			for helpers in [0, 2]:
				var won := 0
				var hp_left := 0.0
				for i in 40:
					new_game(lvl)
					for h in helpers:
						inv.add_monster(monSlot.create(Enemy.by_id("wolfearth_evo1"), lvl))
					var b := await fight({"enemies": [ids[i % ids.size()]], "group": true, "lvl": lvl})
					check(b.result in ["won", "lost"], "battle ends properly")
					if b.result == "won":
						won += 1
						hp_left += float(player.health) / player.max_health
					b.free()
				out += "   |  won %3d%%, hero hp left %3d%%" % [won * 100 / 40, hp_left * 100 / maxi(1, won)]
			print(out)
	for boss in [["orcs", ["orc_evo2", "orc_evo1", "orc_evo1"], [3, 5, 7]], ["Roy", ["roy_the_terrible"], [12, 14, 16]]]:
		if only != "" and only != boss[0]:
			continue
		for lvl in boss[2]:
			var out := "%-12s hero lvl %2d" % [boss[0], lvl]
			for helpers in [0, 1, 3]:
				var won := 0
				for i in 30:
					new_game(lvl)
					for h in helpers:
						inv.add_monster(monSlot.create(Enemy.by_id("wolfearth_evo1"), maxi(1, lvl - 1)))
					var b := await fight({"enemies": boss[1], "lvl": 16 if boss[0] == "Roy" else clampi(lvl, 3, 9), "can_escape": false})
					won += int(b.result == "won")
					b.free()
				out += "  | %d monsters: won %3d%%" % [helpers, won * 100 / 30]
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
		["overworld", "ForestEntrance", "Forest"], ["Forest", "ForestExit", "overworld"],
		["overworld", "H1Entrancefront", "H1"], ["H1", "H1Exitfront", "overworld"],
		["overworld", "H1Entranceback", "H1"], ["H1", "H1Exitback", "overworld"],
		["Forest", "Forest2Entrance", "Forest2"], ["Forest2", "Forest2Exit", "Forest"],
		["cave_001", "CaveRoyEntrance", "cave_00b"], ["cave_00b", "CaveExit", "cave_001"],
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
	for name in ["overworld", "H1", "Forest", "Forest2", "cave_001", "cave_00b"]:
		var map := await go(MAPS[name])
		map.player_body.disabled_spawn = true
		for n in map.get_children():
			if n is CharacterBody2D and n != map.player_body and n.has_method("initiate_battle"):
				n.free()
		await get_tree().physics_frame
		await get_tree().physics_frame
		var seen := reachable(map)
		var goals := {}
		for i in map.interactables:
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
	map = await go(MAPS["overworld"])
	await map._hooded_figure()
	check(player.scene_progression["crypt"] == 1, "the crypt opens")
	new_game(30)
	player.scene_progression["overworld"] = 4
	player.scene_progression["crypt"] = 1
	for i in 3:
		inv.add_monster(monSlot.create(Enemy.by_id("wolffire_evo1"), 28))
	map = await go(MAPS["cave_00b"])
	map._meet_roy(map.player_body)
	await real_fight()
	check(player.scene_progression["crypt"] == 2, "Roy is beaten")
	await get_tree().process_frame
	check(map.interactables.size() == 1, "the passage opens")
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
