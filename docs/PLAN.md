# Original tile-cleaning game — development plan

Status: early gameplay prototype. **Decision: build an original game**, with a new public-facing title to be selected before external promotion or builds. The existing `slider` repository name is only project shorthand. The current Godot 4.8 project has three horizontally extended handcrafted levels with tile/enemy/time-bonus scoring, a functional clock pickup, a patrolling enemy on levels 2–3, a timed shadow portal enemy on level 3, basic combat, three lives and game over, in-session level progression, and static route-verified generated levels in three wide sizes. The square playfield displays the entire fixed map height and scrolls horizontally. Smooth keyboard/pad movement, overlap-threshold painting, seed entry/retry, timer, pause, and completion are playable. Four-character level access codes, final art, more items/terrain, and release builds remain planned work. See README for run and smoke-check commands. **Approved creative/gameplay decisions in [the chameleon design plan](../art/chameleon/PLAN.md) supersede older proposals below where they differ.**

## 1. Goal and scope

Build a polished, original single-player, top-down tile-cleaning arcade game for Windows and Linux, playable end to end with an Xbox-style controller, PlayStation-style controller, or keyboard. The immediate objective is a small, enjoyable vertical slice; the first release contains both a handcrafted campaign and an endless seeded generated-level mode. Historical *Slider/Skweek* material informs research, not the shipped title, art, audio, characters, or level layouts.

**Core loop:** move across a scrolling maze, turn polluted tiles clean by crossing them, avoid or defeat enemies, collect useful pickups, and finish the level before the timer expires. A [contemporary review](https://www.smspower.org/Reviews/Slider-GG-SegaForce) describes blue tiles turning pink, enemies emerging from holes, time limits, food for points, time pickups, weapons, shortcuts, traps, one-way tiles, and ice blocks. The [Game Gear catalog](https://www.smspower.org/Games/Slider-GG) lists 99 levels; the review describes passwords. These are observations, not exact rules: verify timings, collisions, weapons, and whether enemies can create/re-pollute tiles during play before freezing the win condition.

**Initial scope:** single-player, local/offline, 2D, long horizontal levels inside a square viewport with horizontal-only camera follow, 10 handcrafted levels plus an unlimited seeded generated-level mode for the first release. No 99-level reproduction, multiplayer, online services, or ROM dependency.

## 2. Reference research and original-asset policy

1. Play or watch legally obtained reference gameplay and take timestamped notes for levels 1, 5, 10, and several later levels. Confirm move feel, starting tile painting, dynamic creation or re-pollution of tiles, victory transition, timer/lives/continues, enemy spawns and contact effects, starting attack and its direction, pickup weapon replacement/durations, scoring, and pause behavior. Compare English *Slider* and Japanese *Skweek* where practical.
2. Make a claim-level reference matrix with `observation`, `version/region`, `source type`, `source URL + timestamp/page`, `access date`, `confidence`, `proposed PC behavior`, and `test case`. Distinguish contemporary review claims, community observations, manual instructions, and witnessed gameplay from design choices. Save it under `docs/research/`.
3. Inspect screenshots and [community maps credited to Tom](https://www.smspower.org/Maps/Slider-GG) only to understand genre conventions and level escalation. Record map provenance; design and generate layouts independently, without importing/tracing the source maps or shipping source sprites, audio, story, or characters.
4. **Original-game path selected:** choose a distinct title and visual identity before public builds or promotion; create or license original art, audio, fonts, glyphs, levels, and promotional materials. Keep code and level generation independent of the original ROM. A change to a faithful remake would require a separate documented rights-holder investigation and written permissions before any such material enters the game.
5. Open an asset register for art, audio, fonts, glyphs, promotional material, and outsourced contributions: creator, source URL, acquisition date, license/permission evidence, permitted use/modification, attribution, and final file path. Quarantine temporary/reference assets so they cannot enter builds accidentally.
6. Write a one-page gameplay specification. Original rules are inspiration, not constraints; record deliberate PC behavior and prototype it rather than claiming historical fidelity.

**Reference index:** [categorized catalog of items, tiles, monsters, and bonuses](research/mechanics-catalog.md); [full-duration video survey and source matrix](research/gameplay-reference.md); [brief visual and speed observations](research/video-observations.md). The longplay shows a fixed top HUD (score, remaining tiles, time, lives, bonus), a scrolling tiled viewport, contrasting blue and pink/red tile states, and a count dropping as tiles change. These are presentation references only: use distinct original artwork and UI, and do not infer exact hitboxes or tile thresholds from sampled frames. The catalog separates witnessed sprites from documented mechanics: arrows, colored rings, X-pattern and pale cells are **not** yet identified as specific one-way/ice/trap rules. Likewise, `LEFT` is supported as lives by a cheat index, but the source of later life increases, weapon glyph meanings, enemy collision rules, and bonus/time scoring are not established.

Research-to-roadmap gate: before adding a campaign special tile, document its **chosen original** traversal/collision rules and demonstrate a reachable timed route; don't claim a source tile's behavior from color or shape. Keep generated maps on the static certified ruleset in section 4 until a verifier handles special tiles and enemy state. The longplay's specific passwords and 99-level ending are historical reference, not content to copy; the **separately approved original four-character access-code system** is a future campaign feature (see [design decisions](../art/chameleon/PLAN.md)).

Reference starting points:

- User-provided reference: https://segaretro.org/Slider (the page was inaccessible through an automated fetch at planning time).
- Game Gear catalog and platform/level count: https://www.smspower.org/Games/Slider-GG
- Contemporary Sega Force review, including mechanic descriptions: https://www.smspower.org/Reviews/Slider-GG-SegaForce
- Community-made reference map index (Tom): https://www.smspower.org/Maps/Slider-GG
- Sampled gameplay video: https://www.youtube.com/watch?v=TVL04b1iT_A

## 3. Design specification for the first playable

### Movement and camera

- Use continuous **eight-directional movement** on a grid-aligned map with a player footprint smaller than one tile. Keyboard/D-pad diagonals and analog diagonal input should move at the same maximum speed as cardinal directions (normalize the vector), without cutting through blocked corners; slide against walls when one axis remains open. Allow reversing and free turns mid-tile. Based on a short [sampled video segment](research/video-observations.md), start at roughly **4 tile widths/second**, then tune by eye and with hands-on playtests; this is not an exact historical value.
- **World shape (player-recalled, implemented in the prototype):** levels are horizontally long rectangles; the visible board is a square 12×12-tile window. The camera follows only the player's X coordinate and clamps at the left and right edges. The full map height is always on screen, so moving up/down changes position but never scrolls the camera vertically. Test both horizontal bounds and visibility of the top/bottom walls; preserve enough room for a separate anchored HUD. This is a chosen PC layout; the contemporary [Sega Force review](https://www.smspower.org/Reviews/Slider-GG-SegaForce) calls the original screen four-directionally scrolling, so verify the historical claim against uninterrupted footage before describing it as an original-game fact. Before release HUD work, settle stretch/aspect policy and safe margins at 720p, 1080p, 4K, and 16:10; integer pixel scaling is optional.
- Keep the status HUD anchored while the board scrolls, as observed in the longplay; give remaining tiles and time strong priority, and introduce score/lives/bonus only when their systems exist. Use original UI layout, symbols, and colors, not copies of the reference frames.
- Paint an eligible tile only after a configurable minimum fraction of the player's collision footprint overlaps that tile, rather than on first contact or only when centered. **Initial prototype choice:** square player footprint 0.68 tile wide; at least 60% of its area must lie on the tile. This is a tuning hypothesis based on player recollection, not a verified historical constant. The starting tile paints on spawn. At each physics tick, sweep small movement increments and evaluate all intersected tiles so fast motion cannot skip a tile. Test partial overlap just below/above threshold, blocked moves, reversal, and edge-of-map contacts. Maintain a live eligible-dirty-cell count, updating it when gameplay creates/re-pollutes cells if included; walls, pits, hazards, and decorations never count. Show remaining progress; GameSession alone commits victory when the count reaches zero during an active level.

### Time, combat, enemies, and items

- Give each level a data-defined time limit. Decrement a session-owned clock only on active physics ticks; pause enemy/weapon timers and simulation while in menus, countdowns, or transitions. Decide timeout, death, lives, and retries in phase 0 and record same-tick boundary rules.
- Slice: a basic projectile, a common enemy, functional time pickup, tile/enemy/time-bonus scoring, and three-life game over. The approved overall design also includes temporary weapon orbs, utility power-ups and eight special terrain types; add them one at a time with tests and separate scope estimates. **Dedicated score-only collectibles are excluded** by [decision 15](../art/chameleon/PLAN.md).
- **Current original slice rules (provisional balance):** restoring a new campaign tile awards 10 points once; defeating either enemy awards 50; victory adds one point per remaining whole second. A contact hit costs one of three starting lives; with lives remaining, Enter/A restarts the whole current stage and rolls score back to its starting value; at zero lives the run ends. The player fires with Space/A only in campaign gameplay, with one projectile at a time, a 0.35-second cooldown, a 0.9-second projectile lifetime and a 9-tile/second projectile speed. The earlier horizontal patroller moves at 1.5 tiles/second; replace/tune its silhouette and behavior toward the approved slow-wandering Shadow Puff in a future playtest. The wider campaign levels 1–3 have 150/200/240-second limits, respectively. Timeout's life cost is still undecided. Generated levels have no enemy, utility item, lives risk, or attack. Values and placeholder silhouettes are not approved final art/balance or claims about the source game.
- **Additional original slice rules:** on campaign levels 2–3, a cyan clock pickup adds 25 seconds once per attempt (capped at stage starting time +25); stage 3 has a dark-rimmed, traversable but non-paintable shadow portal. Its first roamer appears after 6 seconds, patrols a separate horizontal lane at 1.2 tiles/second, is shootable for 50 points, and respawns 12 seconds after being defeated. Only one roamer exists at a time; its countdown, movement and projectile timers stop while paused. This is a provisional portal cadence and enemy behavior; approved decisions 7–10 and 18 describe the target enemy family and open spawn details. The portal and time pickup stay out of generated mode so its simple solvability guarantee still holds.
- Post-slice campaign hazards: select one-way tiles, ice, or traps for the first release based on playtests; others are deferred. Define traversal and projectile interactions separately. A directed traversal/state-graph validator can flag structural unreachability, but only recorded playthroughs establish beatability with time and dynamic enemies. The first-release generated mode uses a more restricted, certifiable ruleset (section 4).

### Progression and feedback

- Start with a title screen offering Campaign and Generated Mode, controller-navigable campaign level selection (unlocked levels only), pause/restart/quit, results screen, and local save of progress and settings. Store campaign unlocks by immutable level ID, not array position; keep generated-run seeds/results separate. Define how retired IDs and new levels behave. Version the schema and test migrations when it changes.
- Make dirty/clean tiles distinguishable by shape or pattern as well as color. Low-time and damage cues must remain visible with sound and vibration off. Reduced motion disables shake/flash while retaining persistent status cues; enlarged UI must preserve visible focus and HUD contrast.
- Campaign difficulty should introduce one mechanic at a time and vary layouts, hazards, enemy combinations, and time pressure to avoid repetition. Early levels should be completable without shooting; later levels can require deliberate route planning.

## 4. Generated-level mode and winnability contract

Generated Mode offers **New Run** (fresh seed), **Retry** (same seed and options), and **Play Seed** (enter/share a seed with keyboard or on-screen controller keypad). Save seed, generator version, difficulty/size settings, and current-run state separately from campaign progress. Identical seed + version + options must reconstruct identical level terrain, spawn, pickups, and timer on the same game version; an update must retain a compatible generator for saved runs or store the serialized generated map. Scores are local-only and never unlock campaign levels.

**First-release guaranteed ruleset:** static walls, walkable/paintable floor and one safe spawn; no dedicated score collectibles, enemies, timed moving hazards, special tiles, changing tiles, or required consumables in generated maps. Campaign-only features remain in the handcrafted campaign until a future generator can certify them. This makes a deterministic, testable winnability guarantee rather than merely checking that every floor tile is connected. Difficulty presets can vary map dimensions, obstacle density, and timer allowance within certified bounds.

**Generator pipeline (fixed integer seed and version):**

1. Sample a wide map (current presets 18×12, 26×12, 34×12) and a connected floor region from a seeded PRNG; keep height fixed to the visible square board, vary width only, ensure nonempty dirty-floor set, enough traversable cells to be interesting, a safe spawn, and spawn-to-floor access. Use original patterns/algorithms, not reference map data. Any future **functional** pickups must remain optional and accessible.
2. Generate an explicit witness walk from spawn visiting every paintable cell at least once (e.g., depth-first traversal of a spanning tree with backtracking). Simulate it through the **same continuous movement, wall collision, starting-cell and overlap-threshold painting rules** as the game; require dirty count zero. Reject candidates that fail size, diversity, or validation limits.
3. Set time budget from the **simulated witness**, including turns/input cadence and an explicit safety margin (start at 2× measured active-play ticks, tune with human playtests). Set positive timer and caps on dimensions, map attempts, and generation time. No enemies or required items can invalidate the witness.
4. On an attempt cap/failure, fall back deterministically for that seed/options to a simple connected original template and run the **same witness and timer verification**; never display an unverified map. If fallback fails too, show a recoverable error and offer New Run rather than starting an impossible stage.
5. Present a completion screen with seed and result; allow another seed or replay. Seed entry validates range/version and labels versions clearly so shared seeds are reproducible.

**Future expansion:** to include enemies, special tiles, or dynamic changes, extend the verifier to model their state and prove or simulate a safe route under their behavior, including timing and damage/lives. Structural reachability alone does not certify a winnable timed level; keep those mechanics out of Generated Mode until certified and playtested.

## 5. Controller-first input design

Use Godot 4.x InputMap actions rather than device-specific button IDs. Choose and pin a current stable Godot 4 release before creating the project; use GDScript unless profiling demonstrates a need for another language. Godot's built-in desktop export, TileMap tools, and controller handling make it a practical fit for a small 2D game.

| Action | Controller default | Keyboard default |
| --- | --- | --- |
| Move | Left stick or D-pad | Arrow keys or WASD |
| Fire/use equipped weapon | South face button (A / Cross) | Space |
| Cycle equipment (if multiple) | Shoulder buttons | Q / E |
| Confirm / advance | South face button | Enter / Space |
| Back / cancel | East face button (B / Circle) | Escape / Backspace |
| Pause | Menu / Start | Escape |

Seed entry, mode selection, Retry, and New Run must be fully operable with a controller; Back returns to the previous screen without consuming or changing the seed.

- Use separate gameplay and menu contexts: Fire and Pause work only in active play; Confirm and Back work only in menus/dialogs. Consume the press that enters/exits a context and require a fresh press in the next one. Give every menu/dialog initial and restored focus, a visible focus indicator, defined Back behavior, skipped disabled controls, and explicit D-pad/stick repeat timing. No mouse required anywhere.
- For eight-way movement, prototype a 0.25 analog deadzone and higher entry than release threshold (hysteresis); combine axes into a normalized vector, preserve responsive reversal and diagonal wall sliding, and prevent diagonal speed gain or corner clipping. D-pad and stick can both steer; resolve conflicting simultaneous input predictably after playtesting. Compare keyboard and both pad families before locking movement feel.
- A single-player session is claimed by the first pad to confirm Start. Ignore other pads until takeover is explicitly confirmed in a paused menu; on active-pad disconnect, pause immediately and allow reconnect or keyboard takeover. Do not persist transient device IDs. Keyboard remains available for recovery.
- Derive button prompts from *current bindings* and last meaningful input, not controller branding alone; ignore drift for prompt switching. Allow manual Xbox/PlayStation/generic prompt override for Steam Input virtual pads. Refresh tutorial and menu prompts after remapping.
- Remap keyboard and pad bindings separately; define conflict resolution, axis-capture threshold, cancel, and disconnect behavior. Keep a hardwired emergency menu navigation/Confirm/Back route plus controller-accessible reset defaults even if saved bindings are corrupt. Persist InputMap changes explicitly along with settings.
- First-release settings: audio sliders, fullscreen/windowed, UI scale, reduced motion, remapping, and vibration on/off (intensity can follow later). Test remapping conflicts, persistence, two pads, hotplug mid-level, Steam Input, menu focus, and controller-only start-to-exit play. Record OS, Godot version, pad/connection type, Steam Input mode, effective binding, displayed prompt, and result at slice and release gates.

## 6. Technical architecture and repository layout

Proposed structure after implementation begins:

```text
project.godot
assets/                 # original art, audio, UI glyphs; sources/licenses recorded
scenes/                 # boot, title, game, HUD, pause, results, settings
scripts/                # player, enemies, level logic, input, persistence
data/levels/            # versioned level resources / scene files
scripts/generation/      # seeded map builder, witness verifier, fallback
data/balance/           # timers, pickups, movement, enemy tuning
tests/                  # headless game-logic and level validation tests
tools/                  # optional level validation/export scripts
docs/PLAN.md
docs/research/           # reference matrix and rules decisions
.github/workflows/       # CI once the Godot project exists
```

- `GameSession` alone commits timer, lives/retries, score, and terminal outcomes. `LevelController` reports overlap-threshold painting, dirty count, hazards, and enemy events; UI listens for signals. At each active physics tick: resolve swept movement/paint and attacks, collect damage and timer changes, then commit **at most one** outcome. Initial PC rule: fatal damage takes precedence, then timeout (time <= 0), then all-clean victory; verify or consciously revise this at the phase-0 rules gate. Test last-tile threshold crossing coincident with death and time expiry.
- Pin a stable Godot 4 editor release and matching export templates. Use immutable level scenes/resources with `TileMapLayer` rendering and a separate per-run logical cell-state grid (dirty/clean/blocked/special); do not use animated sprite position as the painting authority. Validate spawn, time, unique immutable level ID, complete TileSet identifiers, and level-data schema before export. Add a basic connectivity check with prototype levels; expand to directed state traversal for one-way/ice mechanics before shipping them. This is a structural check, not a timed solution proof.
- Save versioned settings, campaign progress, and generated-run seed/version/options or serialized map to a stable, explicitly named Godot `user://` directory independent of future branding changes. Use a temporary file, checked write, backup/replace and safe recovery on truncated/corrupt saves; define defaults, schema migrations, and retired/new level-ID behavior. Never write mutable saves into packaged game files.
- Run gameplay on a fixed physics tick independent of render frame rate; use session tick-counted time and explicit pause-state handling rather than default `SceneTreeTimer` pause behavior. Document which animation/UI clocks continue while paused. Avoid per-frame allocation in the tile loop.
- Ignore generated `.godot/`, builds, local saves, and export artifacts. Track `export_presets.cfg`, source art and its asset-register provenance. Use a small headless `SceneTree` test harness whose failures exit nonzero; CI pins editor and export templates, imports a fresh checkout headlessly, runs rules/save/level validation, and exports both desktop presets. Smoke-test exported packages on real machines before release.

## 7. Milestones and acceptance gates

Estimates below are rough **engineering and level-design** time for one developer, assuming original temporary assets. Final art/audio production and external playtest scheduling are unestimated dependencies; re-estimate after the rules prototype and a representative final-asset sample. Reserve a candidate/fix/retest cycle.

| Phase | Rough time | Deliverable / exit gate |
| --- | --- | --- |
| 0. Research and prototype | 1–2 weeks | Original-game identity/asset policy recorded; gameplay/input/outcome spec and generator rules signed off; graybox paints tiles and restarts on keyboard/pad. |
| 1. Core vertical slice | 2–4 weeks | 3 original levels on a defined schema with a basic validator; horizontal camera, HUD/timer, **one enemy, tile scoring, one basic attack**, pause/retries and title-to-exit controller navigation. Record a pad/OS compatibility matrix and playtest control errors. |
| 2. Systems and tooling | 2–3 weeks | Structural validator, immutable level IDs, progress/save and remapping, **second hole-spawn enemy, time extension, and one selected campaign special tile**; rules/input/save tests and CI import/export. |
| 3. Generated Mode | 2–4 weeks | Seeded builder, witness simulation, timer bound, attempt cap/fallback, seed entry/replay/save, controller-only UX, automated seed corpus and performance check; no uncertified hazards. |
| 4. Content and polish | 3–5 weeks | 10 original campaign levels with logged successful routes/timer margins; generated-level variety and onboarding playtest; accessibility pass; final art/audio production scheduled separately or completed before release candidacy. |
| 5. QA and release | 1–2 weeks | Content freeze, asset audit, Windows/Linux release candidate, clean-machine/upgrade/controller/performance tests including generated seeds, at least one fix-and-regression cycle, release notes. |

Approximate first-release engineering/level-design total: **11–20 weeks** of focused solo work **plus** unestimated final art/audio work and feedback-driven rework. Only set a delivery date after the slice, generator prototype, and asset sample. Scope and estimate must be re-evaluated against the [newer approved chameleon decisions](../art/chameleon/PLAN.md), including original art, three lives, level codes, seven functional power-ups and eight special terrain concepts; these are **overall game-design approvals, not first-release commitments**. Current target: handcrafted campaign plus certified static generated levels, shadow enemies/portals, functional time pickup, tile/enemy/time scoring, basic attack, progress options, seed replay, controller support and Windows/Linux builds. No score-only collectibles. Additional terrain, weapons and utility effects need separate sequencing, feasibility, and balance estimates. A migration implementation is required only when the save schema changes; test corrupt-save recovery from v1.

## 8. Verification and release checklist

- Automated: painting counts eligible cells once (including high-speed traversal, starting tile, reversals, blocked entries, and dynamic dirty-cell changes if enabled); death > timeout > win same-tick ordering; pause freezes simulation; menu transition press cannot trigger gameplay; remap/reset recovery and persistence; truncated save fallback; every campaign level passes structural validation. For Generated Mode, run a reproducible corpus of at least 10,000 seeds **per preset** plus boundary seeds (0, max); assert a valid witness reaches zero dirty cells within the assigned timer, retry reproduces terrain/timer, and generation finishes within a measured budget on a modest target PC. Property-test spawn validity, pickup accessibility, no forbidden tile types, candidate/fallback failure handling, and saved-run version behavior. Run via a nonzero-on-failure headless harness in CI after import, before export.
- Manual: record a successful completion route and remaining time for every campaign level; playtest generated seeds at each preset with at least three people unfamiliar with layouts, noting control mistakes, variation, timer pressure, repeated soft locks, and completion/retry counts. Review failures and tune before content freeze. Verify every screen's focus/Back path, controller-only campaign and generated start-to-exit on physical Xbox-style and PlayStation-style pads, seed keypad and Retry/New Run, disconnect/takeover, Steam Input on/off where supported, keyboard-only play, focus loss, fullscreen, remap conflict/corruption recovery, and sound/vibration off with enlarged UI and reduced motion. Record device/OS/version and results; mark unavailable combinations explicitly for follow-up rather than claiming a pass.
- Build smoke test: fresh Windows and Linux installs plus update-over-previous-build; no missing files or editor dependencies; save persists; maintain at least 60 simulation ticks per second and 60 rendered fps in a fixed representative 1080p integrated-GPU test scene (record hardware and frame-time samples), readable HUD/focus at 720p/1080p/4K and 16:10, and no recurring missed controller inputs in the slice playtest.
- Release gate: freeze content, triage blockers (crashes, lost progress/seed, unverified generated map, impossible campaign level, controller navigation failure, uncleared assets), fix and rerun affected plus full smoke tests. Audit distinct title and per-asset register, including build contents and promotional material; include credits, licenses, controls, accessibility options, known issues, and installation instructions.

## 9. First implementation tickets

1. Document original movement/painting, starting tile, same-tick outcomes, combat, and score rules; optionally record source observations in `docs/research/reference-matrix.md` without importing any source assets or maps.
2. Choose a distinct public title and visual identity; start the original-asset register. Identify who will produce final art/audio and sample that pipeline.
3. Pin Godot/editor export-template versions; scaffold level schema, validator, test harness, input contexts, desktop export presets, `.gitignore`, and bootable title screen.
4. Implement graybox level 1 with swept movement, overlap-based painting, dirty count, timer, camera, and win/retry transitions; verify by controller-only play and boundary tests.
5. Integrate the approved Shadow Puff direction, basic attack, tile/enemy/time scoring and functional clock pickup into the three-level prototype; log pad/OS results and playtest movement before scaling content. Avoid score-only collectibles.
6. Prototype seeded generation on the same level schema; simulate a completion witness under the final movement rules before adding obstacles or more presets.
