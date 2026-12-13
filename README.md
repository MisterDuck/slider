# Untitled tile-cleaning game

A planned original, controller-first PC game inspired by the tile-cleaning premise of the 1991 Game Gear title *Slider/Skweek*. It will use a new name, original levels, characters, art, and music. Alongside a handcrafted campaign, it will have a seeded random-level mode with verified winnable maps. The repository now contains an early playable graybox and a development plan. The existing `slider` repository name is historical project shorthand, not release branding.

Read [the development plan](docs/PLAN.md) for the gameplay specification, research checklist, input design, architecture, milestones, testing, and release criteria.

See the plan for how generated levels are validated, how controller support works, and which features are scheduled for the first release.

## Run the graybox

Open `project.godot` in [Godot 4.8 stable](https://godotengine.org/download/) and press F5, or run `godot --path .` if Godot is on your PATH. On the title screen, use W/S, arrows, D-pad, or left stick to select the handcrafted prototype, a generated map size, or **Play a seed**, then Enter/A. Cross every orange tile to turn it green before time runs out. Esc/Start pauses; Enter/A retries the current map after winning, losing, or pausing; R/X starts a new seed in generated mode (restarts the fixed level); Backspace/B returns to the menu from pause/results.

Generated maps have static walls/floors and a verified completion path; they currently have no enemies or pickups. The seed is shown in the HUD and result screen. On **Play a seed**, type digits or select them on the on-screen keypad with D-pad/stick and A; Start cycles sizes, X deletes, and B returns to the menu. The initial handcrafted mode still has one fixed graybox level. Campaign progression, enemies, saves, final art, and release builds are future milestones.

For headless checks, run `godot --headless --path . --script res://tests/graybox_smoke.gd` and `godot --headless --path . --script res://tests/generator_smoke.gd`. These cover partial-overlap painting, wall collision, a traversable fixed-level route, restart/pause/timeout, deterministic seeded maps, simulated winning routes through the same movement/painting rules, and keyboard/controller seed entry. Movement is smooth in eight directions at a maximum of 4 tile widths per second; diagonals do not gain speed. A tile paints once 60% of the player's square footprint overlaps it. These are prototype settings for hands-on tuning, not confirmed historical values.
