# Slider PC — development plan

Status: preproduction. This is a plan, not a claim that the game already exists. Working title: **Slider PC**.

## 1. Goal and scope

Build a polished single-player, top-down, tile-cleaning arcade game for Windows and Linux, playable end to end with an Xbox-style controller, PlayStation-style controller, or keyboard. The immediate objective is a small, enjoyable vertical slice; the long-term target is a full-length campaign inspired by *Slider/Skweek*. Avoid claiming a one-to-one recreation until the rules, content, and rights have been verified.

**Core loop:** move across a scrolling maze, turn polluted tiles clean by crossing them, avoid or defeat enemies, collect useful pickups, and finish the level before the timer expires. A contemporary review describes blue tiles turning pink, enemies emerging from holes, time limits, food for points, time pickups, weapons, shortcuts, traps, one-way tiles, and ice blocks. SMS Power catalogs 99 Game Gear levels and a password system. Treat exact timings, collision rules, and item behavior as research tasks rather than established facts.

**Initial scope:** single-player, local/offline, 2D, fixed camera over a scrolling map, 10 original handcrafted levels for the first public-ready version. A 99-level faithful campaign is a separate, conditional stretch goal, not a promise for the first release. No multiplayer, online services, or ROM dependency.

## 2. Reference research and rights gate (before production assets)

1. Play or watch legally obtained reference gameplay and take timestamped notes for levels 1, 5, 10, and several later levels. Confirm the exact move feel, tile-conversion condition, victory transition, timer/lives/continues, enemy spawns and contact effects, shooting directions, pickup durations, scoring, and pause behavior. Compare the English *Slider* and Japanese *Skweek* versions where practical.
2. Make a reference matrix with columns `observed`, `source + timestamp`, `confidence`, `proposed PC behavior`, and `test case`. Explicitly distinguish verified behavior from design choices. Save the matrix under `docs/research/` once the project starts.
3. Inspect maps and screenshots to estimate tile size, camera behavior, obstacle patterns, and level escalation. Use maps as research references only; do not import or trace them into distributed levels by default.
4. Decide the rights path before committing recognizable original assets or publishing builds: either obtain permission for a faithful remake (including title, characters, music, art, and level layouts), or ship an original spiritual successor with its own title, art, audio, story, and level designs. Keep the code and game rules independent of the original ROM.
5. Write a one-page gameplay specification and settle open questions with a playable graybox prototype rather than guessing.

Reference starting points:

- User-provided reference: https://segaretro.org/Slider (the page was inaccessible through an automated fetch at planning time).
- Game Gear catalog and platform/level count: https://www.smspower.org/Games/Slider-GG
- Contemporary Sega Force review, including mechanic descriptions: https://www.smspower.org/Reviews/Slider-GG-SegaForce
- Reference map index: https://www.smspower.org/Maps/Slider-GG

## 3. Design specification for the first playable

### Movement and camera

- Use four-directional movement on a grid-aligned map, with smooth visual motion. Prototype both discrete tile steps and continuous sliding; choose the model that best matches verified reference behavior and feels reliable on analog sticks. Prevent unintended diagonals and allow buffered turns near corners if playtesting supports it.
- Camera follows the player within map bounds, with stable movement and optional pixel-art integer scaling. Keep HUD readable at 720p through 4K and at 16:10 handheld resolutions.
- Entering a paintable dirty tile converts it to clean exactly once; walls, pits, hazards, and decorative tiles do not count toward completion. Show remaining dirty tile count or a clear progress indicator. Trigger victory only when the count reaches zero and the level is still active.

### Time, combat, enemies, and items

- Give each level a data-defined time limit; pause the timer during menus, countdowns, and victory/death transitions. Decide how timeout, death, lives, and retries work in the prototype, then document the chosen behavior.
- Enemies have data-defined patrol/chase/spawn behaviors and collision effects; first implement one simple patrol and one hole-spawn enemy. Ensure hazard placement cannot make remaining dirty tiles unreachable.
- Add food/score pickups, time extensions, and one ranged weapon to the first slice. Extend later with freeze and multi-direction shots only after verifying desired behavior. Weapon cooldowns, duration/ammo, collision masks, and invulnerability windows must be explicit data or constants, not implicit animation timing.
- Add one-way tiles, slippery/ice tiles, and traps after the core loop is stable. Define traversal and projectile interaction rules separately. Check level solvability with a flood-fill/graph validator plus playtests.

### Progression and feedback

- Start with a title screen, controller-navigable level selection (unlocked levels only), pause/restart/quit, results screen, and local save of progress and settings. Support clean upgrades of save data with a versioned format.
- Make dirty/clean tiles distinguishable by shape or pattern as well as color; show clear audio/visual feedback for painting, hits, pickup use, low time, and completion.
- Campaign difficulty should introduce one mechanic at a time and vary layouts, hazards, enemy combinations, and time pressure to avoid repetition. Early levels should be completable without shooting; later levels can require deliberate route planning.

## 4. Controller-first input design

Use Godot 4.x InputMap actions rather than device-specific button IDs. Choose and pin a current stable Godot 4 release before creating the project; use GDScript unless profiling demonstrates a need for another language. Godot's built-in desktop export, TileMap tools, and controller handling make it a practical fit for a small 2D game.

| Action | Controller default | Keyboard default |
| --- | --- | --- |
| Move | Left stick or D-pad | Arrow keys or WASD |
| Fire/use equipped weapon | South face button (A / Cross) | Space |
| Cycle equipment (if multiple) | Shoulder buttons | Q / E |
| Confirm / advance | South face button | Enter / Space |
| Back / cancel | East face button (B / Circle) | Escape / Backspace |
| Pause | Menu / Start | Escape |

- Support Xbox-style and PlayStation-style pads via generic action mappings; detect the active input device and switch button prompts accordingly. Show generic text prompts if glyphs are unavailable.
- Set analog deadzone initially near 0.25 and test for drift; resolve simultaneous stick/D-pad input deterministically. For grid movement, choose the dominant axis and give D-pad priority when used. Do not require a mouse for any menu, settings page, or gameplay screen.
- Allow remapping, persistent settings, vibration toggle/intensity, audio sliders, UI scale, fullscreen/windowed mode, and a reduced-motion toggle. Keep required actions bound or provide a reset-to-default option so a user cannot lock themselves out of menus.
- Test hot-plug/unplug and reconnect mid-level, two controllers attached, controller menu focus, Steam Input, and a controller-only start-to-exit playthrough. Keyboard remains fully supported.

## 5. Technical architecture and repository layout

Proposed structure after implementation begins:

```text
project.godot
assets/                 # original art, audio, UI glyphs; sources/licenses recorded
scenes/                 # boot, title, game, HUD, pause, results, settings
scripts/                # player, enemies, level logic, input, persistence
data/levels/            # versioned level resources / scene files
data/balance/           # timers, pickups, movement, enemy tuning
tests/                  # headless game-logic and level validation tests
tools/                  # optional level validation/export scripts
docs/PLAN.md
docs/research/           # reference matrix and rules decisions
.github/workflows/       # CI once the Godot project exists
```

- `GameSession` owns timer, lives/retries, score, level outcome, and transition state. `LevelController` owns dirty-tile counting, map events, spawners, and win-condition signaling. Player and enemy scenes own movement/combat behavior; UI listens for signals instead of controlling simulation state.
- Store level definitions as Godot scenes/resources with tile layers, player/enemy spawns, item placements, timer, and metadata. Validate exactly one player spawn, positive time limit, valid tile IDs, reachable required tiles, and unique level IDs before export.
- Save settings and campaign progress to the engine's per-user data directory with schema version and safe fallback if a save is corrupt. Never write mutable save data into packaged game files.
- Lock physics to a fixed update rate; keep simulation independent of render frame rate. Prefer deterministic state transitions for tile conversions and victory/death race conditions. Avoid allocating per-frame objects in the tile loop.
- Ignore generated `.godot/`, builds, local saves, and platform export artifacts; track source art and document its provenance. Package Windows and Linux builds through reproducible export presets once the vertical slice is stable.

## 6. Milestones and acceptance gates

Estimates below are rough solo-developer working time, assuming original assets and no full 99-level recreation. Re-estimate after the research spike.

| Phase | Rough time | Deliverable / exit gate |
| --- | --- | --- |
| 0. Research and prototype | 1–2 weeks | Reference matrix and rights path documented; graybox can paint tiles, finish a level, and restart with keyboard or controller. |
| 1. Core vertical slice | 2–4 weeks | 3 original levels; movement, camera, HUD/timer, one enemy, one pickup, one weapon, pause, retries; controller-only run passes. |
| 2. Systems and tooling | 2–3 weeks | Data-driven levels, validation tool, progress save, settings/remapping, second enemy and hazard types; tests for rules and save migration. |
| 3. Content and polish | 3–5 weeks | 10 original levels, onboarding, difficulty pass, original temporary-to-final art/audio replacement, accessibility and feedback pass. |
| 4. QA and release | 1–2 weeks | Windows/Linux builds, clean-machine installation, representative controller compatibility, performance and save/load checks, release notes. |

Approximate first-release total: **9–16 weeks** of focused solo work, excluding legal clearance and substantial original art/audio production. An expanded 99-level campaign needs separate content, balance, and QA estimates after the slice; do not schedule it from the prototype alone.

## 7. Verification and release checklist

- Automated: tile painting counts only eligible tiles and only once; all-clean triggers a single win; timeout and death cannot also complete a level; pause freezes timers; input remapping round-trips; saves load across supported schema versions; every shipped level passes structural/reachability validation.
- Manual: play every level start to finish; verify optional routes and enemy spawns; check timers and progression for soft locks; run a complete controller-only session on at least one Xbox-style and one PlayStation-style controller; test unplug/replug, Steam Input, keyboard-only play, focus loss, and fullscreen changes.
- Build smoke test: fresh Windows and Linux installs, no missing files or engine/editor dependencies, save persists after restart, 60 fps target on a modest integrated-GPU machine at 1080p, readable text at 720p/1080p/4K and 16:10, no obvious frame pacing or input latency issues.
- Release gate: title/branding and every distributed asset cleared for the chosen rights path; credits, licenses, controls, accessibility options, known issues, and installation instructions included.

## 8. First implementation tickets

1. Record reference gameplay and fill `docs/research/reference-matrix.md`; close open questions on movement, painting, win/loss, shooting, and scoring.
2. Decide remake permission vs original spiritual successor; set final branding and asset policy.
3. Pin Godot release; scaffold project, input actions, desktop export presets, `.gitignore`, and a bootable title screen.
4. Implement graybox level 1 with movement, dirty-tile counting, timer, camera, and win/retry transitions; verify by controller-only play.
5. Add enemy, pickup, weapon, and two more levels; perform the vertical-slice playtest and adjust movement feel before scaling content.
