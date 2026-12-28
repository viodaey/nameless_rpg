class_name Glaive
## The second weapon: a glaive from the hall of spears, with the cloth of the broken banner tied under the blade.
## Murr gives it to you at the campfire. Without him you find it yourself, see muster.gd.

const FRAMES := preload("res://textures/player/hero_glaive_frames.tres")
const DAMAGE := 4


static func from_murr() -> void:
	var who := quests.demon()
	await dialog.say("", "He puts something long down in front of you. It is a glaive, and it is made for somebody twice your size.")
	await dialog.say(who, "From the hall of spears. Nobody is coming back for it.")
	await dialog.say("", "He looks at your blanket for a moment.")
	await dialog.say(who, "It's heavy at the front. You'll get used to it.")
	await _take()

static func from_the_rack() -> void:
	await dialog.say("", "At the very end one glaive is still standing. There is no dust on it. Somebody looked after it.")
	await _take()

static func _take() -> void:
	player.flags["glaive"] = true
	player.damage += DAMAGE
	Sfx.play("chest")
	await dialog.say("", "You tie the cloth of the banner under the blade.")
	await dialog.say("", "You have a glaive now! Damage +%d." % DAMAGE, "green")
	player.autosave_soon()
