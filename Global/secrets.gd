class_name Secrets
## Monsters that only show themselves to whoever has worked out a riddle. One in every area that didn't have a secret yet
## (the painted river has the singing chest, Saltmere has the chimneys). Each knows a move that its kind never learns.
## Somebody wrote the riddle down close by. Whoever beats one instead of catching it can always try again.
## In player.flags: "read_x" the riddle is in the journal, "found_x" it travels with you, "told_x" Hanne has heard about it.

const LIST := {
	"valley": {"who": "wolfearth_evo1", "knows": "tailwind_1", "lvl": 4, "name": "The old wolf",
		"riddle": "\"The old wolf walks home with the sun. It stops at every signpost.\"",
		"comes": ["Behind the signpost sits a grey wolf. It looks as if it had been waiting for somebody."],
		"hanne": "An old wolf that stops at the signposts? My gran used to talk about one. It can't be the same one. ...Can it?"},
	"lamp": {"who": "res_battle_spider", "knows": "darkBolt_1", "lvl": 5, "name": "The seventh lamp",
		"riddle": "\"Twelve lamps, counted from here. The seventh one has a lodger. She can't stand the light.\"",
		"comes": ["The lamp goes out. Something with eight legs climbs down the post."],
		"hanne": "In a lamp post! And you put out the light, so she could sleep? That was kind of you."},
	"shore": {"who": "wolfelec_evo1", "knows": "gale_1", "lvl": 8, "name": "The one on the cliff",
		"riddle": "\"It doesn't talk to anything that walks. Bring somebody who belongs to the wind.\"",
		"comes": ["%s runs ahead. The hair on your arms stands up, and then there are two of them."],
		"hanne": "So it only came out for one of its own friends. I know people like that."},
	"seat": {"who": "Shadowwraith", "knows": "frostbite_1", "lvl": 9, "name": "The swept seat",
		"riddle": "\"Keep the swept seat in the singing hall free. He only comes when it is dark.\"",
		"comes": ["It is dark. The seat isn't empty any more."],
		"hanne": "It just sat there and listened? To what? ...No, don't tell me. I have to sleep here."},
	"stone": {"who": "Ent", "knows": "overgrow_1", "lvl": 10, "name": "Sit still",
		"riddle": "\"Sit down here and don't move. It counts to ten, and then it thinks that you are a stone.\"",
		"comes": ["The tree next to you bends down to see what kind of stone you are."],
		"hanne": "I once drew a tree for a whole afternoon. When I looked up, it was gone. Now I know why."},
	"mistress": {"who": "cantor", "knows": "lullaby_1", "lvl": 12, "name": "The choir mistress",
		"riddle": "\"Here lies the choir mistress. She only sings for those who are more than half dead.\"",
		"comes": ["You can hardly stand. Somebody begins to hum, right behind you."],
		"hanne": "You let yourself get hurt that badly, for a song? Sit down. Eat something."},
	"apple": {"who": "DeadEnt", "knows": "undertow_1", "lvl": 17, "name": "One apple",
		"riddle": "\"We left an apple on this stump every morning, for the tree that walks.\"",
		"comes": ["You put the apple on the stump. After a while a dead tree comes, and picks it up very carefully."],
		"hanne": "Three hundred years without an apple. I'd have come too."},
}
## How many Hanne has to hear about, for the move and for the last present
const WHISTLE := 4


static func found(id: String) -> bool:
	return player.flags.get("found_" + id, false)

static func count() -> int:
	return LIST.keys().filter(found).size()

static func known(id: String) -> bool:
	return player.flags.get("read_" + id, false)

## Shows the riddle, and puts it in the journal
static func read(id: String) -> void:
	await dialog.say("", LIST[id]["riddle"])
	if not known(id):
		player.flags["read_" + id] = true
		dialog.toast("Written down in your journal")

## Still out there. On the last evening they have somewhere else to be
static func around(id: String) -> bool:
	return not found(id) and not Tonight.now()

## It shows itself. "who" takes the place of the %s in the text
static func meet(map: StoryMap, id: String, at: Vector2, who := "") -> void:
	var s: Dictionary = LIST[id]
	map.freeze()
	var it := map.actor(s["who"], at, map.player_body.position.x > at.x, false)
	Sfx.play("notice")
	for l in s["comes"]:
		await dialog.say("", l % who if "%s" in l else l)
	if not player.can_capture():
		await dialog.say("", "It looks at you for a while, and then it walks off.")
		it.queue_free()
		map.release()
		return
	map.release()
	var after := func():
		await map.arrived()
		it.queue_free()
		if found(id):
			dialog.toast("Hanne will want to hear about this one")
		else:
			dialog.toast("It is gone. It may come back if you do the same again")
	map.fight_then({"enemies": [s["who"]], "lvl": s["lvl"], "knows": [s["knows"]], "secret": id}, after, after)

## What Hanne says when you come home with a new one. False when there is nothing to tell
static func tell_hanne() -> bool:
	for id in LIST:
		if found(id) and not player.flags.get("told_" + id, false):
			player.flags["told_" + id] = true
			await dialog.say("Hanne", LIST[id]["hanne"])
			var told := LIST.keys().filter(func(i): return player.flags.get("told_" + i, false)).size()
			if told == WHISTLE:
				await dialog.say("Hanne", "That is the fourth one from the back of the book. My gran wrote that you can whistle for the wind, if the animals trust you. I never could. You try.")
				player.learn("gale_1")
				await dialog.say("", "You learned Gale! It hits every enemy with wind.", "green")
			elif told == LIST.size():
				await dialog.say("Hanne", "That was the last one. The back of the book is full. I didn't think I would live to see that.")
				await dialog.say("Hanne", "Take these. I saved them for somebody who would finish it.")
				await sceneManager.map().gift([[5, 5], [4, 5], [3, 5]])
			return true
	return false

static func news() -> bool:
	return LIST.keys().any(func(i): return found(i) and not player.flags.get("told_" + i, false))
