extends MapScene
## The dead lands: once the green country of the orcs. This is where the life in the pixies' forest comes from

const STONE := Vector2(190, 596)


func _setup() -> void:
	add_exit($Cave_00bEntrance, "res://Scenes/Cave/cave_00b.tscn", Vector2(40, 0))
	var s := Sprite2D.new()
	s.texture = load("res://textures/story/orchard_stone.png")
	s.texture_filter = TEXTURE_FILTER_NEAREST
	s.position = STONE + Vector2(0, -54)
	s.z_index = -1
	add_child(s)
	add_interactable(STONE + Vector2(0, 10), "Look", _stone, 60)
	if quests.done("song"):
		var shoot := Sprite2D.new()
		shoot.texture = load("res://textures/story/shoot.png")
		shoot.texture_filter = TEXTURE_FILTER_NEAREST
		shoot.position = STONE + Vector2(96, 10)
		add_child(shoot)
		add_interactable(shoot.position, "Look", _shoot, 34)

func _enter() -> void:
	if pixie() and not player.flags.get("deadland_seen", false):
		player.flags["deadland_seen"] = true
		_orchard()

## The pixie who travels with you, or null
func pixie() -> monSlot:
	for m in inv.itemInventory.monsterlist:
		if m.species.id().begins_with("Pixie"):
			return m
	return null

func _stone() -> void:
	dialog.picture(load("res://textures/story/orchard_stone.png"))
	await dialog.say("", "A painting, in the same hand as the ones behind the waterfall. A green country full of fruit trees. The people with the baskets have tusks.")
	await dialog.say("", "Underneath, very small: \"This one I didn't dare to put with the others.\"")
	dialog.picture(null)

func _shoot() -> void:
	await dialog.say("", "One green shoot, no longer than your thumb. Somebody has put a little fence around it, made of clubs.")

## What the crystal does, seen from the other side
func _orchard() -> void:
	player_body.frozen = true
	player_body.disabled_spawn = true
	while sceneManager.busy:
		await get_tree().process_frame
	var who: String = pixie().species._name
	await get_tree().create_timer(0.6).timeout
	await dialog.say(who, "It's so quiet here. There aren't even any flies.")
	await dialog.say(who, "Look how those trees are standing. That's not a forest, somebody planted them. This was an orchard.")
	await dialog.say(who, "I'm going to try something. At home we sing to the crystal every morning, and then everything grows. Maybe it helps.")
	await dialog.say("", "She sings, very softly. The nearest tree turns a little greyer. The wind, blowing away from here, suddenly smells of leaves.", "blue")
	await dialog.say(who, "...It went the wrong way. It didn't come out of the song. It went IN. From here.")
	await dialog.say(who, "Every morning. We say thank you, every single morning, and nobody ever asked who to.")
	await dialog.say(who, "\"You give us crystal.\" I thought they came to steal something.")
	if await dialog.choose(who, "I was so happy when you chased them away.", ["They were about to smash it, and you.", "What do you want to do now?"]) == 0:
		await dialog.say(who, "Yes. And that was wrong as well. Can two things be wrong at the same time? That's really annoying.")
	else:
		await dialog.say(who, "Tell them at home. They'll say that it's holy. They'll be furious. It had better come from one of us.")
	await dialog.say(who, "I'm not singing it any more until I've thought of something. Come on. I don't want to stand here and be green.")
	player.flags["crystal_truth"] = true
	player_body.disabled_spawn = false
	player_body.frozen = false
	player_body.grace(3.0)
