# Slider PC — development plan

Status: preproduction. This is a plan, not a claim that the game already exists. **Slider PC** is a research-only working title, not cleared release branding; choose public-facing title and assets at the phase-0 rights gate.

## 1. Goal and scope

Build a polished single-player, top-down, tile-cleaning arcade game for Windows and Linux, playable end to end with an Xbox-style controller, PlayStation-style controller, or keyboard. The immediate objective is a small, enjoyable vertical slice; the long-term target is a full-length campaign inspired by *Slider/Skweek*. Avoid claiming a one-to-one recreation until the rules, content, and rights have been verified.

**Core loop:** move across a scrolling maze, turn polluted tiles clean by crossing them, avoid or defeat enemies, collect useful pickups, and finish the level before the timer expires. A [contemporary review](https://www.smspower.org/Reviews/Slider-GG-SegaForce) describes blue tiles turning pink, enemies emerging from holes, time limits, food for points, time pickups, weapons, shortcuts, traps, one-way tiles, and ice blocks. The [Game Gear catalog](https://www.smspower.org/Games/Slider-GG) lists 99 levels; the review describes passwords. These are observations, not exact rules: verify timings, collisions, weapons, and whether enemies can create/re-pollute tiles during play before freezing the win condition.

**Initial scope:** single-player, local/offline, 2D, player-following camera bounded by the scrolling map, 10 original handcrafted levels for the first public-ready version. A 99-level faithful campaign is a separate, conditional stretch goal, not a promise for the first release. No multiplayer, online services, or ROM dependency.

## 2. Reference research and rights gate (before production assets)

1. Play or watch legally obtained reference gameplay and take timestamped notes for levels 1, 5, 10, and several later levels. Confirm move feel, starting tile painting, dynamic creation or re-pollution of tiles, victory transition, timer/lives/continues, enemy spawns and contact effects, starting attack and its direction, pickup weapon replacement/durations, scoring, and pause behavior. Compare English *Slider* and Japanese *Skweek* where practical.
2. Make a claim-level reference matrix with `observation`, `version/region`, `source type`, `source URL + timestamp/page`, `access date`, `confidence`, `proposed PC behavior`, and `test case`. Distinguish contemporary review claims, community observations, manual instructions, and witnessed gameplay from design choices. Save it under `docs/research/`.
3. Inspect screenshots and [community maps credited to Tom](https://www.smspower.org/Maps/Slider-GG) to estimate tile size, camera behavior, obstacle patterns, and level escalation. Record map provenance. Design original layouts independently; reproduce any source layout only after specific written clearance and a source-to-shipped-level record.
4. Make a phase-0 rights and branding decision **before** publishing game builds, promoting the project under a recognizable title, or adding recognizable original assets. Either document who owns which rights (catalog credits alone do not prove ownership) and obtain written permission covering title, characters, audiovisual assets, level layouts, platforms, and territories for a faithful remake, or use a distinct title, original art/audio/story/levels for an original successor. Keep the code and game rules independent of the original ROM. Permission timing is outside the project estimate.
5. Open an asset register for art, audio, fonts, glyphs, promotional material, and outsourced contributions: creator, source URL, acquisition date, license/permission evidence, permitted use/modification, attribution, and final file path. Quarantine temporary/reference assets so they cannot enter builds accidentally.
6. Write a one-page gameplay specification. If an original rule remains unverified, record a deliberate PC behavior and prototype it instead of blocking all work or claiming historical fidelity.

Reference starting points:

- User-provided reference: https://segaretro.org/Slider (the page was inaccessible through an automated fetch at planning time).
- Game Gear catalog and platform/level count: https://www.smspower.org/Games/Slider-GG
- Contemporary Sega Force review, including mechanic descriptions: https://www.smspower.org/Reviews/Slider-GG-SegaForce
- Community-made reference map index (Tom): https://www.smspower.org/Maps/Slider-GG

## 3. Design specification for the first playable

### Movement and camera

- Use four-directional movement on a grid-aligned map, with smooth visual motion. Prototype discrete tile steps versus continuous sliding and select one in phase 0; keep a logical grid position independent of sprite interpolation. Prevent unintended diagonals and test buffered turns near corners.
- Camera follows the player within map bounds. Before HUD work, pin a logical viewport, stretch/aspect policy, and whether wider screens show extra map or margins; render HUD in a screen-space CanvasLayer with safe margins. Test legibility at 720p, 1080p, 4K, and 16:10; integer pixel scaling is optional.
- Define painting as a successful logical entry into an eligible dirty cell. If continuous movement is chosen, traverse every crossed cell in order even at maximum speed; do not paint on mere visual overlap. Settle the starting-cell rule in phase 0. Maintain a live eligible-dirty-cell count, updating it when gameplay creates/re-pollutes cells if that mechanic is included; walls, pits, hazards, and decorations never count. Show remaining progress; GameSession alone commits victory when the count reaches zero during an active level.

### Time, combat, enemies, and items

- Give each level a data-defined time limit. Decrement a session-owned clock only on active physics ticks; pause enemy/weapon timers and simulation while in menus, countdowns, or transitions. Decide timeout, death, lives, and retries in phase 0 and record same-tick boundary rules.
- Slice: one patrol enemy, one score pickup, and one basic front-firing attack (subject to reference confirmation). First release adds a hole-spawn enemy and time extension; freeze and multi-direction weapons are deferred unless separately estimated after verification. Define cooldowns, duration/ammo, collision masks, and invulnerability explicitly.
- Post-slice hazards: select one-way tiles, ice, or traps for the first release based on playtests; others are deferred. Define traversal and projectile interactions separately. A directed traversal/state-graph validator can flag structural unreachability, but only recorded playthroughs establish beatability with time and dynamic enemies.

### Progression and feedback

- Start with a title screen, controller-navigable level selection (unlocked levels only), pause/restart/quit, results screen, and local save of progress and settings. Store unlocks by immutable level ID, not array position; define how retired IDs and new levels behave. Version the schema and test migrations when a schema actually changes.
- Make dirty/clean tiles distinguishable by shape or pattern as well as color. Low-time and damage cues must remain visible with sound and vibration off. Reduced motion disables shake/flash while retaining persistent status cues; enlarged UI must preserve visible focus and HUD contrast.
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

- Use separate gameplay and menu contexts: Fire and Pause work only in active play; Confirm and Back work only in menus/dialogs. Consume the press that enters/exits a context and require a fresh press in the next one. Give every menu/dialog initial and restored focus, a visible focus indicator, defined Back behavior, skipped disabled controls, and explicit D-pad/stick repeat timing. No mouse required anywhere.
- For grid movement, prototype a 0.25 analog deadzone, higher entry than release threshold (hysteresis), dominant-axis selection with deterministic diagonal ties, held-direction cadence, reversal, and buffered turns. D-pad wins over stick when active; compare keyboard and both pad families before locking movement feel.
- A single-player session is claimed by the first pad to confirm Start. Ignore other pads until takeover is explicitly confirmed in a paused menu; on active-pad disconnect, pause immediately and allow reconnect or keyboard takeover. Do not persist transient device IDs. Keyboard remains available for recovery.
- Derive button prompts from *current bindings* and last meaningful input, not controller branding alone; ignore drift for prompt switching. Allow manual Xbox/PlayStation/generic prompt override for Steam Input virtual pads. Refresh tutorial and menu prompts after remapping.
- Remap keyboard and pad bindings separately; define conflict resolution, axis-capture threshold, cancel, and disconnect behavior. Keep a hardwired emergency menu navigation/Confirm/Back route plus controller-accessible reset defaults even if saved bindings are corrupt. Persist InputMap changes explicitly along with settings.
- First-release settings: audio sliders, fullscreen/windowed, UI scale, reduced motion, remapping, and vibration on/off (intensity can follow later). Test remapping conflicts, persistence, two pads, hotplug mid-level, Steam Input, menu focus, and controller-only start-to-exit play. Record OS, Godot version, pad/connection type, Steam Input mode, effective binding, displayed prompt, and result at slice and release gates.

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

- `GameSession` alone commits timer, lives/retries, score, and terminal outcomes. `LevelController` reports cell changes, dirty count, hazards, and enemy events; UI listens for signals. At each active physics tick: resolve movement/cell entry and attacks, collect damage and timer changes, then commit **at most one** outcome. Initial PC rule: fatal damage takes precedence, then timeout (time <= 0), then all-clean victory; verify or consciously revise this at the phase-0 rules gate. Test last-tile entry coincident with death and time expiry.
- Pin a stable Godot 4 editor release and matching export templates. Use immutable level scenes/resources with `TileMapLayer` rendering and a separate per-run logical cell-state grid (dirty/clean/blocked/special); do not use animated sprite position as the painting authority. Validate spawn, time, unique immutable level ID, complete TileSet identifiers, and level-data schema before export. Add a basic connectivity check with prototype levels; expand to directed state traversal for one-way/ice mechanics before shipping them. This is a structural check, not a timed solution proof.
- Save versioned settings and progress to a stable, explicitly named Godot `user://` directory independent of future branding changes. Use a temporary file, checked write, backup/replace and safe recovery on truncated/corrupt saves; define defaults, schema migrations, and retired/new level-ID behavior. Never write mutable saves into packaged game files.
- Run gameplay on a fixed physics tick independent of render frame rate; use session tick-counted time and explicit pause-state handling rather than default `SceneTreeTimer` pause behavior. Document which animation/UI clocks continue while paused. Avoid per-frame allocation in the tile loop.
- Ignore generated `.godot/`, builds, local saves, and export artifacts. Track `export_presets.cfg`, source art and its asset-register provenance. Use a small headless `SceneTree` test harness whose failures exit nonzero; CI pins editor and export templates, imports a fresh checkout headlessly, runs rules/save/level validation, and exports both desktop presets. Smoke-test exported packages on real machines before release.

## 6. Milestones and acceptance gates

Estimates below are rough **engineering and level-design** time for one developer, assuming original temporary assets and no 99-level recreation. Final art/audio production, licensing/permission, and external playtest scheduling are unestimated dependencies; re-estimate after the rules prototype and a representative final-asset sample. Reserve a candidate/fix/retest cycle.

| Phase | Rough time | Deliverable / exit gate |
| --- | --- | --- |
| 0. Research and prototype | 1–2 weeks | Reference matrix, gameplay/input/outcome spec, and rights/branding decision recorded; asset inventory started; graybox paints tiles and restarts on keyboard/pad. If licensing is needed, public release remains blocked until written clearance. |
| 1. Core vertical slice | 2–4 weeks | 3 original levels on a defined schema with a basic validator; follow camera, HUD/timer, **one patrol enemy, one score pickup, one basic attack**, pause/retries and title-to-exit controller navigation. Record a pad/OS compatibility matrix and playtest control errors. |
| 2. Systems and tooling | 2–3 weeks | Structural validator, immutable level IDs, progress/save and remapping, **second hole-spawn enemy, time extension, and one selected special tile**; rules/input/save tests and CI import/export. Advanced weapons only after reference/design sign-off. |
| 3. Content and polish | 3–5 weeks | 10 original levels with logged successful routes/timer margins; onboarding and accessibility pass; final art/audio production must be scheduled separately or completed before release candidacy. |
| 4. QA and release | 1–2 weeks | Content freeze, rights/assets audit, Windows/Linux release candidate, clean-machine/upgrade/controller/performance tests, at least one fix-and-regression cycle, release notes. |

Approximate first-release engineering/level-design total: **9–16 weeks** of focused solo work **plus** unestimated final art/audio work, legal clearance if needed, and feedback-driven rework. Only set a delivery date after the slice and asset sample. Frozen first-release scope: 10 original levels, patrol and hole-spawn enemies, score/time pickups, basic attack, one selected special tile, progress/save, pad/keyboard remapping, audio/UI/fullscreen/reduced-motion/vibration settings, and Windows/Linux builds. Deferred unless explicitly re-estimated: 99-level campaign, more hazards, freeze/multi-shot weapons, equipment cycling, vibration intensity, and multiplayer. A migration implementation is required only when the schema changes; test corrupt-save recovery from v1.

## 7. Verification and release checklist

- Automated: painting counts eligible cells once (including high-speed traversal, starting tile, reversals, blocked entries, and dynamic dirty-cell changes if enabled); death > timeout > win same-tick ordering; pause freezes simulation; menu transition press cannot trigger gameplay; remap/reset recovery and persistence; truncated save fallback; every level passes structural validation. Run via a nonzero-on-failure headless harness in CI after import, before export.
- Manual: record a successful completion route and remaining time for every level; playtest with at least three people unfamiliar with the layouts, noting unprompted control mistakes, repeated soft locks, and completion/retry counts for the first three levels. Review failures and tune before content freeze. Verify every screen's focus/Back path, controller-only start-to-exit on physical Xbox-style and PlayStation-style pads, disconnect/takeover, Steam Input on/off where supported, keyboard-only play, focus loss, fullscreen, remap conflict/corruption recovery, and sound/vibration off with enlarged UI and reduced motion. Record device/OS/version and results; mark unavailable combinations explicitly for follow-up rather than claiming a pass.
- Build smoke test: fresh Windows and Linux installs plus update-over-previous-build; no missing files or editor dependencies; save persists; maintain at least 60 simulation ticks per second and 60 rendered fps in a fixed representative 1080p integrated-GPU test scene (record hardware and frame-time samples), readable HUD/focus at 720p/1080p/4K and 16:10, and no recurring missed controller inputs in the slice playtest.
- Release gate: freeze content, triage blockers (crashes, lost progress, impossible levels, controller navigation failure, uncleared assets), fix and rerun affected plus full smoke tests. Audit title and per-asset register against the chosen rights path, including build contents and promotional material; include credits, licenses, controls, accessibility options, known issues, and installation instructions.

## 8. First implementation tickets

1. Record reference gameplay in `docs/research/reference-matrix.md`; sign off starting attack, movement/painting, dynamic tiles, same-tick outcomes, and score or mark deliberate PC deviations.
2. Decide permitted remake versus original successor before external branding/assets; start the rights decision and asset register. Identify who will produce final art/audio and sample that pipeline.
3. Pin Godot/editor export-template versions; scaffold level schema, validator, test harness, input contexts, desktop export presets, `.gitignore`, and bootable title screen.
4. Implement graybox level 1 with logical tile entry, dirty count, timer, camera, and win/retry transitions; verify by controller-only play and boundary tests.
5. Add the slice's patrol enemy, score pickup, basic attack, and two more levels; log pad/OS results and playtest movement before scaling content.
