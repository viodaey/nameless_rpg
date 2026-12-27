extends Resource
class_name Enemy
## A monster species. Everything that changes per individual (level, xp, hp)
## lives in monSlot or Combatant, never in here: these resources are shared.

const DIR := "res://enemy_resources/enemy_identityfiles/"
## People from the story, who can't be met in the wild
const PEOPLE := "res://enemy_resources/npcs/"
const normy = preload("res://Global/Classes/Normy.tres")

@export var _name: String = "Enemy"
## fire, water, ice, earth, elec, wind, nature, dark or none
@export var element: String = "none"
@export var texture: Texture2D
@export var animatedSprite: SpriteFrames
## Painted poses for in battle: idle, windup, strike and hurt, drawn facing left
## with the feet in the middle of the picture. Without them battles use animatedSprite.
@export var battle_frames: SpriteFrames
## How tall the painted idle pose stands on the battlefield
@export var battle_height: float = 200
## How far above the ground flying monsters float in battle
@export var battle_hover: float = 0
## 16-bit idle and run for the map, shown at their real size. Without them the map
## uses animatedSprite, shrunk by map_scale.
@export var map_frames: SpriteFrames
@export var evolution: Enemy
@export var evo_lvl: int = 9000

@export_group("Stats at level 1")
@export var health: float = 40
@export var damage: float = 12
@export var mp: int = 10
@export var armor: int = 0
@export var critc: int = 5
@export var atb: int = 110
@export var xp: int = 10
@export var _class: _Class = normy
@export var _abilities: Array[abilities]
@export var passive: abilities
## Who it goes for: "weakest", "revenge" (whoever hit it last), "together" (all on one),
## "rage" (anyone, but it hits harder when it is badly hurt) or "" (anyone)
@export var instinct: String = ""
## Sometimes spends a turn on getting ready for a much harder blow
@export var winds_up := false

@export_group("Encounters")
## 1 = normal, lower is harder to capture, 0 = can never be captured
@export var catch_rate: float = 1.0
@export var min_group_size: int = 1
@export var max_group_size: int = 3
## File names (without .tres) of species that can join this one in a group
@export var friends: Array[String]
@export var music: String = "battle01"

@export_group("On the map")
@export var speed: int = 10
@export var map_scale: float = 1
@export var battle_scale: float = 1
@export var can_wander: bool = true
@export var collision_shape: Shape2D


static func by_id(id: String) -> Enemy:
	var path := DIR + id + ".tres"
	return load(path if ResourceLoader.exists(path) else PEOPLE + id + ".tres")

func id() -> String:
	return resource_path.get_file().get_basename()

func max_health_at(lvl: int) -> int:
	return roundi(health * pow(1.08 * _class.hp_mult, lvl - 1))

func damage_at(lvl: int) -> int:
	return roundi(damage * pow(1.08 * _class.dmg_mult, lvl - 1))

func max_mp_at(lvl: int) -> int:
	return roundi(mp * pow(1.03 * _class.mp_mult, lvl - 1))

func armor_at(lvl: int) -> int:
	return armor + (lvl - 1) * 2

func xp_reward_at(lvl: int) -> int:
	return roundi(xp * pow(1.4, lvl - 1))
