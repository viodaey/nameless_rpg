extends "res://tests/halls_tests.gd"
## The finale: the last evening, the way down, the last stand and the morning after. Run with:
##   godot --headless --path . res://tests/finale_tests.tscn -- world skyfall undertown laststand after sleeper


func begin_finale(lvl := 18, friends := ["morning", "minutes"]) -> void:
	after_storm_and_murr(lvl)
	for q in ["bones", "versions"] + friends:
		player.flags["q_" + q] = quests.DONE
	player.flags["q_hanne"] = quests.DONE
	player.flags["hanne"] = true
	for i in 3:
		player.flags["song_%d" % i] = true
	player.flags["q_song"] = 3
	player.flags["tonight_seen"] = true

## Outside everything walks to the mountain, and friends can be asked
func test_world() -> void:
	begin_finale()
	var map := await go(MAPS["overworld"], Vector2(900, 500))
	check(map.find_children("*", "CanvasModulate", true, false).size() == 1, "it gets dark")
	var wolf = load("res://Global/globalNPC.tscn").instantiate()
	wolf.enemy = Enemy.by_id("wolffire_evo1")
	wolf.position = map.player_body.position + Vector2(70, 0)
	map.add_child(wolf)
	map.player_body.grace(0)
	var far: float = wolf.position.distance_to(Tonight.target(map))
	for i in 90:
		await get_tree().physics_frame
	check(wolf.state == 0 and wolf.position.distance_to(Tonight.target(map)) < far - 5, "a wolf walks past you, to the mountain")
	check(not Tonight.can_ask("grakk"), "somebody you haven't helped won't come")
	map = await go(MAPS["Forest"], Vector2(928, 270))
	await map._little()
	check(Tonight.coming() == ["pixie"], "the little pixie comes")
	map = await go(MAPS["shore"])
	await map._quill()
	check(Tonight.coming().size() == 2, "Quill comes")
	map = await go(MAPS["H1"])
	var before := inv.count(inv.item_id[0])
	await map._hanne()
	check(inv.count(inv.item_id[0]) == before + 5, "Hanne gives you something for the road")
	map = await go(MAPS["below"], Vector2(480, 1000))
	check(map._friends.size() == 2 and map._people.size() == 4, "they wait at the lamp")
	check(player.camp()[0] == MAPS["below"], "that is where you wake up if you lose")

func test_skyfall() -> void:
	begin_finale()
	player.flags["sky_seen"] = true
	var map := await go(MAPS["skyfall"])
	map._time = 999.0
	survey_any(map)
	for i in 6:
		check(not way_any(map, map.get_node("Bell%d" % i).position + Vector2(20, -8)).is_empty(), "you can walk to bell %d" % i)
	check(not way_any(map, Vector2(480, 1180)).is_empty(), "and to the way out")
	# out of reach of every bell the call takes you over the edge
	map.player_body.position = Vector2(460, 260)
	map._state = 2
	map._time = 1.9
	check(await until(func(): return map._falling), "the call pulls you over the edge")
	check(await until(func(): return not map._falling and map.player_body.can_move()), "and you climb back")
	check(map.player_body.position.distance_to(Vector2(130, 220)) < 30, "at the start")
	await map._ring(0)
	map.player_body.position = map.get_node("Bell0").position + Vector2(40, 10)
	var at: Vector2 = map.player_body.position
	map._state = 2
	map._time = 1.0
	await until(func(): return map._state == 0)
	check(map.player_body.position == at, "next to a bell it can't reach you")
	check(not map._way_down(), "the way down stays shut")
	await until(func(): return map.player_body.can_move())
	map.player_body.position = map.get_node("Flock").position + Vector2(0, -20)
	await until(sceneManager.in_battle)
	await real_fight()
	check(await until(func(): return player.flags.get("sky_flock", false) and map.player_body.can_move()), "the flock wakes up")
	for i in range(1, 6):
		await map._ring(i)
	check(map.quiet() and map._way_down(), "with six bells it is quiet")

func test_undertown() -> void:
	begin_finale()
	var map := await go(MAPS["undertown"])
	check(await until(func(): return map.player_body.can_move()), "the scene ends")
	map._go("Up")
	await until(sceneManager.in_battle)
	await real_fight()
	check(await until(func(): return map.player_body.can_move() and not map._moving) and map.round_now() == 0, "the wrong voice brings you back")
	for i in 4:
		for v in 4:
			var says: Array = map.rounds()[i]["says"][v]
			check(says.is_empty() or map._labels[v].text != "", "every voice can be read")
		var before: int = map.round_now()
		await map._go(map.rounds()[i]["right"])
		check(map.round_now() == before + 1, "round %d" % i)
	await until(func(): return map.player_body.can_move())
	var hidden := map.find_children("*", "Sprite2D", false, false).filter(func(n): return not n.visible).size()
	map._go("Up")
	check(await until(func(): return player.flags.get("chimney_seen", false) and map.player_body.can_move() and not map._moving), "he turns back, to the chimney that says nothing")
	check(map.player_body.visible and map.find_children("*", "Sprite2D", false, false).filter(func(n): return not n.visible).size() == hidden, "and the square looks the same again")
	map._go("Up")
	check(await until(on_map.bind("below")), "then the way is free")

## The clues, the banner and the glaive
func test_sleeper() -> void:
	new_game()
	check(player._name == "Nameless", "nobody has a name at first")
	for who in ["murr", "nobody"]:
		begin_finale()
		player.flags["murr_dead"] = who == "nobody"
		player.flags["below_seen"] = true
		player.flags["below_met"] = true
		var map := await go(MAPS["below"], Vector2(480, 440))
		var damage := player.damage
		map.after_battle("won")
		check(await until(func(): return quests.stage("song") == 4 and map.player_body.can_move()), "the shell closes")
		check(player.flags.get("banner_broken", false), "the banner breaks")
		check(BattleUnit.hero_frames() == BattleUnit.HERO, "the old picture until then")
		player.flags["feast"] = 1
		map = await go(MAPS["overworld"])
		await until(func(): return map.player_body.can_move())
		map._sit_down()
		check(await until(func(): return player.flags["feast"] == 2 and sceneManager.map() != map and sceneManager.map() != null and not sceneManager.busy), "the night ends")
		check(player.flags.get("glaive", false) == (who == "murr"), "Murr has brought something")
		if who == "nobody":
			map = await go(MAPS["muster"])
			for i in map.interactables.filter(func(x): return x["pos"] == map.get_node("Racks").position):
				await i["action"].call()
		check(player.flags.get("glaive", false) and player.damage == damage + Glaive.DAMAGE, "you have the glaive")
		check(BattleUnit.hero_frames() == Glaive.FRAMES, "and it can be seen")
		player.flags["feast"] = 2
	# what is in the last knot
	begin_finale()
	for i in 3:
		player.flags.erase("song_%d" % i)
	var here := await go(MAPS["shore"])
	for i in 3:
		player.flags["song_%d" % i] = true
		await here.loosen_knot()
	# what he says about your blanket, and about the door
	player.flags.erase("murr_dead")
	player.flags["q_song"] = 1
	player.flags["q_hearths"] = quests.DONE
	here = await go(MAPS["den"])
	for i in 3:
		await here._after()
	check(player.flags.get("murr_patch", false) and player.flags.get("murr_shoe", false) and player.flags.get("murr_door", false), "one thing at a time")

func test_after() -> void:
	begin_finale()
	player.flags["comes_pixie"] = true
	player.flags["q_song"] = 4
	var map := await go(MAPS["river"])
	map._blank()
	check(await until(on_map.bind("overworld")), "Joris takes you to the campfire")
	map = sceneManager.map()
	check(map._guests.size() == 6, "everybody is there (%d)" % map._guests.size())
	await until(func(): return map.player_body.can_move())
	map._sit_down()
	check(await until(func(): return player.flags["feast"] == 2 and sceneManager.map() != map and sceneManager.map() != null and not sceneManager.busy), "the night ends")
	map = sceneManager.map()
	check(map._guests.is_empty() and map.player_body.can_move(), "and you can go on playing")
	map = await go(MAPS["Forest"])
	check(map.get_node("TileMapLayer_2").material != null, "it is autumn in the forest")

func test_laststand() -> void:
	var below: MapScene = load(MAPS["below"]).instantiate()
	for row in [[16, 0.75, true, 2], [18, 0.75, true, 2], [18, 1.0, true, 2], [18, 1.0, true, 0], [18, 0.75, false, 0], [20, 1.0, false, 2]]:
		var won := 0
		var turns := 0
		var plays := 0
		var hp := 0.0
		for i in 14:
			begin_finale(row[0])
			player.flags["murr_dead"] = not row[2]
			for f in ["pixie", "quill"].slice(0, row[3]):
				player.flags["comes_" + f] = true
			inv.itemInventory.monsterlist.clear()
			for h in ["wolfwater_evo2", "warbear_evo2"]:
				inv.add_monster(monSlot.create(Enemy.by_id(h), row[0] - 1))
			player.full_heal()
			inv.add_item(inv.item_id[0], 4)
			var r := await fight(below.setup_fight(), func(c, b): return choir(c, b, row[1] if not b.rule.ready_to_end() else 1.0))
			won += int(r.result == "won")
			turns += r.party[0].turns
			plays += r.rule._phrase
			hp += float(r.party[0].hp) / r.party[0].max_hp / 14
			r.free()
		print("last stand lvl %d, %d%% right, %s, %d friends: %d of 14 won, %.1f turns, played %.1f times, %d%% hp left" % [row[0], row[1] * 100,
				"with Murr" if row[2] else "without him", row[3], won, turns / 14.0, plays / 14.0, hp * 100])
		if row[1] >= 0.75 and row[0] >= 18:
			check(won >= (9 if row[2] else 5), "the last stand can be won")
	below.free()

## Like in the halls, for any map
func survey_any(map: MapScene) -> void:
	_grid = AStarGrid2D.new()
	_grid.region = Rect2i(Vector2i.ZERO, Vector2i(map.bounds().size / GRID))
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for x in _grid.region.size.x:
		for y in _grid.region.size.y:
			var at := Vector2(x, y) * GRID
			if map.player_body.test_move(Transform2D(0, map.player_body.global_scale, 0, map.to_global(at)), Vector2.ZERO):
				_grid.set_point_solid(Vector2i(x, y))

func way_any(map: MapScene, to: Vector2) -> PackedVector2Array:
	var spot := func(p: Vector2) -> Vector2i:
		for r in 12:
			for a in 16:
				var q := Vector2i((p / GRID + Vector2.from_angle(a * TAU / 16) * r).round())
				if _grid.is_in_boundsv(q) and not _grid.is_point_solid(q):
					return q
		return Vector2i.ZERO
	return _grid.get_point_path(spot.call(map.player_body.position), spot.call(to))
