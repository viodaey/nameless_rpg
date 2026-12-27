extends Node
## The quests of the painted river. How far each one is, is kept in player.flags,
## so it is saved with everything else. The story behind them is in docs/lore.md.

const DONE := 99
const LIST := {
	"storm": {"title": "Weather Permitting", "steps": {
		1: "Walk with Azuur to the top of the cliff on the far shore. Keep out of the circles: that is where the lightning hits.",
		2: "Azuur waits in the meadow, halfway up the cliff. Go on to the top with him.",
		99: "The curse over Azuur's head was a lost wolf pup. It is less lost now."}},
	"murr": {"title": "Nobody Asked Him", "steps": {
		1: "There are tufts of dark red hair under the painting of the demon. They lead to the crack at the start of the wall.",
		2: "Look around in the demon's den before you talk to him. Then find the right words.",
		99: "His name is Murr."}},
	"bones": {"title": "Whose Bones", "steps": {
		1: "Roy's skull wants the rest of him back. He is buried in the graveyard near the crypt, under a stone with two hollows.",
		2: "Someone else's bones are mixed in with Roy's. Sort them out at the painting of the two dead.",
		99: "Roy and Wenna share a grave again, and this time it was decided on."}},
	"versions": {"title": "Three Versions of the Same Fight", "steps": {
		1: "Look at the painting of the three friends, with Roy's skull. He remembers it well. He says.",
		2: "Look again. Wenna's arrow remembers it differently.",
		3: "One friend is left. Look at the painting for the last time.",
		4: "Somebody rowed Roy across the water. Talk to the hooded figure at the dock.",
		99: "Joris rowed him over, for three coins. He has said it out loud now."}},
	"song": {"title": "The Wrong Note", "steps": {
		1: "Learn the three parts of the lullaby: from Azuur on top of the cliff, from the bell in Murr's den, and from Roy, at the painting of the two dead.",
		2: "One note in the painted song is wrong. Find it, at the painting of the lute.",
		3: "The shrine by the river is open. Go down, and play.",
		4: "Joris is waiting where the paintings stop.",
		99: "The world sleeps soundly, and so do the wolves."}},
}

## The lullaby. Every number is a key: 0 up, 1 left, 2 down, 3 right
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
]
const SCENES := {
	"river": "res://Scenes/Story/river.tscn",
	"shore": "res://Scenes/Story/shore.tscn",
	"den": "res://Scenes/Story/den.tscn",
	"crater": "res://Scenes/Story/crater.tscn",
	"below": "res://Scenes/Story/below.tscn",
	"roy": "res://Scenes/Cave/cave_00b.tscn",
	"dock": "res://Scenes/Overworld/overworld.tscn",
}


func stage(id: String) -> int:
	return int(player.flags.get("q_" + id, 0))

func done(id: String) -> bool:
	return stage(id) == DONE

func active(id: String) -> bool:
	return stage(id) > 0 and not done(id)

func objective(id: String) -> String:
	return LIST[id]["steps"].get(stage(id), "")

func advance(id: String, to: int) -> void:
	var before := stage(id)
	if to <= before:
		return
	player.flags["q_" + id] = to
	if before == 0 and to != DONE:
		dialog.toast("New in your journal: %s" % LIST[id]["title"])
	elif to == DONE:
		dialog.toast("Done: %s" % LIST[id]["title"])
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
	for id in LIST:
		player.flags.erase("q_" + id)
	for f in ["murr_dead", "song_0", "song_1", "song_2", "relic", "chest_river", "wall_picture", "clue_bell", "clue_shoe",
			"clue_tally", "storm_talk", "storm_fight", "bones_wrong", "below_seen", "pup_stays", "digging", "arriving"]:
		player.flags.erase(f)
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
		player.scene_progression["forest"] = 3
		player.scene_progression["crypt"] = 2
	if inv.itemInventory.monsterlist.is_empty():
		inv.add_monster(monSlot.create(Enemy.by_id("PixieWater"), c["lvl"]))
		inv.add_monster(monSlot.create(Enemy.by_id("wolffire_evo1"), c["lvl"]))
	match c.get("scene", "river"):
		"dock": sceneManager.goto_scene(SCENES["dock"], Vector2(170, 300))
		"roy": sceneManager.goto_scene(SCENES["roy"])
		var s: sceneManager.goto_scene(SCENES[s])
