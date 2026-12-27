extends "res://tests/tests.gd"
## The halls of the Hollow Mountain, on foot. Run with:
##   godot --headless --path . res://tests/halls_tests.tscn -- halls bells warden

const HALL_MAPS := {"gate": StoryMap.GATE, "muster": StoryMap.MUSTER, "bells": StoryMap.BELLS, "river": StoryMap.RIVER, "den": StoryMap.DEN}
## Of a coal, for the longest stretch that you have to walk
const LONGEST := 0.75

var _grid: AStarGrid2D
var _grid_of := 0


## Shows up at once, also when the output goes to a file
func check(ok: bool, what: String) -> void:
	super(ok, what)
	if not ok or OS.has_environment("LOUD"):
		printerr("ok: " if ok else "FAILED: ", what)

func in_hall(name: String) -> bool:
	var m = sceneManager.map()
	return m != null and m.scene_file_path == HALL_MAPS[name] and not sceneManager.busy and not sceneManager.in_battle()

func free_to_go() -> bool:
	return sceneManager.map() != null and sceneManager.map().player_body.can_move()

# --- walking -----------------------------------------------------------------

## Where the hero fits, measured with his own shape. Drafts count for more
func survey(map: Halls) -> void:
	var body := map.player_body
	_grid = AStarGrid2D.new()
	_grid.region = Rect2i(Vector2i((map.bounds().position / GRID).ceil()), Vector2i((map.bounds().size / GRID).floor()))
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	var drafts: Array = map._drafts.map(func(d):
		var s: CollisionShape2D = d.find_children("*", "CollisionShape2D", true, false)[0]
		return Rect2(s.global_position - s.shape.get_rect().size * 0.5, s.shape.get_rect().size).grow(6))
	for x in range(_grid.region.position.x, _grid.region.end.x):
		for y in range(_grid.region.position.y, _grid.region.end.y):
			var p := Vector2i(x, y)
			var at := Vector2(p * GRID)
			# with a little room on every side, so that he doesn't scrape along the corners
			if [Vector2(4, 0), Vector2(-4, 0), Vector2(0, 4), Vector2(0, -4)].any(func(o): return body.test_move(Transform2D(0, body.global_scale, 0, map.to_global(at + o)), Vector2.ZERO)):
				_grid.set_point_solid(p)
			elif drafts.any(func(r): return r.has_point(at + FEET)):
				_grid.set_point_weight_scale(p, Halls.DRAFT)
	_grid_of = map.get_instance_id()

## The way to the free spot closest to the goal, or nothing
func way(map: Halls, to: Vector2, near: float) -> PackedVector2Array:
	var from := nearest_free(map.player_body.position, 12)
	var spots := []
	for x in range(-10, 11):
		for y in range(-10, 11):
			var p := Vector2i((to / GRID).round()) + Vector2i(x, y)
			if to.distance_to(Vector2(p * GRID)) <= near and _grid.is_in_boundsv(p) and not _grid.is_point_solid(p):
				spots.append(p)
	spots.sort_custom(func(p, q): return to.distance_squared_to(Vector2(p * GRID)) < to.distance_squared_to(Vector2(q * GRID)))
	for p in spots:
		var path := _grid.get_point_path(from, p)
		if not path.is_empty():
			return path
	return PackedVector2Array()

func nearest_free(at: Vector2, r: int) -> Vector2i:
	var best := Vector2i((at / GRID).round())
	var best_d := INF
	for x in range(-r, r + 1):
		for y in range(-r, r + 1):
			var p := Vector2i((at / GRID).round()) + Vector2i(x, y)
			if _grid.is_in_boundsv(p) and not _grid.is_point_solid(p) and at.distance_to(Vector2(p * GRID)) < best_d:
				best = p
				best_d = at.distance_to(Vector2(p * GRID))
	return best

## Holds the keys down until the hero is there. True if he got there; stops as soon as another map begins
func walk_to(to: Vector2, near := 30.0) -> bool:
	await until(free_to_go)
	var map: Halls = sceneManager.map()
	if _grid_of != map.get_instance_id():
		survey(map)
	var path := way(map, to, near)
	if path.is_empty():
		return false
	var body := map.player_body
	var stuck := 0
	var steps := 0
	for i in path.size():
		var goal := path[i] * GRID
		while true:
			if not is_instance_valid(map) or sceneManager.busy or sceneManager.map() != map:
				hold(Vector2.ZERO)
				return true
			var d := goal - body.position
			if d.length() < 2.0:
				break
			for n in get_tree().get_nodes_in_group("spawned_npc"):
				n.free()
			hold(d.normalized())
			steps += 1
			if steps > 12000:
				break
			var before := body.position
			await get_tree().physics_frame
			if is_instance_valid(map) and body.position.distance_to(before) < 0.05:
				stuck += 1
				if stuck > 400:
					hold(Vector2.ZERO)
					print("stuck at %s on the way to %s" % [body.position, to])
					return false
	hold(Vector2.ZERO)
	await get_tree().physics_frame
	await get_tree().physics_frame
	return true

func hold(dir: Vector2) -> void:
	for a in [["left", -dir.x], ["right", dir.x], ["up", -dir.y], ["down", dir.y]]:
		if a[1] > 0.01:
			Input.action_press(a[0], a[1])
		else:
			Input.action_release(a[0])

func area_centre(map: MapScene, name: String) -> Vector2:
	return map.to_local(map.get_node(name).find_children("*", "CollisionShape2D", true, false)[0].global_position) - FEET

## Through a door or an exit, and out on the other side
func through(name: String, to: String) -> Halls:
	var map: MapScene = sceneManager.map()
	var ok := await walk_to(area_centre(map, name), 40)
	# the last bit, into the opening
	for i in 200:
		if sceneManager.busy or sceneManager.map() != map:
			break
		hold((area_centre(map, name) - map.player_body.position).normalized())
		await get_tree().physics_frame
	hold(Vector2.ZERO)
	check(ok and await until(in_hall.bind(to), 2000), "%s leads to %s" % [name, to])
	await until(free_to_go)
	var now = sceneManager.map()
	check(not now.player_body.test_move(now.player_body.global_transform, Vector2.ZERO), "you don't arrive stuck in %s" % to)
	return now as Halls

func look_at_all(map: Halls, names: Array) -> void:
	for n in names:
		check(await walk_to(map.get_node(n).position, 34), "%s: you can walk to %s" % [map.here(), n])
		check(map.player_body._near.get("pos", Vector2.INF).distance_to(map.get_node(n).position) < 30, "%s: and E is about %s" % [map.here(), n])
		await tap("interact")
		await until(free_to_go)

## Walks to a bowl with a coal and lights it. Checks what is left of the coal
func light(map: Halls, i: int) -> void:
	var spot: Vector2 = map._bowl_spots[i]["pos"]
	check(Halls.coal > 0, "%s: a coal for bowl %d" % [map.here(), i])
	check(await walk_to(spot, 30), "%s: you can walk to bowl %d" % [map.here(), i])
	var used := 1.0 - Halls.coal / Halls.RANGE
	print("%s: bowl %d costs %d%% of a coal" % [map.here(), i, used * 100])
	check(used <= LONGEST, "%s: bowl %d is close enough (%d%%)" % [map.here(), i, used * 100])
	await tap("interact")
	check(await until(func(): return map.lit(i), 300), "%s: bowl %d burns" % [map.here(), i])

func fetch(map: Halls, i := 0) -> void:
	check(await walk_to(map._bowl_spots[i]["pos"], 30), "%s: you can walk to bowl %d" % [map.here(), i])
	if Halls.coal <= 0:
		check(map.player_body._near.get("prompt", "") == "Take a coal", "%s: bowl %d offers a coal" % [map.here(), i])
		await tap("interact")
	check(Halls.coal > Halls.RANGE * 0.95, "%s: a fresh coal" % map.here())

## The hero as he comes here, and the clock thirty times as fast, in steps as small as in the real game
func begin_halls() -> void:
	Engine.time_scale = 30
	Engine.physics_ticks_per_second = 1800
	Engine.max_physics_steps_per_frame = 120
	new_game(8)
	for h in 2:
		inv.add_monster(monSlot.create(Enemy.by_id(FRIENDS[h]), 8))
	player.scene_progression["overworld"] = 4
	player.flags["ride"] = true
	player.flags["q_storm"] = quests.DONE
	player.flags["q_murr"] = 1

func test_halls() -> void:
	begin_halls()
	await go(HALL_MAPS["river"])
	var map := await go(HALL_MAPS["gate"]) as Halls
	check(quests.stage("murr") == 2, "the halls are in the journal")
	check(await until(free_to_go), "the way in ends")
	await _gate(map)
	map = await through("DoorArea", "muster")
	check(Halls.coal > 0, "the coal comes along to the next hall")
	await _muster(map)
	map = await through("Exit", "gate")
	check(map._open["Door"] and not map.has_node("DoorBody"), "the great door stays open")
	map = await through("DoorArea", "muster")
	check(map._open["Door"] and map.lit(2) and map.lit(4), "and so does the next one")
	await through("DoorArea", "bells")

func test_bells() -> void:
	begin_halls()
	player.flags["bowls_gate"] = 0b111
	player.flags["bowls_muster"] = 0b11111
	await go(HALL_MAPS["muster"])
	await _bells(await through("DoorArea", "bells"))

func _gate(map: Halls) -> void:
	check(Halls.coal == 0 and not map._open["Door"] and map.music_now() == "", "you start without a coal, and it is quiet")
	check(await walk_to(map._bowl_spots[1]["pos"], 30), "you can look at a cold bowl")
	await tap("interact")
	check(not map.lit(1), "without a coal it stays cold")
	await until(free_to_go)
	await look_at_all(map, ["Claws", "OldDoors", "DoorSpot", "SideSpot"])
	await fetch(map)
	# waiting costs nothing
	for i in 120:
		await get_tree().physics_frame
	check(Halls.coal > Halls.RANGE * 0.95, "a coal doesn't burn down while you wait")
	await walk_to(map.get_node("DoorSpot").position + Vector2(0, 130), 30)
	Halls.coal = 30.0
	await walk_to(map._bowl_spots[1]["pos"], 30)
	check(Halls.coal == 0 and player.health == player.max_health, "a coal goes out on the way, and nothing else happens")
	await fetch(map)
	await light(map, 1)
	check(not map._open["Door"], "one bowl is not enough")
	await light(map, 2)
	check(await until(func(): return map._open["Door"]) and await until(free_to_go), "the great door opens")
	check(is_equal_approx(map.camera.zoom.x, 2.0) and map.camera.offset == Vector2.ZERO, "and the camera is back (%s)" % map.camera.zoom)
	check(map.music_now() != "", "with music")
	_grid_of = 0

func _muster(map: Halls) -> void:
	await fetch(map)
	await light(map, 1)
	# a fight on the way
	var left := Halls.coal - 1.0
	sceneManager.start_battle({"enemies": ["wolfearth_evo1"], "lvl": 1})
	await until(func(): return sceneManager.in_battle() and sceneManager.current_scene is Control)
	await real_fight()
	check(sceneManager.map() == map and Halls.coal >= left and Halls.coal > 0, "the coal survives a fight")
	await until(free_to_go)
	await light(map, 2)
	check(await until(free_to_go) and not map._open["Door"], "one wing is not enough")
	await fetch(map, 1)
	await fetch(map, 0)
	await light(map, 3)
	await light(map, 4)
	check(await until(func(): return map._open["Door"]) and await until(free_to_go), "the second door opens")
	_grid_of = 0
	await look_at_all(map, ["Racks", "MapTable", "Shields"])
	await _open_chest(map, "Chest1", "chest_halls1")

func _open_chest(map: Halls, chest: String, flag: String) -> void:
	check(await walk_to(map.get_node(chest).position, 30), "you can walk to %s" % chest)
	await tap("interact")
	check(player.flags.get(flag, false), "%s opens" % chest)
	await until(free_to_go)

func _bells(map: Halls) -> void:
	await until(free_to_go)
	check(await walk_to(map.get_node("Camp").position, 20), "you can rest")
	await tap("interact")
	await until(free_to_go)
	check(player.camp()[0] == StoryMap.BELLS, "and wake up here")
	await fetch(map)
	await light(map, 1)
	await light(map, 2)
	# the short way over the bridge in the wind, with one coal
	await fetch(map, 0)
	check(await walk_to(area_centre(map, "Draft1"), 40), "you can cross the bridge in the wind")
	check(await walk_to(map._bowl_spots[3]["pos"], 30), "and go on to the last bowl")
	print("bells: the short way costs %d%% of a coal" % (100 - Halls.coal / Halls.RANGE * 100))
	check(Halls.coal > Halls.RANGE * 0.1, "the short way can just be done with one coal")
	await _open_chest(map, "Chest2", "chest_halls2")
	await look_at_all(map, ["Seat", "Graves", "SideSpot"])
	await fetch(map, 2)
	# losing: everybody guards and nobody has any health left
	var strong := player.damage
	player.max_health = 1
	player.health = 1
	for m in inv.itemInventory.monsterlist:
		m.hp = 0
	await light(map, 3)
	var before := map.get_instance_id()
	await rule_fight(func(_c, _b): return {"type": "attack", "targets": [_b.foes[0]]})
	check(await until(func(): return in_hall("bells") and sceneManager.map().get_instance_id() != before), "you wake up by the bowl")
	map = sceneManager.map()
	await until(free_to_go)
	check(Halls.coal == 0 and map.lit(3) and not player.flags.get("warden_down", false), "the last bowl still burns, and the Warden is waiting")
	player.max_health = 500
	player.health = 500
	player.damage = 5000
	check(await walk_to(map._before(), 40), "you can walk up to it")
	await tap("interact")
	await rule_fight(func(c, b): return {"type": "rule", "value": {"coal": true}} if b.rule.hot == 0 and c.is_hero else {"type": "attack", "targets": [b.living(b.foes)[0]]})
	check(await until(func(): return player.flags.get("halls_open", false) and map._open["Side"], 20000), "the Warden falls, and both doors open")
	player.damage = strong
	await until(free_to_go)
	check(map._open["Door"], "the last door is open")
	_grid_of = 0
	map = await through("SideArea", "gate")
	map = await through("SideArea", "bells")
	await through("DoorArea", "den")
	check(quests.stage("murr") == 2, "Murr is next")

## A coal whenever the bronze is cold, and the wraiths first
func with_coals(c: Combatant, b) -> Dictionary:
	var r: WardenRule = b.rule
	if r.warden().alive() and b.living(b.foes).size() == 1 and r.hot == 0:
		return {"type": "rule", "value": {"coal": true}}
	var a := smart(c, b)
	# not the bronze as long as there is something else
	if a["type"] == "attack" and a["targets"][0] == r.warden() and b.living(b.foes).size() > 1:
		a["targets"] = [b.living(b.foes).filter(func(f): return f != r.warden())[0]]
	return a

func test_warden() -> void:
	for row in [[8, 2, 50, 90], [7, 2, 25, 80], [9, 2, 75, 100], [8, 1, 0, 100], [8, 3, 40, 100], [10, 3, 85, 100]]:
		var res := []
		for choose in [with_coals, smart]:
			var won := 0
			var turns := 0
			var left := 0.0
			for i in 60:
				new_game(row[0])
				for h in row[1]:
					inv.add_monster(monSlot.create(Enemy.by_id(FRIENDS[h]), row[0]))
				var b := await fight({"enemies": ["warden", "cinderwraith", "cinderwraith"].slice(0, row[1] + 1), "lvls": Areas.STORY["warden"], "rule": WardenRule.new()}, choose)
				won += int(b.result == "won")
				turns += b.party[0].turns
				left += float(b.party[0].hp) / b.party[0].max_hp
				b.free()
			res.append([won * 100 / 60, turns / 60.0, left / 0.6])
		print("warden, lvl %d with %d: won %d%% in %.1f turns, %d%% hp left; without coals %d%% in %.1f turns" % [row[0], row[1], res[0][0], res[0][1], res[0][2], res[1][0], res[1][1]])
		check(res[0][0] >= row[2] and res[0][0] <= row[3], "the Warden at level %d with %d monsters: %d%%" % [row[0], row[1], res[0][0]])
