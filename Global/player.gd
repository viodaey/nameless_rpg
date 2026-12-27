extends Node
## The hero: stats, story progress, and saving/loading.

## The tests point this at another file
var save_path := "user://savegame.json"
const START_SCENE := "res://Scenes/Overworld/overworld.tscn"

var _name: String = "Skullhead"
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
	load("res://Global/Abilities/Multistrike_1.tres"),
	load("res://Global/Abilities/tauntingStrike.tres"),
	load("res://Global/Abilities/Fireball_1.tres"),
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

func forget_all() -> void:
	_abilities = _abilities.slice(0, 3)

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
		var h := roundi(max_health * 0.10)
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

## 2: new overworld, and the rescue of the hooded figure
## 3: redrawn deep forest and dead lands
const SAVE_VERSION := 3
const SAVED := ["_name", "max_health", "health", "damage", "armor", "lvl", "xp", "mp", "max_mp"]

func save_game() -> bool:
	var map = sceneManager.map()
	if map == null:
		return false
	var d := {"version": SAVE_VERSION, "scene": map.scene_file_path}
	var pos: Vector2 = map.get_node("Player").position
	d["pos"] = [pos.x, pos.y]
	for k in SAVED:
		d[k] = get(k)
	d["scene_progression"] = scene_progression
	d["flags"] = flags
	d["inventory"] = inv.to_dict()
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(d, "\t"))
	return true

func has_save() -> bool:
	return FileAccess.file_exists(save_path)

func load_game() -> bool:
	if not has_save():
		return false
	var d = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not d is Dictionary or not d.has("scene") or not ResourceLoader.exists(d["scene"]):
		return false
	for k in SAVED:
		if d.has(k):
			set(k, d[k])
	for k in d["scene_progression"]:
		scene_progression[k] = int(d["scene_progression"][k])
	flags = d["flags"]
	forget_all()
	for file in flags.get("learned", []):
		learn(file)
	inv.from_dict(d["inventory"])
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
