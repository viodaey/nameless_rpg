extends Node
## All battle maths in one place, without any scene code, so it can be tested.

const armorBaseValue: int = 150
const armorModifier: float = 0.666
const CRIT_MULT := 1.5
## What is left of the chance to capture for every level of the monster
const CARD_FADE := 0.945
const CARD_FADE_GREAT := 0.975

const strong_against := {
	"fire": ["ice", "nature"],
	"water": ["fire", "earth"],
	"ice": ["wind", "nature"],
	"earth": ["elec", "fire"],
	"elec": ["water", "wind"],
	"wind": ["earth"],
	"nature": ["water", "earth"],
}

## Share of the damage that armor takes away (0 to 0.666)
func mitigation(armor: int) -> float:
	return (armor * armorModifier) / (armorBaseValue + armor)

func element_mult(attack: String, defender: String) -> float:
	if attack == "none" or attack == "":
		return 1.0
	if defender in strong_against.get(attack, []):
		return 1.5
	if attack == defender or attack in strong_against.get(defender, []):
		return 0.67
	return 1.0

func final_damage(raw: float, armor: int, element: String, defender_element: String) -> int:
	return maxi(1, roundi(raw * (1.0 - mitigation(armor)) * element_mult(element, defender_element)))

## Potions grow with whoever drinks them: 50 HP, or 35% when that is more
func potion(heal: float, max_hp: int) -> int:
	return maxi(roundi(heal), roundi(max_hp * heal * 0.007))

## xp needed to get from this level to the next. In ordinary monsters of your own level:
## about 4 at level 1, 6 at level 5, 8 at level 10 and 11 at level 15
func xp_needed(lvl: int) -> int:
	return roundi((35 + 5 * (lvl - 1)) * pow(1.4, lvl - 1))

## Chance (0 to 100) to capture. Low health helps most, then status effects.
## Stronger monsters resist more, whatever your own level is; a great card holds up better.
## Monsters far above your own level resist even more.
func capture_chance(card_power: float, hp_ratio: float, catch_rate: float, lvl: int, player_lvl: int, has_status: bool) -> int:
	if catch_rate <= 0:
		return 0
	var chance := card_power * catch_rate * (1.0 - 0.75 * clampf(hp_ratio, 0, 1))
	chance *= pow(CARD_FADE_GREAT if card_power > 100 else CARD_FADE, lvl - 1)
	if has_status:
		chance *= 1.25
	chance -= maxi(0, lvl - player_lvl) * 4
	return clampi(roundi(chance), 3, 95)
