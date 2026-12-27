extends RefCounted
class_name BattleRule
## Gives one fight its own rules. Pass it as "rule" to sceneManager.start_battle.
## Everything here does nothing; a rule only overrides what it changes.

var battle: Control
## Whether enemies may get ready for heavy blows. Off by default: these fights have rules enough
var heavy_blows := false
## Ended without anyone being beaten
var peaceful := false
## Escaping always works
var free_to_leave := false
var _sign: Label


## Everyone is in place, the fight hasn't started yet
func begin() -> void:
	pass

## Change the main menu. An option whose value is a Dictionary ends up in perform()
func options(_c: Combatant, main: Array) -> Array:
	return main

func perform(_c: Combatant, _value: Dictionary) -> void:
	pass

func after_turn(_c: Combatant) -> void:
	pass

## Return true if the hit was dealt with here
func takes_hit(_by: Combatant, _target: Combatant, _damage: int) -> bool:
	return false

## What an enemy or guest does, or {} to let it decide for itself
func own_choice(_c: Combatant) -> Dictionary:
	return {}

func can_target(_c: Combatant) -> bool:
	return true

## A line of text at the top of the screen that stays there
func show_sign(text: String) -> void:
	if _sign == null:
		_sign = Label.new()
		_sign.add_theme_font_size_override("font_size", 22)
		_sign.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.08))
		_sign.add_theme_constant_override("outline_size", 10)
		_sign.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_sign.position = Vector2(400, 8)
		_sign.size = Vector2(800, 30)
		battle.hud.add_child(_sign)
	_sign.text = text

## The fight ends without anyone being beaten
func make_peace() -> void:
	peaceful = true
	for f in battle.living(battle.foes):
		battle.defeated.append(f)
	battle.result = "won"
