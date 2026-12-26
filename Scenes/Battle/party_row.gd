extends PanelContainer
## One line in the battle HUD: name, status, hp, mp and the charge bar

@onready var name_label: Label = $HBox/Name
@onready var status_box: HBoxContainer = $HBox/Status
@onready var hp: ProgressBar = $HBox/HP
@onready var mp: ProgressBar = $HBox/MP
@onready var charge: ProgressBar = $HBox/Charge
var who: Combatant


func setup(c: Combatant) -> void:
	who = c
	name_label.text = "%s  Lv %d" % [c.name, c.lvl]
	highlight(false)
	refresh(false)

func refresh(animate := true) -> void:
	hp.max_value = who.max_hp
	mp.max_value = maxi(1, who.max_mp)
	$HBox/HP/Label.text = "%d / %d" % [who.hp, who.max_hp]
	$HBox/MP/Label.text = "%d / %d" % [who.mp, who.max_mp]
	if animate:
		create_tween().tween_property(hp, "value", who.hp, 0.35)
		create_tween().tween_property(mp, "value", who.mp, 0.35)
	else:
		hp.value = who.hp
		mp.value = who.mp
	modulate.a = 1.0 if who.alive() else 0.45
	for n in status_box.get_children():
		n.queue_free()
	for s in who.statuses:
		status_box.add_child(BattleUnit.status_icon(s))

func set_charge(v: float) -> void:
	charge.value = v

func highlight(on: bool) -> void:
	self_modulate.a = 1.0 if on else 0.0
