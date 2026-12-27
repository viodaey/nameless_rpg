extends BattleRule
class_name BossRule
## A boss that talks, and changes while you fight.
##   BossRule.new("Roy", {0.5: ["Hold still!"]})   what they say when that share of their HP is left

var who: String
var lines: Dictionary
## Damage for every threshold passed: more than 1 is anger, less is getting tired
var change := 1.0
## Nobody dies here, so nobody cheers either
var gentle := false


func _init(name_ := "", lines_ := {}, change_ := 1.0, gentle_ := false) -> void:
	who = name_
	lines = lines_.duplicate()
	change = change_
	gentle = gentle_
	heavy_blows = true

func begin() -> void:
	peaceful = gentle

func after_turn(_c: Combatant) -> void:
	var boss: Combatant = battle.foes[0] if not battle.foes.is_empty() else null
	if boss == null or not boss.alive():
		return
	var share := float(boss.hp) / boss.max_hp
	for at in lines.keys():
		if share > at:
			continue
		for l in lines[at]:
			battle.say("[color=#ffb07a]%s: %s[/color]" % [who, l])
			battle.announce(l)
			await battle.wait(1.5)
		lines.erase(at)
		boss.damage = maxi(1, roundi(boss.damage * change))
		if change > 1.0:
			boss.charge = maxf(boss.charge, 0.6)
