extends "res://tests/tests.gd"
## Saves pictures of the maps, menus and battles, to look at after a change.
## godot --path . res://tests/screenshots.tscn -- <folder> <parts>
## (parts: maps menus battles species forest overworld rescue walkable ride shore quests dead text saltmere above areas title blows depth lesson notes halls secrets hero winter words)

var dir := ""


func _ready() -> void:
	player.save_path = "user://test_save_%d.json" % OS.get_process_id()
	reparent.call_deferred(get_tree().root)
	await get_tree().process_frame
	await get_tree().process_frame
	sceneManager.current_scene = null
	AudioServer.set_bus_mute(0, true)
	# so that it never catches what somebody is typing in another window
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	var args := OS.get_cmdline_user_args()
	dir = args[0]
	for p in args.slice(1):
		await call("shoot_" + p)
	print("QUITTING")
	get_tree().quit()

func snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, name])

func sec(t: float) -> void:
	await get_tree().create_timer(t).timeout

func party_of(ids: Array, lvl: int) -> void:
	for id in ids:
		inv.add_monster(monSlot.create(Enemy.by_id(id), lvl))

func press(action: String) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().process_frame
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	await sec(0.15)

func shoot_maps() -> void:
	new_game(10)
	player.scene_progression["overworld"] = 4
	for m in MAPS:
		var map := await go(MAPS[m])
		for i in 3:
			map.player_body._spawn_npc()
		await sec(0.6)
		await snap("map_" + m)

func shoot_menus() -> void:
	new_game(8)
	player.scene_progression["overworld"] = 4
	party_of(["wolffire_evo1", "PixieWater", "orc_evo1", "golem"], 7)
	inv.itemInventory.monsterlist[1].hp = 9
	for it in inv.item_id:
		inv.add_item(it)
	var map := await go(MAPS["overworld"])
	await press("ui_cancel")
	await snap("menu_main")
	MainMenu._open(MainMenu.show_items)
	await sec(0.1)
	await snap("menu_items")
	MainMenu._choose_target(inv.item_id[0])
	await sec(0.1)
	await snap("menu_use")
	MainMenu._open(MainMenu.show_monsters)
	await sec(0.1)
	await snap("menu_monsters")
	inv.itemInventory.monsterlist[0].nickname = "Smokey"
	inv.itemInventory.monsterlist[0].met = "overworld"
	inv.itemInventory.monsterlist[0].met_lvl = 3
	MainMenu.show_monsters()
	await sec(0.1)
	await snap("menu_monsters2")
	for id in ["wolffire_evo1", "wolfearth_evo1", "PixieWater", "Ent"]:
		player.meet(id)["hit"] = true
	player.meet("wolffire_evo1")["caught"] = true
	MainMenu.show_book()
	await sec(0.1)
	await snap("menu_book")
	player.flags["q_storm"] = 1
	player.flags["q_murr"] = 99
	MainMenu._open(MainMenu.show_journal)
	await sec(0.1)
	await snap("menu_journal")
	MainMenu.close()
	dialog.toast("New in your journal: Weather Permitting")
	dialog.auto = false
	player.choose_moves()
	await sec(3.5)
	await snap("choose_move")
	dialog.auto = true
	dialog._picked.emit(0)
	await sec(0.3)
	dialog._close()
	dialog.auto = false
	map._knight()
	dialog.toast("New in your journal: Weather Permitting")
	await sec(1.0)
	dialog.hurry()
	map._knight()
	await sec(0.7)
	await snap("dialog")

## Where everybody stands, on every background
func shoot_spots() -> void:
	var foes := [["birdman_Evo2", "birdman_evo3", "birdman_Evo2"], ["orc_evo3", "orc_evo2"], ["warden"], ["wolffire_evo2", "birdman_evo1", "orc_evo2", "Ent"]]
	var n := 0
	for m in ["overworld", "Forest", "Forest2", "cave_001", "river", "shore", "saltmere", "skyfall", "Deadland", "gate"]:
		new_game(12)
		player.scene_progression["overworld"] = 4
		party_of(["wolffire_evo1", "PixieWater", "orc_evo1"], 12)
		await go(MAPS[m])
		sceneManager.start_battle({"enemies": foes[0] if m == "skyfall" else foes[n % 4], "lvl": 12, "guest": Enemy.by_id("azuur")})
		n += 1
		while not sceneManager.current_scene is Control or sceneManager.busy:
			await get_tree().process_frame
		await sec(1.0)
		await snap("spots_%s" % m)

func shoot_battles() -> void:
	for n in [["overworld", ["wolfearth_evo1", "birdman_evo1"], 5], ["Forest", ["warbear_evo1", "wolfnature_evo1", "PixieFire"], 8], ["Forest2", ["Ent", "kabout"], 12], ["cave_00b", ["roy_the_terrible"], 16], ["Deadland", ["skellywarrior_evo1", "skellymage_evo1", "Shadowwraith"], 20]]:
		new_game(n[2])
		player.scene_progression["overworld"] = 4
		party_of(["wolffire_evo1", "PixieWater", "orc_evo1"], n[2])
		inv.add_item(inv.item_id[5], 2)
		await go(MAPS[n[0]])
		sceneManager.start_battle({"enemies": n[1], "lvl": n[2]})
		while not sceneManager.current_scene is Control or sceneManager.busy:
			await get_tree().process_frame
		var b = sceneManager.current_scene
		for i in 600:
			if b.menu.visible:
				break
			await get_tree().process_frame
		await sec(0.3)
		await snap("battle_%s_1menu" % n[0])
		if n[0] != "overworld":
			continue
		var fire: abilities = load("res://Global/Abilities/Fireball_1.tres")
		b.foes[0].hp = 9
		b.foes[0].add_status("burn", 3, b.party[0])
		b.foes[0].add_status("bleed", 3, b.party[0])
		b._refresh(b.foes[0])
		b._pick("Items", inv.itemInventory.list.map(b._item_option))
		await sec(0.5)
		await snap("battle_2items")
		b.menu.hide()
		b._pick_target(b.living(b.foes), false, func(x): return "%d%% chance" % b.capture_chance(inv.item_id[1], x))
		await sec(0.2)
		await snap("battle_3capture")
		b._targets.clear()
		b.banner.modulate.a = 0
		for f in b.foes:
			f.unit.selected = false
		b._use_ability(b.party[0], fire, [b.foes[1]])
		await sec(0.32)
		await snap("battle_4fireball")
		await sec(0.17)
		await snap("battle_5hit")
		await sec(1.0)
		b._use_ability(b.party[1], load("res://Global/Abilities/rip_1.tres"), [b.foes[1]])
		await sec(0.45)
		await snap("battle_6rip")
		await sec(1.0)
		b._show_result(["Everyone gains [color=#ffd76b]120 xp[/color].", "[color=#8cf07a]Nameless reached level 6![/color]  +12 HP  +2 damage", "Found Potion x1."] as Array[String])
		await sec(1.2)
		await snap("battle_7result")

func shoot_species() -> void:
	var list := all_species()
	new_game(5)
	for page in ceili(list.size() / 12.0):
		var root := Control.new()
		root.set_anchors_preset(Control.PRESET_FULL_RECT)
		var bg := ColorRect.new()
		bg.color = Color(0.45, 0.55, 0.45)
		bg.size = Vector2(1600, 900)
		root.add_child(bg)
		get_tree().root.add_child(root)
		for i in 12:
			var k := page * 12 + i
			if k >= list.size():
				break
			var u: BattleUnit = load("res://Scenes/Battle/battle_unit.tscn").instantiate()
			root.add_child(u)
			u.setup(Combatant.from_species(list[k], 5), Vector2(140 + (i % 6) * 262, 410 + (i / 6) * 440))
		await sec(0.3)
		await snap("species_%d" % page)
		root.queue_free()
		await get_tree().process_frame

func shoot_forest() -> void:
	new_game(6)
	party_of(["wolffire_evo1"], 6)
	player.scene_progression["overworld"] = 4
	var map := await go(MAPS["Forest"])
	map._on_subscene1_trigger_entered(map.player_body)
	await sec(3.2)
	await snap("forest_1")
	for i in 60:
		await press("interact")
		if not map.player_body.frozen:
			break
	await sec(0.7)
	map._on_subscene1_trigger_2_body_entered(map.player_body)
	await sec(2.4)
	await snap("forest_2")
	for i in 90:
		await press("interact")
		if sceneManager.in_battle():
			break
	await sec(3.0)
	await snap("forest_3battle")

## Whole maps, with everything you can walk to in green
func shoot_walkable() -> void:
	new_game(10)
	for s in player.scene_progression:
		player.scene_progression[s] = 3
	for m in ["overworld", "Forest", "shore", "Forest2", "cave_001", "Deadland", "bells"]:
		var map := await go(MAPS[m])
		await get_tree().physics_frame
		await get_tree().physics_frame
		var seen := reachable(map)
		for c in seen:
			var r := ColorRect.new()
			r.color = Color(0, 1, 0, 0.35)
			r.size = Vector2(3, 3)
			r.position = Vector2(c * GRID) - Vector2(1.5, 1.5)
			r.z_index = 90
			map.add_child(r)
		var cam := Camera2D.new()
		cam.position = map.bounds().get_center()
		cam.zoom = Vector2.ONE * minf(1600 / map.bounds().size.x, 900 / map.bounds().size.y)
		map.add_child(cam)
		cam.make_current()
		await sec(0.3)
		await snap("walk_" + m)

## Writes down where you can walk in the forest, for tools/story_maps/forest_path.py
func shoot_reach() -> void:
	new_game(10)
	player.scene_progression["forest"] = 3
	var map := await go(MAPS["Forest"])
	await get_tree().physics_frame
	await get_tree().physics_frame
	var cells := []
	for c in reachable(map):
		cells.append([c.x * GRID, c.y * GRID])
	var f := FileAccess.open(dir + "/reach.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"grid": GRID, "feet": [FEET.x, FEET.y], "cells": cells,
			"triggers": [map.get_node("Forest_subscene1/trigger1").global_position, map.get_node("Forest_subscene1/trigger2").global_position].map(func(p): return [p.x, p.y])}))

## The overworld: the whole map, and the main places as you see them while playing
func shoot_overworld() -> void:
	new_game(10)
	for s in player.scene_progression:
		player.scene_progression[s] = 3
	player.scene_progression["crypt"] = 0
	for spot in [["dock", Vector2(230, 296)], ["crypt", Vector2(520, 200)], ["house", Vector2(776, 420)], ["stones", Vector2(1140, 240)], ["bridge", Vector2(350, 660)], ["forest", Vector2(60, 740)], ["camp", Vector2(1360, 720)], ["waterfall", Vector2(330, 140)]]:
		var map := await go(MAPS["overworld"], spot[1])
		map.player_body.disabled_spawn = true
		await sec(0.4)
		await snap("ow_" + spot[0])
	var map: MapScene = sceneManager.map()
	var cam := Camera2D.new()
	cam.position = map.bounds().get_center()
	cam.zoom = Vector2.ONE * minf(1600 / map.bounds().size.x, 900 / map.bounds().size.y)
	map.add_child(cam)
	cam.make_current()
	await sec(0.3)
	await snap("ow_all")

func shoot_rescue() -> void:
	new_game(1)
	var map := await go(MAPS["overworld"])
	await sec(1.6)
	await snap("rescue_0start")
	await press("interact")
	await press("interact")
	map.player_body.position = Vector2(1238, 690)
	await sec(1.2)
	await snap("rescue_1call")
	for i in 4:
		await press("interact")
	await sec(2.6)
	await snap("rescue_2seen")
	for i in 3:
		await press("interact")
	while not sceneManager.current_scene is Control or sceneManager.busy:
		await get_tree().process_frame
	var b = sceneManager.current_scene
	for i in 900:
		if b.menu.visible:
			break
		await get_tree().process_frame
	await sec(0.3)
	await snap("rescue_3battle")
	b.instant = true
	b.decider = smart
	b._choice.emit("attack")
	await get_tree().process_frame
	b._choice.emit([b.foes[0]])
	while sceneManager.in_battle() or sceneManager.busy:
		await get_tree().process_frame
	await sec(1.2)
	await press("interact")
	await snap("rescue_4thanks")
	for i in 60:
		await press("interact")
		await sec(0.1)
		if not map.player_body.frozen:
			break
	player.scene_progression["overworld"] = 2
	map.player_body.position = map.get_node("Hooded Figure").position + Vector2(30, 6)
	await sec(0.5)
	map._hooded_figure()
	for i in 40:
		await sec(0.2)
		if dialog.options.get_child_count() > 0:
			break
		await press("interact")
	await sec(1.6)
	await snap("rescue_5name")

func shoot_ride() -> void:
	new_game(3)
	player.scene_progression["overworld"] = 4
	var map := await go(MAPS["overworld"], Vector2(160, 300))
	map._ride()
	await sec(2.6)
	await snap("ride_00dock")
	await until(on_map.bind("river"))
	map = sceneManager.map()
	for x in [150, 330, 520, 700, 985, 1100, 1310, 1640, 1965, 2130, 2300, 2425]:
		while map.ferry.position.x < x:
			await get_tree().process_frame
		await snap("ride_%04d" % x)
	await until(on_map.bind("shore"))
	for i in 4:
		await sec(1.5)
		await snap("ride_9shore%d" % i)
		await press("interact")
		await press("interact")
	await talk_out()

## Presses E until nobody is talking and you can walk
func talk_out() -> void:
	for i in 200:
		await press("interact")
		if not dialog.is_open and (sceneManager.map() == null or not sceneManager.map().player_body.frozen):
			return

func whole(name: String) -> void:
	var map: MapScene = sceneManager.map()
	var cam := Camera2D.new()
	cam.position = map.bounds().get_center()
	cam.zoom = Vector2.ONE * minf(1600 / map.bounds().size.x, 900 / map.bounds().size.y)
	map.add_child(cam)
	cam.make_current()
	await sec(0.3)
	await snap(name)
	cam.queue_free()

## The areas from above, without monsters
func shoot_above() -> void:
	new_game(10)
	for s in player.scene_progression:
		player.scene_progression[s] = 3
	for m in ["Forest", "Forest2", "cave_001", "cave_00b", "Deadland"]:
		var map := await go(MAPS[m])
		map.player_body.disabled_spawn = true
		await whole("above_" + m)
		print(m, " ", map.bounds())

func shoot_shore() -> void:
	new_game(6)
	player.scene_progression["overworld"] = 4
	player.flags["ride"] = true
	party_of(["wolffire_evo1"], 6)
	var map := await go(MAPS["overworld"], Vector2(200, 130))
	await sec(0.5)
	await snap("shore_0door")
	player.flags.erase("arriving")
	map = await go(MAPS["shore"])
	map.player_body.disabled_spawn = true
	await sec(0.3)
	await whole("shore_1all")
	map.player_body.position = Vector2(480, 1020)
	await sec(0.3)
	await snap("shore_2azuur")
	quests.advance("storm", 1)
	map._start_walking()
	map._bolt(map.player_body.position + Vector2(50, 0))
	await sec(0.8)
	await snap("shore_3circle")
	await sec(0.28)
	await snap("shore_4bolt")
	map.player_body.position = Vector2(880, 780)
	await sec(0.2)
	map._gate(map.player_body, 1)
	await sec(2.0)
	await snap("shore_5flock")
	for i in 80:
		await press("interact")
		if sceneManager.in_battle():
			break
	await until(func(): return sceneManager.current_scene is Control and not sceneManager.busy)
	var b = sceneManager.current_scene
	await until(func(): return b.menu.visible)
	await sec(0.3)
	await snap("shore_6battle")
	b.rule._strike(b.foes[0])
	await sec(0.12)
	await snap("shore_7strike")

func battle_shot(name: String) -> Node:
	await until(func(): return sceneManager.in_battle() and sceneManager.current_scene is Control and not sceneManager.busy)
	var b = sceneManager.current_scene
	await until(func(): return b.menu.visible)
	await sec(0.3)
	await snap(name)
	return b

## Leaves a fight without finishing it
func leave() -> void:
	sceneManager.held_map.free()
	sceneManager.held_map = null

func shoot_quests() -> void:
	after_storm_and_murr(17)
	player.flags["q_murr"] = 1
	var map := await go(MAPS["river"], Vector2(740, 610))
	await sec(0.4)
	await snap("quests_00river")
	await whole("quests_01riverall")
	map._look_at(2)
	await sec(1.5)
	await snap("quests_02demon")
	await talk_out()
	player.flags["murr_awake"] = true
	map = await go(MAPS["den"], Vector2(560, 330))
	map.player_body.position = Vector2(400, 260)
	await sec(0.4)
	await snap("quests_03den")
	for c in ["bell", "shoe", "tally"]:
		player.flags["clue_" + c] = true
	sceneManager.start_battle({"enemies": ["murr"], "lvl": 12, "rule": map._rule()})
	var b = await battle_shot("quests_04murr")
	b._choice.emit({"speak": true})
	await sec(0.3)
	await snap("quests_05speak")
	leave()
	quests.jump(quests.CHAPTERS[3])
	await until(on_map.bind("cave_00b"))
	map = sceneManager.map()
	map.player_body.position = map._roy_spot + Vector2(-60, 60)
	await sec(0.4)
	await snap("quests_06skull")
	player.flags["q_bones"] = 2
	map = await go(MAPS["river"], Vector2(1134, 300))
	map._look_at(5)
	for i in 5:
		await press("interact")
	await sec(2.0)
	await snap("quests_07bones")
	for i in 60:
		await press("interact")
		if dialog.options.get_child_count() > 0:
			break
	await sec(0.2)
	await snap("quests_08whose")
	dialog._picked.emit(0)
	await talk_out()
	quests.jump(quests.CHAPTERS[4])
	await until(on_map.bind("river"))
	for v in [1, 2, 3]:
		player.flags["q_versions"] = v
		map = await go(MAPS["crater"])
		await sec(0.8)
		await talk_out()
		map.player_body.position = Vector2(420, 340)
		await sec(0.4)
		await snap("quests_1%d" % v)
		if v < 3:
			map._fight(["", "roy", "wenna"][v])
			await battle_shot("quests_1%dbattle" % v)
			leave()
	player.flags["q_versions"] = quests.DONE
	player.flags["q_song"] = 1
	Lute.learn("The start of the song, as the wind hums it", quests.SONG.slice(0, 4))
	await sec(0.8)
	await snap("quests_20lute")
	for l in get_tree().root.find_children("*", "Lute", false, false):
		l.queue_free()
	map = await go(MAPS["river"], Vector2(1798, 300))
	Lute.find_mistake("The song on the wall", map.painted_song(), quests.SONG)
	await sec(0.3)
	await snap("quests_21mistake")
	for l in get_tree().root.get_children():
		if l is Lute:
			l.queue_free()
	player.flags["q_song"] = 3
	player.flags["below_seen"] = true
	map = await go(MAPS["below"], Vector2(480, 440))
	await sec(0.6)
	await snap("quests_22below")
	sceneManager.start_battle(map.setup_fight())
	await battle_shot("quests_23sleeper")
	leave()
	player.flags["q_song"] = 4
	map = await go(MAPS["river"], Vector2(2260, 310))
	await sec(0.4)
	await snap("quests_24blank")
	player.flags["wall_picture"] = "all"
	quests.finish("song")
	map = await go(MAPS["river"], Vector2(2200, 310))
	await sec(0.6)
	await snap("quests_25last")
	MainMenu.open() if MainMenu.has_method("open") else await press("ui_cancel")
	MainMenu._open(MainMenu.show_journal)
	await sec(0.3)
	await snap("quests_26journal")

## The dead lands with a pixie, and the painted stone
func shoot_dead() -> void:
	dialog.auto = false
	new_game(17)
	party_of(["PixieWater"], 16)
	var map := await go(MAPS["Deadland"])
	await sec(2.5)
	await snap("dead_0pixie")
	await talk_out()
	player.flags["pixie_rows"] = true
	map._from = Vector2.ZERO
	map.player_body.disabled_spawn = true
	map.player_body.position = Vector2(960, 620)
	await sec(1)
	for i in 4:
		if dialog.is_open:
			await press("interact")
			await sec(0.3)
	await sec(3)
	await snap("dead_0sing")
	await talk_out()
	map.player_body.position = Vector2(760, 760)
	for i in 60:
		if sceneManager.in_battle():
			break
		if dialog.is_open and dialog.text_label.text.begins_with("PIXIE SING"):
			await sec(1.5)
			await snap("dead_0raid")
		await press("interact")
		await sec(0.25)
	await sec(3)
	await snap("dead_0raidfight")
	player.flags["orcs_met"] = true
	map = await go(MAPS["Deadland"], Vector2(440, 950))
	await sec(1)
	await snap("dead_0camp")
	player.flags["crystal_truth"] = true
	player.flags["q_song"] = quests.DONE
	map = await go(MAPS["Deadland"], Vector2(210, 640))
	await sec(0.5)
	await snap("dead_1stone")
	dialog.auto = false
	map._stone()
	await sec(1.5)
	await snap("dead_2close")
	dialog.auto = true

func shoot_saltmere() -> void:
	after_storm_and_murr(10)
	player.flags["saltmere_seen"] = true
	var map := await go(MAPS["saltmere"])
	await whole("saltmere_00all")
	await snap("saltmere_01beach")
	map.player_body.position = map.hearth(0) + Vector2(-10, 70)
	await until(func(): return map.calling())
	await sec(0.3)
	await snap("saltmere_02call")
	dialog.auto = false
	map._throw_back(0)
	await sec(1.2)
	await snap("saltmere_03lesson")
	await talk_out()
	var shots := 4
	for i in 3:
		map.player_body.position = map.hearth(i) + Vector2(0, 14)
		map.beat = 0.0
		player.flags["chimney_down"] = true
		map._touch(i)
		await sec(0.5)
		if i == 0:
			await snap("saltmere_04touch")
		var last := ""
		var n := 0
		while map.player_body.frozen and n < 400:
			n += 1
			if dialog.is_open and dialog.text_label.text != last:
				last = dialog.text_label.text
				if dialog._typing:
					dialog._typing.custom_step(999)
				await sec(0.1)
				shots += 1
				await snap("saltmere_%02d" % shots)
			await press("interact")
	dialog.auto = false
	map.player_body.position = Vector2(850, 762)
	map._maud()
	for i in 5:
		dialog._typing.custom_step(999)
		await sec(0.2)
		await snap("saltmere_7%d_maud" % i)
		await press("interact")
	dialog.auto = true
	map._maud()
	sceneManager.start_battle({"enemies": ["hearth_golem"], "lvl": 10, "rule": HearthRule.new()})
	await until(func(): return sceneManager.current_scene is Control and not sceneManager.busy)
	await until(func(): return sceneManager.current_scene.menu.visible)
	await sec(0.3)
	await snap("saltmere_76_boss")
	await leave()
	map = await go(MAPS["saltmere"])
	sceneManager.start_battle({"enemies": ["cinderwraith", "wolffire_evo1", "cinderwraith"], "lvl": 10})
	await until(func(): return sceneManager.current_scene is Control and not sceneManager.busy)
	await until(func(): return sceneManager.current_scene.menu.visible)
	await sec(0.3)
	await snap("saltmere_77_ash")
	await leave()
	quests.advance("hearths", 3)
	dialog.auto = true
	player.flags["q_song"] = quests.DONE
	map = await go(MAPS["saltmere"], Vector2(424, 640))
	await map._doorpost()
	await sec(0.3)
	await snap("saltmere_80shoe")
	map.player_body.position = Vector2(420, 390)
	await sec(0.6)
	await snap("saltmere_81wall")
	dialog.auto = false
	StoryMap.sail("river")
	await sec(1)
	await snap("saltmere_82boat")
	dialog._picked.emit(3)
	dialog.auto = true

## The longest lines and the widest choices
func shoot_text() -> void:
	new_game(17)
	var map := await go(MAPS["river"])
	dialog.auto = false
	dialog.picture(map._pictures[8].texture)
	var cases := [
		["Azuur", "And here are the charts. Look. The whole sky turns around one star that stands still. It used to be this one, in the Dragon. In the year of the war it let go, and that is when the thing under the mountain woke up.", []],
		["Joris", "So the lock never closed. Three hundred years, because of one note and one old coward.", ["You should have told somebody.", "You can still help to close it."]],
		["Water Pixie", "I was so happy when you chased them away.", ["They were about to smash it, and you.", "What do you want to do now?"]],
		["Joris", "What do I paint?", ["Who rowed me here", "What is asleep below", "Everyone who sang"]],
	]
	for i in cases.size():
		if cases[i][2].is_empty():
			dialog.say(cases[i][0], cases[i][1])
		else:
			dialog.choose(cases[i][0], cases[i][1], cases[i][2])
		dialog._typing.custom_step(999)
		await sec(0.4)
		await snap("text_%d" % i)
		if cases[i][2].is_empty():
			dialog.hurry()
		else:
			dialog._picked.emit(0)
		await sec(0.3)

## The side quests in the older areas
func shoot_areas() -> void:
	after_storm_and_murr(14)
	player.flags["deadland_seen"] = true
	player.flags["q_toll"] = 1
	player.flags["q_minutes"] = 1
	for m in ["Forest", "Forest2", "cave_001", "Deadland", "river", "shore"]:
		var map := await go(MAPS[m])
		map.player_body.disabled_spawn = true
		await whole("areas_0" + m)
	for spot in [["Forest", Vector2(900, 270)], ["Forest2", Vector2(760, 590)], ["Forest2", Vector2(300, 830)], ["cave_001", Vector2(440, 330)],
			["Deadland", Vector2(500, 930)], ["Deadland", Vector2(900, 500)], ["river", Vector2(390, 500)], ["shore", Vector2(640, 730)]]:
		var map := await go(MAPS[spot[0]], spot[1])
		map.player_body.disabled_spawn = true
		await sec(0.4)
		await snap("areas_1%s_%d" % [spot[0], spot[1].x])
	player.flags["q_orchard"] = 2
	player.flags["levers"] = 3
	var map := await go(MAPS["Deadland"], Vector2(480, 380))
	await whole("areas_2bloom")
	await snap("areas_2tree")

func shoot_title() -> void:
	new_game(14)
	player.scene_progression["overworld"] = 4
	sceneManager.goto_scene("res://Scenes/Title/title.tscn")
	await sec(1.5)
	await snap("title_new")
	party_of(["wolffire_evo2", "PixieWater", "golem"], 14)
	await go(MAPS["Forest2"])
	await until(func(): return player.has_save())
	sceneManager.goto_scene("res://Scenes/Title/title.tscn")
	await sec(1.5)
	await snap("title_continue")
	for i in 5:
		await sec(0.17)
		await snap("title_fire%d" % i)
	sceneManager.current_scene.show_settings()
	await sec(0.3)
	await snap("title_settings")
	sceneManager.current_scene.show_load()
	await sec(0.2)
	await snap("title_load")
	sceneManager.current_scene._new()
	await sec(0.2)
	await snap("title_sure")

## A heavy blow on its way, guarding, the hint about damage, and Roy talking
func shoot_blows() -> void:
	new_game(16)
	player.scene_progression["overworld"] = 4
	party_of(["wolffire_evo1", "PixieWater"], 15)
	inv.itemInventory.monsterlist[0].nickname = "Smokey"
	player.meet("golem")["hit"] = true
	for l in [3, 6, 10, 14]:
		player.learn(player.CHOICES[l][0])
	await go(MAPS["Forest2"])
	sceneManager.start_battle({"enemies": ["golem", "kabout"], "lvl": 14})
	while not sceneManager.current_scene is Control or sceneManager.busy:
		await get_tree().process_frame
	var b = sceneManager.current_scene
	for i in 900:
		if b.menu.visible:
			break
		await get_tree().process_frame
	b.party[1].guarding = true
	b._refresh(b.party[1])
	b._wind_up(b.foes[0], b.party[0])
	await sec(0.4)
	await snap("blow_1sign")
	await sec(1.0)
	b._pick("Abilities", b.party[0].known.map(b._ability_option.bind(b.party[0])))
	await sec(0.3)
	await snap("blow_2abilities")
	b.menu.hide()
	b._shake_screen()
	b.announce("MY ELBOW! THAT ISN'T EVEN MY ELBOW!")
	await sec(0.3)
	await snap("blow_3words")


## What is in front of what, on two maps. The hero stands behind a tree and a wolf behind the next one
func shoot_depth() -> void:
	new_game(8)
	player.scene_progression["overworld"] = 4
	player.scene_progression["forest"] = 3
	for m in {"overworld": "Objects", "Forest": "TileMapLayer_2"}.keys():
		var map := await go(MAPS[m], Vector2(700, 400) if m == "Forest" else Vector2(1000, 560))
		map.player_body.disabled_spawn = true
		var layer: TileMapLayer = map.get_node({"overworld": "Objects", "Forest": "TileMapLayer_2"}[m])
		var at := map.player_body.position
		var near := Array(layer.get_used_cells()).filter(func(c): return m == "overworld" or (layer.get_cell_atlas_coords(c) == Vector2i(6, 6) and layer.get_cell_source_id(c + Vector2i.DOWN) == -1))
		near.sort_custom(func(a, b): return layer.map_to_local(a).distance_to(at) < layer.map_to_local(b).distance_to(at))
		map.player_body.frozen = true
		map.player_body.position = layer.map_to_local(near[0]) + Vector2(4, -34)
		for i in [1, 2, 3, 4]:
			var wolf = load("res://Global/globalNPC.tscn").instantiate()
			wolf.enemy = Enemy.by_id("wolfwater_evo1")
			wolf.position = layer.map_to_local(near[i * 2]) + Vector2(4, -34 if i % 2 else 6)
			map.add_child(wolf)
			wolf.set_physics_process(false)
		await sec(2.5)
		await snap("depth_" + m)

## Hanne in the forest, before and after she teaches you something, and the horseman's heavy blow
func shoot_lesson() -> void:
	new_game(4)
	player.flags = {}
	player.forget_all()
	player.scene_progression["overworld"] = 4
	player.scene_progression["forest"] = 3
	var map := await go(MAPS["Forest"], Vector2(792, 402))
	map.player_body.disabled_spawn = true
	await sec(2.5)
	await snap("lesson_1wolves")
	MainMenu.open()
	await sec(0.2)
	await snap("lesson_2alone")
	MainMenu._open(MainMenu.show_moves)
	await sec(0.2)
	await snap("lesson_3moves")
	MainMenu.close()
	new_game(12)
	party_of(["wolffire_evo1"], 12)
	for it in inv.item_id:
		inv.add_item(it, 12)
	await go(MAPS["Forest2"])
	sceneManager.start_battle({"enemies": ["horseman_evo1"], "lvl": 12})
	while not sceneManager.current_scene is Control or sceneManager.busy:
		await get_tree().process_frame
	var b = sceneManager.current_scene
	await until(func(): return b.menu.visible, 900)
	b._wind_up(b.foes[0], b.party[0])
	b._pick("Items", inv.itemInventory.list.map(b._item_option))
	await sec(0.8)
	await snap("lesson_4horseman")

## The forest crystal, the note on the door, and Grandfather Ent turning orange
func shoot_notes() -> void:
	new_game(4)
	dialog.auto = false
	Engine.time_scale = 1
	player.scene_progression["overworld"] = 4
	player.scene_progression["forest"] = 2
	var map := await go(MAPS["Forest"], Vector2(1100, 540))
	map.player_body.disabled_spawn = true
	player.scene_progression["forest"] = 2
	map.after_battle("won")
	for i in 7:
		await sec(2.2)
		await snap("notes_crystal%d" % i)
		if i == 6:
			break
		await press("interact")
	await talk_out()
	new_game(9)
	map = await go(MAPS["Forest2"])
	map.player_body.disabled_spawn = true
	var cam := Camera2D.new()
	cam.position = map.sleeper.global_position
	cam.zoom = Vector2.ONE * 5
	map.add_child(cam)
	cam.make_current()
	await sec(0.5)
	await snap("notes_ent0")
	map._turn()
	await sec(1.8)
	await snap("notes_ent1")
	await sec(2.5)
	await snap("notes_ent2")
	new_game(12)
	sceneManager.start_battle({"enemies": ["elder_ent"], "lvl": 10})
	await sec(3)
	await snap("notes_ent3")

## The hollow mountain, from the crack to the end
func shoot_halls() -> void:
	new_game(8)
	party_of(["PixieWater", "wolfearth_evo1"], 8)
	dialog.auto = false
	player.scene_progression["overworld"] = 4
	player.flags["ride"] = true
	player.flags["q_murr"] = 1
	var map := await go(MAPS["gate"])
	await sec(4)
	await talk_out()
	await snap("halls_1gate")
	map.player_body.position = Vector2(480, 380)
	await sec(0.5)
	map._light_bowl(1)
	map._light_bowl(2)
	await sec(3.2)
	await snap("halls_2door")
	await sec(5)
	await talk_out()
	map = await go(MAPS["muster"])
	map.player_body.disabled_spawn = true
	await sec(3)
	map.player_body.position = Vector2(700, 600)
	await sec(0.5)
	await snap("halls_3dark")
	map.take_coal()
	await sec(0.6)
	await talk_out()
	map.player_body.position = Vector2(560, 480)
	await sec(0.3)
	await snap("halls_4coal")
	player.flags["bowls_bells"] = 7
	map = await go(MAPS["bells"], Vector2(640, 380))
	await sec(3)
	await snap("halls_5bells")
	map._light_bowl(3)
	await sec(4.6)
	await snap("halls_6warden")
	map = null
	for i in 300:
		if sceneManager.in_battle() and not sceneManager.busy:
			break
		await press("interact")
	await sec(5)
	await snap("halls_7fight")
	await leave()
	new_game(8)
	party_of(["PixieWater", "wolfearth_evo1"], 8)
	dialog.auto = false
	player.flags["q_murr"] = 2
	player.flags["warden_down"] = true
	map = await go(MAPS["den"])
	await sec(3)
	await snap("halls_8den")
	await talk_out()
	map.player_body.position = Vector2(560, 442)
	await sec(3)
	await snap("halls_9eyes")
	await sec(4)
	await snap("halls_10murr")
	await talk_out()
	sceneManager.start_battle({"enemies": ["murr"], "lvl": Areas.STORY["murr"], "rule": map._rule()})
	await battle_shot("halls_11fight")

func shoot_finale() -> void:
	for q in ["storm", "murr", "bones", "versions", "morning", "minutes", "hanne", "orchard"]:
		player.flags["q_" + q] = quests.DONE
	player.flags.merge({"q_song": 3, "ride": true, "intro": true, "tonight_seen": true, "sky_seen": true, "town_seen": true, "comes_pixie": true, "comes_quill": true, "comes_grakk": true}, true)
	for s in ["overworld", "forest", "crypt"]:
		player.scene_progression[s] = 4
	party_of(["wolfwater_evo2", "warbear_evo2"], 17)
	var map: MapScene = await go("res://Scenes/Overworld/overworld.tscn", Vector2(1330, 730))
	for i in 4:
		map.monster(["wolffire_evo1", "wolfwater_evo1", "orc_evo1", "wolfelec_evo1"][i], Vector2(1230 + i * 45, 700 + i % 2 * 40))
	await sec(1.0)
	await snap("finale_1evening")
	map = await go(StoryMap.SKYFALL)
	player.flags["sky_bells"] = 1
	map = await go(StoryMap.SKYFALL, Vector2(300, 240))
	map._time = 0.0
	map._state = 1
	await sec(0.6)
	await snap("finale_2sky")
	map._time = 99.0
	map._state = 0
	map.player_body.position = Vector2(560, 700)
	map.camera.reset_smoothing()
	await sec(0.5)
	await snap("finale_3sky")
	map = await go(StoryMap.UNDERTOWN, Vector2(480, 400))
	await sec(4.0)
	await snap("finale_4town")
	player.flags["below_met"] = true
	map = await go(StoryMap.BELOW, Vector2(480, 950))
	await sec(0.6)
	await snap("finale_5lamp")
	player.flags["below_seen"] = true
	map = await go(StoryMap.BELOW, Vector2(480, 440))
	map.pan(map.get_node("Egg").position + Vector2(0, 30), 0.3)
	map._grow()
	await sec(3.4)
	await snap("finale_6grown")
	sceneManager.start_battle(map.setup_fight())
	await battle_shot("finale_7battle")
	leave()
	sceneManager.battle_setup = {}
	player.flags["q_song"] = quests.DONE
	player.flags["feast"] = 1
	map = await go("res://Scenes/Overworld/overworld.tscn", Vector2(1372, 738))
	await sec(0.6)
	await snap("finale_8feast")
	map = await go("res://Scenes/Forest/Forest.tscn", Vector2(900, 270))
	await sec(0.6)
	await snap("finale_9autumn")

## The riddles and where their answers are, the journal, the book, the settings, and the signs in a fight
func shoot_secrets() -> void:
	new_game(9)
	for s in player.scene_progression:
		player.scene_progression[s] = 3
	player.flags["ride"] = true
	player.flags["deadland_seen"] = true
	player.flags["has_book"] = true
	party_of(["wolfwind_evo1", "PixieWater"], 9)
	for id in ["valley", "lamp", "shore"]:
		player.flags["read_" + id] = true
	for spot in [["Forest", Vector2(1076, 490)], ["Forest", Vector2(452, 110)], ["shore", Vector2(196, 200)], ["Forest2", Vector2(192, 292)], ["cave_001", Vector2(1080, 450)], ["Deadland", Vector2(731, 362)]]:
		var map := await go(MAPS[spot[0]], spot[1])
		map.player_body.disabled_spawn = true
		await sec(2.6)
		await snap("secret_%s_%d" % [spot[0], spot[1].x])
	MainMenu.open()
	MainMenu._open(MainMenu.show_journal)
	await sec(0.2)
	await snap("secret_journal")
	for id in ["wolffire_evo1", "wolfearth_evo1", "warbear_evo1", "Ent", "PixieWater"]:
		player.meet(id)["hit"] = true
		player.meet(id)["caught"] = true
	MainMenu._open(MainMenu.show_book)
	await sec(0.2)
	await snap("secret_book")
	MainMenu._open(MainMenu.show_settings)
	await sec(0.2)
	await snap("secret_settings")
	MainMenu.close()
	sceneManager.start_battle({"enemies": ["warbear_evo1", "skellywarrior_evo1"], "lvl": 8})
	while not (sceneManager.current_scene is Control and sceneManager.current_scene.menu.visible):
		await get_tree().process_frame
	var b = sceneManager.current_scene
	b.foes[0].hp = roundi(b.foes[0].max_hp * 0.4)
	b._refresh(b.foes[0])
	b._prey = b.party[1]
	b._mark_prey()
	await sec(0.6)
	await snap("secret_battle")

## Somebody may be playing something else with a controller while the pictures are taken
func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		get_viewport().set_input_as_handled()

func shoot_field() -> void:
	new_game(6)
	for s in player.scene_progression:
		player.scene_progression[s] = 3
	party_of(["mole", "PixieWater"], 6)
	var map := await go(MAPS["overworld"], Vector2(290, 215))
	map.player_body.disabled_spawn = true
	await sec(2.6)
	await snap("field_hill")
	Field.work(map, inv.itemInventory.monsterlist[0], Vector2(262, 192), "el_earth")
	await sec(0.5)
	await snap("field_dig")
	player.flags["tunnel_meadow"] = true
	map = await go(MAPS["overworld"], Vector2(68, 136))
	map.player_body.disabled_spawn = true
	await sec(2.6)
	await snap("field_meadow")
	map = await go(MAPS["overworld"], Vector2(1090, 420))
	map.player_body.disabled_spawn = true
	await sec(2.6)
	await snap("field_road")
	party_of(["turtle", "salamander", "moth"], 6)
	player.flags["bowls_gate"] = 1
	for spot in [["shore", Vector2(190, 440)], ["Forest2", Vector2(1390, 215)], ["overworld", Vector2(790, 745)], ["river", Vector2(580, 310)], ["gate", Vector2(168, 735)]]:
		map = await go(MAPS[spot[0]], spot[1])
		map.player_body.disabled_spawn = true
		await sec(2.8)
		await snap("field_" + spot[0])
		if spot[0] == "shore":
			map.interactables.filter(func(i): return i["prompt"] == "Cross the water")[0]["action"].call()
			await sec(1.2)
			await snap("field_ride")
			await sec(2.5)
			await snap("field_islet")
	for team in [["mole", "turtle"], ["salamander", "moth"]]:
		sceneManager.start_battle({"enemies": team, "lvl": 6})
		while not (sceneManager.current_scene is Control and sceneManager.current_scene.menu.visible):
			await get_tree().process_frame
		await sec(0.4)
		await snap("field_battle_" + team[0])
		await go(MAPS["overworld"])

func shoot_candles() -> void:
	new_game(12)
	for s in player.scene_progression:
		player.scene_progression[s] = 3
	player.scene_progression["crypt"] = 1
	for a in [["crypt_a", Vector2(188, 780), []], ["crypt_a", Vector2(188, 500), [0, 1]], ["crypt_a", Vector2(200, 230), [0, 1, 1, 2, 4]], ["crypt_b", Vector2(188, 780), []], ["crypt_b", Vector2(300, 260), [1, 4, 4, 3]]]:
		var map = await go(MAPS[a[0]])
		map.player_body.disabled_spawn = true
		for i in a[2]:
			await map._use(i)
		map.player_body.position = a[1]
		await sec(2.6)
		await snap("candles_%s_%d" % [a[0], a[2].size()])

func shoot_roy() -> void:
	new_game(14)
	party_of(["wolfearth_evo1", "moth"], 13)
	await go(MAPS["cave_00b"])
	sceneManager.start_battle({"enemies": ["roy_the_terrible"], "lvl": 15, "can_escape": false, "rule": RoyRule.new("Roy", {}, 1.07)})
	await sec(3.0)
	var b = sceneManager.current_scene
	b.foes[0].winding = b.party[1]
	b._refresh(b.foes[0])
	b._refresh(b.party[1])
	b.party[0].charge = 1.0
	await sec(1.5)
	await snap("roy_aims")

func shoot_town() -> void:
	new_game(12)
	for s in player.scene_progression:
		player.scene_progression[s] = 2
	await go(MAPS["overworld"], Vector2(840, 700))
	sceneManager.map().player_body.disabled_spawn = true
	await sec(2.6)
	await snap("town_road")
	var many := ["wolffire_evo1", "mole", "turtle", "moth", "orc_evo1", "PixieWater", "kabout", "warbear_evo1"]
	for n in [1, 2, 6]:
		party_of(many, 12)
		for who in Town.COMERS.slice(0, n):
			player.flags["town_" + who] = true
		player.flags["q_song"] = 99
		await go(MAPS["town"], Vector2(640, 540))
		var map = sceneManager.map()
		map.camera.zoom = Vector2(1.34, 1.34)
		await sec(2.8)
		await snap("town_%d" % n)
	await go(MAPS["town"], Vector2(800, 735))
	await sec(2.8)
	await snap("town_meadow")

func shoot_sky() -> void:
	new_game(17)
	for s in player.scene_progression:
		player.scene_progression[s] = 3
	party_of(["cloudsheep", "skyray", "moth"], 17)
	for q in ["storm", "murr", "song"]:
		player.flags["q_" + q] = 99
	player.flags["q_lamp"] = 1
	await go(MAPS["shore"], Vector2(900, 180))
	await sec(2.6)
	await snap("sky_chain")
	player.flags["skyway_seen"] = true
	player.flags["q_lamp"] = 3
	for z in [1.0, 0.42]:
		await go(MAPS["skyway"])
		sceneManager.map().camera.zoom *= z
		await sec(2.6)
		await snap("sky_way_%d" % (z * 100))
	for done in [3, 99]:
		player.flags["q_lamp"] = done
		player.flags["ivo_supper"] = true
		await go(MAPS["lastcity"], Vector2(640, 700))
		sceneManager.map().camera.zoom *= 0.5
		await sec(2.6)
		await snap("sky_city_%d" % done)
	player.flags["q_lamp"] = 3
	await go(MAPS["lastcity"], Vector2(1000, 640))
	sceneManager.start_battle(LastCity.fight())
	await sec(4.0)
	await snap("sky_fight")

## The hero with his banner, and later with the glaive
func shoot_hero() -> void:
	new_game(10)
	player.flags["intro"] = true
	player.scene_progression["overworld"] = 4
	await go(MAPS["overworld"], Vector2(1396, 742))
	await sec(0.8)
	await snap("hero_map")
	for glaive in [false, true]:
		player.flags["glaive"] = glaive
		await go(MAPS["Forest"])
		sceneManager.start_battle({"enemies": ["warbear_evo1"], "lvl": 8})
		var n := "hero_glaive" if glaive else "hero_banner"
		var b = await battle_shot(n)
		b.menu.hide()
		b.party[0].unit.selected = false
		b._use_ability(b.party[0], player._abilities[0], [b.foes[0]])
		for i in 5:
			await sec(0.14)
			await snap("%s_blow%d" % [n, i])
		await sec(1.0)
		leave()
	await go(MAPS["overworld"], Vector2(1396, 742))
	await press("ui_cancel")
	await sec(0.3)
	await snap("hero_menu")

## The chimney that says nothing: a picture of everything that is said
func shoot_winter() -> void:
	new_game(17)
	for q in ["storm", "murr", "bones", "versions", "hanne"]:
		player.flags["q_" + q] = quests.DONE
	player.flags.merge({"q_song": 3, "ride": true, "intro": true, "tonight_seen": true, "sky_seen": true, "town_seen": true, "voices": 4}, true)
	var map := await go(MAPS["undertown"], Vector2(560, 540))
	await sec(1.0)
	await snap("winter_00")
	map._silent()
	for i in range(1, 40):
		await until(func(): return dialog.is_open or player.flags.get("chimney_seen", false))
		if not dialog.is_open:
			await sec(1.6)
			if not dialog.is_open:
				break
		await sec(0.8)
		await snap("winter_%02d" % i)
		var before: String = dialog.get_node("%Text").text if dialog.has_node("%Text") else ""
		await press("interact")
		await press("interact")
		await sec(0.4)
	await snap("winter_end")

## The first words, the egg's offer, the end of the banner, the campfire and the door
func shoot_words() -> void:
	new_game(17)
	player._name = "Nameless"
	await go(MAPS["overworld"])
	await _tell("words_1wake", 2)
	for q in ["storm", "murr", "bones", "versions", "hanne", "hearths"]:
		player.flags["q_" + q] = quests.DONE
	player.flags.merge({"q_song": 3, "ride": true, "tonight_seen": true, "below_met": true, "chimney_seen": true, "song_0": true, "song_1": true, "song_2": true}, true)
	for s in ["overworld", "forest", "crypt"]:
		player.scene_progression[s] = 4
	var map := await go(MAPS["below"], Vector2(480, 700))
	map._meet()
	await _tell("words_2egg", 9)
	dialog.auto = true
	await press("interact")
	await until(sceneManager.in_battle)
	await battle_shot("words_3fight")
	leave()
	sceneManager.battle_setup = {}
	dialog.auto = false
	map = await go(MAPS["below"], Vector2(480, 440))
	map.after_battle("won")
	await _tell("words_4banner", 5)
	player.flags["banner_broken"] = true
	player.flags["q_song"] = quests.DONE
	player.flags["feast"] = 1
	map = await go(MAPS["overworld"], Vector2(1372, 738))
	map._new_pole()
	await _tell("words_5glaive", 6)
	player.flags["feast"] = 2
	for w in Town.COMERS:
		player.flags["town_" + w] = true
	map = await go(MAPS["town"], Vector2(500, 240))
	map._home()
	await _tell("words_6home", 2)

## Takes a picture of every line
func _tell(name: String, lines: int) -> void:
	for i in lines:
		if not await until(func(): return dialog.is_open):
			return
		await sec(1.6)
		await snap("%s_%d" % [name, i])
		await press("interact")
		await press("interact")
		await sec(0.3)
