extends StoryMap
## The deep forest. Past Bedtime: the oldest ent can't sleep, because there hasn't been an autumn here for three
## hundred years. Five mushrooms are his night lights; each one also switches its two neighbours.

const GNOME := "Bartel"
const ENT := "Grandfather Ent"
## Which mushrooms are lit at the start, one bit each
const RING_START := 0b01001

const AUTUMN := preload("res://enemy_spriteframes/elder_autumn_map.tres")

var ring: Array[Sprite2D] = []
var sleeper: AnimatedSprite2D


func _setup() -> void:
	add_exit($Forest2Exit, "res://Scenes/Forest/Forest.tscn", Vector2(-34, -16))
	add_chest($item_1, inv.item_id[5], 2)
	Field.brambles(self, "deep", Vector2(1408, 180), 60)
	add_chest($Item_2, inv.item_id[4], 1)
	add_chest($ChestDeep, inv.item_id[3], 3)
	actor("kabout", $Gnome.position, false)
	add_interactable($Gnome.position, "Talk", _gnome, 40)
	mark($Gnome.position + Vector2(0, -10), func(): return Tonight.can_ask("gnome") or quests.stage("bedtime") in [0, 2])
	sleeper = actor("elder_ent", $Sleeper.position)
	add_interactable($Sleeper.position + Vector2(0, 10), "Talk", _ent, 48)
	if quests.stage("bedtime") >= 2:
		_sleep()
	for i in 5:
		var at: Vector2 = get_node("Ring%d" % i).position
		var s := prop("shroom_off", at)
		var l := PointLight2D.new()
		l.name = "Light"
		l.texture = texture("light")
		l.texture_scale = 1.3
		l.color = Color("5fe0f0")
		s.add_child(l)
		ring.append(s)
		add_interactable(at, "Touch", _touch.bind(i), 34)
	_show_ring()
	if Secrets.around("stone"):
		prop("post", SIT)
		add_interactable(SIT + Vector2(0, 6), "Read", _sit, 34)

# --- a secret: sit still -----------------------------------------------------

## West of the pond
const SIT := Vector2(192, 270)
const TEN := 10.0
var _sitting := false

func _sit() -> void:
	if _sitting:
		return
	await Secrets.read("stone")
	if await dialog.choose("", "The grass here is flat, as if somebody often sits in it.", ["Sit down", "Walk on"]) == 1:
		return
	_sitting = true
	# nobody sees a stone
	player_body.grace(TEN + 2.0)
	dialog.toast("You sit down. Don't move")
	var at := player_body.position
	var time := 0.0
	while time < TEN:
		await get_tree().physics_frame
		time += get_physics_process_delta_time()
		if player_body.position.distance_to(at) > 2:
			_sitting = false
			dialog.toast("You moved. Something in the trees moves as well")
			return
	_sitting = false
	if Secrets.around("stone"):
		await Secrets.meet(self, "stone", SIT + Vector2(34, 0))

func lit() -> int:
	return int(player.flags.get("ring", RING_START))

func _show_ring() -> void:
	for i in 5:
		var on := lit() >> i & 1 == 1
		ring[i].texture = texture("shroom_on" if on else "shroom_off")
		ring[i].get_node("Light").visible = on

func _touch(i: int) -> void:
	if quests.stage("bedtime") >= 2:
		await narrate(["The mushroom glows softly."])
		return
	var now := lit()
	for j in [i, (i + 1) % 5, (i + 4) % 5]:
		now ^= 1 << j
	player.flags["ring"] = now
	_show_ring()
	if now == 0b11111:
		await _goodnight()

func _goodnight() -> void:
	freeze()
	await pan(sleeper.position + Vector2(0, 20), 1.2)
	await narrate(["All five mushrooms glow. In the clearing, something large moves."])
	await narrate(["BEDTIME? NO. I AM NOT TIRED."], ENT)
	await pan(Vector2.INF, 0.5)
	release()
	fight_then({"enemies": ["elder_ent"], "lvl": Areas.STORY["ent"], "can_escape": true, "rule": BossRule.new("Grandfather Ent", {
		0.75: ["I AM NOT TIRED."],
		0.5: ["I WAS ONLY RESTING MY EYES."],
		0.25: ["ONE MORE STORY..."]}, 0.88, true)}, _asleep,
		# lost or ran away: the lights go out again
		func():
			player.flags["ring"] = RING_START
			_show_ring())

func _asleep() -> void:
	freeze()
	await arrived()
	quests.advance("bedtime", 2)
	await narrate(["All right... perhaps a little... tired..."], ENT)
	await _turn()
	await narrate(["From top to bottom his leaves turn orange. Then he is asleep."])
	release()

## The colour runs down through his leaves
func _turn() -> void:
	var autumn := AUTUMN.get_frame_texture("idle", 0)
	var over := Sprite2D.new()
	over.texture = autumn
	over.centered = sleeper.centered
	over.offset = sleeper.offset
	over.flip_h = sleeper.flip_h
	over.region_enabled = true
	var size := autumn.get_size()
	over.region_rect = Rect2(0, 0, size.x, 0)
	sleeper.stop()
	sleeper.frame = 0
	sleeper.add_child(over)
	var t := create_tween()
	t.tween_property(over, "region_rect", Rect2(Vector2.ZERO, size), 0.1 if dialog.auto else 3.5)
	await t.finished
	over.queue_free()
	_sleep()

func _sleep() -> void:
	sleeper.sprite_frames = AUTUMN
	sleeper.play("idle")
	sleeper.pause()
	sleeper.modulate = Color(0.8, 0.8, 0.95)

func _ent() -> void:
	if quests.stage("bedtime") >= 2:
		await narrate(["He is fast asleep. A few orange leaves lie around him."])
	else:
		await narrate(["IS IT AUTUMN YET? NO? THEN I STAY UP."], ENT)

func _gnome() -> void:
	freeze()
	if await Tonight.ask("gnome", ["Everything with legs has left the forest! Only Grandfather is still here, and he's snoring.", "Singing somebody to sleep? That's my JOB. Where do I have to be?"]):
		release()
		return
	if quests.stage("bedtime") == 2:
		await narrate(["Listen! He's snoring!",
			"And his leaves are orange! I've never seen that before. Nothing here ever changes colour."], GNOME)
		await narrate(["Here, this is the story we tell the little ones. It works on monsters too."], GNOME)
		quests.finish("bedtime")
		player.learn("bedtimeStory_1")
		await dialog.say("", "You learned Bedtime Story! It puts one enemy to sleep.", "green")
		inv.add_item(inv.item_id[5], 2)
		inv.add_item(inv.item_id[0], 3)
		await dialog.say("", "Got %s x2 and %s x3!" % [inv.item_id[5]._name, inv.item_id[0]._name], "green")
	elif quests.done("bedtime"):
		await narrate(["Shh! He's asleep. You can rest here as well, if you like."], GNOME)
		player.full_heal()
		await dialog.say("", "You are fully healed.", "green")
	elif quests.stage("bedtime") == 0:
		await narrate(["Are you any good at putting people to bed?",
			"Grandfather Ent hasn't slept for as long as I can remember. He's in the clearing to the north, and he's in a terrible mood."], GNOME)
		await narrate(["There is a ring of five mushrooms on the big clearing. When they all glow, it's bedtime. But if you touch one, the ones next to it change as well. I never get it right."], GNOME)
		quests.advance("bedtime", 1)
	else:
		await narrate(["All five have to glow. If you touch one, the ones next to it change as well."], GNOME)
	release()
