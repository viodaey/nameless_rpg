extends Node
## The quests of the painted river. How far each one is, is kept in player.flags,
## so it is saved with everything else. The story behind them is in docs/lore.md.

const DONE := 99
const LIST := {
	"storm": {"title": "Weather Permitting", "steps": {
		1: "Walk with Azuur to his old guard post on top of the cliff. Stay out of the circles on the ground.",
		2: "Azuur is waiting in the meadow, halfway up the cliff.",
		99: "It wasn't a punishment. His storm hound had been waiting for him all this time."}},
	"murr": {"title": "Nobody Asked Him", "steps": {
		1: "Something with red hair went into the rock at the start of the wall.",
		2: "There are halls behind the crack. Something lives at the end of them.",
		99: "His name is Murr. He changed sides. He has an old scar, and doesn't talk about it."}},
	"bones": {"title": "Whose Bones", "steps": {
		1: "Roy's skull wants the rest of his bones. They are in the graveyard near the crypt, under a stone with two hollows.",
		2: "These are the bones of two people. Sort them at the painting of the two dead.",
		99: "Roy has his bones back, and a badge from a choir. He doesn't want to talk about it."}},
	"versions": {"title": "Three Versions of the Same Fight", "steps": {
		1: "Roy says he remembers that night. Look at the painting of the three friends.",
		2: "Look at the painting again. There is an arrow next to the girl.",
		3: "There is a third friend in the painting.",
		4: "Somebody rowed Roy across the water. Talk to the hooded figure at the dock.",
		99: "Roy shot Murr during the song. Joris rowed him there."}},
	"song": {"title": "The Wrong Note", "steps": {
		1: "Learn the three parts of the song: from Azuur on top of the cliff, from the bell in Murr's den, and from Roy at the painting of the two dead.",
		2: "The painted song is different from what you learned. Look at the painting of the lute.",
		3: "The shrine by the river is open. Go down when you are ready. Friends you have helped before may want to come: ask them first.",
		4: "Joris is waiting where the paintings stop.",
		99: "The song is finished. The wolves are quiet."}},
	"hearths": {"title": "No Wood Needed", "steps": {
		1: "Something is still burning in Saltmere. Take a boat there and put out the three hearths. Don't come close while they call.",
		2: "The girl in the last fire lost a shoe. You have seen it before, in Murr's den.",
		3: "Take Tilly's shoe home. There is a doorpost with names on it, close to the beach of Saltmere.",
		99: "Murr knocked, and Tilly got away. Her brother Roy never knew."}},
	"town": {"title": "There Is Soup", "steps": {
		1: "Tove lives in the burnt town, south of the road. When the world gets safer, more people may come. Have a look now and then.",
		2: "The town has a bell, but no name. The board by the road is still empty.",
		99: "People live in the burnt town again. It has a name, and one of the doors is yours."}},
	"lamp": {"title": "The Light Left On", "steps": {
		1: "When the bell rang, something long came down out of the clouds, on the cliff of the far shore. Azuur has his post there.",
		2: "You have reached the last city. Everything is swept, and nobody is there. The lamp is in the tower at the north end.",
		3: "The weathercock in the east of the city keeps the clouds shut, so nobody can see the lamp from below. It runs on a spring.",
		99: "The clouds are open. Ivo's daughter was late, but she had a grandson, and there was a plate."}},
	"hanne": {"title": "Back for Supper", "steps": {
		1: "The pixies saw an old woman in the middle of their forest, with wolves around her.",
		2: "Hanne is back home, in the house by the road. She has a book to show you.",
		99: "Hanne is safe. You have a copy of her monster book."}},
	"morning": {"title": "Morning Song", "steps": {
		1: "The little pixie has forgotten the morning song. Three flowers each hum a piece of it: in the west, in the south, and near where the orcs were.",
		99: "The little pixie knows the song again. When you sang it together, you felt cold for a moment."}},
	"bedtime": {"title": "Past Bedtime", "steps": {
		1: "Grandfather Ent won't sleep. Make all five mushrooms in the ring glow. Touching one also changes the two next to it.",
		2: "He is asleep. Tell Bartel, at the mushroom house.",
		99: "Grandfather Ent is asleep. His leaves turned orange. Nobody in the deep forest had ever seen that."}},
	"order": {"title": "In Order of Arrival", "steps": {
		1: "Light the candles on the three graves in the crypt. Whoever died first comes first. Read the stones.",
		2: "It is quiet. Tell Obe, near the entrance of the crypt.",
		99: "The dead in the crypt are quiet again."}},
	"orchard": {"title": "The Last Orchard", "steps": {
		1: "Bring water from the spring to the oldest tree in the dead lands. Open all three gates. Every lever moves more than one.",
		2: "The old tree has leaves again. Tell Grakk, at the orcs' camp.",
		99: "Something grows in the dead lands again, without the crystal."}},
	"toll": {"title": "The Toll", "steps": {
		1: "Wim dropped an old slate, and it broke. Look for the three pieces on the bank, all the way to the end of the wall.",
		2: "Take the three pieces back to Wim, by the old landing.",
		99: "On the last night of the war one more person was rowed across, and paid triple. The ferryman scratched out his own name."}},
	"minutes": {"title": "The Minutes", "steps": {
		1: "Catch the three pages that blew away on the far shore. They fly up twice before they get tired.",
		2: "Take the pages back to Quill.",
		99: "The sky people knew what was coming. They voted, and told nobody."}},
}

## The song. Every number is a key: 0 up, 1 left, 2 down, 3 right
const SONG: Array[int] = [1, 3, 0, 3,  2, 1, 2, 3,  0, 3, 2, 1]
## Where the painting is wrong, and what it says there
const WRONG_AT := 6
const WRONG_NOTE := 0

const CHAPTERS := [
	{"title": "The boat ride", "lvl": 3, "ride": false},
	{"title": "1  Weather Permitting", "lvl": 7, "scene": "shore"},
	{"title": "2  Nobody Asked Him", "lvl": 9, "scene": "river", "done": ["storm"]},
	{"title": "3  Whose Bones", "lvl": 15, "scene": "roy", "done": ["storm", "murr"]},
	{"title": "4  Three Versions of the Same Fight", "lvl": 16, "scene": "river", "done": ["storm", "murr", "bones"]},
	{"title": "5  The Wrong Note", "lvl": 17, "scene": "dock", "done": ["storm", "murr", "bones", "versions"]},
	{"title": "    The last evening", "lvl": 17, "scene": "river", "tonight": true, "done": ["storm", "murr", "bones", "versions", "morning", "minutes"]},
	{"title": "+  No Wood Needed (Saltmere)", "lvl": 12, "scene": "saltmere", "done": ["storm", "murr"]},
	{"title": "+  Deep forest", "lvl": 11, "scene": "Forest2", "done": ["storm", "murr"]},
	{"title": "+  Dead lands", "lvl": 16, "scene": "Deadland", "done": ["storm", "murr"]},
]
const SCENES := {
	"river": "res://Scenes/Story/river.tscn",
	"shore": "res://Scenes/Story/shore.tscn",
	"gate": "res://Scenes/Story/gate.tscn",
	"muster": "res://Scenes/Story/muster.tscn",
	"bells": "res://Scenes/Story/bells.tscn",
	"den": "res://Scenes/Story/den.tscn",
	"crater": "res://Scenes/Story/crater.tscn",
	"skyfall": "res://Scenes/Story/skyfall.tscn",
	"undertown": "res://Scenes/Story/undertown.tscn",
	"below": "res://Scenes/Story/below.tscn",
	"Forest2": "res://Scenes/Forest2/Forest2.tscn",
	"Deadland": "res://Scenes/Deadland/Deadland.tscn",
	"saltmere": "res://Scenes/Story/saltmere.tscn",
	"roy": "res://Scenes/Cave/cave_00b.tscn",
	"dock": "res://Scenes/Overworld/overworld.tscn",
	"town": "res://Scenes/Story/town.tscn",
	"skyway": "res://Scenes/Story/skyway.tscn", "lastcity": "res://Scenes/Story/lastcity.tscn",
}


const PLACES := {
	"overworld": "The valley", "H1": "The house by the road", "Forest": "The pixies' forest", "Forest2": "The deep forest",
	"cave_001": "The crypt", "crypt_a": "The candle rooms", "crypt_b": "The candle rooms", "cave_00b": "Roy's hall", "Deadland": "The dead lands", "river": "The painted river",
	"shore": "The far shore", "den": "The end of the halls", "crater": "The mountain, long ago", "below": "Below the world", "skyfall": "The fallen city", "undertown": "The town below", "saltmere": "Saltmere",
	"town": "The burnt town", "skyway": "Above the clouds", "lastcity": "The last city", "gate": "The hollow mountain", "muster": "The hall of spears", "bells": "The singing hall",
}

func place(scene: String) -> String:
	var id := scene.get_file().get_basename()
	if id == "den" and demon() == "Murr":
		return "Murr's den"
	if id == "town":
		# not over there: a script that is always loaded can't ask for a map
		var many := ["tove", "rafe", "kite", "obe", "urga", "bell"].filter(func(w): return player.flags.get("town_" + w, false)).size()
		return player.flags.get("town_name", "The burnt town" if many < 3 else "The town without a name")
	return PLACES.get(id, "Somewhere")

## The demon only has a name once he has told it to you, or somebody who was there has
func demon(start := true) -> String:
	if done("versions") or (done("murr") and not player.flags.get("murr_dead", false)):
		return "Murr"
	return "The demon" if start else "the demon"

func stage(id: String) -> int:
	return int(player.flags.get("q_" + id, 0))

func done(id: String) -> bool:
	return stage(id) == DONE

func active(id: String) -> bool:
	return stage(id) > 0 and not done(id)

## The big story in one or two sentences, and what to do next
func main_objective() -> String:
	var p := player.scene_progression
	if p["overworld"] < 2:
		return "You woke up beside a campfire. Follow the path."
	if p["overworld"] < 4:
		return "You saved a hooded figure from the wolves. They live at the dock, in the northwest, where the river comes down from the mountains."
	if p["forest"] < 3:
		return "At night there is shouting in the forest. It is in the southwest, over the bridge."
	if not player.can_capture():
		return "The orcs are gone. The pixies saw an old woman in the middle of the forest, with wolves around her."
	if p["crypt"] == 0 and not player.flags.get("ride", false):
		return "The forest is safe. Go back to the hooded figure at the dock."
	if p["crypt"] < 2:
		# the shore and the halls are easier than the crypt, so they come first
		if not done("storm"):
			return "You have seen the paintings of the great war. On the far shore, at the end of the river, somebody shouted at you from the beach."
		if not done("murr"):
			if stage("murr") > 0:
				return "Something with red hair went into the rock behind the waterfall. There is a crack at the start of the painted wall."
			return "Azuur has his guard post back. Take another look at the paintings behind the waterfall, the one with the red demon first."
		if p["crypt"] == 0:
			return "There is trouble at the crypt. Talk to %s at the dock." % ferryman()
		return "The dead are walking in the crypt, in the north. Don't go down there alone."
	if done("song"):
		if int(player.flags.get("feast", 0)) == 1:
			return "The song is finished. Everybody is waiting for you at the campfire."
		if done("lamp"):
			return "The song is finished, and the last city has been found. Everybody who was missing has been counted."
		if stage("lamp") > 0:
			return objective("lamp")
		return "The song is finished. Far up, above the clouds, there is a light that isn't a star." + (" The bell in the town might reach it." if player.flags.get("town_bell", false) else "")
	if not player.flags.get("ride", false):
		return "Roy the Terrible is beaten. He said that something was calling him. Talk to the hooded figure at the dock."
	for id in ["storm", "murr", "bones", "versions", "song"]:
		if not done(id):
			return _road(id) + (" Next: %s." % LIST[id]["title"] if active(id) else "")
	return ""

## Where the big story is after Roy
func _road(id: String) -> String:
	match id:
		"storm": return "Roy the Terrible is beaten. He said that something was calling him. Somebody on the far shore may know more."
		"murr": return "Roy the Terrible is beaten. He said that something was calling him. Look at the painting of the red demon, behind the waterfall."
		"bones": return "Roy the Terrible is beaten, but his skull still talks. He said that something was calling him."
		"versions": return "Roy has his bones back. He says he was there, on the last night of the war. The painting of the three friends shows it."
	if stage("song") == 3:
		return "This is the last evening. Everything walks towards the mountain. The others wait for you below the shrine."
	return "%s told you everything. The song that should have locked something away was never finished." % ferryman()

func objective(id: String) -> String:
	if id == "murr" and done(id) and player.flags.get("murr_dead", false):
		return "The demon is dead. After the last mark on his wall there was one empty spot. You never found out why."
	if id == "hearths" and demon() != "Murr":
		if stage(id) == 2:
			return "The girl in the last fire lost a shoe. You have seen it before, at the end of the halls."
		if done(id):
			return "The demon knocked, and Tilly got away. Her brother Roy never knew."
	if id == "hanne" and stage(id) == 1 and player.flags.get("hanne_note", false):
		var saw := " The pixies saw an old woman in the middle of it, with wolves around her." if player.scene_progression["forest"] >= 3 else ""
		return "Hanne, from the house by the road, went to the forest to draw. She hasn't come back." + saw
	return LIST[id]["steps"].get(stage(id), "")

func advance(id: String, to: int) -> void:
	var before := stage(id)
	if to <= before:
		return
	player.flags["q_" + id] = to
	player.autosave_soon()
	if sceneManager.map() and not sceneManager.in_battle():
		sceneManager.map().refresh_music()
	if before == 0 and to != DONE:
		Sfx.play("jingle_new")
		dialog.toast("New in your journal: %s" % LIST[id]["title"])
	elif to == DONE:
		Sfx.play("jingle_done")
		var xp := roundi(calc.xp_needed(player.lvl) * 0.3)
		dialog.toast("Done: %s  (+%d xp)" % [LIST[id]["title"], xp])
		if player.gain_xp(xp) > 0:
			dialog.toast("You reached level %d" % player.lvl)
	else:
		dialog.toast("Journal updated")

func finish(id: String) -> void:
	advance(id, DONE)

## What to call the hooded figure
func ferryman() -> String:
	return "Joris" if done("versions") else "Hooded Figure"

func heard(part: int) -> bool:
	return player.flags.get("song_%d" % part, false)

## For testing: puts the story at the start of a chapter
func jump(c: Dictionary) -> void:
	player.keep_autosave = true
	if player.flags.get("glaive", false):
		player.damage -= Glaive.DAMAGE
	for id in LIST:
		player.flags.erase("q_" + id)
	for f in ["murr_dead", "song_0", "song_1", "song_2", "relic", "chest_river", "wall_picture", "clue_bell", "clue_shoe",
			"clue_tally", "met_murr", "murr_awake", "bowls_gate", "bowls_muster", "bowls_bells", "warden_down", "halls_open",
			"chest_halls1", "chest_halls2", "muster.tscn/chest_halls1", "bells.tscn/chest_halls2", "bell_heard", "wim_bell", "wim_quiet", "storm_talk", "storm_fight", "bones_wrong", "below_seen", "below_met", "sky_seen", "sky_bells", "sky_flock", "town_seen", "voices", "tonight_seen", "feast", "comes_pixie", "comes_quill", "comes_gnome", "comes_grakk", "comes_maud", "hanne_tonight", "pup_stays", "digging", "arriving", "crystal_truth", "deadland_seen", "pixie_rows", "pixie_sang", "pixie_heard", "pixie_stone", "orcs_met", "white_trees",
			"hearth_0", "hearth_1", "hearth_2", "hearth_lesson", "saltmere_seen", "roy_home", "murr_shoe",
			"maud", "maud_tilly", "chimneys", "chimney_down",
			"town_tove", "town_rafe", "town_kite", "town_obe", "town_urga", "town_bell", "town_name", "town_grew", "soup", "urga_met", "own_door", "bell_new", "lamp_answers", "skyway_seen", "cock_down", "ivo_supper", "azuur_chain", "azuur_lamp",
			"ring", "levers", "bear_chest", "morning_0", "morning_1", "morning_2", "shard_0", "shard_1", "shard_2", "drowned_down",
			"page_0", "page_1", "page_2", "minutes_read", "forest_told",
			"joris_paid", "murr_patch", "murr_door", "tove_patch", "maud_patch", "chimney_seen", "banner_broken", "glaive"]:
		player.flags.erase(f)
	player.know_all()
	while player.lvl < c["lvl"]:
		player.gain_xp(calc.xp_needed(player.lvl))
	# whoever fights beside you comes along, and grows up on the way
	for m in inv.party():
		while m.lvl < c["lvl"]:
			m.gain_xp(calc.xp_needed(m.lvl))
		while m.can_evolve():
			m.evolve()
	player.full_heal()
	player.scene_progression["overworld"] = 4
	player.flags["intro"] = true
	player.flags["ride"] = c.get("ride", true)
	if not player.flags["ride"]:
		player.flags["ride_now"] = true
	for id in c.get("done", []):
		player.flags["q_" + id] = DONE
	if "versions" in c.get("done", []):
		player.flags["q_song"] = 1
	if c.get("tonight", false):
		player.flags["q_song"] = 3
		for i in 3:
			player.flags["song_%d" % i] = true
	if "murr" in c.get("done", []):
		player.learn("keepWarm_1")
		player.flags["q_hearths"] = 1
		player.scene_progression["forest"] = 3
		player.scene_progression["crypt"] = 2
	if inv.itemInventory.monsterlist.is_empty():
		inv.add_monster(monSlot.create(Enemy.by_id("PixieWater"), c["lvl"]))
		inv.add_monster(monSlot.create(Enemy.by_id("wolffire_evo1"), c["lvl"]))
	match c.get("scene", "river"):
		"dock": sceneManager.goto_scene(SCENES["dock"], Vector2(170, 300))
		"roy": sceneManager.goto_scene(SCENES["roy"])
		var s: sceneManager.goto_scene(SCENES[s])
