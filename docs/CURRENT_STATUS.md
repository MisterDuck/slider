# Slider — current project handoff

Last updated: 2026-12-13. This file is the concise resume point for a new chat or coding agent. The authoritative rules are [GAME_SPEC.md](GAME_SPEC.md); roadmap and historical implementation evidence are in [IMPLEMENTATION.md](IMPLEMENTATION.md). Update this handoff on each subsequent implementation commit.

## Current focus
Jungle theme polish and smooth horizontal scrolling in the Godot prototype. User wants organic ground, blockers and perimeter, not a collection of isolated squares. Visual approval is still pending. Preserve gameplay, collision, map geometry and movement speed during art work.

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

## Verification / next action
Godot executable and local working tree were unavailable to the chat agent. Changes are committed to main, not locally runtime-tested. Pull, import, run the existing smoke scripts, and review actual gameplay before further art changes. In particular:
1. User confirmed scrolling performance is good. Recheck after the diagonal patch: compare frame times including when several tiles restore and at victory. Check other directions and campaign/generated maps. Warmup budget is soft, not a guaranteed cap.
2. First review the new corner bleed between diagonal pairs in all four directions, verify gray tile centers and objective counts remain unchanged, and review the broader diagonal-only joins and determine whether the restored path is clear at normal gameplay scale; then review rounded exposed corners and the new material variety (look for repeated root/stone motifs and distracting material seams), then interior blockers, both ends of the world, corners and borders, grey/partially restored/fully restored transitions. Verify no obscured walkable space, clipping at actual corners, or visual seams.
3. Run all existing gameplay and jungle tests; especially jungle_organic_floor_smoke.gd and jungle_integrated_smoke.gd. These contain pixel-reference, edge-continuity, perimeter-alpha and shadow-bound assertions, but have not been executed.
4. If performance remains poor, profile _base_for, _masked_for, texture_for, texture uploads and victory fades before additional changes. If art still needs work, prioritize foliage silhouette/obstacle clarity and perimeter joins, then material variety. Only move on to new biomes after user review.

Local pull command (PowerShell):
```powershell
docker exec -it -w /workspace/slider-pc OpenCode git pull --ff-only origin main
```

Use `godot --headless --path . --script res://tests/jungle_integrated_smoke.gd` (and other smoke scripts) from the actual Godot project after import. See roadmap for gameplay tests. Do not claim runtime tests or visual approval until verified.
