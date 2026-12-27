extends Control
## The battle. Everyone has a charge bar (ATB) that fills with their speed;
## when it is full they take a turn. You choose for the hero and your monsters.

const UNIT := preload("res://Scenes/Battle/battle_unit.tscn")
const ROW := preload("res://Scenes/Battle/party_row.tscn")
const HIT_FX: SpriteFrames = preload("res://Scenes/Battle/hit_effects.tres")

const PARTY_SPOTS: Array[Vector2] = [Vector2(600, 550), Vector2(320, 470), Vector2(230, 625), Vector2(420, 655), Vector2(120, 500)]
const FOE_SPOTS := {
	1: [Vector2(1120, 570)],
	2: [Vector2(1060, 500), Vector2(1280, 620)],
	3: [Vector2(1030, 500), Vector2(1370, 510), Vector2(1190, 640)],
	4: [Vector2(1000, 480), Vector2(1270, 470), Vector2(1110, 640), Vector2(1430, 610)],
}
const FILL_TIME := 1.6
const ELEMENT_COLORS := {
	"fire": Color("ff8a3d"), "water": Color("5cb3ff"), "ice": Color("a9ecff"),
	"earth": Color("d3a566"), "elec": Color("ffe95c"), "wind": Color("c8f7d8"),
	"nature": Color("86d95a"), "dark": Color("c08aff"), "none": Color.WHITE,
}

@onready var field: Node2D = $Field
@onready var hud: Control = $HUD
@onready var rows: VBoxContainer = $HUD/Party/Rows
@onready var menu: PanelContainer = $HUD/Menu
@onready var menu_title: Label = $HUD/Menu/VBox/Title
@onready var menu_grid: GridContainer = $HUD/Menu/VBox/Scroll/Grid
@onready var menu_hint: Label = $HUD/Menu/VBox/Hint
@onready var log_box: RichTextLabel = $HUD/Log/Text
@onready var banner: Label = $HUD/Banner
@onready var result_panel: PanelContainer = $HUD/Result
@onready var result_text: RichTextLabel = $HUD/Result/VBox/Text
@onready var result_button: Button = $HUD/Result/VBox/Continue

var party: Array[Combatant] = []
var foes: Array[Combatant] = []
var captured: Array[Combatant] = []
var defeated: Array[Combatant] = []
var result := ""
var can_escape := true
## Nobody can be caught in most fights that belong to the story
var can_catch := true
var escape_attempts := 0
## Changes how this one fight works, see battle_rule.gd
var rule: BattleRule
## Tests set this to choose for the party: func(combatant, battle) -> action
var decider := Callable()
## Tests set this to skip every animation and pause
var instant := false
## Tests turn this off to look at the result themselves
var report_result := true

var _row_of := {}
var _targets: Array[Combatant] = []
var _target_index := 0
var _target_all := false

signal _choice(value)
signal finished(result: String)


func _ready() -> void:
	result_panel.hide()
	menu.hide()
	banner.modulate.a = 0
	var map: MapScene = sceneManager.map()
	var setup := sceneManager.battle_setup
	if map:
		$Background.texture = map.battle_bg
	can_escape = setup.get("can_escape", true)
	can_catch = setup.get("catch", can_escape)
	_create_party(setup)
	_create_foes(setup, map)
	_place()
	rule = setup.get("rule")
	if rule:
		rule.battle = self
		rule.begin()
	if not instant:
		var boss := foes.filter(func(f): return f.species.music != "battle01")
		AudioPlayer.play_music_level(setup.get("music", (boss[0] if not boss.is_empty() else foes[0]).species.music))
		Sfx.around("")
	_run.call_deferred()

func _create_party(setup: Dictionary) -> void:
	if setup.has("as"):
		# a memory: you are someone else for a moment
		var c := Combatant.from_species(setup["as"], setup.get("lvl", player.lvl))
		c.is_foe = false
		party.append(c)
		return
	party.append(Combatant.from_hero())
	for g in setup.get("guests", []):
		party.append(Combatant.from_guest(g, setup.get("guest_lvl", player.lvl), 1.0))
	if setup.has("guest"):
		party.append(Combatant.from_guest(setup["guest"], setup.get("guest_lvl", player.lvl), setup.get("guest_hp", 1.0)))
	for m in inv.party().slice(0, PARTY_SPOTS.size() - party.size()):
		party.append(Combatant.from_slot(m))

func _create_foes(setup: Dictionary, map: MapScene) -> void:
	var ids: Array = setup.get("enemies", ["wolfearth_evo1"]).duplicate()
	if setup.get("group", false):
		var sp := Enemy.by_id(ids[0])
		# don't let a lone beginner meet three wolves at once
		var fair := party.size() + (1 if player.lvl >= 3 else 0)
		var amount := randi_range(sp.min_group_size, clampi(sp.max_group_size, sp.min_group_size, maxi(sp.min_group_size, mini(4, fair))))
		while ids.size() < amount:
			ids.append(sp.friends.pick_random() if not sp.friends.is_empty() and randf() < 0.5 else ids[0])
	for id in ids:
		var level: int = setup.get("lvl", map.random_encounter_level() if map else player.lvl)
		foes.append(Combatant.from_species(Enemy.by_id(id), level))
	# tell doubles apart
	var seen := {}
	for f in foes:
		seen[f.name] = seen.get(f.name, 0) + 1
	for n in seen.keys().filter(func(k): return seen[k] > 1):
		var letter := 0
		for f in foes.filter(func(x): return x.name == n):
			f.name = "%s %s" % [n, "ABCD"[letter]]
			letter += 1

func _place() -> void:
	for i in party.size():
		_add_unit(party[i], PARTY_SPOTS[i])
		var row := ROW.instantiate()
		rows.add_child(row)
		row.setup(party[i])
		_row_of[party[i]] = row
		if not party[i].alive():
			party[i].unit.faint()
	if party.size() > 4:
		rows.add_theme_constant_override("separation", -3)
	var spots: Array = FOE_SPOTS[foes.size()]
	for i in foes.size():
		_add_unit(foes[i], spots[i])
	for c in everyone():
		match player.engagement:
			1: c.charge = 0.0 if c.is_foe else randf_range(0.8, 0.99)
			-1: c.charge = randf_range(0.8, 0.99) if c.is_foe else 0.0
			_: c.charge = randf_range(0.0, 0.5)

func _add_unit(c: Combatant, pos: Vector2) -> void:
	var u := UNIT.instantiate()
	field.add_child(u)
	u.setup(c, pos)

func everyone() -> Array[Combatant]:
	return party + foes

func living(side: Array[Combatant]) -> Array[Combatant]:
	return side.filter(func(c): return c.alive())

func wait(time: float) -> void:
	if not instant:
		await get_tree().create_timer(time).timeout

func sound(what: String, db := 0.0) -> void:
	if not instant:
		Sfx.play(what, db)

func say(text: String) -> void:
	log_box.append_text(("\n" if log_box.get_parsed_text() != "" else "") + text)

func announce(text: String) -> void:
	banner.text = text
	var t := create_tween()
	t.tween_property(banner, "modulate:a", 1.0, 0.12)
	t.tween_interval(0.8)
	t.tween_property(banner, "modulate:a", 0.0, 0.3)


# --- the fight ---------------------------------------------------------------

func _run() -> void:
	var names := ", ".join(foes.map(func(f): return f.name))
	say("%s appeared!" % names)
	match player.engagement:
		1:
			announce("Surprise attack!")
			say("You caught them by surprise.")
		-1:
			announce("Ambushed!")
			say("They got you from behind!")
	player.engagement = 0
	while sceneManager.busy and not instant:
		await get_tree().process_frame
	await wait(0.5)
	while result == "":
		var next := _next_ready()
		if next == null:
			var delta := 0.02
			if not instant:
				await get_tree().process_frame
				delta = get_process_delta_time()
			for c in everyone():
				if c.alive():
					c.charge += delta * c.speed / 100.0 / FILL_TIME
			_refresh_charge()
			continue
		await _take_turn(next)
		next.charge = 0.0
		_refresh_charge()
		_check_end()
	await _finish()

func _next_ready() -> Combatant:
	var best: Combatant = null
	for c in everyone():
		if c.alive() and c.charge >= 1.0 and (best == null or c.charge > best.charge):
			best = c
	return best

func _check_end() -> void:
	if result != "":
		return
	if living(foes).is_empty():
		result = "won"
	elif living(party).all(func(c): return c.is_guest):
		result = "lost"

func _take_turn(c: Combatant) -> void:
	var skip := ""
	for e in c.begin_turn():
		if e.has("skip"):
			skip = e["skip"]
			continue
		say("%s %s. (%d)" % [c.name, Combatant.STATUS_INFO[e["status"]]["text"], e["damage"]])
		_hurt(c, e["damage"], Color("ff9d6b"))
		await wait(0.45)
		if not c.alive():
			return
	if skip != "":
		say("%s %s and can't move." % [c.name, Combatant.STATUS_INFO[skip]["text"]])
		c.unit.popup("...", Color.WHITE)
		await wait(0.6)
	else:
		var action: Dictionary
		if c.is_foe or c.is_guest:
			action = _own_choice(c)
		elif decider.is_valid():
			action = decider.call(c, self)
		else:
			_row_of[c].highlight(true)
			sound("turn_ready")
			action = await _ask(c)
			_row_of[c].highlight(false)
		await perform(c, action)
	c.end_turn()
	_refresh(c)
	# somebody who couldn't move didn't do anything
	if rule and result == "" and skip == "":
		await rule.after_turn(c)

## action: {"type": "attack"|"ability"|"item"|"escape", "ability", "item", "targets"}
func perform(c: Combatant, action: Dictionary) -> void:
	match action["type"]:
		"attack": await _attack(c, action["targets"][0])
		"ability": await _use_ability(c, action["ability"], action["targets"])
		"item": await _use_item(c, action["item"], action["targets"][0])
		"escape": await _escape(c)
		"rule": await rule.perform(c, action["value"])

func _attack(c: Combatant, target: Combatant) -> void:
	say("%s attacks %s." % [c.name, target.name])
	if not instant:
		await c.unit.lunge()
	_play_fx("slash" if c.is_hero else "gash", target)
	_deal(c, target, c.damage, "none")
	await wait(0.55)

func _use_ability(c: Combatant, a: abilities, targets: Array) -> void:
	c.pay(a)
	_refresh(c)
	say("%s uses [color=#%s]%s[/color]." % [c.name, ELEMENT_COLORS.get(a.eff_1_ele, Color.WHITE).to_html(false), a._name])
	announce(a._name)
	if a.animation_type == "projectile":
		await _shoot(c, targets, a)
	elif not instant:
		await c.unit.lunge()
	var power := c.power(a)
	for t: Combatant in targets:
		if a.animation_type != "projectile":
			_play_fx(a.animation_type, t)
		if a.eff_1 == "heal":
			_heal(t, roundi(power))
			continue
		var dealt := _deal(c, t, power, a.eff_1_ele)
		if a.eff_2 == "drain":
			_heal(c, maxi(1, roundi(dealt * 0.5)))
		elif t.alive() and Combatant.STATUS_INFO.has(a.eff_2) and randf() * 100 < a.eff_2_base:
			_inflict(c, t, a.eff_2, a.eff_2_value)
	await wait(0.7)

func _inflict(by: Combatant, target: Combatant, status: String, turns: int) -> void:
	# bosses shake off anything that would make them skip turns
	if status in ["stun", "freeze"] and target.is_foe and target.species.catch_rate <= 0:
		say("%s shrugs it off." % target.name)
		return
	target.add_status(status, turns, by)
	say("%s %s!" % [target.name, Combatant.STATUS_INFO[status]["text"]])
	_refresh(target)

func _deal(by: Combatant, target: Combatant, raw: float, element: String) -> int:
	var crit := randi_range(1, 100) <= by.critc
	raw *= randf_range(0.9, 1.1) * (calc.CRIT_MULT if crit else 1.0)
	var dmg: int = calc.final_damage(raw, target.armor, element, target.element)
	var mult: float = calc.element_mult(element, target.element)
	var color: Color = ELEMENT_COLORS.get(element, Color.WHITE)
	if mult > 1.0:
		say("It's super effective!")
	elif mult < 1.0:
		say("It's not very effective.")
	if crit:
		say("Critical hit!")
	sound("el_" + element if ELEMENT_COLORS.has(element) and element != "none" else "hit_blade" if by.is_hero else "hit_claw")
	if crit or mult > 1.0:
		sound("hit_big")
	if rule and rule.takes_hit(by, target, dmg):
		return dmg
	_hurt(target, dmg, color, crit or mult > 1.0)
	return dmg

func _hurt(target: Combatant, dmg: int, color: Color, big := false) -> void:
	target.take_damage(dmg)
	target.unit.popup(str(dmg), color, big)
	target.unit.flash()
	if not instant:
		target.unit.shake()
		if big:
			_shake_screen()
	_refresh(target)
	if not target.alive():
		say("%s %s." % [target.name, "is defeated" if target.is_foe else "faints"])
		target.unit.faint()
		sound("faint")
		if target.is_foe:
			defeated.append(target)

func _heal(target: Combatant, amount: int) -> void:
	if not target.alive():
		return
	target.heal(amount)
	sound("heal")
	target.unit.popup("+%d" % amount, Color("8cf07a"))
	_refresh(target)

func _use_item(c: Combatant, it: item, target: Combatant) -> void:
	if it.isConsume:
		inv.sub_item(it)
	say("%s uses %s on %s." % [c.name, it._name, target.name])
	if it.effects.has("Capture"):
		await _capture(it, target)
		return
	if it.effects.has("Revive") and not target.alive():
		target.hp = maxi(1, roundi(target.max_hp * it.effects["Revive"]))
		target.unit.revive()
		target.unit.popup("+%d" % target.hp, Color("8cf07a"))
	if it.effects.has("Heal"):
		_heal(target, int(it.effects["Heal"]))
	if it.effects.has("Mana"):
		target.mp = mini(target.max_mp, target.mp + int(it.effects["Mana"]))
		target.unit.popup("+%d MP" % int(it.effects["Mana"]), Color("7ab8ff"))
	_refresh(target)
	await wait(0.6)

func capture_chance(it: item, target: Combatant) -> int:
	return calc.capture_chance(it.effects["Capture"], float(target.hp) / target.max_hp,
			target.species.catch_rate, target.lvl, player.lvl, not target.statuses.is_empty())

func _capture(card: item, target: Combatant) -> void:
	var success := randi_range(1, 100) <= capture_chance(card, target)
	if not instant:
		await _throw_card(card, target, success)
	if not success:
		say("%s broke free!" % target.name)
		target.unit.popup("Broke free!", Color("ff9d6b"))
		await wait(0.5)
		return
	var m := monSlot.create(target.species, target.lvl)
	m.hp = maxi(1, target.hp)
	m.mp = target.mp
	inv.add_monster(m)
	captured.append(target)
	foes.erase(target)
	target.unit.queue_free()
	target.unit = null
	say("[color=#ffd76b]%s was captured![/color]" % target.name)
	announce("%s captured!" % target.species._name)
	await wait(0.9)

func escape_chance() -> int:
	if rule and rule.free_to_leave:
		return 100
	var top := 0
	for f in living(foes):
		top = maxi(top, f.lvl)
	return clampi(55 + (player.lvl - top) * 5 + escape_attempts * 20, 15, 95)

func _escape(c: Combatant) -> void:
	if randi_range(1, 100) <= escape_chance():
		say("You got away safely.")
		result = "escaped"
	else:
		escape_attempts += 1
		say("%s tries to run, but can't get away!" % c.name)
	await wait(0.7)


# --- choices -----------------------------------------------------------------

## Enemies and guests decide for themselves
func _own_choice(c: Combatant) -> Dictionary:
	var enemies := living(party if c.is_foe else foes)
	if rule:
		var own := rule.own_choice(c)
		if not own.is_empty():
			return own
		enemies = enemies.filter(rule.can_target)
	var taunter := c.taunted_by()
	var options := [{"type": "attack", "weight": 2}]
	for a in c.known:
		if not c.can_use(a):
			continue
		if a.eff_1 == "heal":
			var hurt := living(foes if c.is_foe else party).filter(func(f): return f.hp < f.max_hp * 0.5)
			if not hurt.is_empty() and taunter == null:
				options.append({"type": "ability", "ability": a, "targets": [hurt.pick_random()], "weight": 4})
		else:
			options.append({"type": "ability", "ability": a, "weight": 2 * a.chance_to_use_multiplier})
	var total := 0
	for o in options:
		total += o["weight"]
	var roll := randi_range(1, total)
	for o in options:
		roll -= o["weight"]
		if roll <= 0:
			if not o.has("targets"):
				if o.has("ability") and o["ability"].target_amount > 1:
					o["targets"] = enemies
				else:
					o["targets"] = [taunter if taunter else enemies.pick_random()]
			return o
	return options[0]

func _ask(c: Combatant) -> Dictionary:
	while true:
		var main := [
			{"text": "Attack", "value": "attack", "hint": "Hit one enemy with your weapon." if c.is_hero else "Hit one enemy."},
			{"text": "Abilities", "value": "ability", "hint": "Special moves. These cost MP.", "disabled": c.known.is_empty()},
			{"text": "Items", "value": "item", "hint": "Use a potion, or capture a weakened monster.", "disabled": inv.itemInventory.list.is_empty()},
			{"text": "Escape", "value": "escape", "disabled": not can_escape,
				"hint": "Run away. Chance: %d%%" % escape_chance() if can_escape else "There is no way out of this fight."},
		]
		if rule:
			main = rule.options(c, main)
		var picked = await _pick("%s's turn" % c.name, main, false)
		if picked is Dictionary:
			return {"type": "rule", "value": picked}
		match picked:
			"attack":
				var t = await _pick_target(living(foes))
				if t != null:
					return {"type": "attack", "targets": t}
			"escape":
				return {"type": "escape"}
			"ability":
				var a = await _pick("Abilities", c.known.map(_ability_option.bind(c)))
				if a == null:
					continue
				var side := living(party if a.target == "ally" else foes)
				var t = await _pick_target(side, a.target_amount > 1)
				if t != null:
					return {"type": "ability", "ability": a, "targets": t}
			"item":
				var i = await _pick("Items", inv.itemInventory.list.map(_item_option))
				if i == null:
					continue
				var t = await _pick_target(item_targets(i), false,
						func(x): return "%d%% chance" % capture_chance(i, x) if i.effects.has("Capture") else "")
				if t != null:
					return {"type": "item", "item": i, "targets": t}
	return {}

func _ability_option(a: abilities, c: Combatant) -> Dictionary:
	var hint := a.description
	if c.cooldowns.get(a, 0) > 0:
		hint += "  Ready in %d turns." % c.cooldowns[a]
	return {"text": "%s  %d MP" % [a._name, a.mp], "value": a, "disabled": not c.can_use(a), "hint": hint}

func _item_option(s: invSlot) -> Dictionary:
	return {"text": "%s x%d" % [s._item._name, s.amount], "value": s._item, "icon": s._item.texture,
			"hint": s._item.description, "disabled": item_targets(s._item).is_empty()}

func item_targets(it: item) -> Array[Combatant]:
	if it.effects.has("Capture"):
		return living(foes).filter(func(f): return can_catch and f.species.catch_rate > 0)
	if it.effects.has("Revive"):
		return party.filter(func(p): return not p.alive())
	return living(party)

## Shows buttons and waits for a click. Returns the value, or null for "back"
func _pick(title: String, options: Array, can_go_back := true) -> Variant:
	menu_title.text = title
	for b in menu_grid.get_children():
		menu_grid.remove_child(b)
		b.queue_free()
	if can_go_back:
		options = options + [{"text": "Back", "value": null, "hint": ""}]
	for o in options:
		var b := Button.new()
		b.text = o["text"]
		b.icon = o.get("icon")
		b.expand_icon = true
		b.custom_minimum_size = Vector2(218, 46)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 18)
		b.modulate.a = 0.5 if o.get("disabled", false) else 1.0
		b.pressed.connect(func():
			if not o.get("disabled", false):
				_choice.emit(o["value"]))
		b.focus_entered.connect(func(): menu_hint.text = o["hint"])
		b.mouse_entered.connect(b.grab_focus)
		menu_grid.add_child(b)
	menu.show()
	menu_grid.get_child(0).grab_focus()
	menu.set_meta("back", can_go_back)
	var value = await _choice
	menu.hide()
	return value

## Returns the chosen targets, or null for "back"
func _pick_target(options: Array[Combatant], all := false, hint := Callable()) -> Variant:
	if options.is_empty():
		return null
	_targets = options
	# left to right, so the arrow keys do what you expect
	_targets.sort_custom(func(a, b): return a.unit.position.x < b.unit.position.x)
	_target_all = all
	for t in _targets:
		t.unit.hint.text = hint.call(t) if hint.is_valid() else ""
	_target_index = 0
	_show_target(0)
	banner.text = "Choose a target   [E] confirm   [Esc] back"
	banner.modulate.a = 1
	# don't let the key press that opened this also confirm it
	await get_tree().process_frame
	var value = await _choice
	banner.modulate.a = 0
	for t in _targets:
		t.unit.selected = false
	_targets = []
	return value

func _show_target(i: int) -> void:
	i = wrapi(i, 0, _targets.size())
	if i != _target_index and not _target_all:
		sound("ui_move")
	_target_index = i
	for j in _targets.size():
		_targets[j].unit.selected = _target_all or j == _target_index

func _confirm_target() -> void:
	sound("ui_ok")
	_choice.emit(_targets.duplicate() if _target_all else [_targets[_target_index]])

func _input(event: InputEvent) -> void:
	if not _targets.is_empty():
		if event is InputEventMouseMotion or event is InputEventMouseButton:
			for i in _targets.size():
				if _targets[i].unit.hit_box().has_point(event.position):
					_show_target(i)
					if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
						accept_event()
						_confirm_target()
					return
		elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_up"):
			_show_target(_target_index - 1)
		elif event.is_action_pressed("ui_right") or event.is_action_pressed("ui_down"):
			_show_target(_target_index + 1)
		elif event.is_action_pressed("ui_accept") or event.is_action_pressed("interact"):
			_confirm_target()
		elif event.is_action_pressed("ui_cancel"):
			sound("ui_back")
			_choice.emit(null)
		else:
			return
		accept_event()
	elif menu.visible or result_panel.visible:
		var focused := get_viewport().gui_get_focus_owner()
		if event.is_action_pressed("ui_cancel"):
			accept_event()
			if menu.visible and menu.get_meta("back"):
				sound("ui_back")
				_choice.emit(null)
		elif event.is_action_pressed("interact") and focused is Button:
			accept_event()
			focused.pressed.emit()


# --- effects -----------------------------------------------------------------

func _refresh(c: Combatant) -> void:
	if c.unit:
		c.unit.refresh(not instant)
	if _row_of.has(c):
		_row_of[c].refresh(not instant)

func _refresh_charge() -> void:
	for c in party:
		_row_of[c].set_charge(c.charge)

func _play_fx(anim: String, target: Combatant) -> void:
	if instant or not HIT_FX.has_animation(anim):
		return
	var fx := AnimatedSprite2D.new()
	fx.sprite_frames = HIT_FX
	fx.position = target.unit.middle()
	fx.scale = Vector2.ONE * clampf(target.unit.size.y / 110.0, 1.2, 2.2)
	fx.z_index = 30
	field.add_child(fx)
	fx.animation_finished.connect(fx.queue_free)
	fx.play(anim)
	# some of them loop
	fx.create_tween().tween_callback(fx.queue_free).set_delay(1.6)

func _shoot(c: Combatant, targets: Array, a: abilities) -> void:
	if instant or a.animation == null:
		return
	c.unit.pose("strike", 0.5)
	for t: Combatant in targets:
		var p := AnimatedSprite2D.new()
		p.sprite_frames = a.animation
		p.position = c.unit.middle()
		p.rotation = (t.unit.middle() - p.position).angle()
		p.scale = Vector2(0.45, 0.45)
		# the flames are drawn flying to the left
		p.flip_h = true
		p.z_index = 30
		field.add_child(p)
		p.play(a.animation.get_animation_names()[0])
		var tw := create_tween()
		tw.tween_property(p, "position", t.unit.middle(), 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(p.queue_free)
	await wait(0.4)

func _throw_card(card: item, target: Combatant, success: bool) -> void:
	var s := Sprite2D.new()
	s.texture = card.texture
	s.scale = Vector2.ONE * 56.0 / card.texture.get_height()
	s.z_index = 40
	s.position = party[0].unit.middle()
	field.add_child(s)
	var u: BattleUnit = target.unit
	sound("card_throw")
	var t := create_tween()
	t.tween_property(s, "position", u.middle(), 0.35)
	t.parallel().tween_property(s, "rotation", TAU * 2, 0.35)
	t.tween_property(u.body, "modulate", Color(3, 3, 3, 0.0), 0.3)
	t.parallel().tween_property(u.info, "modulate:a", 0.0, 0.2)
	t.tween_property(s, "position:y", u.home.y - 20, 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	for i in (3 if success else randi_range(1, 2)):
		t.tween_interval(0.25)
		t.tween_callback(sound.bind("card_wobble"))
		t.tween_property(s, "rotation", 0.35, 0.08)
		t.tween_property(s, "rotation", -0.35, 0.16)
		t.tween_property(s, "rotation", 0.0, 0.08)
	t.tween_interval(0.2)
	await t.finished
	sound("card_caught" if success else "card_broke")
	if success:
		create_tween().tween_property(s, "modulate:a", 0.0, 0.6)
		s.create_tween().tween_callback(s.queue_free).set_delay(0.7)
	else:
		s.queue_free()
		u.info.modulate.a = 1
		u.body.modulate = Color.WHITE

func _shake_screen() -> void:
	var t := create_tween()
	for i in 5:
		t.tween_property(field, "position", Vector2(randf_range(-9, 9), randf_range(-6, 6)), 0.04)
	t.tween_property(field, "position", Vector2.ZERO, 0.04)


# --- the end -----------------------------------------------------------------

func _finish() -> void:
	AudioPlayer.calling = 0.0
	for c in party:
		c.write_back()
	var lines: Array[String] = []
	var quiet: bool = sceneManager.battle_setup.get("quiet", false)
	if result == "won" and not quiet:
		if not instant:
			AudioPlayer.play_music_level("")
			# nobody was beaten, so nobody cheers
			if not (rule and rule.peaceful):
				AudioPlayer.sting("jingle_won")
		lines = _rewards()
		if lines.any(func(l): return "reached level" in l):
			sound("level_up", -4)
	if not quiet:
		# the hero always gets up again; monsters need a herb, or some rest
		player.health = maxi(player.health, maxi(1, player.max_health / 10))
	if result != "escaped" and not instant and not quiet:
		await _show_result(lines)
	if result == "won" and not quiet:
		await _evolutions()
	finished.emit(result)
	if report_result:
		sceneManager.end_battle(result)

func _rewards() -> Array[String]:
	var lines: Array[String] = []
	var xp := 0
	for f in defeated + captured:
		xp += f.species.xp_reward_at(f.lvl)
	lines.append("Everyone gains [color=#ffd76b]%d xp[/color]." % xp)
	var gained := player.gain_xp(xp)
	if gained > 0:
		lines.append("[color=#8cf07a]%s reached level %d![/color]  +%d HP  +%d damage" % [player._name, player.lvl, player.hp_grow, player.dmg_grow])
	for c in party:
		if c.slot and c.alive() and c.slot.gain_xp(xp) > 0:
			lines.append("[color=#8cf07a]%s reached level %d![/color]" % [c.name, c.slot.lvl])
	for c in captured:
		lines.append("%s joined you." % c.species._name)
	var found := {}
	for it in inv.roll_drops(defeated.size()):
		inv.add_item(it)
		found[it._name] = found.get(it._name, 0) + 1
	for n in found:
		lines.append("Found %s x%d." % [n, found[n]])
	return lines

func _show_result(lines: Array[String]) -> void:
	await wait(0.7)
	$HUD/Result/VBox/Title.text = "Victory!" if result == "won" else "Defeated..."
	if result == "lost":
		lines = ["Everything goes dark.", "Someone drags you back to the campfire. You wake up healed, and nothing was taken from you."]
		if party.size() == 1:
			lines.append("[color=#ffd76b]Fighting alone is hard. Captured monsters fight at your side.[/color]")
	result_text.text = "[center]%s[/center]" % "\n".join(lines)
	result_panel.show()
	result_panel.modulate.a = 0
	create_tween().tween_property(result_panel, "modulate:a", 1.0, 0.25)
	result_button.grab_focus()
	await result_button.pressed

func _evolutions() -> void:
	for c in party:
		if c.slot == null or not c.slot.can_evolve():
			continue
		var from := c.slot.species._name
		if not instant and await dialog.choose("", "%s wants to evolve into %s! Let it?" % [from, c.slot.species.evolution._name], ["Yes", "Not now"], "blue") == 1:
			continue
		c.slot.evolve()
		sound("level_up")
		if not instant:
			c.unit.body.modulate = Color(4, 4, 4)
			await wait(0.5)
			c.unit.setup(Combatant.from_slot(c.slot), c.unit.home)
			c.unit.flash(Color(4, 4, 4))
			await wait(0.6)
			await dialog.say("", "%s became %s!" % [from, c.slot.species._name], "green")
