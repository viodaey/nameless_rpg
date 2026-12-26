# Nameless RPG

2D monster-catching RPG in Godot 4.4.1. Open `project.godot` and press F5.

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
| `Global/ui_theme.tres` | The look of all menus |

Tests: `sh tests/run.sh` checks the systems, plays the story and prints win rates.
Pictures of every screen: see the top of `tests/screenshots.gd`.

The old 3D attempt is kept on the branch `archive/3d-version`.
