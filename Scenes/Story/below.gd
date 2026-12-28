extends StoryMap
## Under the shrine, in the gap of the world: what is left of the Caller. The end of The Wrong Note.
## Everybody waits at the lamp. Further north lies the shell.

const FRIENDS := ["Friend0", "Friend1", "Friend2", "Friend3", "Friend4"]
## Behind this line it notices you
const LINE := 640.0
const SWEET := "A small voice"
const BIG := "The Caller"

var _people := {}
var _friends: Array[Node2D] = []
var _talks: Array[Dictionary] = []
var _huge: Sprite2D


func _setup() -> void:
	player_body.disabled_spawn = true
	$Exit.body_entered.connect(func(body):
		if body == player_body and not sceneManager.busy and not dialog.is_open and not player_body.frozen:
			sceneManager.goto_scene(UNDERTOWN if Tonight.now() else RIVER))
	add_interactable($Rest.position, "Rest", _rest, 34)
	add_interactable($Sing.position + Vector2(0, 14), "Sing" if Tonight.now() else "Listen", _sing, 52)
	if not Tonight.now():
		return
	$Egg.texture = texture("egg_awake")
	var light := $EggLight.create_tween().set_loops()
	light.tween_property($EggLight, "energy", 1.5, 0.35)
	light.tween_property($EggLight, "energy", 0.8, 0.5)
	var ready: bool = player.flags.get("below_seen", false)
	var spot := "Spot" if ready else "Wait"
	_people = {
		"azuur": actor("azuur", get_node("Azuur" + spot).position, true),
		"joris": actor("hooded_figure", get_node("Joris" + spot).position),
	}
	if not player.flags.get("murr_dead", false):
		_people["murr"] = actor("murr", get_node("Murr" + spot).position)
	_people["roy"] = prop("skull", get_node("Roy" + spot).position)
	var i := 0
	for f in Tonight.coming():
		var at: Vector2 = get_node(("Stand%d" if ready else "Friend%d") % i).position
		_friends.append(prop("town_maud", at) if f == "maud" else actor(Tonight.FRIENDS[f][1], at, at.x < 480))
		i += 1
	if ready:
		mark($Sing.position + Vector2(0, -90))
	else:
		_waiting()

func _enter() -> void:
	if not Tonight.now() or player.flags.get("below_met", false):
		return
	player.flags["below_met"] = true
	# whoever loses here wakes up beside the lamp
	player.flags["camp"] = [scene_file_path, $Rest.position.x, $Rest.position.y + 24]
	freeze()
	await arrived()
	await narrate(["There you are. We came down along the wall."], "Joris")
	if _friends.is_empty():
		await narrate(["This is everybody. Take your time. When you walk on, it will see you."], "Joris")
	else:
		await narrate(["And look who followed us. I've never had this many people waiting for me.", "Take your time. When you walk on, it will see you."], "Joris")
	release()

func _rest() -> void:
	player.rest()
	await player.choose_moves()
	await dialog.say("", "You sit down by the lamp. Everyone is fully healed, and the game is saved.", "green")

## What they say while they wait
func _waiting() -> void:
	_say_at(_people["azuur"], "Azuur", ["I keep counting the bells. Six. I can still hear all six."])
	_say_at(_people["joris"], "Joris", ["It will be sweet at first. It was sweet to my mother, too. She put more wood on the fire for it, and it didn't even need wood."])
	_say_at(_people["roy"], "Roy's skull", ["Four notes. Low, left... I know them. I KNOW them.", "If I hear her voice down there, tell me it isn't her. Say it out loud."])
	if _people.has("murr"):
		_say_at(_people["murr"], "Murr", ["The last time I was this close to it, I said yes.", "Ask me something. Anything. It helps."])
	var lines := {
		"pixie": ["I'm not supposed to be here! I told them I was going to pick flowers."],
		"quill": ["I'm writing it all down. This time somebody should."],
		"gnome": ["I brought the bedtime story. You never know."],
		"grakk": ["It called my father away from his trees. I want to see what he left them for."],
		"maud": ["I got past the well. I got past ALL of it. What else is there to be afraid of?"],
	}
	var i := 0
	for f in Tonight.coming():
		_say_at(_friends[i], Tonight.FRIENDS[f][2], lines[f], "cyan" if f == "pixie" else "black")
		i += 1

func _say_at(who: Node2D, called: String, lines: Array, color := "black") -> void:
	_talks.append(add_interactable(who.position + Vector2(0, 6), "Talk", func(): await narrate(lines, called, color), 30))

func _physics_process(_delta: float) -> void:
	if Tonight.now() and not player.flags.get("below_seen", false) and player_body.position.y < LINE and player_body.can_move():
		_meet()

## They all take their places, and it wakes up
func _meet() -> void:
	freeze()
	player.flags["below_seen"] = true
	for t in _talks:
		interactables.erase(t)
	await sceneManager.fade(1.0, 0.6)
	player_body.position = Vector2(480, 440)
	look("up")
	for p in _people:
		_people[p].position = get_node(p.capitalize() + "Spot").position
	for i in _friends.size():
		_friends[i].position = get_node("Stand%d" % i).position
	camera.reset_smoothing()
	await sceneManager.fade(0.0, 0.8)
	await pan($Egg.position + Vector2(0, 30), 1.6)
	await narrate(["Something small lies in the gap, curled up in a shell. It looks up at you."])
	dialog.picture(load("res://enemy_spriteframes/sleeper_battle.tres").get_frame_texture("idle", 0), 1.0)
	await narrate(["You came! Nobody ever comes.", "It's so dark here. And they are all so angry with me. Why are they angry?"], SWEET)
	await narrate(["You were cold, remember? You were lying by the river, all alone, with wet boots. I made a fire for you."], SWEET)
	await narrate(["You never told anybody about the boots."])
	await narrate(["You've lost your name, too. That's so sad. I know where it is."], SWEET)
	Sfx.play("crystal")
	await narrate(["It hums two notes. You have heard them before, in the forest."])
	await narrate(["That's how it starts. Pick me up, and I'll tell you the rest. Please?"], SWEET)
	if await dialog.choose("", "It holds up its paws.", ["Pick it up", "Don't answer"]) == 0:
		dialog.picture(null)
		await narrate(["You are already bending down. It says the beginning of a name, and your legs start to walk by themselves."])
		await narrate(["Then somebody grabs you by the collar."])
		await narrate(["No. No, no. I've seen that look before.", "%s. You told me yourself. Say it." % player._name], "Joris")
	else:
		dialog.picture(null)
	AudioPlayer.play_music_level("")
	await pause(1.0)
	await narrate(["No?"], SWEET)
	await _grow()
	await narrate(["THEN I WILL CALL THE OTHERS."], BIG)
	if _people.has("murr"):
		await narrate(["It gets bigger if you hit it. So don't. I'll hold the crack. SING!"], "Murr")
	else:
		await narrate(["Somebody strong should hold that crack. But who?"], "Joris")
		await narrate(["Nobody answers. You push the pole of your banner into the crack. It bends."])
	await narrate(["Stay together. If one of us stops, help them. That's all it is."], "Azuur")
	await pan(Vector2.INF, 0.6)
	zoom(1.0, 0.4)
	player_body.frozen = false
	_fight()

## The shell bursts, and what comes out of it doesn't stop
func _grow() -> void:
	Sfx.play("stomp", 0, 0.5)
	shake(4.0, 0.8)
	await pause(0.8)
	zoom(0.84, 2.4)
	$Egg.hide()
	_huge = prop("caller", $Egg.position + Vector2(0, 14))
	_huge.z_index = 1
	Sfx.play("call", 2, 0.7)
	AudioPlayer.calling = 1.0
	shake(8.0, 2.4)
	var t := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_huge, "scale", Vector2.ONE, 2.2).from(Vector2(0.12, 0.12))
	t.parallel().tween_property($EggLight, "texture_scale", $EggLight.texture_scale * 1.7, 2.2)
	for i in 5:
		Sfx.play("hit_big", -2, 0.5)
		await pause(0.44)
	create_tween().tween_property(AudioPlayer, "calling", 0.0, 1.0)

func setup_fight() -> Dictionary:
	var rule := ChoirRule.new()
	rule.murr_sings = not player.flags.get("murr_dead", false)
	rule.friends = Tonight.coming().size()
	return {"enemies": ["wolfelec_evo2", "caller", "wolffire_evo2"], "lvl": Areas.STORY["caller"], "can_escape": false, "as_is": true, "music": "sleeper",
			"foe_spots": [Vector2(900, 650), Vector2(1190, 580), Vector2(1470, 665)],
			"guests": [Enemy.by_id("azuur"), Enemy.by_id("roy_young")], "rule": rule}

func _sing() -> void:
	if not Tonight.now():
		await narrate(["It breathes slowly. The shell has closed."])
		return
	if await dialog.choose("", "It is awake, and it is waiting. Everyone is looking at you.", ["Sing", "Not yet"]) == 1:
		return
	_fight()

func _fight() -> void:
	sceneManager.start_battle(setup_fight())

## The gap has to stay open until everybody is out of it, and then it has to close
func _banner_breaks() -> void:
	if player.flags.get("banner_broken", false):
		return
	player.flags["banner_broken"] = true
	if _people.has("murr"):
		shake(3.0, 0.6)
		await narrate(["The crack closes, with an enormous arm still in it. You jam your banner in between."])
	Sfx.play("hit_big", -2, 0.7)
	shake(5.0, 0.5)
	await narrate(["The pole breaks. You still have the cloth in your hand."] if not _people.has("murr")
			else ["The pole breaks. He has his arm back, and you have the cloth."])

func after_battle(result: String) -> void:
	super(result)
	if result != "won":
		return
	freeze()
	await arrived()
	AudioPlayer.play_music_level("")
	if _huge == null:
		_huge = prop("caller", $Egg.position + Vector2(0, 14))
	$Egg.hide()
	zoom(0.84, 0.1)
	await pan($Egg.position + Vector2(0, 30), 0.8)
	await narrate(["c o m e . . ."], BIG)
	await narrate(["Nobody does."])
	var t := create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(_huge, "scale", Vector2(0.1, 0.1), 2.6)
	t.parallel().tween_property(_huge, "modulate", Color(0.6, 0.6, 0.8, 0.0), 2.6)
	await t.finished
	_huge.queue_free()
	_huge = null
	await _banner_breaks()
	$Egg.texture = texture("egg")
	$Egg.show()
	Sfx.play("stomp", -6, 0.6)
	zoom(1.0, 1.5)
	await pause(1.0)
	Sfx.play("howl")
	await narrate(["The shell closes. The voice gets quieter, until you can't hear it any more.", "Far above you a wolf howls. Another one joins in. They have the note right."])
	await narrate(["...I sang it. Did you hear? All four notes.", "It used her voice. I kept singing."], "Roy's skull")
	if _people.has("murr"):
		await narrate(["It told me to obey.", "I didn't feel like it."], "Murr")
	player.learn("lullaby_1")
	await dialog.say("", "You learned Lullaby! It can put every enemy to sleep for a moment. Wild wolves won't hunt you any more.", "green")
	quests.advance("song", 4)
	await narrate(["So that's how it ends. I had never heard the end. Come up when you're ready, to where the paintings stop."], "Joris")
	await pan(Vector2.INF, 0.6)
	await sceneManager.fade(1.0, 0.6)
	for p in _people.values() + _friends:
		p.queue_free()
	_people.clear()
	_friends.clear()
	for i in interactables:
		if i["prompt"] == "Sing":
			i["prompt"] = "Listen"
	await sceneManager.fade(0.0, 0.6)
	release()
