class_name Areas
## Which monsters live where, and at what level. This is the place to tune that:
## levels are fixed per area, they don't grow with the player.

## Per map a list of zones. The first zone that contains the spot counts; without a "rect" it is the whole map.
## "who" is a species and how often it turns up compared to the others.
const LIST := {
	"overworld": [
		# the camp, and the road from it
		{"rect": Rect2(900, 0, 640, 900), "lvl": [1, 2],
			"who": {"wolfearth_evo1": 3, "wolfwind_evo1": 3, "orc_evo1": 2, "wolfnature_evo1": 1}},
		# the mountains: the dock and the graveyard
		{"rect": Rect2(0, 0, 900, 330), "lvl": [2, 4],
			"who": {"wolfwater_evo1": 3, "birdman_evo1": 2, "wolfice_evo1": 2, "mole": 2, "skellywarrior_evo1": 1, "wolfwind_evo1": 1}},
		# the crossroads, the lake and the bridge
		{"lvl": [2, 3],
			"who": {"wolfelec_evo1": 3, "wolfwater_evo1": 3, "orc_evo1": 3, "wolfearth_evo1": 2, "kabout": 1}},
	],
	"Forest": [
		{"rect": Rect2(576, 0, 576, 648), "lvl": [3, 5],
			"who": {"wolfnature_evo1": 4, "orc_evo1": 2, "wolfearth_evo1": 2, "warbear_evo1": 2, "PixieFire": 1, "PixieWater": 1, "kabout": 1}},
		# closer to the deep forest
		{"lvl": [4, 6],
			"who": {"warbear_evo1": 3, "wolfnature_evo1": 3, "wolffire_evo1": 2, "res_battle_spider": 2, "moth": 2, "kabout": 1, "Ent": 1, "PixieFire": 1, "PixieWater": 1}},
	],
	"shore": [
		# above the first cliff
		{"rect": Rect2(0, 0, 1120, 560), "lvl": [6, 8],
			"who": {"birdman_evo1": 3, "wolfelec_evo1": 3, "wolfwind_evo1": 2, "birdman_Evo2": 1, "wolfice_evo1": 1}},
		{"lvl": [5, 7],
			"who": {"birdman_evo1": 3, "wolfwater_evo1": 3, "turtle": 2, "wolfwind_evo1": 2, "wolfelec_evo1": 2, "warbear_evo1": 1}},
	],
	"river": [{"lvl": [7, 9], "who": {}}],
	# the halls behind the painted wall
	"gate": [{"lvl": [7, 8], "who": {}}],
	"muster": [{"lvl": [7, 8], "who": {"cinderwraith": 3, "skellywarrior_evo1": 3, "wolffire_evo1": 2, "Shadowwraith": 1, "golem": 1}}],
	"bells": [{"lvl": [8, 9], "who": {"cinderwraith": 3, "Shadowwraith": 3, "golem": 2, "wolffire_evo1": 1, "skellywarrior_evo1": 1}}],
	"Forest2": [{"lvl": [8, 11],
		"who": {"Ent": 3, "kabout": 2, "wolfnature_evo2": 2, "orc_evo2": 2, "res_battle_spider": 2, "warbear_evo1": 2, "salamander": 2, "wolfearth_evo1": 1, "horseman_evo1": 1}}],
	"saltmere": [{"lvl": [9, 12], "who": {"cinderwraith": 4, "wolffire_evo1": 2, "wolffire_evo2": 2, "salamander": 2, "drowned": 1, "golem": 1}}],
	"cave_001": [{"lvl": [10, 13],
		"who": {"skellywarrior_evo1": 3, "skellymage_evo1": 2, "Shadowwraith": 2, "golem": 2, "cantor": 2, "res_battle_spider": 2, "wolfice_evo1": 1}}],
	"lastcity": [{"lvl": [16, 18], "who": {"cloudsheep": 3, "skyray": 2}}],
	"skyway": [{"lvl": [16, 18], "who": {}}],
	"crypt_a": [{"lvl": [11, 13], "who": {}}],
	"crypt_b": [{"lvl": [11, 13], "who": {}}],
	"cave_00b": [{"lvl": [12, 14], "who": {}}],
	# the way down to the Caller
	"skyfall": [{"lvl": [15, 17], "who": {}}],
	"undertown": [{"lvl": [15, 17], "who": {}}],
	"Deadland": [{"lvl": [14, 18],
		"who": {"wolfearth_evo2": 2, "wolffire_evo2": 2, "wolfice_evo2": 2, "wolfelec_evo2": 2, "wolfwind_evo2": 2, "wolfwater_evo2": 2, "warbear_evo2": 2,
			"horseman_evo1": 2, "DeadEnt": 2, "skellywarrior_evo1": 1, "skellymage_evo1": 1, "Shadowwraith": 1}}],
}

## The levels of fights that belong to the story
const STORY := {
	"orcs": [5, 3, 3], "pixies": 3, "hanne": 4, "bear": 6,
	"storm": [7, 8], "warden": [9, 8, 8], "murr": 9, "drowned": 11, "bones": 14,
	"chimney": 14, "soot": 12, "ent": 12, "graves": 14, "candle": 12, "roy": 15, "raid": [15, 14, 14], "orchard": 18, "flock": 15, "voices": 15, "caller": 17, "cock": 18,
}


static func zones(map: String) -> Array:
	return LIST.get(map, [])

static func zone_at(map: String, pos: Vector2) -> Dictionary:
	for z in zones(map):
		if not z.has("rect") or z["rect"].has_point(pos):
			return z
	return {}

## A random species for this zone, or null when nothing lives there
static func pick(zone: Dictionary) -> Enemy:
	var who: Dictionary = zone.get("who", {})
	var total := 0
	for id in who:
		total += who[id]
	var roll := randi_range(1, maxi(1, total))
	for id in who:
		roll -= who[id]
		if roll <= 0:
			return Enemy.by_id(id)
	return null
