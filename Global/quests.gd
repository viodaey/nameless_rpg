extends Node
## The quests of the painted river. How far each one is, is kept in player.flags,
## so it is saved with everything else. The story behind them is in docs/lore.md.

const DONE := 99
const LIST := {
	"storm": {"title": "Weather Permitting", "steps": {
		1: "Walk with Azuur to his old guard post, on top of the cliff. The storm strikes whenever he comes near. Keep out of the circles.",
		2: "Azuur waits in the meadow, halfway up the cliff. Go on to the top with him.",
		99: "It wasn't a punishment. His storm hound was still waiting for him. The sky people knew when the war would come, and told nobody."}},
	"murr": {"title": "Nobody Asked Him", "steps": {
		1: "There are tufts of dark red hair under the painting of the demon. They lead to the crack at the start of the wall.",
		2: "Look around in the demon's den before you talk to him. Then find the right words.",
		99: "His name is Murr. He burned fifty-seven towns, stopped before the next one, and was shot in the middle of a song."}},
	"bones": {"title": "Whose Bones", "steps": {
		1: "Roy's skull wants the rest of him back. He is buried in the graveyard near the crypt, under a stone with two hollows.",
		2: "Someone else's bones are mixed in with Roy's. Sort them out at the painting of the two dead.",
		99: "Roy, the hero of the war, had a badge from a choir. He doesn't want to talk about it."}},
	"versions": {"title": "Three Versions of the Same Fight", "steps": {
		1: "Look at the painting of the three friends, with Roy's skull. He remembers it well. He says.",
		2: "Look again. Wenna's arrow remembers it differently.",
		3: "One friend is left. Look at the painting for the last time.",
		4: "Somebody rowed Roy across the water. Talk to the hooded figure at the dock.",
		99: "Three peoples had a song that could end the war. Roy broke it with one arrow, and Joris rowed him there."}},
	"song": {"title": "The Wrong Note", "steps": {
		1: "Learn the three parts of the song: the sky's from Azuur on top of the cliff, the mountain's from the bell in Murr's den, and the towns' from Roy, at the painting of the two dead.",
		2: "One note in the painted song is wrong. Find it, at the painting of the lute.",
		3: "The shrine by the river is open. Go down, and play.",
		4: "Joris is waiting where the paintings stop.",
		99: "The song is finished. What lies below the world is quiet, and so are the wolves."}},
	"hearths": {"title": "No Wood Needed", "steps": {
		1: "Take a boat to Saltmere, the last town that Murr burned. Put out the three hearths there. Come closer when they are quiet, never when they call.",
		2: "The girl in the last fire lost a shoe. You have seen it before, in Murr's den.",
		3: "Take Tilly's shoe home. There is a doorpost with names on it in Saltmere, close to the beach.",
		99: "Murr knocked before he burned Saltmere, and a girl called Tilly got away. Her brother Roy was out on the water, and never knew."}},
	"hanne": {"title": "Back for Supper", "steps": {
		1: "Hanne, from the house by the road, went to draw an orc and hasn't come back. Look for her in the middle of the pixies' forest, west of where the orcs were.",
		2: "Hanne has gone home. She wants to show you a book. Her house is by the road, in the valley.",
		99: "Hanne is safe, and so is her drawing. She taught you how to ask a monster to come along."}},
	"morning": {"title": "Morning Song", "steps": {
		1: "The little pixie in the forest has lost the morning song. Three flowers each know a piece: in the west, in the south, and near where the orcs were. Then go back to her.",
		99: "She knows it again. When she sings, everything grows, and somewhere far away something gets a little greyer."}},
	"bedtime": {"title": "Past Bedtime", "steps": {
		1: "Grandfather Ent can't sleep. Light all five mushrooms in the ring, in the deep forest. Each one also switches the two next to it.",
		2: "He is asleep. Tell Bartel, at the mushroom house.",
		99: "The deep forest has seen its first autumn leaf in three hundred years."}},
	"order": {"title": "In Order of Arrival", "steps": {
		1: "Light the candles on the three graves in the crypt, in the order in which the dead arrived. It says on the slabs who was first.",
		2: "It is quiet. Tell Obe, near the entrance of the crypt.",
		99: "The dead in the crypt have agreed on who was here first."}},
	"orchard": {"title": "The Last Orchard", "steps": {
		1: "Get the water from the spring to the oldest tree in the dead lands. All three gates have to be open, and every lever moves more than one.",
		2: "There are leaves on the trees. Tell Grakk, at the orcs' camp.",
		99: "Something grows in the dead lands again. It didn't take a crystal, only water."}},
	"toll": {"title": "The Toll", "steps": {
		1: "Wim dropped the ferryman's slate. Three pieces lie along the river: close by, past the round floor on the lower bank, and at the end of the wall.",
		2: "Take the three pieces back to Wim, by the old landing.",
		99: "On the last night one more person was rowed across, and paid triple. The ferryman has scratched out his own name."}},
	"minutes": {"title": "The Minutes", "steps": {
		1: "Catch the three pages that blew away on the far shore: two in the meadow, one on the level above. They fly up twice, and then they are tired.",
		2: "Take the pages back to Quill.",
		99: "The sky people voted on warning the ground. Eleven against four. Then they talked about a leak."}},
}

## The song. Every number is a key: 0 up, 1 left, 2 down, 3 right
const SONG: Array[int] = [1, 3, 0, 3,  2, 1, 2, 3,  0, 3, 2, 1]
## Where the painting is wrong, and what it says there
const WRONG_AT := 6
const WRONG_NOTE := 0

const CHAPTERS := [
	{"title": "The boat ride", "lvl": 3, "ride": false},
	{"title": "1  Weather Permitting", "lvl": 5, "scene": "shore"},
	{"title": "2  Nobody Asked Him", "lvl": 7, "scene": "river", "done": ["storm"]},
	{"title": "3  Whose Bones", "lvl": 17, "scene": "roy", "done": ["storm", "murr"]},
	{"title": "4  Three Versions of the Same Fight", "lvl": 18, "scene": "river", "done": ["storm", "murr", "bones"]},
	{"title": "5  The Wrong Note", "lvl": 19, "scene": "dock", "done": ["storm", "murr", "bones", "versions"]},
	{"title": "+  No Wood Needed (Saltmere)", "lvl": 8, "scene": "saltmere", "done": ["storm", "murr"]},
	{"title": "+  Deep forest", "lvl": 10, "scene": "Forest2", "done": ["storm", "murr"]},
	{"title": "+  Dead lands", "lvl": 18, "scene": "Deadland", "done": ["storm", "murr"]},
]
const SCENES := {
	"river": "res://Scenes/Story/river.tscn",
	"shore": "res://Scenes/Story/shore.tscn",
	"den": "res://Scenes/Story/den.tscn",
	"crater": "res://Scenes/Story/crater.tscn",
	"below": "res://Scenes/Story/below.tscn",
	"Forest2": "res://Scenes/Forest2/Forest2.tscn",
	"Deadland": "res://Scenes/Deadland/Deadland.tscn",
	"saltmere": "res://Scenes/Story/saltmere.tscn",
	"roy": "res://Scenes/Cave/cave_00b.tscn",
	"dock": "res://Scenes/Overworld/overworld.tscn",
}


const PLACES := {
	"overworld": "The valley", "H1": "The house by the road", "Forest": "The pixies' forest", "Forest2": "The deep forest",
	"cave_001": "The crypt", "cave_00b": "Roy's hall", "Deadland": "The dead lands", "river": "The painted river",
	"shore": "The far shore", "den": "Murr's den", "crater": "The mountain, long ago", "below": "Below the world", "saltmere": "Saltmere",
}

func place(scene: String) -> String:
	return PLACES.get(scene.get_file().get_basename(), "Somewhere")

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
		return "You woke up beside a fire that you didn't light. Somebody is calling, further along the path."
	if p["overworld"] < 4:
		return "You saved a hooded figure from the wolves. They are waiting for you at the dock, in the northwest, where the river meets the mountains."
	if p["forest"] < 3:
		return "The wolves have gone mad, and there are orcs in the forest. The pixies there need help. The forest is in the southwest, over the bridge."
	if not player.can_capture():
		return "The orcs are gone. The pixies say that Hanne, from the house by the road, is stuck in the middle of their forest, between two wolves. She can teach you something."
	if p["crypt"] == 0 and not player.flags.get("ride", false):
		return "The forest is safe. Tell the hooded figure at the dock about it."
	if p["crypt"] == 0:
		return "You have seen the paintings of the great war. Something in the crypt is getting up again. Talk to %s at the dock." % ferryman()
	if p["crypt"] == 1:
		return "Something calls the dead out of their graves. Go down into the crypt, in the north. Around level 16, and in company."
	if done("song"):
		return "The song is finished, and nothing calls any more. The world is yours to walk around in."
	if not player.flags.get("ride", false):
		return "Roy the Terrible is beaten, but he wasn't the one who called. The hooded figure at the dock wants to show you something."
	for id in ["storm", "murr", "bones", "versions", "song"]:
		if not done(id):
			return "Roy the Terrible is beaten, but he wasn't the one who called. The answer is on the painted wall behind the waterfall." + (" Next: %s." % LIST[id]["title"] if active(id) else "")
	return ""

func objective(id: String) -> String:
	if id == "murr" and done(id) and player.flags.get("murr_dead", false):
		return "Nobody asked him in time. He burned fifty-seven towns, and there was no mark for a fifty-eighth. You never found out why."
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
		var xp := roundi(calc.xp_needed(player.lvl) * 0.4)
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
	for id in LIST:
		player.flags.erase("q_" + id)
	for f in ["murr_dead", "song_0", "song_1", "song_2", "relic", "chest_river", "wall_picture", "clue_bell", "clue_shoe",
			"clue_tally", "storm_talk", "storm_fight", "bones_wrong", "below_seen", "pup_stays", "digging", "arriving", "crystal_truth", "deadland_seen",
			"hearth_0", "hearth_1", "hearth_2", "hearth_lesson", "saltmere_seen", "roy_home", "murr_shoe",
			"maud", "maud_tilly", "chimneys", "chimney_down",
			"ring", "levers", "bear_chest", "morning_0", "morning_1", "morning_2", "shard_0", "shard_1", "shard_2", "drowned_down",
			"page_0", "page_1", "page_2", "minutes_read", "forest_told"]:
		player.flags.erase(f)
	player.know_all()
	while player.lvl < c["lvl"]:
		player.gain_xp(calc.xp_needed(player.lvl))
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
