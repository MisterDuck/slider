# Tropical Jungle v3 — object variety, mascot and split HUD

> The current default is [v4 environmental polish](../v4/README.md), which retains the v3 interior objects and animated mascot. This guide records the comparison version.

Draft visual iteration based on the user's running v2 screenshot. The 32px source / 64px display grid and 12×12 visible area are unchanged. No new gameplay mechanics or layout edits.

![Asset preview](preview.png)

## Runtime files

- objects.png: 256×64, eight 32px interior obstacles in matched muted/full-color rows. Two palms, two rock variations, two flower/bush variations, two ruins. Each opaque tile retains the blocked-cell footprint.
- boundaries.png: 512×128, four 128×32 horizontal panels and four separate vertical-border sequences, each in muted/full-color rows. The vertical sequences use upright individual segment artwork along the y-axis, not rotated images. Horizontal sections span four contiguous cells; the selection hash is stable in world coordinates. Outer corners use horizontal art; interior walls use standalone objects rather than the perimeter motif.
- chameleon.png: 96×256, eight directional rows N, NE, E, SE, S, SW, W, NW, columns idle/walk A/walk B. Native rasterized direction variants and alternating leg positions, not a scaled version of the old atlas. Draft art for in-engine review, not final visual approval. chameleon_frames.tres preserves the exact existing animation names and 8 fps walking.
- pixels.json: editable palette indices for all three runtime atlases. Original art, no third-party assets.
- v2 ground is reused unchanged as requested; all art passes use existing objective/scenery fade state.

## Renderer and HUD

The wall adapter selects interior vs outer boundary from actual map coordinates, then clips source/destination rectangles proportionally. It draws only where the map already has a wall. Both modes use this preview. Existing collision, painting, timer, enemy behavior, code system, seed generation, camera bounds and map layouts are unchanged.

Split active-game HUD: top level/time/lives, bottom remaining tiles and basic weapon icon (campaign only; generated prototype has no weapon). Timer colors at 30/15/10 seconds; audible warnings and final pulse not implemented yet. No visible score during active gameplay or result/game-over screens by default. Legacy score state and its smoke-test assertions are retained internally for the later gameplay cleanup phase. Existing menu text still works; effect icons will be added when effects exist. Campaign count reflects actual three levels, not 99. No invented progress or fake effect indicators.

Three independent comparison constants in scripts/graybox.gd:
- USE_JUNGLE_V3 false: restore v2 wall art (v2 floor remains).
- USE_MASCOT_V3 false: restore legacy animated mascot.
- USE_SPLIT_HUD false: restore the legacy active-game text HUD. Result score stays hidden.

Pull main, reopen Godot, launch level 1 and inspect camera scroll, mascot directions, wall and tile state fades, HUD at rest and on movement, and menus. Run existing tests plus tests/jungle_v3_smoke.gd after importing. Static validation read the committed PNGs and checked all 106,496 pixels against source data, matched the paired color states, and verified 24 distinct mascot frames and 24 atlas regions with zero mismatches. Godot runtime not available here; compile/import, smoke-test execution and actual screenshot approval pending. Review mascot and walls before final art production. No boss/score feature additions, no new terrain types or art claims beyond this slice.
