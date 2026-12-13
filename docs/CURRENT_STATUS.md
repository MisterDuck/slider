# Slider — current project handoff

Last updated: 2026-12-13. This file is the concise resume point for a new chat or coding agent. The authoritative rules are [GAME_SPEC.md](GAME_SPEC.md); roadmap and historical implementation evidence are in [IMPLEMENTATION.md](IMPLEMENTATION.md). Update this handoff on each subsequent implementation commit.

## Current focus
Core gameplay implementation takes priority over more biome art. User reviewed the latest diagonal corner extension in-game and said it looks better; earlier scrolling performance was confirmed good. Retain Jungle as the gameplay test environment; no Desert work was committed. Complete session cleanup, enemies, weapons, pickups, special terrain, then first-world vertical slice before expanding themes.

## Decisions to retain
- Unrestored required ground is predominantly grey (approved exception: small diagonal corner wedges between two restored side neighbors, with no logical activation); restored ground reveals different natural material textures, not a simple hue shift. Keep the same underlying material identity.
- Use broad blended patches of moss/stone, grass, roots/leaf litter and flowers; no exposed brown dirt in the jungle and no decorative white dot in the lower right.
- Restored tiles have irregular edges that close as neighbors fill. Fully restored neighborhoods must have no grey seams.
- Decorations can cross tile edges, but never obscure routes or collision cues. Blockers and perimeter should look part of the same jungle while clearly distinguishable from playable ground.
- Borders should connect naturally, including true world corners. Viewport clipping is distinct from map geometry. Scenery starts muted and becomes fully colored on victory.
- Native 32px art displayed at 64px, nearest-neighbor filtering, 12x12 viewport. No gameplay changes for theme polish.

## Committed implementation
- Organic floor renderer: continuous world-space materials, neighbor-aware masks, cached per-cell base and edge textures.
- Jungle V6: revised floor/edge palette and dedicated corner sprites. Integrated scenery uses the same ground beneath existing foliage, stones, roots and borders, with dark cores and blended neighboring floor edges.
- Performance phase 1 (0baf0ee): prewarm initial viewport plus one column, generate remaining columns on a soft 2.5ms per-frame budget, skip offscreen columns during drawing. User observed stutter moving right into unseen tiles before this change; user subsequently confirmed performance is good (qualitative, no measured FPS).
- Performance phase 2 (55c21f2): skip opaque center of floor masks; retain CPU grayscale source images to avoid GPU readback; recompose only changed wall-edge strips when adjacent fade steps change. Added pixel-regression tests. No measured FPS claim.
- Previous scenery pass (950c60c): continuous world-coordinate irregular contact-shadow falloff and soft outer perimeter edges. Existing foliage art, corner sources and collision unchanged. Reversible using USE_ORGANIC_SCENERY_EDGES in art/jungle/integrated/scenery_renderer.gd.

- Latest scenery pass: cached artwork-derived contact shadows under interior blockers and single-mask perimeter compositing. Shadow shading fades at cell edges, no new assets or footprint changes. USE_CONTACT_SHADOWS toggles the new shading. Added perimeter alpha and shadow-bound regression assertions; unexecuted.

- Diagonal floor pass (8716ac3): user screenshot showed restored tiles touching diagonally remained visually disconnected. Added tapered corner bridges for restored diagonal floor neighbors, with fade-aware strength and no spill into unactivated tiles. Retained orthogonal joins, concave corner notches, texture caching and logical collision/painting. Added all-four-directions regression assertions; Godot run and user visual confirmation pending.

- Floor variety pass (2341857): replace the short repeating material pattern with deterministic patch-specific material/variant selection and mirrored source offsets. Same source identity in grey and restored states, existing world blending and diagonal masks retained. No new atlas art or gameplay changes. Cached patch layouts; reversible with USE_VARIED_PATCH_LAYOUT. Added selection and variation assertions. User has not yet confirmed the diagonal fix or this new visual pass.

- Rounded restoration pass (880d53d): rounded exposed convex restoration corners, using existing irregular side margins and shrinking radius as side neighbors fill. Diagonal bridges and full joins remain; no gameplay or source-art changes. Reversible with USE_ROUNDED_RESTORATION. Independent mathematical check confirmed the opaque center and side midpoints remain unchanged; Godot tests pending. User screenshot after this pass: diagonal path looks a little better but is still hard to tell.

- Broader diagonal readability pass (b80b90a): widened corner bridge shoulders from three to eight fully colored native pixels per incident edge; taper ends before side midpoint. No color spill into unactivated cells, material or gameplay changes. USE_BROAD_DIAGONAL_JOINS toggles this comparison. Independent bridge formula check confirmed shoulder width and unchanged midpoint; added four-direction regression assertions, Godot execution pending. User has not yet seen this pass.

- Latest diagonal corner bleed: user explicitly requested color extending slightly into the two intervening gray corners. Implemented an 8×8 native-pixel maximum patch with tapered organic alpha, same local live material, weaker-neighbor fade, no wall/portal donors and no propagation. Cache tiny corner textures per cell/orientation; normal restoration gradually replaces the hint. Objective state, movement, collision and painting unchanged. Updated authoritative GAME_SPEC.md to record the exception. Regression assertions added; runtime and user visual approval pending.

- Core session cleanup: removed score fields, increments, bonuses and HUD labels; separated spawn-cell fade from scoring. Contact and timeout share a guarded life-loss method. Provisional outcome priority is timeout, then final restoration, then combat/contact. Victory clears enemies and shots. Pause resumes without resetting; R/X cannot grant free retries. Fixed clock fixture is uncapped, 120s default and cap constant 9 introduced; existing fixture durations retained. Tests updated but not executed.

- User requested enemies on the first level. The first campaign fixture now starts with an existing prototype patroller (6.5,4.5 to 10.5,4.5) and a neutral portal at (6,9), both inside the initial viewport. The portal uses the existing six-second first spawn and twelve-second respawn fixture timing. Enemy activation is data-driven by the presence of a nonzero patrol start instead of requiring stage two or later. Generated maps remain enemy-free. Regression checks added for level-one spawn, retry and generated isolation. These are temporary combat test fixtures, not final enemy balance; generalized Shadow Puff and portal system still pending.

- User verified in the running first-level prototype: enemies spawn, enemy contact can kill the player, and shooting kills enemies (screenshot provided). This is a manual check of the previous combat fixture, not the new AI.
- Shadow Puff first implementation: reusable enemy/portal collections replace legacy single patrol and roamer fields. Puffs roam at 1.5 tiles/sec, choose normalized eight-way directions every 1–3 seconds or on wall impact, do not chase, share wall geometry, and die in one hit. All three campaign fixtures start with a puff; levels 1/3 have portals with default 15s interval, 0.5s reserved warning and cap 10. Generated previews remain enemy-free. Basic projectiles kill all visible overlapping enemies at first impact; no piercing. Portal art and puff visuals remain placeholders. Runtime and new tests pending.

- Enemy batch: Stalker (3 tiles/sec, eight-way AStarGrid2D pursuit with no blocked diagonal corner cuts, no LOS requirement), Crawler (2.5 tiles/sec, designer cardinal ping-pong or closed waypoint route, no chase; wall-follow not yet implemented), Wisp (1.75 tiles/sec direct pursuit through walls, bounded by map). Shared one-hit/contact and offscreen movement retained. Portal pools select positive-weight implemented types; pending warning reservations also count for direct spawns. Level 1 remains Puff, level 2 (G7KM) introduces Stalker, level 3 (R5TD) starts with Crawler and spawns Wisp every 15s. Distinct temporary silhouettes. Added regression cases for pathing, speed, wall passage, patrol, portal selection and navigation invalidation on equal-sized map changes. Runtime testing pending.

- User manually confirmed all four prior enemy types (Puff, Stalker, Crawler, Wisp) work in-game. Formal smoke tests not reported as run.
- Enemy batch 3: added Charger (2 tiles/sec roaming, 0.5s stationary locked warning, 7 tiles/sec charge for at most 1s or wall impact, 1s stationary recovery, 3s cooldown) and Spitter (1.5 tiles/sec roaming, 6-tile LOS, 3s minimum firing cadence including 0.5s warning, nearest-eight locked aim, 5 tiles/sec hostile shot). Attack initiation is viewport-gated; started charges continue, offscreen spitter release cancels shot. Charger alignment tolerance 0.25 tiles, provisional. Hostile shots stop at walls/viewport, damage player once, ignore enemies, reset on retry/victory. New temporary fourth combat fixture C4SP with both types and mixed portal, cap 5 for testing; original three levels/codes unchanged. Distinct temporary silhouettes and purple bright-center hostile shots. Added regression cases; Godot runtime unverified.

## Verification / next action
Godot executable and local working tree unavailable. Existing user screenshots verify earlier prototype rendering, not the new session changes. Pull, import and run gameplay and jungle smoke scripts. Next coding task: user playtest C4SP, then batch special weapons, shared weapon timers and remaining combat refinements. User prefers several tasks per update. All six enemy types now available; crawler wall-follow still open. Phase 1 immutable data/attempt separation and remaining low-time cues still open. Do not expand biomes until Jungle gameplay vertical slice passes its gate. Fixed clocks and generated preview progression remain legacy fixtures; replace in their dedicated phases. Portal pools support all six types; crawler wall-follow remains pending. Fixed pickup replacement, freeze and utility effects are separate Phase 3 tasks. Preserve corner bleed and scrolling cache.

Local pull command (PowerShell):
```powershell
docker exec -it -w /workspace/slider-pc OpenCode git pull --ff-only origin main
```

Use `godot --headless --path . --script res://tests/jungle_integrated_smoke.gd` (and other smoke scripts) from the actual Godot project after import. See roadmap for gameplay tests. Do not claim runtime tests or visual approval until verified.
