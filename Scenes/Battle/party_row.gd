extends PanelContainer
## One line in the battle HUD: name, status, hp, mp and the charge bar

@onready var name_label: Label = $HBox/Name
@onready var status_box: HBoxContainer = $HBox/Status
@onready var hp: ProgressBar = $HBox/HP
@onready var mp: ProgressBar = $HBox/MP
@onready var charge: ProgressBar = $HBox/Charge
var who: Combatant
var _fill: StyleBoxFlat


func setup(c: Combatant) -> void:
	who = c
	_fill = hp.get_theme_stylebox("fill").duplicate()
	hp.add_theme_stylebox_override("fill", _fill)
	name_label.text = "%s  Lv %d" % [c.name, c.lvl]
	highlight(false)
	refresh(false)
	_fit_name.call_deferred()

## Long names get smaller letters instead of being cut off
func _fit_name() -> void:
	await get_tree().process_frame
	var font := name_label.get_theme_font("font")
	var font_size := name_label.get_theme_font_size("font_size")
	while font_size > 11 and font.get_string_size(name_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > name_label.size.x:
		font_size -= 1
	name_label.add_theme_font_size_override("font_size", font_size)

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
	_fill.bg_color = BattleUnit.hp_color(float(who.hp) / who.max_hp)
	modulate.a = 1.0 if who.alive() else 0.45
	for n in status_box.get_children():
		n.queue_free()
	for s in who.statuses:
		status_box.add_child(BattleUnit.status_icon(s))
	if who.guarding:
		status_box.add_child(BattleUnit.shield())

func set_charge(v: float) -> void:
	charge.value = v

func highlight(on: bool) -> void:
	self_modulate.a = 1.0 if on else 0.0
