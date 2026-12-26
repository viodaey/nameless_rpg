extends Resource

class_name monSlot
## One captured monster. Stats always follow from species + level,
## so a save only has to remember who it is and how it is doing.

@export var species: Enemy
@export var lvl: int = 1
@export var xp: int = 0
@export var hp: int = 1
@export var mp: int = 0


static func create(sp: Enemy, level: int) -> monSlot:
	var m := monSlot.new()
	m.species = sp
	m.lvl = level
	m.full_heal()
	return m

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

func evolve() -> void:
	var ratio := float(hp) / max_hp()
	species = species.evolution
	hp = roundi(max_hp() * ratio)

func to_dict() -> Dictionary:
	return {"species": species.id(), "lvl": lvl, "xp": xp, "hp": hp, "mp": mp}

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
	return m
