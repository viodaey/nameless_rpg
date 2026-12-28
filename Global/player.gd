extends Node
## The hero: stats, story progress, and saving/loading.

## The tests point this at another file
var save_path := "user://savegame.json"
const START_SCENE := "res://Scenes/Overworld/overworld.tscn"

var _name: String = "Nameless"
var element := "none"
var max_health: int = 80
var health: int = 80
var damage: int = 18
var armor: int = 5
var critc: int = 8
var lvl: int = 1
var xp: int = 0
var mp: int = 10
var max_mp: int = 10
var atb: int = 100
var hp_grow: int = 0
var dmg_grow: int = 0

## 0 = neutral, 1 = you surprised them, -1 = they ambushed you
var engagement: int = 0
var _abilities: Array[abilities] = [
	load("res://Global/Abilities/tauntingStrike.tres"),
]

## Story progress. For new scenes add a string and number.
## overworld: 0 start, 1 fighting beside the hooded figure, 2 rescued, 3 knows your name,
##   4 agreed to help
## forest: 0 start, 1 heard the orcs, 2 the orcs attack, 3 pixies saved
## crypt: 0 closed, 1 hooded figure explained it, 2 Roy defeated
var scene_progression: Dictionary[String, int] = {
	"overworld": 0,
	"forest": 0,
	"crypt": 0,
}
## Abilities learned in the story. Kept in the flags, so they are saved too
func learn(file: String) -> void:
	var a: abilities = load("res://Global/Abilities/%s.tres" % file)
	if not a in _abilities:
		_abilities.append(a)
	if not file in flags.get("learned", []):
		flags["learned"] = flags.get("learned", []) + [file]

## At some levels you find out something new, and choose one of two
const CHOICES := {
	3: ["kick_1", "bandage_1"], 6: ["stoneThrow_1", "icicle_1"],
	10: ["holdTheLine_1", "heavySwing_1"], 14: ["comeOn_1", "leech_1"],
}

func pending_moves() -> Array:
	return CHOICES.keys().filter(func(l): return lvl >= l and not flags.has("move_%d" % l))

func choose_moves() -> void:
	for l in pending_moves():
		var two: Array = CHOICES[l].map(func(f): return load("res://Global/Abilities/%s.tres" % f))
		var text := "You have been thinking about how to fight. You could try..."
		for a in two:
			text += "\n%s:  %s  (%d MP)" % [a._name, a.description, a.mp]
		var i: int = await dialog.choose("Level %d" % l, text, [two[0]._name, two[1]._name], "blue")
		flags["move_%d" % l] = CHOICES[l][i]
		learn(CHOICES[l][i])
		await dialog.say("", "You learned %s!" % two[i]._name, "green")

## The page about this monster in the book
func meet(id: String) -> Dictionary:
	if not book.has(id):
		book[id] = {}
	return book[id]

func forget_all() -> void:
	_abilities = _abilities.slice(0, 1)

## Whether anybody has taught you what capture cards are for. Hanne does, in the forest
func can_capture() -> bool:
	return flags.get("capture", false)

## Everything that is learned along the way. For old saves, chapters and tests
func know_all() -> void:
	for a in ["Fireball_1", "Multistrike_1"]:
		learn(a)
	flags["capture"] = true
	flags["has_book"] = true
	flags["q_hanne"] = quests.DONE

## Things that happened once, such as opened chests
var flags: Dictionary = {}


## Returns the number of levels gained
func gain_xp(amount: int) -> int:
	xp += amount
	hp_grow = 0
	dmg_grow = 0
	var gained := 0
	while xp >= calc.xp_needed(lvl):
		xp -= calc.xp_needed(lvl)
		lvl += 1
		gained += 1
		var h := roundi(max_health * 0.08)
		var d := maxi(1, roundi(damage * 0.08))
		max_health += h
		damage += d
		hp_grow += h
		dmg_grow += d
		armor += 2
		if lvl % 2 == 0:
			max_mp += 1
	if health > 0:
		health += hp_grow
	return gained

func full_heal() -> void:
	health = max_health
	mp = max_mp
	for m in inv.itemInventory.monsterlist:
		m.full_heal()

## Seconds of play
var played := 0.0
## Every kind of monster you have met: {"species id": {"caught": bool, "hit": bool}}
var book := {}
var _start := {}


func _ready() -> void:
	for k in SAVED:
		_start[k] = get(k)

func _process(delta: float) -> void:
	if sceneManager.map() == null:
		return
	played += delta
	if _autosave_wanted:
		_calm_for = _calm_for + delta if can_save() else 0.0
		if _calm_for > 0.6:
			_autosave_wanted = false
			save_game(auto_path())

## Everything back to the first morning
func new_game() -> void:
	for k in _start:
		set(k, _start[k])
	inv.reset()
	flags = {}
	book = {}
	played = 0.0
	forget_all()
	engagement = 0
	keep_autosave = false
	_autosave_wanted = false
	for k in scene_progression:
		scene_progression[k] = 0

## At a campfire. This is also where you wake up after a lost fight
func rest() -> void:
	full_heal()
	var map: MapScene = sceneManager.map()
	flags["camp"] = [map.scene_file_path, map.player_body.position.x, map.player_body.position.y]
	save_game()

func camp() -> Array:
	var c: Array = flags.get("camp", [START_SCENE, START_AT.x, START_AT.y])
	return [c[0], Vector2(c[1], c[2])]


# --- saving ------------------------------------------------------------------

## 2: new overworld, and the rescue of the hooded figure
## 3: redrawn deep forest and dead lands
## 4: names for monsters, the book, where you camped
## 5: capturing, Fireball and Multistrike are learned in the story
const SAVE_VERSION := 5
const SAVED := ["_name", "max_health", "health", "damage", "armor", "lvl", "xp", "mp", "max_mp"]
## Next to the first campfire
const START_AT := Vector2(1396, 742)

## After jumping to a chapter to test it, the automatic save is left alone
var keep_autosave := false
var _autosave_wanted := false
var _calm_for := 0.0

## The game saves itself next to your own save, as soon as nothing is going on
func autosave_soon() -> void:
	_autosave_wanted = not keep_autosave
	_calm_for = 0.0

func auto_path() -> String:
	return save_path.get_basename() + "_auto.json"

## Not in the middle of a fight or a scene: loading that could leave you stuck
func can_save() -> bool:
	var map = sceneManager.map()
	return map != null and not sceneManager.in_battle() and not sceneManager.busy and not dialog.is_open \
			and not map.player_body.frozen and not flags.has("ride_now") and not flags.has("arriving")

func save_game(path := save_path) -> bool:
	if not can_save():
		return false
	var map = sceneManager.map()
	var d := {"version": SAVE_VERSION, "scene": map.scene_file_path, "saved_at": Time.get_unix_time_from_system(), "played": played}
	var pos: Vector2 = map.player_body.position
	d["pos"] = [pos.x, pos.y]
	for k in SAVED:
		d[k] = get(k)
	d["scene_progression"] = scene_progression
	d["flags"] = flags
	d["book"] = book
	d["inventory"] = inv.to_dict()
	# first next to it: if the game stops halfway, the old save is still there
	var f := FileAccess.open(path + ".new", FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(d, "\t"))
	f.close()
	if FileAccess.file_exists(path):
		DirAccess.rename_absolute(path, path + ".bak")
	return DirAccess.rename_absolute(path + ".new", path) == OK

## The saves there are, newest first: [{"path", "data"}]
func saves() -> Array:
	var list := []
	for p in [save_path, auto_path()]:
		var d = read_save(p)
		if d.is_empty():
			d = read_save(p + ".bak")
		if not d.is_empty():
			list.append({"path": p, "data": d, "at": float(d.get("saved_at", 0))})
	list.sort_custom(func(a, b): return a["at"] > b["at"])
	return list

func read_save(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	return d if d is Dictionary and d.has("scene") and ResourceLoader.exists(d["scene"]) else {}

func has_save() -> bool:
	return not saves().is_empty()

func load_game(path := save_path) -> bool:
	var d := read_save(path)
	if d.is_empty():
		d = read_save(path + ".bak")
	if d.is_empty() or sceneManager.busy:
		return false
	new_game()
	for k in SAVED:
		if d.has(k):
			set(k, d[k])
	for k in d["scene_progression"]:
		scene_progression[k] = int(d["scene_progression"][k])
	flags = d["flags"]
	played = float(d.get("played", 0))
	book = d.get("book", {})
	for file in flags.get("learned", []):
		learn(file)
	if int(d.get("version", 1)) < 5:
		# whoever already had these keeps them
		know_all()
	if int(flags.get("q_song", 0)) >= 4:
		# finished before there was a banner to break
		flags["banner_broken"] = true
	inv.from_dict(d["inventory"])
	for m in inv.itemInventory.monsterlist:
		meet(m.species.id())["caught"] = true
	var pos := Vector2(d["pos"][0], d["pos"][1])
	if int(d.get("version", 1)) < 2:
		# whoever already met the hooded figure has done the rescue
		var met: bool = scene_progression["forest"] > 0 or scene_progression["crypt"] > 0 or flags.get("hooded_gift", false)
		scene_progression["overworld"] = 4 if met else 0
		if d["scene"] == START_SCENE:
			pos = Vector2.INF
	# these two were redrawn, and the old spot can be inside a wall now
	if int(d.get("version", 1)) < 3 and d["scene"].get_file() in ["Forest2.tscn", "Deadland.tscn"]:
		pos = Vector2.INF
	sceneManager.goto_scene(d["scene"], pos)
	return true
