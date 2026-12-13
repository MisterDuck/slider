# Untitled tile-cleaning game

A planned original, controller-first PC game inspired by the tile-cleaning premise of the 1991 Game Gear title *Slider/Skweek*. It will use a new name, original levels, characters, art, and music. Alongside a handcrafted campaign, it will have a seeded random-level mode with verified winnable maps. The repository now contains an early playable graybox and a development plan. The existing `slider` repository name is historical project shorthand, not release branding.

Read [the development plan](docs/PLAN.md) for the gameplay specification, research checklist, input design, architecture, milestones, testing, and release criteria.

See the plan for how generated levels are validated, how controller support works, and which features are scheduled for the first release.

## Run the graybox

Open `project.godot` in [Godot 4.8 stable](https://godotengine.org/download/) and press F5, or run `godot --path .` if Godot is on your PATH. Enter/A starts; WASD, arrow keys, D-pad, or left stick move; Esc/Start pauses; R/X restarts. Cross every orange tile to turn it green before the 150-second timer expires.

This first prototype has one fixed graybox level. Campaign menus, enemies, generated levels, art, and release builds are future milestones.

For a headless smoke check, run `godot --headless --path . --script res://tests/graybox_smoke.gd`. It checks tile painting, a complete traversable route, restart, pause, and timeout. The graybox paints the starting tile immediately and uses discrete cardinal steps; these are prototype design choices to revisit after playtesting.
