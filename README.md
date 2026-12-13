# Untitled tile-cleaning game

A planned original, controller-first PC game inspired by the tile-cleaning premise of the 1991 Game Gear title *Slider/Skweek*. It will use a new name, original levels, characters, art, and music. Alongside a handcrafted campaign, it will have a seeded random-level mode with verified winnable maps. The repository now contains an early playable graybox and a development plan. The existing `slider` repository name is historical project shorthand, not release branding.

Read the current specification and implementation roadmap linked below before changing gameplay. The older development plan records prototype context and research.
- [Automated QA guide](docs/QA.md) covers the Godot 4.8 runner, GdUnit4, deterministic bots, screenshots and reports.
The [approved original-game direction](art/chameleon/PLAN.md) defines the chameleon theme, three-life arcade rules, and future mechanics. The prototype uses the original draft eight-direction chameleon sprite. Ground and walls now have a reversible [32px layered jungle art preview](art/jungle/v2/README.md); enemies, pickups and UI still use temporary visuals.

For the original game's reference material, see the [categorized mechanics catalog](docs/research/mechanics-catalog.md): separate tables for **items and weapons, tile and obstacle types, monsters, and bonuses**, each with video timestamps, source links, and confidence notes. Our game uses its own designs and rules.

See the plan for how generated levels are validated, how controller support works, and which features are scheduled for the first release.

## Current design and next development tasks

- [Game specification (decisions 1–158)](docs/GAME_SPEC.md) — authoritative target design.
- [Implementation roadmap and existing-code audit](docs/IMPLEMENTATION.md) — incremental task checklist and current sprite replacement priority.
- [Original decision history](art/chameleon/PLAN.md) and [historical prototype plan](docs/PLAN.md) — reference only where they differ from the consolidated specification.

The gameplay instructions below describe the committed graybox, not the final approved game. The target has 99 levels, endless mode, no scoring, random temporary pickups and no breakable walls. The current mascot art is a rejected draft awaiting replacement; do not treat it as production-approved.

## Run the graybox

Open `project.godot` in [Godot 4.8 stable](https://godotengine.org/download/) and press F5, or run `godot --path .` if Godot is on your PATH. On the title screen, use W/S, arrows, D-pad, or left stick to select the seven-level handcrafted test campaign, **Enter level code**, a generated map size, or **Play a seed**, then Enter/A. The board is a long horizontal world: its full height fits in the square play area, and the view follows you left/right. Cross every muted tile to restore its color before time runs out. There is no scoring. Level 1 starts with a Shadow Puff and a Puff portal in the opening viewport. Level 2 (code G7KM) introduces the chasing Shadow Stalker; level 3 (code R5TD) starts with a Shadow Crawler and a portal that spawns wall-phasing Shadow Wisps. Fixed clocks are removed. Campaign pickups spawn one at a time after 0–50 seconds, last 7.5 seconds and return 15–65 seconds after collection or expiry. Bronze/silver/gold add 10/20/30 seconds; weapons and speed/barrier/grip last 20 seconds, life adds one up to nine, and warp advances without clearing objectives. Grip negates slippery, slow and conveyor terrain. Mystery orbs have their full 16 weight (out of 100, or 99 at life cap) and choose 60% positive / 40% negative, with ineligible outcomes filtered within category. Generated previews remain pickup-free. Press Space/A to fire: one volley per press, no ammo limit, half-second shared cooldown, 8 tiles/sec, and no offscreen hits. Four special weapons (triple with 25° spread on each side, four-direction, eight-direction, bouncing) last 20 seconds, replace/refresh a single slot, and return to basic on expiry/retry. Bouncing survives five actual wall impacts, then disappears on the sixth; never bounces at the viewport edge. For editor/debug campaign testing only, keys 1–5 equip basic/triple/four/eight/bouncing immediately; normal random acquisition is now active. Debug F1–F12 grant bronze/silver/gold/triple/four/eight/bouncing/speed/barrier/grip/life/warp through the same collection pipeline. Key 6 grants a random mystery orb; Shift+F1–F12 test extra time/random weapon/speed/barrier/grip/freeze/life/lose time/reduced speed/reverse/lose weapon/spawn enemies, respecting eligibility. Portals spawn every 15 seconds with a half-second warning, up to 10 active enemies per level. Puffs choose a valid direction every 1–3 seconds or on wall contact. Stalker pursues around walls at 3 tiles/sec, Crawler patrols at 2.5, Wisp pursues through walls at 1.75. Level 4 (code C4SP) introduces Charger (orange warning, fast locked charge) and Spitter (purple projectiles), with a mixed portal capped at five enemies for testing. Enemy art is provisional. Contact or timeout costs one of three lives; Enter/A retries the same level if lives remain. Losing all lives shows level/world/code and offers Start New Game (fresh level one) or Main Menu. Victory freezes gameplay for a two-second celebration, then shows level/world, remaining lives, next code and Continue/Main Menu. Warp skips restoration celebration. Level one code is J1NG. Low-time HUD warns at 30s yellow, 15s orange/chime, 10s red/ticks and 5s pulse. Debug key 7 spawns a wall-following Crawler near a visible wall, if capacity permits. Esc/Start pauses; Enter/A or Esc/Start resumes without resetting. R/X can select a new seed only after a completed generated preview (not yet endless mode). Backspace/B returns to the menu from pause/results.

Generated maps have static walls/floors and a verified completion path; they currently have no enemies or pickups. The seed and generator version are shown in the HUD and result screen. The new wide-map generator is **v2**; old v1 seed numbers produce different layouts. On **Play a seed**, type digits or select them on the on-screen keypad with D-pad/stick and A; Start cycles sizes, X deletes, and B returns to the menu. Campaign progress is currently within a single session; saves, final art, additional mechanics, and release builds are future milestones.

Floor cells retain the same simple texture as they gradually change from muted to green after restoration (about 0.4 seconds); the tile objective updates immediately. The scenery remains muted until victory and then gains color. No paint splash is used. Animation and fades stop on pause; reset restores the starting look. The new native jungle ground/wall preview uses the same logical state and fade timing; see [jungle art integration](art/jungle/README.md). These are **draft visuals**, not final approved art.

Clearing a nonfinal campaign level displays an **original four-character code for the next level**. From **Enter level code**, type the code on the keyboard (Enter submits), or select its letters and numbers using the D-pad/stick and A, then choose PLAY. Delete/R/controller X erases a character; Backspace/controller B returns to the title. A valid code starts at that level with three lives and no active abilities—it is a level selector, not a saved run. The final level has no next-level code. The current codes are prototype values for these seven stages; retain/lock mappings before distributing a full campaign.

For headless checks, run `godot --headless --path . --script res://tests/graybox_smoke.gd`, `godot --headless --path . --script res://tests/campaign_smoke.gd`, `godot --headless --path . --script res://tests/level_codes_smoke.gd`, `godot --headless --path . --script res://tests/projectile_smoke.gd`, and `godot --headless --path . --script res://tests/generator_smoke.gd`. These check overlap painting, wall collision, visual-fade timing, chameleon direction, campaign progression/combat/retry, shot timing and viewport bounds, time pickup and emitter timing, three-life game over, level-code validation and fresh starts, deterministic generated maps, and seed entry. Movement is smooth in eight directions at a maximum of 4 tile widths per second; diagonals do not gain speed. A tile paints once 60% of the player's square footprint overlaps it. These are prototype settings for hands-on tuning, not confirmed historical values.

## Current jungle art

[Connected jungle v5 artwork and verification guide](art/jungle/floor_v5/README.md). The visual preview retains the v3 mascot, existing gameplay and 64px display grid.


### Special terrain test level
Enter code **T5RN** for level 5 (no enemies). Blue ice slides at 6 tiles/sec with locked heading until exit or wall. Mud/slow floor halves controlled speed; marked cardinal conveyors add 2 tiles/sec of push, including when idle. Slow and conveyor tiles are required objectives; ice is neutral. Grip shoes (F10 in debug) negate all three terrain effects for 20s without removing speed boost/reduction. Conveyors retain normal steering and weapons work during sliding. Terrain overlays are temporary; generated previews remain static. Run `godot --headless --path . --script res://tests/terrain_smoke.gd` after importing for regression checks; static campaign DFS alone does not certify dynamic terrain routes.


### Teleporter and trap test level
Enter **H6ZD** for level 6. Teal rings at (3,1) to (10,1) are one-way; (2,4) and (10,4) are a two-way pair. Traps at (3,6), (6,6), (10,6) are permanent, timed (3s safe/2s danger) and triggered (0.5s warning/2s danger/1s rearm). These tiles are neutral and can all be bypassed. Grip shoes do not prevent trap damage; barrier absorbs one hit. Teleport entry uses center cell, arrival preserves facing but clears slide momentum, no re-trigger until leaving arrival cell. Trap contact uses center cell, one hit per continuous dangerous contact; triggered trap requires a fresh entry after rearm. Temporary pixel bursts, spike animation and sound cues. Run `godot --headless --path . --script res://tests/hazard_smoke.gd` after import. Earlier levels and generated layouts unchanged.


### Explosions and platforms test level
Enter **P7FX** for level 7. Cracked tiles start a 1s fuse on entry, then trigger cardinal neighbors after 0.25s; destroyed tiles become permanent holes until retry. Destruction resolves required tiles once. Blast damage uses center cell, unsupported falls cost one life even with barrier (provisional). Wooden platforms carry the player with steering/attacks enabled, default 2 tiles/sec and 2s waits; second platform has zero wait. Paths support ping-pong and closed loops, including multi-stop routes. Ordinary enemies cannot cross gaps; Wisps can. Shots cross voids. Center-on-deck support and no enemy boarding are provisional. Ordinary bypass routes exist; no required random pickup. Run `godot --headless --path . --script res://tests/dynamic_floor_smoke.gd` after import. Existing maps and generated previews remain unchanged.


## Run the combined regression suite

From the project directory on a machine with Python 3 and Godot installed:

```powershell
python tools/run_smoke.py
# Or specify the actual console executable if Godot is not on PATH:
python tools/run_smoke.py --godot 'C:\path\to\Godot_v4.8-stable_win64_console.exe'
```

The runner imports the project once, discovers every `tests/*_smoke.gd`, runs each in a separate headless Godot process with a timeout, and prints a pass/fail summary. It requires a PASS marker, zero exit status and no engine ERROR lines. Logs are written to the ignored `.godot/smoke-logs/` folder. Use `--gameplay-only` to omit the jungle-art checks; `--skip-import` only after a successful import. It does not test controller feel, visual quality, audio mix or dynamic solvability. See [combined playtest checklist](docs/PLAYTEST.md) for those manual checks. Current engine results are not yet available.


### Chameleon SNES-style candidate
The default now uses `art/chameleon/snes_v1/chameleon.png` (96×352, transparent 32px cells; displayed at 2×). The new candidate follows the user-approved generated concept, not the rejected `review_v1` grid. Eight idle directions, two walk frames per direction at 8 fps, eight victory frames at 4 fps driven by existing 2s celebration. South is a new hand-pixelled pose; left poses mirrored. Set `USE_MASCOT_SNES = false` in `scripts/graybox.gd` to restore the earlier sprite. No changes to physics, collision, restoration or terrain. In-engine animation review pending; run `godot --headless --path . --script res://tests/mascot_snes_smoke.gd` after import.


### Switch Jungle visuals
Layered is now the provisional default presentation. Press **T** on keyboard or **Y** on controller to cycle Layered → Classic → SNES V2 during play or pause (also on title screen). The selected theme survives level transitions and retries for the current session; a fresh launch defaults to Layered. Level codes, enemies, timer, lives, restoration and collision remain unchanged. The new theme uses flat walkable texture only, and larger raised objects on blocked cells. Classic original artwork remains available. See [SNES v2 theme guide](art/jungle/snes_v2/README.md). The original SNES v1 assets are retained for reference but are no longer selected. Theme assets and comparison preview are not an in-engine screenshot. Run `godot --headless --path . --script res://tests/jungle_theme_smoke.gd` after importing.


### Layered Jungle experiment
Layered is now selected on launch. T/Y cycles through Classic and SNES V2 before returning to Layered. Layered separates clean grass/stone/foliage from independently placed flowers/litter, wall rocks and vines. U toggles decorations and I reshuffles their deterministic visual seed without altering the underlay or gameplay. These keys only act in Layered. Retry/scroll preserve placements; different levels derive different seeds. See [art guide](art/jungle/layered_v1/README.md). Visual candidate, not yet approved; Godot checks pending.


### Layered default and expanded decoration set
Layered is now the provisional default on launch. T/Y cycles Layered → Classic → SNES V2 → Layered. New flat circular pebble markings, clover, pink/white flowers, and continuous 2–4 tile vines on existing walls. U hides decorations and I reshuffles them. No new collision or gameplay rules. Runtime review pending.

Layered floor decoration now uses coherent multi-tile patch overlays rather than tile-local stamps. Existing U/I controls toggle and reshuffle patches; T/Y preserves all three themes. See the Layered art guide for current anchor probabilities and vine lengths.
