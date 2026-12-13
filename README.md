# Untitled tile-cleaning game

A planned original, controller-first PC game inspired by the tile-cleaning premise of the 1991 Game Gear title *Slider/Skweek*. It will use a new name, original levels, characters, art, and music. Alongside a handcrafted campaign, it will have a seeded random-level mode with verified winnable maps. The repository now contains an early playable graybox and a development plan. The existing `slider` repository name is historical project shorthand, not release branding.

Read [the development plan](docs/PLAN.md) for the gameplay specification, research checklist, input design, architecture, milestones, testing, and release criteria.

For the original game's reference material, see the [categorized mechanics catalog](docs/research/mechanics-catalog.md): separate tables for **items and weapons, tile and obstacle types, monsters, and bonuses**, each with video timestamps, source links, and confidence notes. Our game uses its own designs and rules.

See the plan for how generated levels are validated, how controller support works, and which features are scheduled for the first release.

## Run the graybox

Open `project.godot` in [Godot 4.8 stable](https://godotengine.org/download/) and press F5, or run `godot --path .` if Godot is on your PATH. On the title screen, use W/S, arrows, D-pad, or left stick to select the three-level handcrafted campaign, a generated map size, or **Play a seed**, then Enter/A. The board is a long horizontal world: its full height fits in the square play area, and the view follows you left/right. Cross every orange tile to turn it green before time runs out. In campaign mode, collect the gold pickup for 100 points; on levels 2 and 3 avoid the purple patrolling enemy or shoot it with Space/A (50 points). Touching it ends the attempt; Enter/A retries, and after a win Enter/A advances to the next level. Esc/Start pauses; R/X restarts the current campaign level or starts a new seed in generated mode; Backspace/B returns to the menu from pause/results.

Generated maps have static walls/floors and a verified completion path; they currently have no enemies or pickups. The seed and generator version are shown in the HUD and result screen. The new wide-map generator is **v2**; old v1 seed numbers produce different layouts. On **Play a seed**, type digits or select them on the on-screen keypad with D-pad/stick and A; Start cycles sizes, X deletes, and B returns to the menu. Campaign progress is currently within a single session; saves, final art, additional mechanics, and release builds are future milestones.

For headless checks, run `godot --headless --path . --script res://tests/graybox_smoke.gd`, `godot --headless --path . --script res://tests/campaign_smoke.gd`, and `godot --headless --path . --script res://tests/generator_smoke.gd`. These check overlap painting, wall collision, level reachability, campaign progression/combat/score/retry, deterministic generated maps, and seed entry. Movement is smooth in eight directions at a maximum of 4 tile widths per second; diagonals do not gain speed. A tile paints once 60% of the player's square footprint overlaps it. These are prototype settings for hands-on tuning, not confirmed historical values.
