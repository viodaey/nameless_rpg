extends Halls
## The singing hall. Two ways over the chasm: short with a draft, or long without. The Warden stands before the last door.

const LAST := 3
const CAMP_PEACE := 150.0

var warden: AnimatedSprite2D
## From inside the bronze, as long as it is awake
var _heat := PointLight2D.new()


func _halls() -> void:
	var down: bool = player.flags.get("warden_down", false)
	add_exit($Exit, MUSTER, Vector2(0, -48))
	add_door("Door", DEN, Vector2(0, 44), down, "Shut. It is warm when you touch it.")
	add_door("Side", GATE, Vector2(0, 44), player.flags.get("halls_open", false), "A small door. There is no handle on this side.")
	add_interactable($Camp.position, "Rest", _rest, 36)
	add_interactable($Seat.position, "Look", _seat, 44.0)
	look_here("Graves", ["Nine heaps of stones, with a helmet on each. Somebody has scratched names into them, in big crooked letters."])
	hall_chest("Chest2", "chest_halls2", inv.item_id[4], 2)
	warden = actor("warden", $Warden.position)
	_heat.texture = texture("light")
	_heat.texture_scale = 1.8
	_heat.color = EMBER
	_heat.energy = 0.0
	_heat.position = Vector2(0, -14)
	warden.add_child(_heat)
	if down or not lit(LAST):
		_turn_to_stone()
	if down:
		_leave_standing()
	elif lit(LAST):
		_wait_for_you()

## A secret: he only comes when you have no light
func _seat() -> void:
	await narrate(["Hundreds of stone seats, much too big for you. They are thick with dust. One has been swept."])
	if not Secrets.around("seat"):
		return
	# whoever hasn't read about him gets no fight in the dark out of nowhere
	if not Secrets.known("seat"):
		if coal == 0:
			await narrate(["You have a feeling that somebody would like you to move."])
		return
	if coal > 0:
		if await dialog.choose("", "The coal in your hand lights up the whole row.", ["Blow it out", "Keep it"]) == 1:
			return
		coal = 0.0
		Sfx.play("el_wind", -8, 0.8)
		_show_coal()
	await Secrets.meet(self, "seat", $Seat.position + Vector2(0, -6))

func _physics_process(delta: float) -> void:
	super(delta)
	# nothing comes close to where you sleep
	player_body.disabled_spawn = player_body.position.distance_to($Camp.position) < CAMP_PEACE

func _rest() -> void:
	player.rest()
	await player.choose_moves()
	await dialog.say("", "You sit down by the bowl. Everyone is fully healed, and the game is saved.", "green")


# --- the Warden --------------------------------------------------------------

func _turn_to_stone() -> void:
	warden.pause()
	warden.modulate = Color(0.55, 0.55, 0.62)
	_heat.create_tween().tween_property(_heat, "energy", 0.0, 0.8)

func _bowl_lit(i: int) -> void:
	if i != LAST or player.flags.get("warden_down", false):
		return
	# whoever loses here wakes up beside the bowl below, and not on the other side of the river
	player.flags["camp"] = [scene_file_path, $Camp.position.x, $Camp.position.y + 16]
	freeze()
	await pause(0.8)
	await pan(warden.position + Vector2(0, -20), 1.0)
	zoom(1.25, 1.2)
	await pause(0.6)
	Sfx.play("stomp", 0, 0.5)
	shake(3.0, 0.5)
	warden.create_tween().tween_property(warden, "modulate", Color(1.25, 1.1, 0.95), 0.9)
	_heat.create_tween().tween_property(_heat, "energy", 1.2, 0.9)
	await narrate(["The statue opens its eyes."])
	warden.play("idle")
	Sfx.play("stomp", 2, 0.45)
	shake(6.0, 0.6)
	await _halt("The statue")

func _halt(who := "The Warden") -> void:
	freeze()
	await narrate(["HALT. WHO GIVES THE ORDER?"], who)
	camera.position = Vector2.ZERO
	zoom(1.0, 0.3)
	player_body.frozen = false
	fight_then(setup_fight(), _beaten, _wait_for_you)

## As many helpers as you have monsters with you, but never more than two
func setup_fight() -> Dictionary:
	var helpers := ["cinderwraith", "cinderwraith"].slice(0, inv.itemInventory.monsterlist.size())
	return {"enemies": ["warden"] + helpers, "lvls": Areas.STORY["warden"], "can_escape": true, "catch": false,
			"rule": WardenRule.new()}

## You ran away, or come back for another try
func _wait_for_you() -> void:
	_remove_interactable(_before())
	warden.modulate = Color.WHITE
	_heat.energy = 0.9
	warden.play("idle")
	add_interactable(_before(), "Step forward", _halt, 46)

func _before() -> Vector2:
	return $Warden.position + Vector2(0, 22)

func _leave_standing() -> void:
	_remove_interactable(_before())
	add_interactable(_before(), "Look", func(): await narrate(["It stands still. It is waiting for an order."]), 40)

func _beaten() -> void:
	player.flags["warden_down"] = true
	player.flags["halls_open"] = true
	freeze()
	await arrived()
	look_at_point(warden.position)
	await narrate(["NO ORDER... NO ORDER..."], "The Warden")
	_turn_to_stone()
	_leave_standing()
	await pause(0.6)
	await open_door("Door")
	if not quests.done("murr"):
		Sfx.play("bell")
		await pause(1.2)
		await narrate(["A bell, close by.", "It stops. Something heavy lies down."])
	await open_door("Side", 1.6)
	await let_go()
