extends "res://tests/tests.gd"
## The demon at the end of the halls. Run with:
##   godot --headless --path . res://tests/murr_tests.tscn -- murr2 rumours murrrules murrfights
## (parts: murr2 rumours crack oldsaves murrrules murrfights)

const DEN := "res://Scenes/Story/den.tscn"
const RIVER := "res://Scenes/Story/river.tscn"
const GATE := "res://Scenes/Story/gate.tscn"
const BELLS := "res://Scenes/Story/bells.tscn"
const CLUES: Array[String] = ["bell", "shoe", "tally"]

## Everything that was said since listen(), like a player would hear it: "who: what"
var said: Array[String] = []
var answers: Array[int] = []
var _listening := false


## Presses the button for every line, and picks these answers (after that always the first one)
func listen(picks: Array[int] = []) -> void:
	said.clear()
	answers = picks
	_listening = true
	dialog.auto = false

func stop() -> void:
	_listening = false
	dialog.auto = true

func _process(_delta: float) -> void:
	if not _listening or not dialog.is_open:
		return
	var line: String = "%s: %s" % [dialog.speaker.text if dialog.speaker.visible else "", dialog.text_label.text]
	if said.is_empty() or said.back() != line:
		said.append(line)
	if dialog.options.get_child_count() > 0:
		dialog._picked.emit(answers.pop_front() if not answers.is_empty() else 0)
	else:
		dialog.hurry()

func heard(what: String) -> bool:
	return said.any(func(l): return what in l)

func at(path: String) -> bool:
	var m = sceneManager.map()
	return m != null and m.scene_file_path == path and not sceneManager.busy and not sceneManager.in_battle()

func free_again(map: MapScene) -> bool:
	return await until(func(): return not sceneManager.busy and not map.player_body.frozen and not dialog.is_open)

func start(stage := 2) -> void:
	new_game(8)
	player.scene_progression["overworld"] = 4
	player.flags["ride"] = true
	player.flags["q_murr"] = stage
	for i in 2:
		inv.add_monster(monSlot.create(Enemy.by_id(FRIENDS[i]), 8))

func marks(map: Node) -> Array:
	return map.find_children("*", "Label", false, false).filter(func(l): return l.text == "!" and l.visible)


# --- the den -----------------------------------------------------------------

## Both endings, from the moment you walk in
func test_murr2() -> void:
	for way in ["talk", "fight"]:
		start()
		player.flags["warden_down"] = true
		player.flags["halls_open"] = true
		listen()
		var map := await go(DEN)
		check(await free_again(map), "you can walk (%s)" % way)
		check(heard("The back wall is breathing"), "something breathes")
		check(not map.awake() and map.murr != null, "he is asleep")
		check(not map.bowls.any(func(b): return b.get_node("Light").energy > 0), "no fire burns")
		check(quests.place(DEN) == "The end of the halls", "the place doesn't give his name away")
		# up to him
		Sfx.played.clear()
		map.player_body.position = map.get_node("Near").position
		await sec_frames(10)
		check(map.player_body.frozen, "he notices you")
		check(map._eyes != null, "eyes in the dark")
		check(await free_again(map), "and then you can look around")
		check(map.awake() and heard("How many of you") and heard("They used to send forty.") and heard("Take your time."), "he has spoken")
		check(Sfx.played.count("el_fire") >= 4, "four fires")
		check(map.bowls.all(func(b): return b.get_node("Light").energy > 0.4), "the fires burn")
		check(map.murr.self_modulate == Color.WHITE and map.murr.scale == map.BIG, "you can see him")
		check(map.camera.position.length() < 1 and map.camera.zoom.is_equal_approx(Vector2(2, 2)), "the camera is back")
		# once
		var before := said.size()
		map.player_body.position = map._way_in
		await sec_frames(20)
		map.player_body.position = map.get_node("Near").position
		await sec_frames(40)
		check(said.size() == before and not map.player_body.frozen, "that only happens once")
		map = await go(DEN)
		await sec_frames(20)
		check(map.awake() and not map.player_body.frozen and said.size() == before, "also when you come back")
		check(map.bowls.all(func(b): return b.get_node("Light").energy > 0.4), "the fires still burn")
		check(map._way_out() == BELLS, "the way out is the way you came")
		# the clues
		for c in ["_bell", "_shoe", "_tally"]:
			await map.call(c)
		check(CLUES.all(func(k): return player.flags.get("clue_" + k, false)), "there are three things to find")
		# running away, and trying again
		answers = [1]
		map._murr()
		await rule_fight(func(_c, _b): return {"type": "escape"})
		check(await free_again(map) and not quests.done("murr"), "you can always leave")
		check(heard("Come on, then."), "the first time he says something")
		before = said.size()
		if way == "fight":
			player.damage = 5000
		answers = [1]
		map._murr()
		var todo := ["bell", "wrong0", "shoe", "tally"]
		var text := [""]
		var names := []
		await rule_fight(func(_c, b):
			text[0] = b.log_box.get_parsed_text()
			names = b.foes.map(func(f): return f.unit.name_label.text)
			if way == "talk" and not todo.is_empty():
				return {"type": "rule", "value": {"say": todo.pop_front()}}
			return {"type": "attack", "targets": [b.living(b.foes)[0]]})
		check(not "Murr" in text[0] and not "Murr" in str(names), "his name isn't in the fight either")
		check(said.size() > before and "could look at first" in said[before] and not "Come on" in "".join(said.slice(before)), "the second time goes quickly")
		check(await until(func(): return quests.done("murr") and not map.player_body.frozen), "the quest ends (%s)" % way)
		stop()
		var talked: bool = way == "talk"
		check(player.flags.get("murr_dead", false) != talked, "he lives if you talk (%s)" % way)
		check(quests.stage("hearths") == 1 and heard("Saltmere"), "Saltmere is next")
		var named := said.find(said.filter(func(l): return "Murr" in l).front()) if talked else -1
		if talked:
			check("Murr. That's my name." in said[named], "nobody says his name before he does")
			check("scar" in "".join(said.slice(0, named)), "the scar")
			check(quests.demon() == "Murr" and quests.place(DEN) == "Murr's den", "now you know him")
			check(player._abilities.any(func(a): return a._name == "Keep Warm"), "he teaches you something")
		else:
			check(not heard("Murr"), "you never learn his name")
			check(quests.demon() == "The demon" and quests.demon(false) == "the demon", "he stays the demon")
			check(quests.place(DEN) == "The end of the halls", "and the place has no name")
			check(heard("The bell doesn't ring") and not map.bowls.any(func(b): return b.get_node("Light").energy > 0.01), "it is dark, and quiet")
			check(not "Murr" in quests.objective("murr"), "nor is it in the journal")
		await sec_frames(80)
		check(marks(map).is_empty(), "no signs are left")
		check(map._way_out() == RIVER, "straight outside from now on")
		check(map.camera.position.length() < 1, "the camera is back at the end")
		# again, with the quest done
		map = await go(DEN)
		await sec_frames(10)
		check(not map.player_body.frozen and (map.murr != null) == talked, "afterwards it is as you left it (%s)" % way)
		map.player_body.position = map.get_node("Exit").position
		for s in map.get_node("Exit").find_children("*", "CollisionShape2D", true, false):
			map.player_body.global_position = s.global_position
		check(await until(at.bind(RIVER), 1500), "and you walk out at the river")

func sec_frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


# --- what people say before you meet him -------------------------------------

## Every place in the scripts that has his name in it, and why that is all right
const MAY_NAME := {
	"Global/quests.gd": ["His name is Murr", "Roy shot Murr during the song", "bell in Murr's den, and from", "seen it before, in Murr's den",
		"Murr knocked, and Tilly", "\"Murr's den\"", "return \"Murr\"", "== \"Murr\"", "!= \"Murr\""],
	"Scenes/Story/den.gd": ["const NAME", "Murr. That's my name"],
	"Scenes/Story/river.gd": ["Murr. He looks younger", " and Murr"],
	"Scenes/Story/undertown.gd": ["I wouldn't think less of you"],
	"Scenes/Story/below.gd": ["I'll hold the crack", '_people["murr"]', "I didn't feel like it"],
	"Scenes/Battle/choir_rule.gd": ["holds the crack", "SINGERS"],
	"Scenes/Battle/memory_rule.gd": ["forgive Murr either"],
	"Scenes/Overworld/overworld_main.gd": ["the bell in Murr's den the second", "Murr had the middle", "It's a small fire"],
}

func test_rumours() -> void:
	# nothing in the scripts gives his name away
	var name_in_text := RegEx.create_from_string("\"[^\"]*\\bMurr\\b")
	for f in _scripts("res://Scenes") + _scripts("res://Global") + _scripts("res://enemy_resources") + _scripts("res://src"):
		var file: String = f.trim_prefix("res://")
		for l in FileAccess.get_file_as_string(f).split("\n"):
			if l.strip_edges().begins_with("#") or name_in_text.search(l.replace("\\\"", "'")) == null or "$Murr" in l and not "\"Murr" in l:
				continue
			check(MAY_NAME.get(file, []).any(func(ok): return ok in l), "%s says his name: %s" % [file, l.strip_edges().left(90)])
	# who he is, at every point of the story
	new_game(8)
	for c in [[{}, "The demon"], [{"q_murr": 1}, "The demon"], [{"q_murr": 2, "murr_awake": true}, "The demon"], [{"q_murr": 99}, "Murr"],
			[{"q_murr": 99, "murr_dead": true}, "The demon"], [{"q_murr": 99, "murr_dead": true, "q_versions": 3}, "The demon"],
			[{"q_murr": 99, "murr_dead": true, "q_versions": 99}, "Murr"]]:
		for k in ["q_murr", "murr_dead", "murr_awake", "q_versions"]:
			player.flags.erase(k)
		player.flags.merge(c[0], true)
		check(quests.demon() == c[1], "%s: %s" % [c[0], quests.demon()])
		check(("Murr" in quests.place(DEN)) == (c[1] == "Murr"), "%s: %s" % [c[0], quests.place(DEN)])
		for i in [2, 99]:
			player.flags["q_hearths"] = i
			check(("Murr" in quests.objective("hearths")) == (c[1] == "Murr"), "%s: %s" % [c[0], quests.objective("hearths")])
	for i in [1, 2]:
		check(not "Murr" in quests.LIST["murr"]["steps"][i], "the journal doesn't know his name")
	# the house by the road
	start(0)
	player.flags["hanne"] = true
	listen()
	var map := await go(MAPS["H1"])
	await map._books()
	check(heard("Two pages are glued together") and heard("None of us could sleep"), "the first book is about the war")
	# the wall
	map = await go(RIVER)
	await map._look_at(2)
	check(heard("rubbed soot over it") and not heard("Nobody ever asked him") and quests.stage("murr") == 1, "the painting is dirty")
	await map._fisher()
	check(said.count("Wim: Every evening a bell rings inside that rock. There's no church in there. I looked.") == 1, "Wim hears a bell")
	await map._fisher()
	check(said.count("Wim: Every evening a bell rings inside that rock. There's no church in there. I looked.") == 1, "and says so once")
	# the cliff
	player.flags["q_storm"] = 2
	map = await go(MAPS["shore"])
	map._on_top()
	check(await until(func(): return quests.done("storm") and not map.player_body.frozen), "the storm is over")
	check(heard("The red one. He walked in front") and heard("He came out of the rock"), "Azuur dreams about him")
	await map._quill()
	check(heard("lights out, or the red one sees you"), "Quill's grandmother")
	check(not heard("Murr"), "and nobody knows his name")
	# afterwards
	said.clear()
	player.flags["q_murr"] = 99
	map = await go(RIVER)
	await map._look_at(2)
	check(heard("Murr. He looks younger here.") and heard("Nobody ever asked him"), "the soot has come off")
	said.clear()
	player.flags["murr_dead"] = true
	await map._look_at(2)
	await map._fisher()
	check(not heard("Murr") and heard("You didn't either.") and heard("No bell last night"), "when he is dead")
	# the vision in Saltmere
	for dead in [false, true]:
		said.clear()
		player.flags["murr_dead"] = dead
		map = await go(MAPS["saltmere"])
		await free_again(map)
		await map._last_evening()
		check(heard("The demon: Run." if dead else "Murr: Run."), "who knocked (%s)" % dead)
	stop()
	# the memories: Roy never knew what he was called, Wenna did
	for v in ["roy", "wenna"]:
		for f in ["q_murr", "murr_dead"]:
			player.flags[f] = 99 if f == "q_murr" else true
		sceneManager.battle_setup = {"enemies": ["murr", "murr", "murr"] if v == "roy" else ["roy_young"], "lvl": 5, "as": Enemy.by_id("roy_young" if v == "roy" else "wenna"),
				"rule": MemoryRule.of(v), "quiet": true}
		var b := BATTLE.instantiate()
		b.instant = true
		b.report_result = false
		get_tree().root.add_child(b)
		check(not "Murr" in b.log_box.get_parsed_text() + str(b.field.find_children("*", "Label", true, false).map(func(l): return l.text)), "%s remembers a demon" % v)
		b.result = "escaped"
		await b.finished
		await get_tree().process_frame
		b.free()

func _scripts(folder: String) -> Array:
	var list := []
	for f in DirAccess.get_files_at(folder):
		if f.ends_with(".gd"):
			list.append(folder + "/" + f)
	for d in DirAccess.get_directories_at(folder):
		list += _scripts(folder + "/" + d)
	return list


# --- the crack in the wall ---------------------------------------------------

func test_crack() -> void:
	# [flags, answer, where you end up, whether a bell rings]
	for c in [
			[{}, 0, RIVER, false],
			[{"q_murr": 1}, 0, GATE, true],
			[{"q_murr": 2, "bell_heard": true}, 0, GATE, false],
			[{"q_murr": 2, "bell_heard": true, "warden_down": true, "halls_open": true}, 0, DEN, false],
			[{"q_murr": 2, "bell_heard": true, "warden_down": true, "halls_open": true}, 1, GATE, false],
			[{"q_murr": 2, "bell_heard": true, "warden_down": true, "halls_open": true}, 2, RIVER, false],
			[{"q_murr": 99}, 0, DEN, false],
			[{"q_murr": 99, "murr_dead": true}, 0, DEN, false],
			[{"q_murr": 99, "murr_dead": true}, 1, GATE, false]]:
		start(0)
		player.flags.merge(c[0], true)
		var map := await go(RIVER)
		Sfx.played.clear()
		listen([c[1]] as Array[int])
		await map._to_den()
		await sec_frames(3)
		await until(func(): return not sceneManager.busy)
		stop()
		check(at(c[2]), "the crack leads to %s with %s (now %s)" % [c[2].get_file(), c[0], sceneManager.map().scene_file_path.get_file()])
		check(("bell" in Sfx.played) == c[3], "a bell only while he lives there: %s" % [c[0]])
		check(heard("This was a gate") == (c[0].has("q_murr") and not c[0].has("bell_heard")), "what it was, once: %s" % [c[0]])


# --- saves from before the halls ---------------------------------------------

func test_oldsaves() -> void:
	# somewhere in the small den it used to be, on the way to him or with everything done
	for flags in [{"q_murr": 2}, {"q_murr": 99, "q_hearths": 1}, {"q_murr": 99, "q_hearths": 1, "murr_dead": true}, {"q_murr": 99, "q_hearths": 99, "q_song": 99}]:
		for spot in [Vector2(400, 400), Vector2(230, 290), Vector2(590, 300), Vector2(400, 240), Vector2(540, 180), Vector2(420, 440), Vector2(150, 280)]:
			start(0)
			player.flags.merge(flags, true)
			player.flags["met_murr"] = true
			var map := await go(DEN, spot)
			await sec_frames(6)
			check(not map.player_body.test_move(map.player_body.global_transform, Vector2.ZERO), "%s: not inside a wall" % spot)
			check(map.bounds().has_point(map.player_body.position), "%s: on the map" % spot)
			await sec_frames(10)
			check(await free_again(map), "%s: you can walk (%s)" % [spot, flags])
			check(map._way_out() == RIVER, "there is a way out")
			check(map.awake() == (flags["q_murr"] == 99 or player.flags.get("murr_awake", false)), "he sleeps, or he knows you")
	# he died, and the game stopped before the end of it
	start()
	player.flags["murr_dead"] = true
	var m := await go(DEN)
	check(quests.done("murr") and quests.stage("hearths") == 1 and m.murr == null, "the end is put right")
	# a new start of the chapter
	for f in ["murr_awake", "met_murr", "bell_heard", "warden_down", "halls_open", "bowls_gate", "bowls_muster", "bowls_bells", "chest_halls1", "chest_halls2"]:
		player.flags[f] = true
	quests.jump(quests.CHAPTERS[2])
	await until(at.bind(RIVER))
	check(not ["murr_awake", "met_murr", "bell_heard", "warden_down", "halls_open", "bowls_gate", "bowls_muster", "bowls_bells", "chest_halls1", "chest_halls2"].any(func(f): return player.flags.has(f)), "a chapter starts clean")


# --- the rules of the fight --------------------------------------------------

func arena() -> Node:
	new_game(8)
	for i in 2:
		inv.add_monster(monSlot.create(Enemy.by_id(FRIENDS[i]), 8))
	sceneManager.battle_setup = {"enemies": ["murr"], "lvl": 8, "rule": SpeakRule.new()}
	var b := BATTLE.instantiate()
	b.instant = true
	b.report_result = false
	get_tree().root.add_child(b)
	b.foes[0].critc = 0
	return b

func test_murrrules() -> void:
	var b := arena()
	var r: SpeakRule = b.rule
	var him: Combatant = b.foes[0]
	var me: Combatant = b.party[0]
	check(r.fires == 4 and r._sign.text.count("●") == 4 and r._sign.text.count("○") == 3, "four fires, nothing said: " + r._sign.text)
	var font: Font = r._sign.get_theme_font("font")
	r.holding = true
	r._tell()
	check(font.get_string_size(r._sign.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x < 790, "the sign fits")
	r.holding = false
	# the menu
	var main := ["Attack", "Abilities", "Items", "Guard", "Escape"].map(func(t): return {"text": t, "value": t.to_lower(), "hint": ""})
	check(r.options(me, main)[0]["text"] == "Speak" and r.options(b.party[1], main).any(func(o): return o["text"] == "Smother"), "you can speak, anybody can smother")
	check(r.options(me, main).all(func(o): return o["text"].length() < 11), "all of it fits next to each other")
	# his breath, for every number of fires
	var hurt := []
	for n in 5:
		r.fires = n
		for c in b.party:
			c.max_hp = 100000
			c.hp = 100000
		me.guarding = false
		r.perform(him, {"breathe": true})
		hurt.append(100000 - me.hp)
	check(hurt[0] == 0 and hurt[1] < hurt[2] * 0.5 and hurt[2] < hurt[3] and hurt[3] < hurt[4], "more fires, more fire: %s" % [hurt])
	me.guarding = true
	me.hp = 100000
	r.perform(him, {"breathe": true})
	check(absf((100000 - me.hp) / float(hurt[4]) - 0.5) < 0.15, "guarding takes half of it")
	# he breathes in on every third turn, and then out
	r._turns = 0
	var did := []
	for i in 8:
		var a := r.own_choice(him)
		var v: Dictionary = a.get("value", {})
		did.append("in" if v.has("inhale") else "out" if v.has("breathe") else "-")
		if v.has("inhale") or v.has("breathe"):
			r.perform(him, v)
	check(did == ["-", "-", "in", "out", "-", "-", "in", "out"], "his rhythm: %s" % [did])
	# smothering, all the way down
	for n in [3, 2, 1, 0, 0]:
		r.perform(b.party[1], {"smother": true})
		check(r.fires == n, "%d fires left" % n)
	check(not r.options(me, main).any(func(o): return o["text"] == "Smother"), "nothing left to smother")
	r._turns = 2
	check(not r.own_choice(him).get("value", {}).has("inhale"), "without fires he doesn't try")
	# words
	var dmg := him.damage
	r.perform(me, {"say": "wrong1"})
	check(r.fires == 1 and him.damage > dmg, "the wrong words feed the fire")
	r.fires = 4
	r.holding = true
	r.perform(me, {"say": "bell"})
	check(r.fires == 3 and not r.holding and r.said == ["bell"], "the truth puts one out, and stops his breath")
	r.perform(me, {"say": "bell"})
	check(r.said.size() == 1, "saying it twice doesn't count twice")
	# half, and a quarter
	r.fires = 1
	him.hp = him.max_hp / 2
	r.after_turn(me)
	check(r.fires == 3, "he roars")
	r.after_turn(me)
	him.hp = him.max_hp / 5
	r.after_turn(me)
	check(r.fires == 3 and "The thing below us" in b.log_box.get_parsed_text(), "that happens once, and then he says it")
	r.perform(me, {"say": "shoe"})
	check(b.result == "" and not r.peace, "two is not enough")
	r.perform(me, {"say": "tally"})
	check(b.result == "won" and r.peace and r.peaceful and him.alive(), "three is")
	if b.is_inside_tree():
		await b.finished
	await get_tree().process_frame
	b.free()
	# whatever you keep doing, it ends
	for habit in [["waiting", {"wait": true}], ["smothering", {"smother": true}], ["shouting", {"say": "wrong0"}], ["guarding", {}]]:
		new_game(12)
		inv.add_monster(monSlot.create(Enemy.by_id(FRIENDS[0]), 12))
		var f := await fight({"enemies": ["murr"], "lvl": 8, "rule_new": true}, func(_c, _b):
			return {"type": "rule", "value": habit[1]} if not habit[1].is_empty() else {"type": "guard"})
		check(f.result == "lost", "only %s: it ends, and not well (%s)" % [habit[0], f.result])
		f.free()


# --- how hard it is ----------------------------------------------------------

## Smothers down to one fire while he holds his breath, guards when it is too late for that, and hits him the rest of the time
func careful(c: Combatant, b) -> Dictionary:
	if b.rule.holding and b.rule.fires > 1:
		if b.living(b.party).any(func(p): return p != c and p.charge > 0.5 and not p.guarding):
			return {"type": "rule", "value": {"smother": true}}
		return {"type": "guard"}
	return smart(c, b)

func test_murrfights() -> void:
	for lvl in [6, 7, 8, 9, 10, 12]:
		var line := "fighting at level %d:" % lvl
		var rates := []
		for how in [["only attack", simple], ["best moves", smart], ["careful", careful]]:
			var r := await rate(80, lvl, 2, {"enemies": ["murr"], "lvl": Areas.STORY["murr"], "rule_new": true}, how[1])
			line += "   %s %d%% (%d%% left, %.0f turns)" % [how[0], r[0], r[1], r[2]]
			rates.append(r[0])
		print(line)
		if lvl in [9, 10]:
			# most people are somewhere between these two
			var between: int = (rates[1] + rates[2]) / 2
			check(between >= 45 and between <= 88, "at level %d you need to know what you are doing (%d%%)" % [lvl, between])
			check(rates[2] > rates[1], "minding the fires helps at level %d" % lvl)
	for lvl in [5, 8, 12, 18]:
		var won := 0
		for i in 60:
			new_game(lvl)
			inv.add_monster(monSlot.create(Enemy.by_id("wolfearth_evo1"), lvl))
			var todo := ["bell", "shoe", "tally"]
			var r := await fight({"enemies": ["murr"], "lvl": clampi(lvl, 5, 18), "rule_new": true}, func(c, _b):
				if c.is_hero and not todo.is_empty():
					return {"type": "rule", "value": {"say": todo.pop_front()}}
				return {"type": "rule", "value": {"wait": true}})
			won += int(r.result == "won" and r.rule.peace)
			r.free()
		print("talking at level %d: %d of 60" % [lvl, won])
		check(won >= 56, "talking nearly always works at level %d" % lvl)

func fight(setup: Dictionary, choose := smart) -> Node:
	setup = setup.duplicate()
	if setup.has("rule_new"):
		setup["rule"] = SpeakRule.new()
	return await super(setup, choose)
