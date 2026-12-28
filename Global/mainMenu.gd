extends CanvasLayer
## The pause menu (Esc): items, monsters, saving and loading

@onready var root: Control = $Root
@onready var main: VBoxContainer = $Root/Panel/HBox/Main
@onready var page: VBoxContainer = $Root/Panel/HBox/Page/Scroll/List
@onready var title: Label = $Root/Panel/HBox/Page/Title
@onready var info: Label = $Root/Panel/HBox/Page/Info

var _refresh := Callable()
var _last_button: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	root.hide()
	main.get_node("Resume").pressed.connect(close)
	main.get_node("Items").pressed.connect(_open.bind(show_items))
	main.get_node("Monsters").pressed.connect(_open.bind(show_monsters))
	main.get_node("Journal").pressed.connect(_open.bind(show_journal))
	main.get_node("Save").pressed.connect(_save)
	main.get_node("Settings").pressed.connect(_open.bind(show_settings))
	main.get_node("Load").pressed.connect(_open.bind(_ask_load))
	main.get_node("Quit").pressed.connect(_open.bind(_ask_quit))

func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		if root.visible and event.is_action_pressed("interact"):
			var f := get_viewport().gui_get_focus_owner()
			if f is Button and not f.disabled:
				get_viewport().set_input_as_handled()
				f.pressed.emit()
		return
	if root.visible:
		get_viewport().set_input_as_handled()
		# from a page, first go back to the list on the left
		var focused := get_viewport().gui_get_focus_owner()
		if _last_button and focused and page.is_ancestor_of(focused):
			_last_button.grab_focus()
		else:
			close()
	elif not (sceneManager.in_battle() or sceneManager.busy or dialog.is_open) and sceneManager.map() and not sceneManager.map().player_body.frozen:
		get_viewport().set_input_as_handled()
		open()

func open() -> void:
	get_tree().paused = true
	root.show()
	main.get_node("Load").disabled = not player.has_save()
	show_party()
	main.get_node("Resume").grab_focus()

func close() -> void:
	Sfx.play("ui_back")
	root.hide()
	get_tree().paused = false

func _open(what: Callable) -> void:
	var f := get_viewport().gui_get_focus_owner()
	if f and main.is_ancestor_of(f):
		_last_button = f
		for b in main.get_children():
			b.remove_theme_color_override("font_color")
		# so you can see which page is open
		f.add_theme_color_override("font_color", Color("ffd76b"))
	_refresh = what
	what.call()
	_focus_page()

func _focus_page() -> void:
	var all := _focusable()
	if not all.is_empty():
		all[0].grab_focus()

func _focusable() -> Array:
	return page.find_children("*", "Control", true, false).filter(func(c):
		return c.focus_mode == Control.FOCUS_ALL and not c.is_queued_for_deletion() and not (c is Button and c.disabled))

## Shows the page once more, with the same button selected
func _again(wanted := "") -> void:
	var f := get_viewport().gui_get_focus_owner()
	var index := _focusable().find(f)
	_refresh.call()
	var all := _focusable()
	for c in all:
		if wanted != "" and c.name == wanted:
			c.grab_focus()
			return
	if not all.is_empty():
		all[clampi(index, 0, all.size() - 1)].grab_focus()

## A piece of text you can walk to with the keys, so that long pages scroll
func _entry(head: String, text: String, color: Color, faded := false) -> void:
	var p := PanelContainer.new()
	p.focus_mode = Control.FOCUS_ALL
	var plain := StyleBoxFlat.new()
	plain.bg_color = Color(0, 0, 0, 0)
	plain.set_content_margin_all(8)
	plain.border_color = Color("b88f4c")
	var chosen: StyleBoxFlat = plain.duplicate()
	chosen.bg_color = Color(0.95, 0.75, 0.4, 0.12)
	chosen.border_width_left = 3
	p.add_theme_stylebox_override("panel", plain)
	p.focus_entered.connect(p.add_theme_stylebox_override.bind("panel", chosen))
	p.focus_exited.connect(p.add_theme_stylebox_override.bind("panel", plain))
	var v := VBoxContainer.new()
	var h := _label(head, 21)
	h.modulate = color
	v.add_child(h)
	var t := _label(text, 16)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	v.modulate.a = 0.6 if faded else 1.0
	p.add_child(v)
	page.add_child(p)

func _clear(new_title: String, text := "") -> void:
	title.text = new_title
	info.text = text
	for c in page.get_children():
		page.remove_child(c)
		c.queue_free()

func _button(text: String, action: Callable, disabled := false) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = disabled
	b.pressed.connect(action)
	return b

func _label(text: String, font_size := 19) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

func _picture(texture: Texture2D, height := 64, painted := false) -> TextureRect:
	var t := TextureRect.new()
	t.texture = texture
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if painted else CanvasItem.TEXTURE_FILTER_NEAREST
	t.custom_minimum_size = Vector2(height, height)
	return t

## The drawn part of a monster's first frame
func _portrait(sp: Enemy) -> Texture2D:
	return _drawn_part(sp.battle_frames if sp.battle_frames else sp.animatedSprite)

func _drawn_part(frames: SpriteFrames) -> Texture2D:
	var img := frames.get_frame_texture("idle", 0).get_image()
	img = img.get_region(img.get_used_rect())
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _row(texture: Texture2D, text: String, small: String, painted := false) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	h.add_child(_picture(texture, 64, painted))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(_label(text))
	var s := _label(small, 15)
	s.modulate.a = 0.75
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(s)
	h.add_child(v)
	page.add_child(h)
	return h


## Everybody who fights, and how they are doing
func show_party() -> void:
	var alone := inv.party().is_empty()
	_clear("Your party", "You are on your own for now." if alone else "The ones who fight, and how they are doing.")
	page.add_child(_member(_drawn_part(BattleUnit.hero_frames()), true, player._name, player.lvl, "Damage %d   Armor %d   Critical %d%%" % [player.damage, player.armor, player.critc],
			player.health, player.max_health, player.mp, player.max_mp, player.xp))
	for m in inv.party():
		var kind := m.species.element.capitalize() if m.species.element != "none" else "No element"
		page.add_child(_member(_portrait(m.species), m.species.battle_frames != null, m.shown_name(), m.lvl, "%s   Damage %d" % [kind, m.damage()],
				m.hp, m.max_hp(), m.mp, m.max_mp(), m.xp))
	page.add_child(_button("Your moves", _open.bind(show_moves)))

func show_moves() -> void:
	_clear("Your moves", "You find new ones on the road, and as you grow.")
	page.add_child(_button("Back", _back_to_main))
	for a in player._abilities:
		_entry("%s  (%d MP)" % [a._name, a.mp], ("" if a.eff_1_ele == "none" else a.eff_1_ele.capitalize() + ". ") + a.description, Color("ffe2a8"))

func _member(texture: Texture2D, painted: bool, who: String, lvl: int, about: String, hp: int, max_hp: int, mp: int, max_mp: int, xp: int) -> PanelContainer:
	var card := PanelContainer.new()
	var back := StyleBoxFlat.new()
	back.bg_color = Color(1, 1, 1, 0.045)
	back.border_color = Color(0.79, 0.62, 0.34, 0.28)
	back.set_border_width_all(1)
	back.set_corner_radius_all(6)
	back.set_content_margin_all(8)
	card.add_theme_stylebox_override("panel", back)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	card.add_child(h)
	h.add_child(_picture(texture, 72, painted))
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(left)
	left.add_child(_label("%s  Lv %d" % [who, lvl], 21))
	var how := _label(_condition(hp, max_hp), 16)
	how.modulate = BattleUnit.hp_color(float(hp) / max_hp)
	left.add_child(how)
	var small := _label(about, 15)
	small.modulate.a = 0.75
	left.add_child(small)
	var bars := VBoxContainer.new()
	bars.alignment = BoxContainer.ALIGNMENT_CENTER
	bars.add_theme_constant_override("separation", 3)
	left.add_theme_constant_override("separation", 0)
	h.add_child(bars)
	bars.add_child(_bar("HP", hp, max_hp, BattleUnit.hp_color(float(hp) / max_hp)))
	bars.add_child(_bar("MP", mp, max_mp, Color("4f8fe0")))
	bars.add_child(_bar("XP", xp, calc.xp_needed(lvl), Color("b88f4c")))
	if hp <= 0:
		h.modulate.a = 0.6
	return card

static func _condition(hp: int, max_hp: int) -> String:
	var part := float(hp) / max_hp
	return "Fainted" if hp <= 0 else "Badly hurt" if part <= 0.25 else "Hurt" if part <= 0.6 else "A few scratches" if part < 1.0 else "Fine"

func _bar(what: String, now: int, most: int, color: Color) -> HBoxContainer:
	var h := HBoxContainer.new()
	var name_of := _label(what, 15)
	name_of.size_flags_horizontal = Control.SIZE_FILL
	name_of.custom_minimum_size.x = 28
	h.add_child(name_of)
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(220, 20)
	b.max_value = maxi(1, most)
	b.value = now
	var empty := StyleBoxFlat.new()
	empty.bg_color = Color(0, 0, 0, 0.5)
	empty.set_corner_radius_all(5)
	var full: StyleBoxFlat = empty.duplicate()
	full.bg_color = color
	b.add_theme_stylebox_override("background", empty)
	b.add_theme_stylebox_override("fill", full)
	var t := _label("%d / %d" % [now, most], 14)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.add_theme_constant_override("outline_size", 5)
	t.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.08))
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.add_child(t)
	h.add_child(b)
	return h

func show_items() -> void:
	_clear("Items", "Capture Cards only work in battle." if player.can_capture() else "Things you can use right now.")
	if inv.itemInventory.list.is_empty():
		page.add_child(_label("Your bag is empty."))
	for s in inv.itemInventory.list:
		var row := _row(s._item.texture, "%s  x%d" % [s._item._name, s.amount], s._item.description)
		if not s._item.effects.has("Capture"):
			row.add_child(_button("Use", _choose_target.bind(s._item)))

func _choose_target(it: item) -> void:
	_refresh = _choose_target.bind(it)
	if inv.count(it) == 0:
		_refresh = show_items
		_again()
		return
	_clear("Use %s on..." % it._name, "%d left" % inv.count(it))
	page.add_child(_target_button(it, player._name, player.health, player.max_health, player.mp, player.max_mp, func(hp, mp):
		player.health = hp
		player.mp = mp))
	for m in inv.itemInventory.monsterlist:
		page.add_child(_target_button(it, m.shown_name(), m.hp, m.max_hp(), m.mp, m.max_mp(), func(hp, mp):
			m.hp = hp
			m.mp = mp))
	page.add_child(_button("Back", func():
		_refresh = show_items
		_again()))
	_focus_page()

func _target_button(it: item, who: String, hp: int, max_hp: int, mp: int, max_mp: int, apply: Callable) -> Button:
	var after := item_result(it, hp, max_hp, mp, max_mp)
	return _button("%s     HP %d / %d     MP %d / %d" % [who, hp, max_hp, mp, max_mp], func():
		inv.sub_item(it)
		apply.call(after.x, after.y)
		_again(), after == Vector2i(hp, mp))

## What hp and mp become when this item is used outside of battle
static func item_result(it: item, hp: int, max_hp: int, mp: int, max_mp: int) -> Vector2i:
	if hp <= 0:
		if it.effects.has("Revive"):
			hp = maxi(1, roundi(max_hp * it.effects["Revive"]))
		return Vector2i(hp, mp)
	if it.effects.has("Heal"):
		hp = mini(max_hp, hp + calc.potion(it.effects["Heal"], max_hp))
	mp = mini(max_mp, mp + int(it.effects.get("Mana", 0)))
	return Vector2i(hp, mp)

func show_monsters() -> void:
	var list := inv.itemInventory.monsterlist
	_clear("Monsters", "The first %d fight at your side." % inv.PARTY_SIZE)
	if player.flags.get("has_book", false):
		page.add_child(_button("Monster book", func():
			_refresh = show_book
			show_book()
			_focus_page()))
	if list.is_empty():
		page.add_child(_label("You have no monsters yet. Weaken one in battle and use a Capture Card on it." if player.can_capture()
				else "Nobody travels with you yet."))
	for i in list.size():
		var m := list[i]
		var row := _row(_portrait(m.species),
				"%s%s  Lv %d" % ["[Party] " if i < inv.PARTY_SIZE else "", m.shown_name(), m.lvl], _about(m), m.species.battle_frames != null)
		var four := GridContainer.new()
		four.columns = 2
		four.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(four)
		four.add_child(_button("Up", func():
			inv.swap_monsters(i, i - 1)
			_again("Up%d" % (i - 1) if i > 1 else "Down0"), i == 0))
		four.get_child(-1).name = "Up%d" % i
		four.add_child(_button("Name", _rename.bind(i)))
		four.add_child(_button("Down", func():
			inv.swap_monsters(i, i + 1)
			_again("Down%d" % (i + 1) if i < list.size() - 2 else "Up%d" % (i + 1)), i == list.size() - 1))
		four.get_child(-1).name = "Down%d" % i
		four.add_child(_button("Release", _ask_release.bind(i)))
		for b in four.get_children():
			b.add_theme_font_size_override("font_size", 16)
			b.custom_minimum_size = Vector2(104, 36)

func _about(m: monSlot) -> String:
	var kind := ("" if m.nickname == "" else m.species._name + ", ") + (m.species.element if m.species.element != "none" else "no element")
	var text := "%s     HP %d / %d     Damage %d" % [kind.capitalize() if m.nickname == "" else kind, m.hp, m.max_hp(), m.damage()]
	text += "\nMoves: " + ", ".join(m.moves().map(func(a): return a._name))
	if m.species.evolution:
		text += "     Changes at level %d" % m.species.evo_lvl
	text += "\nXP %d / %d" % [m.xp, calc.xp_needed(m.lvl)]
	if m.met != "":
		text += "     Met in: %s, level %d" % [quests.place(m.met), m.met_lvl]
	return text

func _rename(i: int) -> void:
	var m := inv.itemInventory.monsterlist[i]
	_clear("What will you call it?", "Leave it empty to call it %s." % m.species._name)
	var line := LineEdit.new()
	line.text = m.nickname
	line.max_length = 14
	line.custom_minimum_size = Vector2(320, 48)
	page.add_child(line)
	var done := func(_t := ""):
		m.nickname = line.text.strip_edges()
		if m.nickname == m.species._name:
			m.nickname = ""
		_refresh = show_monsters
		show_monsters()
		_focus_page()
	line.text_submitted.connect(done)
	page.add_child(_button("OK", done))
	# or the key that opened this ends up in the name
	await get_tree().process_frame
	if is_instance_valid(line):
		line.grab_focus()

func show_book() -> void:
	var known := MonsterBook.LINES.keys().filter(func(id): return player.book.has(id))
	var caught := known.filter(func(id): return player.book[id].get("caught", false))
	_clear("Monster book", "Met %d of %d, and %d of them have travelled with you." % [known.size(), MonsterBook.LINES.size(), caught.size()])
	page.add_child(_button("Back", func():
		_refresh = show_monsters
		show_monsters()
		_focus_page()))
	for id in MonsterBook.LINES:
		var sp := Enemy.by_id(id)
		var seen: bool = id in known
		var small := "You haven't met this one."
		if seen:
			small = MonsterBook.LINES[id] if id in caught else "Travel with one to find out more."
			if player.book[id].get("hit", false):
				small += "\n" + _weakness(sp.element)
			if id in caught or player.book[id].get("hit", false):
				small += MonsterBook.habit(sp)
			if id in caught and Field.can(sp) != "":
				small += "\n" + Field.can(sp)
		var row := _row(_portrait(sp), "%s%s" % [sp._name if seen else "???", "  (%s)" % sp.element if seen and sp.element != "none" else ""], small, sp.battle_frames != null)
		row.focus_mode = Control.FOCUS_ALL
		row.focus_entered.connect(func(): row.modulate = Color(1.25, 1.15, 0.85))
		row.focus_exited.connect(func(): row.modulate = Color.WHITE)
		if not seen:
			row.get_child(0).modulate = Color(0, 0, 0, 0.75)

func _weakness(element: String) -> String:
	var strong := calc.strong_against.keys().filter(func(e): return element in calc.strong_against[e])
	return "Nothing works especially well on it." if strong.is_empty() else "Weak against %s." % " and ".join(strong)

func show_journal() -> void:
	_clear("Journal", "What people have asked of you.")
	_entry("The road so far", quests.main_objective(), Color("ffe2a8"))
	for id in quests.LIST.keys().filter(quests.active):
		_entry(quests.LIST[id]["title"], quests.objective(id), Color("ffd76b"))
	for id in Secrets.LIST.keys().filter(func(i): return Secrets.known(i) and not Secrets.found(i)):
		_entry("A riddle: " + Secrets.LIST[id]["name"].to_lower(), Secrets.LIST[id]["riddle"], Color("a9ecff"))
	if range(3).all(quests.heard):
		_entry("A note from the last knot", StoryMap.NOTE, Color("a9ecff"))
	for id in quests.LIST.keys().filter(quests.done):
		_entry(quests.LIST[id]["title"] + "  (done)", quests.objective(id), Color("8cf07a"), true)
	if OS.is_debug_build():
		# only when started from the editor, to try a part of the story without playing up to it
		page.add_child(_button("Jump to a chapter (testing)", _open.bind(_chapters)))

func _chapters() -> void:
	_clear("Jump to a chapter", "Changes this game. Load your save to undo it.")
	for c in quests.CHAPTERS:
		page.add_child(_button(c["title"], func():
			close()
			quests.jump(c)))

func _confirm(question: String, text: String, yes: Callable, no: Callable) -> void:
	_clear(question, text)
	page.add_child(_button("No", no))
	page.add_child(_button("Yes", yes))
	_focus_page()

func _back_to_main() -> void:
	show_party()
	main.get_node("Resume").grab_focus()

func _ask_release(i: int) -> void:
	_confirm("Release %s?" % inv.itemInventory.monsterlist[i].shown_name(), "It goes back into the wild. This can't be undone.",
		func():
			inv.release_monster(i)
			_again(),
		_again)

func _save() -> void:
	dialog.toast("Game saved" if player.save_game() else "Saving failed")
	main.get_node("Load").disabled = not player.has_save()

func _ask_load() -> void:
	_clear("Load", "Everything since then is lost.")
	page.add_child(_button("Back", _back_to_main))
	for s in player.saves():
		page.add_child(_button(save_text(s), func():
			close()
			if not player.load_game(s["path"]):
				dialog.toast("That save can't be loaded")))

## Such as "Campfire: The dead lands, level 18, 3:20 played"
static func save_text(s: Dictionary) -> String:
	var d: Dictionary = s["data"]
	var minutes := int(d.get("played", 0) / 60.0)
	return "%s: %s, level %d, %d:%02d played" % ["Automatic" if s["path"] == player.auto_path() else "Your save",
			quests.place(d["scene"]), int(d["lvl"]), minutes / 60, minutes % 60]

func last_saved() -> String:
	var all := player.saves()
	if all.is_empty() or all[0]["at"] == 0:
		return "a long time ago"
	var minutes := int((Time.get_unix_time_from_system() - all[0]["at"]) / 60)
	return "just now" if minutes < 1 else "a minute ago" if minutes == 1 else "%d minutes ago" % minutes if minutes < 120 else "%d hours ago" % (minutes / 60)

func show_settings() -> void:
	_clear("Settings", "Left and right change a setting.")
	settings.add_rows(page)

func _ask_quit() -> void:
	_confirm("Quit the game?", "The game saves itself now and then. The last time was %s." % last_saved(), func(): get_tree().quit(), _back_to_main)
