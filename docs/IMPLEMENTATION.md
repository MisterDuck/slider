# Implementation roadmap and existing-code audit

**Target:** [GAME_SPEC.md](GAME_SPEC.md) (decisions 1–158). Do not implement old mechanics from historical plans. This is an incremental task list for OpenCode, not a request to rewrite the game from scratch.

**Baseline refreshed:** OpenCode Docker workspace, Godot `4.8.stable.official.6b1d9928d`, 2026-12-13. The project has 23 legacy smoke scripts, the Python orchestrator, pinned GdUnit4 6.2.3, two deterministic bot profiles, JSON/HTML/JUnit reports, optional Xvfb screenshots, export exclusions and a read-only QA agent/`/qa` command. Independent QA agent run: import/parser passed, **23/23 smoke and 4/4 GdUnit tests passed**; certified-witness bot seed `638013314` cleared 131/131 tiles in 3,609 fixed 60 Hz ticks; seeded-wander replay was deterministic. Latest report: `.godot/qa-reports/20261213T103728Z-ccfa24f5/report.json`; Xvfb screenshot: `.godot/qa-reports/20261213T101436Z-5fe143d2/campaign-screenshot.png`. Real controller feel and subjective art/audio still need manual review. GdUnit release docs list tested support through Godot 4.7.1; this project's import and scene/bot tests passed on Godot 4.8 stable, so revalidate compatibility on engine upgrades.

## Existing work to preserve and build on

| System | Existing implementation | Status against target |
|---|---|---|
| Engine and entry scene | Godot 4.8, `scenes/graybox.tscn`, 1024×896 canvas | QA runner enforces engine minor; release presets exclude test infrastructure |
| Simulation / UI | `scripts/graybox.gd` coordinates state/input/rendering; tile, terrain, hazard, dynamic-floor, enemy, weapon, pickup and render helpers are extracted | Preserve seams; continue separating attempt/session state from rendering |
| Movement / collision | `scripts/tile_rules.gd`: overlap footprint and swept collision; normalized 8-way controls with diagonal wall slide | Shared production rules are used by generator and fixed-tick bot |
| Camera | 64px display cells, 12×12 viewport, fixed height with horizontal clamped follow | Preserve current square view and wide test fixtures |
| Restoration | Typed required objectives, visual-only fading/neighbor joins, scenery color on victory | Keep all presentation transitions independent from objective completion |
| Character / world art | SNES/Jungle renderers, theme switch, multi-direction mascot and layered backdrop/decorations | Current assets are review candidates; use QA screenshot for regression, user review for art approval |
| Combat | Weapon rules and multi-shot list; 8 tiles/sec, 0.5s manual cooldown, 20s exclusive weapons, viewport collision, hostile projectiles | Tests cover cadence, trajectories, walls, onscreen/offscreen hits and types |
| Campaign / session | Seven authored test fixtures, lives, contact/timeout, celebration/results, four-character codes, configurable enemies/portals | Fixtures remain development maps; target remains a 99-level campaign and endless mode |
| Items / terrain | Random pickup scheduler, mystery effects, utility timers, slippery/slow/conveyor, teleport/trap/explosive/platform systems | Generated mode still excludes dynamic mechanics without certified verifier support |
| Generator | Versioned deterministic wide maps, static validation and completion witnesses | Certifies static terrain only; does not claim dynamic/timed solvability |
| Generated mode UI | Seed entry keyboard/controller, size presets, individual seeded maps, seed/version shown | Retain useful developer seed controls; replace player-facing flow with endless mode, carry lives, retry same map, new map on success |
| Input | Keyboard and controller bindings, pause, separate code/seed entry, manual fire | Remapping/settings, menu flow, device handling and contextual input tests needed |
| Art assets | Draft mascot atlas, frames, editable pixels.json, objects atlas, forest atlas, SVG previews, legacy splash atlas | Keep source/provenance; forest and splash superseded, score crystal excluded; current floor/walls/enemies/HUD placeholder rendering |
| Tests / QA | 23 headless GDScript smoke scripts, GdUnit4 6.2.3 SceneRunner/bot tests, fixed-tick profiles, Python JSON/HTML/JUnit runner, optional Xvfb screenshot | Current baseline 23/23 smoke + 4/4 GdUnit passed; use `/qa` and inspect `.godot/qa-reports/` |

There is no committed final tileset, audio, 99-level data, production menu/HUD, public endless progression, or complete dynamic verifier in the inspected tree. No need to recreate functional basics before extending them.

## How to execute

- Read GAME_SPEC.md first. Read this roadmap, existing code and tests second. Consult historical decisions only for provenance.
- Pull latest main and inspect git status; preserve the user's uncommitted work. Baseline run before editing. Work in small independently testable commits; avoid one huge rewrite or introducing dependencies unnecessarily.
- Each phase has acceptance gates. Implement only the next incomplete phase or the explicitly requested art task. Update this checklist with actual files, test results and blockers. Do not mark a task complete on the basis of a plan or assumed test success.
- Keep simulation, input, presentation, data and RNG separable. Names such as GameSession/LevelController/PickupSystem are suggested responsibilities, not mandatory node hierarchy.
- Centralize approved balance constants and level configuration. Keep RNG seed and generator version reproducible; use separate layout and runtime random streams. Use active gameplay time, deterministic test seams and pure validation where practical.
- Never reintroduce scores, breakable walls/wall breaker, laser, bosses, fixed pickups, campaign checkpoints or unpainting. User-approved decisions are not to be changed as convenience fixes.
- Open items in spec section 10: pick small reversible, documented defaults where necessary; test and flag significant choices. No fabricated approval. Never enable uncertified terrain in generated levels.

## Phase 0 — establish baseline (first coding task)

- [x] Run project import and headless test workflows using Godot 4.8 stable in the OpenCode Docker workspace. The QA screenshot uses Xvfb; user should still review visual/current controller feel on their PC.
- [x] Run all legacy smoke scripts: 23/23 passed. Added GdUnit4 scene/action/bot/export-filter suite: 4/4 passed in the final baseline.
- [x] Capture screenshot artifact with Xvfb and preserve outputs under ignored `.godot/qa-reports/`.
- [x] Add repeatable `tools/run_qa.py`, pinned GdUnit4, QA bot profiles, JSON + HTML/JUnit reports, Windows/Linux export exclusions and read-only QA subagent/`/qa` command.
- [x] Inspect and preserve user-local `project.godot` modifications and generated asset import sidecars; no user files were staged.
- [x] Add `.github/workflows/qa.yml` to run Godot 4.8 QA on pushes and pull requests.

Commands (from repo root; actual Godot executable may differ):

```bash
python3 tools/run_qa.py --godot /tmp/opencode/Godot_v4.8-stable_linux.x86_64
# Include a screenshot captured under Xvfb when visual review is useful:
python3 tools/run_qa.py --godot /tmp/opencode/Godot_v4.8-stable_linux.x86_64 --visual
```

The selected GdUnit4 release is documented for Godot through 4.7.1; its current scene/bot suite is verified against the project's Godot 4.8 stable binary. Recheck framework compatibility on engine upgrades. Framework comparison, bot profiles and report schema are documented in [QA.md](QA.md).

Some inherited tests encode fixture-specific authored levels and tuning defaults; treat them as regression fixtures rather than final content requirements. Current automated coverage includes objective/fade/collision, movement, camera bounds, enemy/portal behavior, projectiles, pickups/effects, terrain/hazards/dynamic floor, campaign outcomes, level codes and 96 deterministic generated seeds. The QA runner imports the project, scans engine/script errors, runs both test layers and creates reproducible reports.

## Artwork progress — integrated scenery

User requested fewer square-looking blockers and less artificial perimeter after organic floor review. [Integrated scenery](../art/jungle/integrated/README.md) separates foliage from opaque backing, blends dark substrate into surrounding floor, softens true perimeter and removes the rigid board frame. All blockers/collision unchanged. Runtime tests and local review pending.

## Artwork progress — organic floor joins (historical)

User requested no brown dirt, blended material boundaries and irregular restoration edges that join as neighbors restore. [Organic floor renderer](../art/jungle/living_floor/ORGANIC.md) uses four materials, continuous world-space sampling, cached per-cell textures and neighbor-aware masks. Previous floor remains a comparison. No gameplay changes; runtime tests and performance review pending.

## Artwork progress — living jungle floor (historical)

User requested multiple distinct floor materials and more than a hue change. New [living floor pack](../art/jungle/living_floor/README.md) adds five cosmetic families, two 3×3 compositions each, independently drawn grayscale dormant and natural-color restored artwork with new vegetation. Stable irregular regional mapping, independent tile fades, no gameplay changes. V6 floor remains a comparison; runtime verification and visual approval pending.

## Artwork progress — palette and corner polish v6 (historical)

User requested closer palette harmony while retaining distinct walkable floor and border. New [v6 palette and corners](../art/jungle/palette_v6/README.md) preserves v5 grayscale artwork, shifts the restored floor and roots toward cooler leaf-green, and uses four dedicated corner joins at the actual map ends. Current scenery, camera and gameplay are unchanged. Static floor luminance comparison passed; engine tests and in-game review pending.

## Artwork progress — connected jungle floor v5 (historical)

User retained grayscale-to-green restoration but requested improved floor detail and art that crosses square edges on floor, borders and interior blockers. New [connected art pack](../art/jungle/floor_v5/README.md) uses sixteen matching floor variants, optional 2×2 floor compositions, paired horizontal/vertical blockers, and transparent wall-to-floor roots/leaf details. Individual cells restore independently; decorative extensions reach at most six native pixels into floor. Existing grid, maps, simulation, v4 backdrop/HUD and mascot unchanged. All 131,072 new atlas pixels verified against source; local Godot import and smoke tests pending. Visual review pending.

## Artwork progress — jungle v4 polish (historical)

User reviewed the running v3 screenshot; retained its ground, interior obstacles, mascot and HUD arrangement. V4 adds dense ambient jungle margins, connected four-cell perimeter vegetation, a subtle pixel contact shadow and original 5×7 bitmap HUD lettering. All 98,304 newly committed asset pixels matched the editable source; engine import and runtime smoke tests still need local execution. [V4 guide and comparison switch](../art/jungle/v4/README.md). No gameplay, map, collision, camera or viewport changes. Move on to core gameplay cleanup and special terrain after review; no endless art-redesign loop.

## Artwork progress — jungle v3 visual slice (historical)

After the user's running v2 screenshot review, v3 retains the approved 32px floor and 64px/12×12 presentation, adds eight standalone jungle obstacle designs and four-cell border panels, and replaces the enlarged legacy character with a provisional 24-frame native mascot atlas. The split active HUD now shows level/time/lives, remaining tiles and a basic weapon icon, no visible score. Existing score state is still present internally pending Phase 1 cleanup; no fake effects or unimplemented gameplay. [Integration and comparison guide](../art/jungle/v3/README.md). Verified 106,496 committed pixels, matched palette pairs and 24 distinct frames; Godot test execution and user visual approval remain pending. The user previously verified v2 running in Godot.

## Artwork progress — jungle v2 visual slice (historical)

The user approved upgrading presentation to native 32px art and 64px displayed cells, with the same 12×12 gameplay viewport and tile-based simulation. V2 assets and reversible renderer are integrated on main: [jungle v2 guide](../art/jungle/v2/README.md). Eight matched ground variants, eight matched wall bases, eight matched transparent canopy variants, four two-cell canopy pairs, eight decorative sprites, and one east-facing chameleon candidate. Project design canvas 1024×896. Existing animated mascot temporarily enlarged; replacement art not yet approved. Static PNG/source checks passed for 82,944 pixels; engine compile/import, gameplay smoke tests and user screenshot review pending. Both modes use the draft look; old terrain renderer can be toggled for comparison. No simulation changes.

## Artwork progress — jungle batch 1 (historical)

Native draft terrain atlas and reversible visual-only renderer are committed: [art/jungle/README.md](../art/jungle/README.md). Eight paired floor variants, eight paired wall variants and eight transparent decorations. PNG/source pixel equality checked for all 10,240 pixels; no local Godot run. Floor/wall preview enabled in graybox; remaining sprites and user visual approval pending. Decoration placement and game rules unchanged.

## Parallel visual priority — replace the chameleon (before production art)

User review of the running screenshot: current chameleon does not look good. Do not treat the existing atlas as approved. Source audit: AnimatedSprite2D points to the expected resource, 16×16 atlas rectangles, nearest filtering, centered at player world position with camera offset, 2× = 32px on 44px tiles, facing-angle mapping to named animations. No obvious wrong atlas region, filtering or scaling in committed integration. Local screenshot may differ if uncommitted code exists; confirm import/render in engine. The primary suspected issue is the original low-resolution draft silhouette and proportions rather than Sol's integration. Placeholder environment is also not final art.

- [ ] Produce a small set of single-pose top-down mascot candidates before building full sprite sheets: compact green chameleon, curled tail, visible tucked feet, recognizable reptilian eyes, small rainbow paint-splash crest rather than feathers. Avoid generic lizard/bug or bulky side-view shape. Original chunky 8-bit style.
- [ ] Compare real pixel assets (not just generated concept art) at native 16×16 and actual gameplay size 32px against grayscale floor, restored green floor and jungle mockup. If necessary compare a carefully designed 24×24 or 32×32 source at same on-screen size; resolution change is a proposed visual experiment, not an approved redesign or collision change.
- [ ] Obtain explicit approval of one pose and visual scale. Do not generate all animations before this gate.
- [ ] Create eight directional idle poses and two walking frames per direction with consistent center/scale, clear front/back orientations and leg movement. Preview contact shadow only if approved; no trail.
- [ ] Export transparent atlas and matching SpriteFrames, update editable source and provenance. Preserve animation naming (idle_n/walk_n etc.) and logical collision size. Verify frame regions, pixel filtering and all directions at gameplay speed.
- [ ] Capture in-engine before/after comparison; ask for art approval before finalizing. The current draft can remain fallback until replacement is approved.

This art task can run alongside gameplay work. Do not spend time polishing existing rejected sprite or alter gameplay collision to compensate for an aesthetic issue.

## Phase 1 — core session and legacy cleanup

- [ ] Score removal implemented in source: removed fields, increments, HUD labels, bonuses, rollback and obsolete point assertions; renamed fade parameter. Runtime verification pending.
- [ ] Separate immutable level definition from attempt state; single session owner commits at most one terminal outcome per tick. Document and test provisional same-tick priority.
- [ ] Contact/timeout life-loss guard, same-level retry, zero-life game over and removal of free pause/R restart implemented in source; runtime verification pending. Future effects/pickups must integrate.
- [ ] Carry lives on advancement; implement max 9, uncapped extra time, designer timer default 120, low-time cues. Preserve 3-life code starts.
- [ ] Keep normalized movement, camera, painting and projectile regression coverage. Refactor with minimal behavior changes; use existing tile_rules as shared geometry foundation.
- [ ] Extract data-driven level definitions for current three fixtures without silently changing layouts; add world/roster metadata and immutable IDs.

Gate: no scoring anywhere in runtime; contact and timeout exactly one life; reset consistent; objectives never increase; old movement/camera/fade tests updated and passing. No art dependency.

## Phase 2 — combat and enemies

- [ ] Generalize projectile list for four special weapons, manual cooldown, 5 bounces, viewport termination, simultaneous overlap kills, no offscreen direct hits. Retain existing basic shot regression.
- [ ] Generalize enemy collection and one-hit health; implement Puff first, then Stalker, Crawler, Wisp, Charger, Spitter, each with its spec timing/directions. Preserve no enemy-enemy blocking; separate rendering from AI.
- [ ] Replace hardcoded patroller/roamer with data-driven preplaced enemies and configurable portals. 15s default, cap 10, weighted pools, 0.5s warning, player overlap permitted. Reserve pending slots to prevent cap races (proposed implementation).
- [ ] Offscreen movement/attack gates, player contact, enemy projectile collisions, no enemy drops. Make same systems usable in both modes once verification supports them.
- [ ] Add tests per enemy: direction/speed, pathing, warning/charge/recovery, LOS/shot timing, overlap, cap, pause and reset. Test visible edge precedence and wall vs viewport bounce.

Gate: all six enemy behaviors and four weapons exercised in controlled fixtures; no scoring or unpainting; legacy portal constants retired.

## Phase 3 — pickups, effects and warp progression

- [ ] Replace fixed pickup with single-instance scheduler: first random 0–50s, after removal 15s plus random 0–50s; lifetime 7.5s, on-screen valid initial spawn, offscreen persists, final 3s blink. Explicitly test collection/expiration/cooldown/eligibility.
- [ ] Implement data table for 13 approved weights and all direct effects. Uncapped bronze/silver/gold; 20s weapon/utility durations; refresh and independent modifiers; barrier one hit; grip; extra life cap exclusion and weight normalization; warp route.
- [ ] Mystery selection category-first 60/40, conditional weight reroll. Implement all 12 effects, immediate text/icon/sound, independent speed factors, negative refresh, inversion, freeze and 1s warning, partial enemy spawns and cap/valid-position rules.
- [ ] Separate effect lifetimes and pickup scheduler from player rendering; test pause, level transition and death reset. Seedable RNG/injectable outcomes for deterministic tests; statistical distribution checks with reasonable tolerance.
- [ ] Test final campaign warp and endless advancement without pretending all tiles restored. Keep anti-farming edge case documented until playtest.

Gate: table sums 100, mystery category totals 60/40, no effect violates life cap or enemy cap, no no-op eligible outcome, no fixed pickup remnants.

## Phase 4 — special terrain

- [ ] Introduce typed tile state, objective flags and movement/hazard queries shared by runtime and verifier. Ordinary floor/slow/conveyor/explosive required; other special terrain neutral.
- [ ] Slow terrain and conveyors first; grip interactions, additive push, normalized input and speed modifiers. Slippery locked direction at 6, wall stop/restore control, attack while sliding.
- [ ] Teleport links, immediate entry, leave/re-enter lock, collision on arrival; validate destination graph.
- [ ] Permanent/timed/triggered traps with designer parameters, uninterrupted trigger cycle, warning animation/sound hooks.
- [ ] Explosive floor 1s fuse, cardinal chain 0.25s, once-only objective credit, permanent holes, enemy/player damage; define and test provisional radius/order/barrier rules.
- [ ] Moving platform paths/speed/waits, passenger movement, transfer/support detection and fatal unsupported falls. Validate timing and no unsupported mandatory route.
- [ ] Add deterministic fixtures and tests for every terrain/effect interaction, pauses, restart, goal accounting, unavoidable route traps. Preserve existing certified generated-mode restrictions until each supported extension passes gate.

Gate: each mechanic has authored test map and real playable route; no softlocks caused by required random pickup, no decrement twice, no automatic generated use without verification.

## Phase 5 — HUD, menus, campaign and endless shell

- [ ] Implement split HUD (top level/time/lives, bottom objective count and icon-only weapon/effects, blink last 3s); no score or persistent text timers for effects.
- [ ] Main menu seven approved entries, keyboard/controller focus and back behavior; how-to-play, settings/remapping/audio, credits, exit; settings persistence separate from campaign.
- [ ] Completion celebration 2s and result screen with next code; game over shows current code, fresh new run; normal/warp distinction and final ending hooks.
- [ ] Stable level IDs, world table, unique four-character codes for all 99 including level 1. Preserve existing two prototype codes where practical. Validate code table and fresh starts; no auto continues.
- [ ] Endless run shell: 3 lives, same map/theme retry, next map on normal/warp success, random world, difficulty ramp, no code, no scoring. Preserve deterministic debug seed entry outside normal menu if useful. Constrain content to certified rules.
- [ ] Test state transitions, 99th level, last-level warp, endless retries, controller-only menu journey, remapping conflicts, controller disconnect, aspect scaling and low-time cues.

Gate: both mode shells and complete navigation work with placeholders; no fake claim all campaign levels exist. Code table can be fixture-generated until finalized.

## Phase 6 — authoring tools and first world vertical slice

- [ ] Extend generator/data export tooling incrementally with typed terrain and directed/time-dependent movement. Preserve v2 deterministic static fixtures; version layout changes. Reject malformed dimensions/links/paths/weights/spawns/IDs and enemy counts over cap.
- [ ] Generate route witnesses using shared rules; replay through runtime including terrain timing; check minimum route time and no mandatory RNG. Static connectivity is insufficient for slippery movement, holes, traps/platforms/teleports. Model dynamic state or keep unsupported generated content excluded. Document what guarantee is actually provided.
- [ ] Support manual editing/refinement of generated candidates and revalidation before fixed export; internal tooling only. Store versioned level definitions and stable IDs/codes. Keep layout RNG separate from runtime pickup/enemy RNG.
- [ ] Approve replacement mascot (parallel visual gate), build matching grayscale/restored tropical ground pairs, muted/full-color scenery, indestructible wall/void, neutral portal, first terrain/enemy/pickup art; nearest filtering, no ordinary paint splash. Keep consistent tile readability and logical hitboxes.
- [ ] Generate/refine/validate 11 permanent Jungle levels at consistent first-world difficulty, deliberately introduce approved mechanics as appropriate. Playtest with no mandatory power-up luck; adjust time/layout/enemy density within design.
- [ ] Create original 16-bit Jungle tune and core SFX; record rights/provenance.
- [ ] Test all 11 levels end to end, codes, progression, loss/retry, HUD, actual art and sound. Gather user feedback on visual quality and play feel before scaling content.

Gate: polished first-world playable vertical slice with all relevant systems, confirmed user art acceptance, reproducible validation and documented playtest. Do not mass-produce 88 additional levels before this gate.

## Phase 7 — expand campaign and endless content

- [ ] Build remaining 8 world tilesets, distinct tunes, terrain variations, enemy/pickup/animation assets; reuse approved mascot and gameplay system.
- [ ] Generate, manually refine, validate and playtest levels 12–99 according to approved order and world difficulty tiers. All permanent; no boss or extra hundredth level. Track per-level ID, code, timer, roster, required objective count, witness/validation status, human playtest and art status.
- [ ] Broaden endless mode only with certified mechanics; random theme every new level, gradual independent difficulty, stable retries, deterministic seed/version and safe fallback; stress-test generated runs. No promise of full dynamic solvability without verification.
- [ ] Produce nine-world restoration montage, mascot celebration, victory music and credits; implement final warp outcome honestly.
- [ ] Final art/audio review at actual gameplay scale and pacing; accessibility/readability and reduced-motion options. Original asset/license register.

Gate: 99 distinct validated fixed levels, full playthroughs including code access and final ending, endless stress tests, no unsupported generator behavior.

## Phase 8 — release checks

- [ ] Headless regression suite for approved mechanics; repeatable CI/test commands, failing tests block completion. Manual tests on supported Windows/Linux and controller types, display sizes, settings persistence.
- [ ] Audit no legacy score/breakable/laser/boss assets or runtime features, no copied assets, no broken links/codes, no impossible objectives or same-tick double life loss.
- [ ] Choose distinct public game and mascot names, finalize credit/license records, package matched Godot export templates, smoke-test release builds.
- [ ] Update README with actual features, commands, controls and known limitations. Do not claim features complete until implemented and tested.

## First recommended OpenCode assignment

Run phase 0, report baseline results, then perform Phase 1 in small commits. In parallel, replace the rejected mascot only after a single-pose review. Do not jump to 99 maps or build the full art set yet. The user can also prioritize art review first without changing the gameplay roadmap.


### Jungle rendering performance follow-up

After the user reported scrolling hitches, initial viewport texture warming, time-budgeted upcoming-column warming, and visible-column culling were added. The subsequent restoration optimization skips the opaque center of floor masks, retains CPU grayscale source images to avoid GPU readback, and recomposes only changed nine-pixel wall-edge strips when neighboring fade steps change. Full scenery fade or art-origin changes still rebuild the entire wall. Added pixel-reference regression checks for masks and incremental wall composition. Source reviewed; Godot runtime, smoke scripts and measured frame times remain unverified (engine unavailable in this environment).


### Integrated scenery edge follow-up

User requested continued blocker and perimeter refinement plus persistent repository handoff. Added world-coordinate irregular contact-shadow falloff and soft true outer-edge silhouette; kept foliage atlas, corner sources and gameplay unchanged. Side effects remain bounded to nine native pixels, preserving the incremental compositor. Added seam and extent assertions to the integrated smoke test. Godot import, tests, screenshots and frame timing still pending. See [CURRENT_STATUS.md](CURRENT_STATUS.md) for active handoff.


### Jungle contact-shadow and perimeter compositing follow-up

Added cached, artwork-derived interior blocker contact shadows (up to 23% shading, fading to zero at cell edges). Corrected true perimeter compositing to apply the exterior alpha once after combining ground and foliage. This is a reversible visual refinement, not a collision or asset change. Added regression checks for perimeter alpha and shadow bounds; existing incremental-vs-full comparison remains in place. Godot executable unavailable; runtime tests and visual/performance review pending. Updated CURRENT_STATUS.md.


### Diagonal floor restoration join follow-up

User confirmed performance is good in-game and provided a screenshot showing weak diagonal floor connections. Added tapered corner bridges using existing quantized diagonal fade levels, without coloring untouched tiles. Diagonal non-floor neighbors cannot create new bridges; original concave-notch closure and orthogonal joins retained. Added regression checks for all four diagonal directions, gradual fade, opposite-corner matching, unchanged side midpoints and no diagonal wall bridge. Godot tests and visual confirmation pending. Updated CURRENT_STATUS.md.


### Jungle floor material variety follow-up

Following the diagonal restoration fix, continued floor polish by replacing the short repeating material pattern with deterministic world-anchor material selection, variant selection and mirrored sample phase offsets. Grayscale and living samples use identical layout coordinates, no dirt column selected, unchanged continuous blend and restoration masks. Layout descriptors cached and cleared with base cache. Added deterministic atlas bounds and variation assertions. Independent JavaScript reproduction of the hash sampled 128 anchors and found all four non-dirt materials (26/35/34/33 occurrences for columns 0/1/3/4). Godot tests and actual appearance/performance of this pass remain unverified. Updated CURRENT_STATUS.md and organic renderer guide.


### Rounded jungle restoration corner polish

Rounded exposed convex corners using a maximum four-native-pixel arc applied to the existing irregular edge margins. Radius shrinks with orthogonal neighbor fade, while diagonal bridges and concave notch closure remain intact. The existing mask border remains valid: at center distance 7.5, maximum margin 5.7 leaves at least 1.8px inside both edges, so the minimum rounded signed distance is 4 - sqrt(2*2.2^2) > 0.65. Independent JavaScript sampling across the allowed margin extremes verified opaque interior and unchanged side midpoints. Added profile and cache-interior smoke assertions. No gameplay or source artwork changes. Godot runtime and user visual review pending. Updated CURRENT_STATUS.md.


### Diagonal readability follow-up

User provided a new runtime screenshot and reported the previous joins look a little better but remain hard to distinguish. Broadened the diagonal bridge shoulders (full-strength width 7.5 native px in the cross-distance formula, soft falloff to 11.5; reach starts tapering at sum-distance 13 and ends at 16). Independent JavaScript evaluation found eight fully covered pixels per incident edge instead of three, and 73 fully covered bridge-component pixels instead of 28; side midpoint influence remains zero. Added shoulder tests in all four orientations. Actual visual result and performance still need Godot review. No coloring of unactivated tiles, changes to material layout or gameplay. Updated handoff and renderer guide.


### Approved diagonal corner bleed

User requested slight visual extension into the two intervening unactivated squares for a truly connected diagonal path. Implemented small cached 8×8 native-pixel corner overlays, sampling each target cell's own live material with a bounded irregular radial mask. Requires two actual restored side neighbors per corner, follows the weaker donor fade and fades away as target restoration progresses. No logical paint/count/collision change, no wall/portal donors, no propagation or center/side-midpoint color. Added four-corner eligibility, fade, bounds and texture reuse assertions. Updated GAME_SPEC.md, CURRENT_STATUS.md and renderer guide. Godot runtime and visual review pending.


### Core session cleanup (2026-12-13)
User confirmed diagonal corner bleed looks better and redirected work to gameplay before more biomes. Removed scoring, unified guarded life loss and timeout/contact priority, prevented contact overriding victory, removed free retry during pause/play, retained lives on retry/advance, uncapped legacy clock. Existing fixture times retained with 120s default. Updated four gameplay smoke scripts and README. No Godot runtime/baseline or post-change tests executed. Phase 1 remains open; enemies and pickup redesign not implemented yet.


### Immediate level-one combat fixture
User requested enemies spawn on the first level. Added one prototype patrol and one neutral portal inside the opening viewport; changed activation from stage index to presence of patrol start data. Both patrol lanes are unobstructed in the original fixture. Existing portal delays and enemy movement retained pending Phase 2; one formerly required tile is now a nonrequired portal. Generated maps remain static and enemy-free. Added first-spawn/retry and generated-isolation regression checks. Updated README and handoff. Godot execution pending.


### Shadow Puff and enemy collection (2026-12-13)
User manually verified prior level-one spawn/contact/shooting behavior. Replaced legacy patrol/roamer with a reusable enemy collection and data-driven preplaced puffs and portal definitions. Implemented eight-direction non-chasing 1.5 tiles/sec movement, 1–3s direction timers, swept wall checks and direction change on impact; one-hit health, overlap kills at first impact, contact and offscreen movement. Default 15s portal interval, 0.5s warning reservation, active cap 10, continuing spawn cadence independent of kills; warning pulse placeholder. Current pool is puff-only; weighted pool selection and five other AI types remain pending. Generated preview stays static. Existing test coverage adapted; new enemy smoke added. Godot execution unavailable. Handoff updated; no art or map geometry changes.


### Enemy batch: Stalker, Crawler, Wisp
Added eight-way cached grid pathfinding for Stalker with strict diagonal corner avoidance and shared swept occupancy; 3 tiles/sec. Crawler uses validated cardinal waypoint routes, ping-pong or closed loops at 2.5 tiles/sec; wall-follow remains open. Wisp pursues directly through walls at 1.75 tiles/sec with map bounds. All share collection/contact/hit logic. Configurable positive-weight portal pools now support four kinds; reservation check applies to direct spawns. Test fixtures: level 1 Puff, level 2 Stalker (G7KM), level 3 Crawler and Wisp portal (R5TD). Distinct temporary shapes, no new art. Added regression coverage. Godot runtime unavailable; do not mark gate passed. User requested batching tasks before testing.

Navigation follow-up: explicitly reset both solid and walkable AStarGrid2D cells when map geometry changes, including equal-sized levels where update() may not rebuild the grid. Added a same-size obstacle-to-open-map regression case. Engine run pending.


### Enemy batch 3 — Charger, Spitter and hostile projectiles
User confirmed the earlier four enemy types work in-game. Added documented Charger warning/charge/recovery/cooldown and Spitter range/LOS/locked warning/projectile behavior. Provisional decisions: 0.25-tile charge alignment tolerance; roaming uses Puff-style random directions; Spitter's three-second minimum interval includes the next warning; already-started charge may continue offscreen, spitter release cancels if offscreen. Hostile shots sweep walls/viewport and player, no friendly fire, clear on reset/victory; existing phase guard prevents double damage. Added test stage 4 C4SP, cap 5 for this fixture, mixed pool, no changes to earlier maps/codes. Temporary visuals and test coverage added. Godot execution unavailable; no formal test pass claimed. Crawler wall-follow and special weapons still pending. Updated handoff and README.


### Weapon batch — special volleys and ricochet
User confirmed the Charger/Spitter batch works. Added basic, triple (relative +/-45), four fixed cardinal, eight fixed directions and bouncing projectile patterns, shared cooldown and speed, exclusive 20s special weapon duration with replacement/refresh and active-time expiry, basic on reset/victory. Per-shot kind and bounce counter survive slot changes. Wall impacts resolve crossed grid boundaries and reflect one or both axes at corners; sixth actual wall impact consumes, viewport/map boundary always terminates. Added icon-only HUD and final-three-second blink, distinct placeholder projectile colors. Debug-only keys 1–5 equip weapons on campaign fixtures, not generated or release builds; future random scheduler uses same equip seam. Tests extended; Godot execution unavailable, no formal pass claimed. Next Phase 3 scheduler/direct effects; crawler wall-follow remains open. Handoff and README updated.


### Triple shot tuning
User confirmed all five weapons work in-game, but found ±45° spread too wide. Reduced triple shot to ±25° (50° total cone) as a reversible initial tuning choice pending playtest. Updated exact-angle test, specification, README and handoff. No other weapon or gameplay changes. Godot runtime verification of new angle pending.


### Direct pickups and timed utilities
Removed legacy fixed time pickups. Added single-instance campaign scheduler with approved timing, screen eligibility, expiration and weighted selection; mystery's 16 weight is retained in table but excluded until all outcomes implemented, an explicitly temporary normalization (84 total / 83 at life cap). Direct bronze/silver/gold, four weapons, independent speed/barrier/grip timers, extra life and warp implemented. Warp uses distinct result and preserves dirty tiles; no normal restoration celebration. Grip state ready for terrain mechanics. Barrier absorbs one damage event, timeout bypasses, continuous contact latch until separation is provisional. Added transient notification and placeholder pickup/effect visuals. Debug F1–F12 grant through real collection, release/generated disabled. Adapted old fixed-clock tests and added new pickup smoke. Godot runtime pending. Next mystery selection and all outcomes; then terrain. Handoff updated.


### Mystery orb and negative effects
Restored approved direct pool weights, with life exclusion at cap. Added category-first 60/40 and conditional within-category filtering, all twelve effects, immediate text and simple procedural positive/negative cue, temporary icons. Uniform extra-time tier and weapon selection provisional. Negative speed multiplies positive speed; reversal applies to movement input only. Freeze suspends enemy movement, attacks, projectiles, portals and mystery warning countdown for 10s + 1s flashing warning; frozen enemies killable, no frozen projectile collision (provisional). Current authored roster and visible floor positions >=3 tiles from player used for up to two distinct pending mystery spawns, shared cap reservations. Freeze resume uses next physics tick. Debug 6 random mystery and Shift+F1–F12 forced eligible outcomes; no debug release/generated access. Tests added for weights, eligibility, speed/reversal, freeze and spawn cap. Godot execution pending; direct pickup batch not yet user-confirmed. Next terrain/grip. Handoff updated.


### Terrain batch 1 — slippery, slow, conveyors and grip
Added authored terrain metadata separate from walkable geometry; Rules.is_required shared by counting and painting (slippery neutral, slow/conveyor required). Gameplay samples center tile in swept time steps, locks slippery motion at 6, no axis slide on wall impact, cancels lock on exit/grip, preserves slide facing for attacks. Slow multiplies controlled speed by 0.5; cardinal conveyors add 2 even at idle, grip negates terrain only. Provisional center sampling and nearest-eight incoming heading on conveyor-to-ice entry; facing favors steering input on belts. Enemy movement unaffected. Temporary clipped overlays preserve base art/cache. Stage 5 T5RN enemy-free, existing codes/maps unchanged. Generated previews remain static. Added movement/objective/reset/pause tests; existing static campaign DFS does not certify actual dynamic routes. Godot not run. Next teleport/trap batch, then platforms/explosions. Handoff updated.


### Terrain batch 2 — teleporters and traps
Added neutral teleport/trap metadata and independent hazard attempt state. Teleport destination validated as occupiable, one-way or explicit paired links, center-cell entry, arrival lock, preserved facing and reset slide. Immediate arrival hazard/pickup/restoration/contact handling; original pixel bursts and short sound. Traps permanent, timed (3s safe/2s danger), triggered (0.5s warning/2s danger/1s rearm), configurable timings, complete cycles independently of occupancy, provisional center-cell damage latch and fresh entry after rearm. Barrier absorbs normal trap damage, grip and enemy freeze do not suppress traps; enemies immune. Neutral hazards excluded from objectives, movement floor remains walkable. Temporary spike/warning visuals and cue. Stage 6 H6ZD has safe bypasses; earlier maps/codes and generated mode unchanged. Hazard regression added, runtime unverified. Next explosions/platforms. Handoff updated.


### Terrain batch 3 — explosive floors and moving platforms
Added attempt-local dynamic_floor state, one-second entry fuses and chronological earliest-deadline cardinal chain (0.25s), permanent holes, once-only objective credit, center-cell explosion damage to enemies and player, destroyed pickup removal. Falling costs a life even with barrier (provisional; avoids an unsupported survivor); supported explosion uses barrier. Dynamic enemy rows block gaps/holes for ordinary movement/spawns while Wisps and projectiles cross. Platforms use validated wall-free paths, ping-pong/closed multi-stop routes, configurable 2 tiles/sec default and 2s waits (zero allowed), center support, carry plus player steering, automatic transfer/disembark. Enemy boarding not implemented (provisional). Pause and retry reset/suspend state. Level 7 P7FX includes six explosive tiles, ten water/gap cells and two decks with different waits, safe bypass; no generated support. Added dynamic smoke and scoped static DFS exclusion for dynamic fixture, distinct temporary graphics/cues. Godot unavailable; engine checks and user review pending. Next gameplay cleanup, crawler wall-follow, final session screens/warnings before first-world vertical slice. Handoff updated.

Placement correction: explosive region shifted from x4 to x5 to avoid a wall at (4,2). All sixteen hazard cells now fit; static flood-fill finds 191/191 ordinary floor cells reachable after destruction, excluding gaps. Updated smoke positions. This is a geometry check, not engine verification.


### Session and enemy refinement batch
Added two-second noninteractive normal victory using current mascot bob/rotation and scenery fade, followed by dedicated results with level/world/lives/code and Continue/Main Menu. Warp uses separate immediate result, no false restoration. Game over presents current level/world/code and fresh Start New Game/Main Menu. J1NG added for level one, existing codes unchanged. Low-time colors and 15s chime, red ticks, final 5s pulse with tier reversion on gains. Crawler wall-follow selectable right/left hand at cell centers, cardinal path checks; debug key 7 enables testing. Provisional wall-follow center turns, current sprite celebration and generated cue audio. Updated regression scripts; Godot runtime unavailable. Full immutable data separation and dynamic route verification still open. Next consolidated playtest before Jungle vertical slice production.

Wall-follow follow-up: explicit screen-coordinate right turn (-y, x) and bottom-left corner regression, avoiding ambiguity in orthogonal-vector convention. Godot execution still pending.


### Consolidated integration review and verification runner
Reviewed current source and smoke suite. Corrected teleport arrival checks for unsupported floor and hostile shot overlap before restoration; added regression coverage. Set controlled pickup countdowns in movement/projectile/contact fixtures to avoid random-test interference. Added `tools/run_smoke.py` using standard Python library: headless import, sorted discovery, isolated Godot subprocesses, timeouts, explicit PASS and error checks, logs in `.godot/smoke-logs`; optional gameplay-only mode. Added `docs/PLAYTEST.md` manual checklist for current seven fixtures and debug keys. Actual Godot executable is unavailable here; local engine execution and user confirmation remain gate blockers. No production art, map layouts, balance constants or generated mode expansion in this review.


### Mascot single-pose review v1
Added three original transparent 32px east-facing poses and exact indexed source under `art/chameleon/review_v1/`. A compact, B large eye turrets, C angular eyes; green body, curled tail, tucked feet, small multicolor splash crest. Comparison at 64px and 192px on representative backgrounds. Validated 32×32 matrices and SVG pixel-run generation, no existing runtime asset changed. Review required before full 24-frame atlas; actual engine rendering and gameplay smoke results pending. No production approval claimed.


### Mascot SNES-style integration candidate
User rejected all three review_v1 designs, then approved the new original generated SNES concept direction. Converted concept into a 96×352 transparent indexed native PNG with eight idle and sixteen walk frames, plus eight victory cells. Directional right-side art extracted and quantized; mirrored westward, south manually reconstructed because reference had identical north/south. Alternating foot motion, palette, proportions and south face remain review candidates. Victory uses existing two-second celebration clock. `USE_MASCOT_SNES` defaults true with v3/legacy fallback, no simulation changes. PNG blob matches local bytes; static inspection and 30 unique cells (victory bookends repeat east idle) confirmed. New mascot regression script verifies resource, dimensions, mapping, frame counts, size and victory. Engine testing and final visual approval pending. Existing artwork and gameplay smoke suite still required.


### Launch parser hotfix
User reported a GDScript parser failure on `on_ice`. Explicit bool and string conversion remove Variant inference at the terrain lookup. Audited related declarations and typed the trap renderer's `raised`, conveyor arrow `tip`, hazard phase and completion code text. No gameplay or artwork changes. Engine unavailable here; parser/runtime verification remains pending and is the immediate priority before further work.


### Swappable Jungle theme — SNES v1
User approved a brighter rounded SNES-inspired Jungle direction and asked to preserve Classic V6, set SNES as default, and remove small raised stones from walkable floor. New native 480×384 paired flat material atlas, 512×384 paired blocked foliage atlas and 256×128 muted/full ambient backdrop under `art/jungle/snes_v1`, plus deterministic editable Node generator and sample preview. Flat low-contrast mottling, flush cracks and tiny flat color marks only; no loose pebbles, raised stepping stones or contact shadows in traversable artwork. Chunky leaves and larger flowers/rocks/ruins on blockers. Reuse original material mapping, organic restoration/diagonal joins, scenery compositor, viewport clipping and caching; SNES suppresses classic wall-edge decorations to keep routes flat. Classic textures and renderer rules retained. T/controller Y switch in place with cache invalidation and current viewport prewarm; HUD displays style; fresh app defaults SNES. No gameplay changes. New theme regression covers atlas dimensions, source identity, visual cache reset, attempt invariants and input. PNG preview inspected statically; full game compile, performance, test suite and visual review pending (Godot unavailable).


### SNES Jungle v2 — hybrid procedural rebuild
User rejected v1 in a real paused screenshot (repetitive tiny leaves, muted colors, diagonal camouflage-like texture) and approved a hybrid procedural approach. Retained original v1 and Classic assets; new native paired atlases and editable deterministic generator under art/jungle/snes_v2. Deliberate broad banana, split monstera and curved palm templates, hibiscus, blossoms, layered vines, discrete rock/ruin silhouettes; flat wrapped grass clusters and embedded moss, no raised floor stones. Updated SNES-only source sampling to modulo wrap and nearest broad material selection instead of mirrored sampling/four-way motif blends, subtle dormant grid. Existing organic restoration masks, scene layout, collision, cache warming and theme controls untouched. Updated theme regression for source selection and wrap behavior. Static native asset preview reviewed, not an in-engine image; Godot unavailable here, local visual and regression tests outstanding.


### SNES Jungle V3 composition review (not integrated)
SNES Jungle V3 standalone composition study: user reports V2 improves but remains far from approved concept; approved reviewing a complete native-resolution scene before integrating. Generated standalone 512×448 native canvas / 1024×896 nearest-neighbor preview, first 12×12 viewport of Level 1, actual chameleon atlas, illustrative restored area and HUD. Original concept-derived canopy and blocker crops assembled alongside seeded flat grass/stone textures; no raised walkable stones. Continuous large canopy replaces tiny rosette repetition. The review ZIP (generator, original concept, mascot, cropped components and previews) is delivered in chat, not yet imported into repository. Repeated seed 43 yielded byte-identical PNGs locally. This is not Godot output, not production-ready atlas geometry or scrolling validation. No runtime files, defaults, Classic or V2 assets changed. Await visual review before extracting production tiles.


### Layered Jungle foundation
User rejected V3 and requested underlying terrain improvements plus independently randomized flowers, rocks and vines. Added separate original clean base atlas and vegetation/backdrop atlas (no baked decorations), and native paired 256×64 decoration atlas under art/jungle/layered_v1. Finer, flat underlay and no gray grid in candidate; flat flower/litter stamps on restored floor use existing masks. Rock replacements limited to interior blockers, vines only on blockers, independent art seed and density constants, no gameplay RNG/logic mutation. T/Y cycles SNES V2, Layered, Classic; V2 default retained. U toggles decorations, I reshuffles placements (not base); selection and seed persist through retries; per-level seed stable. Cache invalidation before prewarm. Added layer tests; generated preview inspected, no actual Godot run. Await user visual review and gameplay suite before promotion.

Decoration hash follow-up: bounded integer mixing before multiplication; independent 100×100 seed comparison confirmed all floor variants and variation across seeds. Godot execution pending.


### Layered decoration expansion and provisional default
User reported Layered improvement and requested default with additional rounded pebbles and multi-tile vines. Expanded separate decoration atlas, preserving original underlay/foliage/backdrop. Flush low-contrast pebbles, white/pink flowers and clover added; raised rocks remain wall-only. Connected vines use authored 2–4 tile panels (two variants per length, paired scenery states), deterministic partition of contiguous wall runs, horizontal priority at junctions and vertical rotation, 65% group chance, independent of camera. No new obstacles or gameplay changes. Layered default, old themes retained; U/I unchanged. Added smoke assertions for all lengths, orientations, same-panel neighbors, flat variants and theme cycle. Godot not executed; final visual approval pending.

Static follow-up: independent placement simulation sampled 10,000 floor cells and 3,985 vine neighbor checks across 50 seeds, all ten flat variants and both axes/three vine lengths present, zero segment mismatches. This is not Godot execution. Updated current README descriptions to remove superseded V2-default statements.


### Layered decoration visibility pass
User screenshot reported sparse appearance. Increased floor decoration occupancy to 78% from 52%, with larger multi-bloom clusters, clearly visible flat round warm-gray/tan pebbles, leaf litter and clover. Preserved existing material textures, walls and continuous vines; gray unrestored floor remains undecorated. Rebuilt decoration atlas and preview, updated density regression. No gameplay changes. Local Godot visual review and smoke execution pending.


### World-space decoration continuity
User reported remaining single-tile appearance. Floor decorations now share deterministic 64px world-space cluster anchors, 3–5 jittered motifs with occasional mixed variants and exact source intersection across tile boundaries. 78% anchor occupancy replaces individual tile occupancy. Existing restoration masks determine visible portion; no raised floor obstacles. Continuous wall vines use 85% group placement and more distinct stems. Regression verifies shared stamp coordinates, actual visible pixels on both sides of a seam and connected vine edges in both orientations. Native asset generation only, no Godot execution.

Static seam follow-up: exact generator raster and independent world-anchor arithmetic verified 68 shared stamp rectangles, 47 actual visible crossings, 24 horizontal source vine seams (both scenery states), zero mismatches. Rotation preserves seams by construction. Corner-bleed hints use undecorated Layered substrate so decor only appears with normal restoration. Godot not executed.


### Coherent multi-tile decoration overlays
Replaced individual clustered stamps with twenty complete irregular native patch overlays, five types and four variants each, sized 64×64, 96×64 or 64×96. 80px world anchor spacing and provisional 70% anchor occupancy; deterministic jitter, source clipping and immutable 20-image cache. Existing restoration masks and undecorated wall substrate unchanged. Increased vine stem thickness/contrast, added branchlets and occasional flowers, biased preferred lengths 20/35/45 toward 3–4 tiles subject to wall geometry. 85% eligible group chance retained. Static source inspection: all twenty patches occupy four quadrants, 24 vine seam checks passed. Updated engine regression for both-axis shared pixels, density and attempt preservation. Godot execution pending.


### South-facing mascot correction
User reported straight-on view looked wrong in screenshot. Direction mapping verified; issue is the previously hand-reconstructed south pose. Added separate transparent 96×32 `south_v2.png` strip using existing palette, softened rounded face, smaller eyes, compact crest, distinct alternating foot frames. Repointed only Frame_12–14; original atlas remains intact and all other directions/victory unchanged. Added source/region/size/transparency/animation checks to mascot smoke. Static preview inspected; Godot and user visual approval pending. No gameplay or Jungle changes.
