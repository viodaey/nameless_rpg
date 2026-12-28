extends RefCounted
class_name Combatant
## Anyone in a battle: the hero, a captured monster, or an enemy.
## Only holds numbers. What you see on screen is in battle_unit.gd.

const STATUS_INFO := {
	"burn": {"icon": preload("res://textures/icons/burning.png"), "text": "is burning"},
	"bleed": {"icon": preload("res://textures/icons/bleeding.PNG"), "text": "is bleeding"},
	"poison": {"icon": preload("res://textures/icons/poisoned.PNG"), "text": "is poisoned"},
	"stun": {"icon": preload("res://textures/icons/stunned.PNG"), "text": "is stunned"},
	"freeze": {"icon": preload("res://textures/icons/frozen.PNG"), "text": "is frozen solid"},
	"taunt": {"icon": preload("res://textures/icons/taunt.PNG"), "text": "is enraged"},
	"listen": {"icon": preload("res://textures/icons/taunt.PNG"), "text": "listens to the Caller"},
}
## Damage per turn, as a share of the attacker's damage
const DAMAGE_OVER_TIME := {"burn": 0.45, "bleed": 0.35, "poison": 0.35}
const MP_PER_TURN := 1

var name: String
var is_foe := false
var is_hero := false
## Fights on your side for one battle, and chooses its own moves
var is_guest := false
var species: Enemy
var slot: monSlot
var lvl := 1
var element := "none"
var max_hp := 1
var hp := 1
var max_mp := 0
var mp := 0
var damage := 1
var armor := 0
var critc := 5
var speed := 100
var known: Array[abilities] = []
var cooldowns := {}
## name : {"turns": int, "by": Combatant}
var statuses := {}
## Fills up to 1, then it is this one's turn
var charge := 0.0
var unit: Node2D
## Takes half damage until its next turn
var guarding := false
## The one that gets the heavy blow it is getting ready for, or null
var winding: Combatant
## What the sign above it says while it gets ready
var blow := "Heavy blow on"
var last_hit_by: Combatant
var turns := 0
## Moves that its kind doesn't know: files in Global/Abilities
var extra := []
## Jumped into a guard this turn, so the next one comes later
var stumbles := false
## A pack is after this one
var hunted := false


static func from_hero() -> Combatant:
	var c := Combatant.new()
	c.is_hero = true
	c.name = player._name
	c.lvl = player.lvl
	c.element = player.element
	c.max_hp = player.max_health
	c.hp = player.health
	c.max_mp = player.max_mp
	c.mp = player.mp
	c.damage = player.damage
	c.armor = player.armor
	c.critc = player.critc
	c.speed = player.atb
	c.known = player._abilities
	return c

static func from_slot(m: monSlot) -> Combatant:
	var c := from_species(m.species, m.lvl)
	c.is_foe = false
	c.slot = m
	c.extra = m.extra
	c.known = m.moves()
	c.name = m.shown_name()
	c.hp = m.hp
	c.mp = m.mp
	return c

static func from_guest(sp: Enemy, level: int, hp_share: float) -> Combatant:
	var c := from_species(sp, level)
	c.is_foe = false
	c.is_guest = true
	c.hp = maxi(1, roundi(c.max_hp * hp_share))
	return c

static func from_species(sp: Enemy, level: int) -> Combatant:
	var c := Combatant.new()
	c.is_foe = true
	c.species = sp
	c.name = sp._name
	c.lvl = level
	c.element = sp.element
	c.max_hp = sp.max_health_at(level)
	c.hp = c.max_hp
	c.max_mp = sp.max_mp_at(level)
	c.mp = c.max_mp
	c.damage = sp.damage_at(level)
	c.armor = sp.armor_at(level)
	c.critc = sp.critc
	c.speed = sp.atb
	c.known = sp._abilities
	return c

func alive() -> bool:
	return hp > 0

## Hurt bears hit harder
func fury() -> float:
	return 1.25 if species and species.instinct == "rage" and hp < max_hp * 0.5 else 1.0

## Remember hp and mp after the battle
func write_back() -> void:
	if is_hero:
		player.health = hp
		player.mp = mp
	elif slot:
		slot.hp = hp
		slot.mp = mp

func can_use(a: abilities) -> bool:
	return mp >= a.mp and cooldowns.get(a, 0) == 0

func pay(a: abilities) -> void:
	mp -= a.mp
	if a.cooldown > 0:
		# this turn doesn't count
		cooldowns[a] = a.cooldown + 1

func power(a: abilities) -> float:
	var stat := 1.0
	match a.eff_1_multiplier:
		"dmg": stat = damage
		"hp": stat = hp
		"max_hp": stat = max_hp
	return a.eff_1_base * stat * a.eff_1_multiplier_multiplier

## A share of the HP of whoever is healed, not of the healer
func healing(a: abilities, target: Combatant) -> int:
	return maxi(1, roundi(a.eff_1_base * target.max_hp * a.eff_1_multiplier_multiplier))

func take_damage(amount: int) -> void:
	hp = clampi(hp - amount, 0, max_hp)
	if hp == 0:
		statuses.clear()
		winding = null
		guarding = false
		charge = 0

func heal(amount: int) -> void:
	if alive():
		hp = mini(max_hp, hp + amount)

func add_status(status: String, turns: int, by: Combatant) -> void:
	statuses[status] = {"turns": turns, "by": by}

## The living enemy that this one has to attack, or null
func taunted_by() -> Combatant:
	if statuses.has("taunt") and statuses["taunt"]["by"].alive():
		return statuses["taunt"]["by"]
	return null

## Start of a turn. Returns what the status effects did:
## [{"status": name, "damage": n}], and {"skip": status} when the turn is lost
func begin_turn() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	turns += 1
	guarding = false
	mp = mini(max_mp, mp + MP_PER_TURN)
	for a in cooldowns:
		cooldowns[a] = maxi(0, cooldowns[a] - 1)
	for s in statuses.keys():
		if DAMAGE_OVER_TIME.has(s):
			var dmg := maxi(1, roundi(statuses[s]["by"].damage * DAMAGE_OVER_TIME[s]))
			events.append({"status": s, "damage": dmg})
	for s in ["stun", "freeze", "listen"]:
		if statuses.has(s):
			events.append({"skip": s})
			break
	return events

## End of a turn: status effects run out
func end_turn() -> void:
	for s in statuses.keys():
		statuses[s]["turns"] -= 1
		if statuses[s]["turns"] <= 0:
			statuses.erase(s)
