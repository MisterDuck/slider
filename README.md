# Untitled tile-cleaning game

A planned original, controller-first PC game inspired by the tile-cleaning premise of the 1991 Game Gear title *Slider/Skweek*. It will use a new name, original levels, characters, art, and music. Alongside a handcrafted campaign, it will have a seeded random-level mode with verified winnable maps. The repository now contains an early playable graybox and a development plan. The existing `slider` repository name is historical project shorthand, not release branding.

Read the current specification and implementation roadmap linked below before changing gameplay. The older development plan records prototype context and research.
The [approved original-game direction](art/chameleon/PLAN.md) defines the chameleon theme, three-life arcade rules, and future mechanics. The prototype uses the original draft eight-direction chameleon sprite. Ground and walls now have a reversible [32px layered jungle art preview](art/jungle/v2/README.md); enemies, pickups and UI still use temporary visuals.

For the original game's reference material, see the [categorized mechanics catalog](docs/research/mechanics-catalog.md): separate tables for **items and weapons, tile and obstacle types, monsters, and bonuses**, each with video timestamps, source links, and confidence notes. Our game uses its own designs and rules.

See the plan for how generated levels are validated, how controller support works, and which features are scheduled for the first release.

## Current design and next development tasks

- [Game specification (decisions 1–158)](docs/GAME_SPEC.md) — authoritative target design.
- [Implementation roadmap and existing-code audit](docs/IMPLEMENTATION.md) — incremental task checklist and current sprite replacement priority.
- [Original decision history](art/chameleon/PLAN.md) and [historical prototype plan](docs/PLAN.md) — reference only where they differ from the consolidated specification.

The gameplay instructions below describe the committed graybox, not the final approved game. The target has 99 levels, endless mode, no scoring, random temporary pickups and no breakable walls. The current mascot art is a rejected draft awaiting replacement; do not treat it as production-approved.

## Run the graybox

Open `project.godot` in [Godot 4.8 stable](https://godotengine.org/download/) and press F5, or run `godot --path .` if Godot is on your PATH. On the title screen, use W/S, arrows, D-pad, or left stick to select the three-level handcrafted campaign, **Enter level code**, a generated map size, or **Play a seed**, then Enter/A. The board is a long horizontal world: its full height fits in the square play area, and the view follows you left/right. Cross every muted tile to restore its color before time runs out. There is no scoring. Level 1 starts with a Shadow Puff and a Puff portal in the opening viewport. Level 2 (code G7KM) introduces the chasing Shadow Stalker; level 3 (code R5TD) starts with a Shadow Crawler and a portal that spawns wall-phasing Shadow Wisps. Levels 2–3 retain the temporary cyan clock for 25 extra seconds. Press Space/A to fire a basic shot in the direction you face: one shot per press, no ammo limit, a half-second cooldown, and no offscreen hits. Portals spawn every 15 seconds with a half-second warning, up to 10 active enemies per level. Puffs choose a valid direction every 1–3 seconds or on wall contact. Stalker pursues around walls at 3 tiles/sec, Crawler patrols at 2.5, Wisp pursues through walls at 1.75. Charger, Spitter and final art are pending. Contact or timeout costs one of three lives; Enter/A retries the same level if lives remain. Losing all lives ends the run. Esc/Start pauses; Enter/A or Esc/Start resumes without resetting. R/X can select a new seed only after a completed generated preview (not yet endless mode). Backspace/B returns to the menu from pause/results.

Generated maps have static walls/floors and a verified completion path; they currently have no enemies or pickups. The seed and generator version are shown in the HUD and result screen. The new wide-map generator is **v2**; old v1 seed numbers produce different layouts. On **Play a seed**, type digits or select them on the on-screen keypad with D-pad/stick and A; Start cycles sizes, X deletes, and B returns to the menu. Campaign progress is currently within a single session; saves, final art, additional mechanics, and release builds are future milestones.

Floor cells retain the same simple texture as they gradually change from muted to green after restoration (about 0.4 seconds); the tile objective updates immediately. The scenery remains muted until victory and then gains color. No paint splash is used. Animation and fades stop on pause; reset restores the starting look. The new native jungle ground/wall preview uses the same logical state and fade timing; see [jungle art integration](art/jungle/README.md). These are **draft visuals**, not final approved art.

Clearing campaign level 1 or 2 displays an **original four-character code for the next level**. From **Enter level code**, type the code on the keyboard (Enter submits), or select its letters and numbers using the D-pad/stick and A, then choose PLAY. Delete/R/controller X erases a character; Backspace/controller B returns to the title. A valid code starts at that level with three lives and no active abilities—it is a level selector, not a saved run. The final level has no next-level code. The current codes are prototype values for these three stages; retain/lock mappings before distributing a full campaign.

For headless checks, run `godot --headless --path . --script res://tests/graybox_smoke.gd`, `godot --headless --path . --script res://tests/campaign_smoke.gd`, `godot --headless --path . --script res://tests/level_codes_smoke.gd`, `godot --headless --path . --script res://tests/projectile_smoke.gd`, and `godot --headless --path . --script res://tests/generator_smoke.gd`. These check overlap painting, wall collision, visual-fade timing, chameleon direction, campaign progression/combat/retry, shot timing and viewport bounds, time pickup and emitter timing, three-life game over, level-code validation and fresh starts, deterministic generated maps, and seed entry. Movement is smooth in eight directions at a maximum of 4 tile widths per second; diagonals do not gain speed. A tile paints once 60% of the player's square footprint overlaps it. These are prototype settings for hands-on tuning, not confirmed historical values.

## Current jungle art

[Connected jungle v5 artwork and verification guide](art/jungle/floor_v5/README.md). The visual preview retains the v3 mascot, existing gameplay and 64px display grid.
