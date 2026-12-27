# Nameless RPG

2D monster-catching RPG in Godot 4.8. Open `project.godot` and press F5.

Move: WASD or arrows. Interact and confirm: E. Menu and back: Esc. A gamepad works too.

| Where | What |
| --- | --- |
| `Scenes/map_scene.gd` | Base of every map: exits, things to interact with, chests |
| `Scenes/Battle/` | `battle.gd` runs the fight, `combatant.gd` holds the numbers, `battle_unit.gd` what you see |
| `Global/globalCalc.gd` | All formulas: damage, elements, xp, capture chance |
| `enemy_resources/enemy_identityfiles/` | One file per monster: stats, element, abilities, evolution |
| `Global/Abilities/` | One file per ability |
| `Global/player.gd` | Hero stats, story progress, saving and loading |
| `Global/dialog.gd` | `await dialog.say("Knight", "Halt!")` from anywhere |
| `Global/quests.gd` | The quests of the painted river: titles, journal texts, how far you are |
| `Scenes/Story/` | The river behind the waterfall and what lies around it. `story_map.gd` has the words for cutscenes |
| `Scenes/Battle/battle_rule.gd` | Base for fights with their own rules, such as the storm. `boss_rule.gd`: a boss that talks and changes |
| `Scenes/Title/`, `Global/settings.gd` | Title screen, continuing, and what the player can set up |
| `enemy_resources/monster_book.gd` | The line about every monster in the monster book |
| `Global/sfx.gd`, `Global/audio_player.gd` | Sounds and music. Where each sound comes from: `audio/README.md` |
| `docs/lore.md` | The story behind it, and ideas that are not built yet |
| `tools/story_maps/` | Draws those maps and their music. Running it overwrites them, including changes made in the editor |
| `Global/ui_theme.tres` | The look of all menus |

The game saves itself in a slot of its own, next to the save you make yourself or at a campfire.

To try a quest without playing up to it: start from the editor, Esc, Journal, "Jump to a chapter".

Tests: `sh tests/run.sh` checks the systems, plays the story and prints win rates.
Pictures of every screen: see the top of `tests/screenshots.gd`.

The old 3D attempt is kept on the branch `archive/3d-version`.
