extends Resource

class_name monSlot
## One captured monster. Stats always follow from species + level,
## so a save only has to remember who it is and how it is doing.

@export var species: Enemy
@export var lvl: int = 1
@export var xp: int = 0
@export var hp: int = 1
@export var mp: int = 0
## What you call it, "" for the name of its kind
@export var nickname := ""
## Where you met: a map from quests.PLACES, and at which level
@export var met := ""
@export var met_lvl := 0
## Moves that its kind doesn't know: files in Global/Abilities
@export var extra := []


static func create(sp: Enemy, level: int) -> monSlot:
	var m := monSlot.new()
	m.species = sp
	m.lvl = level
	m.full_heal()
	return m

func shown_name() -> String:
	return nickname if nickname != "" else species._name

func moves() -> Array[abilities]:
	return all_moves(species, extra)

static func all_moves(sp: Enemy, more: Array) -> Array[abilities]:
	var list: Array[abilities] = sp._abilities.duplicate()
	for file in more:
		var a: abilities = load("res://Global/Abilities/%s.tres" % file)
		if a and not a in list:
			list.append(a)
	return list

func max_hp() -> int:
	return species.max_health_at(lvl)

func max_mp() -> int:
	return species.max_mp_at(lvl)

func damage() -> int:
	return species.damage_at(lvl)

func full_heal() -> void:
	hp = max_hp()
	mp = max_mp()

## Returns how many levels were gained. New max hp is added to current hp,
## but a monster that fainted stays down.
func gain_xp(amount: int) -> int:
	var gained := 0
	var old_hp := max_hp()
	xp += amount
	while xp >= calc.xp_needed(lvl):
		xp -= calc.xp_needed(lvl)
		lvl += 1
		gained += 1
	if hp > 0:
		hp += max_hp() - old_hp
	return gained

func can_evolve() -> bool:
	return species.evolution != null and lvl >= species.evo_lvl

## Returns the moves it learned by it
func evolve() -> Array:
	var before := moves()
	var ratio := float(hp) / max_hp()
	species = species.evolution
	hp = roundi(max_hp() * ratio)
	player.meet(species.id())["caught"] = true
	return species._abilities.filter(func(a): return not a in before)

func to_dict() -> Dictionary:
	return {"species": species.id(), "lvl": lvl, "xp": xp, "hp": hp, "mp": mp,
			"nickname": nickname, "met": met, "met_lvl": met_lvl, "extra": extra}

static func from_dict(d: Dictionary) -> monSlot:
	var sp := Enemy.by_id(d["species"])
	if sp == null:
		return null
	var m := monSlot.new()
	m.species = sp
	m.lvl = int(d["lvl"])
	m.xp = int(d["xp"])
	m.hp = int(d["hp"])
	m.mp = int(d["mp"])
	m.nickname = str(d.get("nickname", ""))
	m.met = str(d.get("met", ""))
	m.met_lvl = int(d.get("met_lvl", 0))
	m.extra = d.get("extra", [])
	return m
