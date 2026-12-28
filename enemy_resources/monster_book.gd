class_name MonsterBook
## What the collector writes about every monster. You can read it once you have travelled with one.

const LINES := {
	"wolfearth_evo1": "Digs holes all day. It forgets where they are.",
	"wolfearth_evo2": "Strong enough to dig through rock.",
	"wolfearth_evo3": "Moss grows on its back. From far away it looks like a hill.",
	"wolfnature_evo1": "Smells of rain. Small flowers grow where it has slept.",
	"wolfnature_evo2": "The whole pack sleeps against it in winter.",
	"wolffire_evo1": "Its fire never goes out. Don't let it sleep on straw.",
	"wolffire_evo2": "Walks in front, so that the others can see the way.",
	"wolffire_evo3": "Old hunters say that the sun is one of these.",
	"wolfwater_evo1": "Never dry, not even in summer.",
	"wolfwater_evo2": "Can stay under water for an hour.",
	"wolfwater_evo3": "Rivers go around it.",
	"wolfice_evo1": "Its nose is warm. I don't know why.",
	"wolfice_evo2": "Leaves frost on everything it touches.",
	"wolfice_evo3": "Sleeps through the summer, high up in the mountains.",
	"wolfelec_evo1": "Only touch it with wooden gloves.",
	"wolfelec_evo2": "You can hear it coming. It sounds like a storm.",
	"wolfelec_evo3": "Faster than its own shadow.",
	"wolfwind_evo1": "Runs ahead, comes back, and runs ahead again.",
	"wolfwind_evo2": "You hear it before you see it.",
	"wolfwind_evo3": "I have only ever seen where it had been.",
	"PixieWater": "Lives near ponds. Sings when it rains.",
	"PixieWater_evo2": "Calm, until somebody spoils the water.",
	"PixieFire": "Small, warm and easily offended.",
	"PixieFire_evo2": "Still easily offended. No longer small.",
	"kabout": "Lives under a mushroom. Doesn't like visitors.",
	"Ent": "Looks like a tree until it moves. Birds nest in it.",
	"DeadEnt": "It has been without water for a very long time.",
	"birdman_evo1": "Can't fly very well yet. Afraid of heights.",
	"birdman_Evo2": "Flies well. Still practising the landing.",
	"birdman_evo3": "Always looks up at the sky, as if something is missing there.",
	"orc_evo1": "Hits things to find out what they are.",
	"orc_evo2": "Leads the little ones. Shouts a lot.",
	"orc_evo3": "Doesn't shout. That makes it worse.",
	"warbear_evo1": "Somebody once put armour on a bear. Nobody dared to take it off again.",
	"warbear_evo2": "Sleeps in its armour.",
	"warbear_evo3": "Very old. Covered in scars.",
	"golem": "Built to carry stones. Nobody knows who built it.",
	"horseman_evo1": "I have never seen him get off his horse.",
	"skellywarrior_evo1": "A soldier. Still follows orders, but whose?",
	"skellymage_evo1": "Its robe is that of a student.",
	"Shadowwraith": "The air gets cold when it is near.",
	"cantor": "Used to sing in a choir. It still tries.",
	"cinderwraith": "Found where there has been a great fire.",
	"drowned": "Soldiers who never made it across the river.",
	"res_battle_spider": "Has eight legs, and uses all of them.",
	"mole": "Every one of them wears a scarf. It digs up what others have buried.",
	"turtle": "So old that things grow on it. It doesn't mind passengers.",
	"salamander": "Sleeps in campfires. Look before you put on more wood.",
	"cloudsheep": "It looks soft. It is mostly thunder.",
	"skyray": "Swims through the air as if it were water. Rain tastes of salt when one has passed.",
	"moth": "Carries its own light, and still flies into every lamp.",
}

## How it fights, and what to do about it
const HABITS := {
	"weakest": "Goes for whoever is hurt most. If that one guards, it stumbles.",
	"revenge": "Hits back at whoever hit it last. Let that be somebody strong.",
	"together": "Hunts in a pack, all after the same one. Guard with that one.",
	"rage": "Gets furious when it is badly hurt. Finish it quickly.",
	"thorns": "Has thorns. Use a move, a plain attack hurts you too.",
}

static func habit(sp: Enemy) -> String:
	var text: String = HABITS.get(sp.instinct, "")
	if text == "" and sp._abilities.any(func(a): return a.eff_1 == "heal"):
		text = "Heals the others. Go for this one first."
	if sp.winds_up:
		text += " Gets ready for heavy blows: guard, or stun it."
	return "" if text == "" else " " + text.strip_edges()
