class_name Field
## What the monsters that travel with you can do on the map. Everybody who is with you counts, also those who don't fight.
## The places themselves are put on the maps by their own scripts.

## Who can do what: a species, or the start of the names of a family
const WHO := {
	"dig": ["mole", "wolfearth"],
	"tunnel": ["mole"],
	"ferry": ["turtle", "skyray"],
	"burn": ["salamander", "wolffire", "PixieFire", "cinderwraith"],
	"light": ["moth"],
}


const WORDS := {
	"dig": "dig up what is buried", "tunnel": "widen a molehill for you", "ferry": "carry you over water",
	"burn": "burn brambles", "light": "light up dark holes",
}


## What this species can do on the map, for the monster book
static func can(sp: Enemy) -> String:
	var all := WHO.keys().filter(func(what): return WHO[what].any(func(w): return sp.id().begins_with(w))).map(func(what): return WORDS[what])
	return "" if all.is_empty() else "On the way it can %s." % " and ".join(all)

## The first one that can do it, or null
static func helper(what: String) -> monSlot:
	for m in inv.itemInventory.monsterlist:
		if WHO[what].any(func(w): return m.species.id().begins_with(w)):
			return m
	return null

## It comes out, does its work at that spot, and goes back
static func work(map: StoryMap, who: monSlot, at: Vector2, sound: String, dust := Color("866040")) -> void:
	# across from you, unless there is water or a tree
	var side := Vector2(26 if map.player_body.position.x < at.x else -26, 0)
	for other in [side, Vector2(0, -20), Vector2(side.x, 18), Vector2(0, 24)]:
		if map.player_body._is_free(at + other):
			side = other
			break
	var it := map.actor(who.species.id(), at + side, side.x < 0, false)
	it.play("run")
	map.look_at_point(at)
	for i in 3:
		Sfx.play(sound, -6, randf_range(0.85, 1.1))
		_dust(map, at, dust)
		var t := it.create_tween()
		t.tween_property(it, "position:y", at.y + 3, 0.12)
		t.tween_property(it, "position:y", at.y, 0.12)
		await map.pause(0.38)
	it.queue_free()

static func _dust(map: StoryMap, at: Vector2, color: Color) -> void:
	for i in 7:
		var d := ColorRect.new()
		d.color = color.darkened(randf_range(0, 0.35))
		d.size = Vector2(2, 2)
		d.position = at + Vector2(randf_range(-8, 8), 12)
		d.z_index = 5
		map.add_child(d)
		var t := d.create_tween()
		t.tween_property(d, "position", d.position + Vector2(randf_range(-14, 14), randf_range(-20, -6)), 0.2).set_ease(Tween.EASE_OUT)
		t.tween_property(d, "position:y", at.y + 14, 0.2).set_ease(Tween.EASE_IN)
		t.tween_callback(d.queue_free)

## Loose earth with something under it. what: the lines you read when it comes out, things: as in gift()
static func buried(map: StoryMap, id: String, at: Vector2, what: Array, things: Array, then := Callable()) -> void:
	var key := "dug_" + id
	var s := map.prop("dug_up" if player.flags.get(key, false) else "loose_earth", at)
	s.z_index = -1
	if player.flags.get(key, false):
		return
	map.add_interactable(at + Vector2(0, 8), "Look", func():
		var who := helper("dig")
		if who == null:
			await map.narrate(["Loose earth. Something is buried here, too deep for your hands."])
			return
		map.freeze()
		await map.narrate(["%s sniffs at the ground and starts to dig." % who.shown_name()])
		await work(map, who, at, "el_earth")
		player.flags[key] = true
		s.texture = map.texture("dug_up")
		map._remove_interactable(at + Vector2(0, 8))
		await map.narrate(what)
		if not things.is_empty():
			Sfx.play("chest")
			await map.gift(things)
		if then.is_valid():
			await then.call()
		map.release(), 30)

## A molehill, and the place where its tunnel comes out. Once it is open, everybody can go through, both ways
static func tunnel(map: StoryMap, id: String, from: Vector2, to: Vector2) -> void:
	var key := "tunnel_" + id
	var open: bool = player.flags.get(key, false)
	var a := map.prop("mole_hole" if open else "molehill", from)
	var b := map.prop("mole_hole" if open else "molehill", to)
	for s in [a, b]:
		s.z_index = -1
	var exits := [from + Vector2(0, 14), to + Vector2(0, 14)]
	if open:
		map.tunnels.append_array(exits)
	var go := func(where: Vector2):
		map.freeze()
		await sceneManager.fade(1.0, 0.35)
		map.player_body.position = where
		map.camera.reset_smoothing()
		await sceneManager.fade(0.0, 0.35)
		map.release()
	map.add_interactable(from + Vector2(0, 8), "Look", func():
		if player.flags.get(key, false):
			await go.call(exits[1])
			return
		var mole := helper("tunnel")
		if mole == null:
			var wolf := helper("dig")
			if wolf:
				await map.narrate(["%s digs until only its tail sticks out, and comes back up. The tunnel is too narrow for it." % wolf.shown_name()])
			else:
				await map.narrate(["A molehill, up to your knees. Cold air comes out of it. It must go a long way."])
			return
		map.freeze()
		await map.narrate(["%s puts its nose into the molehill, and gets very busy." % mole.shown_name()])
		await work(map, mole, from, "el_earth")
		player.flags[key] = true
		map.tunnels.append_array(exits)
		for s in [a, b]:
			s.texture = map.texture("mole_hole")
		await map.narrate(["Now the tunnel is wide enough for you too."])
		await go.call(exits[1]), 30)
	map.add_interactable(to + Vector2(0, 8), "Crawl back", func(): await go.call(exits[0]), 30)

## Two spots at the water, and somebody who carries you across, both ways.
## then: called with true when you get to "to", and with false when you are back at "from"
static func ferry(map: StoryMap, from: Vector2, to: Vector2, then := Callable()) -> void:
	for way in [[from, to, true], [to, from, false]]:
		var spot := map.add_interactable(way[0], "Cross the water", func():
			var who := helper("ferry")
			if who == null:
				await map.narrate(["The water is deep here. Nobody with you could carry you across."])
				return
			map.freeze()
			var hero := map.player_body
			var off: Vector2 = way[0].direction_to(way[1]) * 24
			var it := map.actor(who.species.id(), way[0] + off, way[1].x > way[0].x, false)
			it.play("run")
			it.z_index = -1
			hero.carried = true
			map.look_at_point(way[1])
			Sfx.play("oar", -4)
			var on := it.create_tween()
			on.tween_property(hero, "position", it.position + Vector2(0, -12), 0.4)
			await on.finished
			var time: float = way[0].distance_to(way[1]) / 55.0
			var t := it.create_tween().set_parallel()
			t.tween_property(it, "position", way[1] - off, time)
			t.tween_property(hero, "position", way[1] - off + Vector2(0, -12), time)
			while t.is_running():
				Sfx.play("oar", -8, randf_range(0.8, 1.0))
				await map.pause(0.7)
			var down := it.create_tween()
			down.tween_property(hero, "position", way[1], 0.4)
			await down.finished
			hero.carried = false
			it.queue_free()
			if then.is_valid():
				then.call(way[2])
			map.release(), 34)
		# nobody walks there
		spot["away"] = way[0] == to

## Thorns that keep everybody out, until somebody burns them. wide: how much of the way they block
static func brambles(map: StoryMap, id: String, at: Vector2, wide := 40.0, then := Callable()) -> void:
	var key := "burnt_" + id
	var s := map.prop("brambles_burnt" if player.flags.get(key, false) else "brambles", at)
	if player.flags.get(key, false):
		s.z_index = -1
		return
	var body := StaticBody2D.new()
	var c := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(wide, 14)
	c.shape = r
	c.position = Vector2(0, 9)
	body.add_child(c)
	s.add_child(body)
	map.add_interactable(at + Vector2(0, 8), "Look", func():
		var who := helper("burn")
		if who == null:
			await map.narrate(["Brambles, taller than you. The thorns are as long as your finger, and very dry."])
			return
		map.freeze()
		await map.narrate(["%s takes a deep breath." % who.shown_name()])
		await work(map, who, at, "el_fire", Color("ff9a4a"))
		player.flags[key] = true
		s.texture = map.texture("brambles_burnt")
		s.offset = Vector2(-(s.texture.get_width() / 2), 16 - s.texture.get_height())
		s.z_index = -1
		body.queue_free()
		map._remove_interactable(at + Vector2(0, 8))
		if then.is_valid():
			await then.call()
		map.release(), 34)

## A hole that is too dark to see into. what and things: as in buried()
static func dark(map: StoryMap, id: String, at: Vector2, what: Array, things: Array) -> void:
	var key := "seen_" + id
	map.prop("niche", at).z_index = -1
	map.add_interactable(at + Vector2(0, 14), "Look", func():
		var who := helper("light")
		if who == null:
			await map.narrate(["A low hole in the rock. It is too dark to see what is in there."])
			return
		map.freeze()
		var it := map.actor(who.species.id(), at + Vector2(24, -6), false, false)
		it.play("run")
		var glow := PointLight2D.new()
		glow.texture = map.texture("light")
		glow.color = Color("ffe09a")
		glow.texture_scale = 1.6
		glow.energy = 0.0
		it.add_child(glow)
		var t := it.create_tween().set_parallel()
		t.tween_property(it, "position", at + Vector2(8, -2), 0.8)
		t.tween_property(glow, "energy", 1.1, 0.8)
		await t.finished
		await map.narrate(what)
		if not player.flags.get(key, false):
			player.flags[key] = true
			if not things.is_empty():
				Sfx.play("chest")
				await map.gift(things)
		it.queue_free()
		map.release(), 34)
