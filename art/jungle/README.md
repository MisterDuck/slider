# Tropical Jungle — native pixel artwork, batch 1

> Historical 16px preview. The current default is [32px jungle v2](v2/README.md), with a 64px visual grid. This pack is retained for comparison.

**Status:** original draft artwork, not final visual approval. Integrated as a reversible visual-only preview in the current graybox. This pack is actual PNG pixel assets, not a generated concept sheet.

![Board preview (3x nearest-neighbor, not an engine screenshot)](preview/jungle_board.png)

![Atlas preview (4x nearest-neighbor)](preview/atlas_4x.png)

## Assets

Runtime texture: `jungle_tiles.png`, 128×80 pixels, 8 columns × 5 rows, 40 cells at exactly 16×16. The indexed PNG has transparency for the separate decoration sprites; Godot imports it as a Texture2D. Source matrices: `source/pixels.json` (RGBA palette and exact 16×16 index arrays). All assets are original artwork authored for this project. Preview files are enlarged using nearest-neighbor; do not import those as runtime texture atlases.

| Row (zero-based) | Columns 0–7 | Current use |
|---|---|---|
| 0 | Eight grayscale ground variants | Unrestored floor |
| 1 | Matching eight natural-color ground variants | Restored floor |
| 2 | Eight muted stone/roots/foliage wall variants | Wall before victory |
| 3 | Matching eight full-color wall variants | Wall at victory |
| 4 | Tropical leaf cluster, frond, fern, pink flower, yellow flower, mushrooms, rock, vine | Transparent decorative sprites; not placed automatically |

Every source region is Rect2(column*16, row*16, 16, 16). State pairs use the same pixel geometry and texture; the gray floor is luminance-desaturated from the color floor, and muted walls blend 65% toward grayscale. Variants are coordinate-stable, not randomized per draw. The art has subtle floor borders, shaded ground texture and dark blocked jungle walls. Decorative objects are available for later authoring, but do not introduce obstacles, cover playable cells or create collectibles.

## Compatibility with current Godot prototype

- Inspected `scripts/graybox.gd` and `scripts/tile_rules.gd`. The existing map uses `#` walls, `.` required ground, and `E` enemy portal. The adapter renders floor/wall only; portal, enemy, clock, projectile, mascot and HUD remain unchanged.
- Current logical grid uses 44 screen pixels per cell, a 12×12-cell viewport, horizontal camera, a 0.68-tile player footprint and 60% paint threshold. All of those stay unchanged. The adapter draws the full existing tile cell with 16px source texture and nearest filtering; 44/16 is not an integer multiple, so pixel widths vary slightly. Do not resize the world grid or hitboxes to fix this. Consider integer scaling later as a separate approved visual decision.
- `jungle_renderer.gd` is a small visual-only static helper. It uses the existing `visual_fades`, `clean_cells` and `scenery_fade` values; texture state changes do not alter objective logic. It clips destination and source region proportionally to the current viewport, instead of squeezing cropped edge tiles. Existing clean-state mark is retained; no paint particles/trails.
- `graybox.gd` loads the helper and enables `USE_JUNGLE_ART := true`. Set it to false for the previous rectangle renderer. No gameplay timers, collision, input, levels, seeds, scores or other approved/legacy mechanics are modified. Both prototype modes currently use this preview theme until the world-specific renderer exists.
- Nearest filtering set on the drawing node; use lossless texture import, mipmaps off, no atlas bleed. The runtime sprite atlas is not changed.

## Verify locally

Pull main, open with the same Godot version as the existing project and let assets import. Start the current campaign and move across gray floor. Confirm gray/color texture details align, clean marker appears immediately, the fade is unchanged, camera scrolling crops edge tiles correctly, and walls regain color on victory. Toggle USE_JUNGLE_ART for a before/after comparison. Test at native viewport and scaled window. Check legibility against existing mascot/enemy placeholders.

From repository root after import:
```powershell
godot --headless --path . --script res://tests/jungle_art_smoke.gd
godot --headless --path . --script res://tests/graybox_smoke.gd
godot --headless --path . --script res://tests/campaign_smoke.gd
godot --headless --path . --script res://tests/level_codes_smoke.gd
godot --headless --path . --script res://tests/projectile_smoke.gd
godot --headless --path . --script res://tests/generator_smoke.gd
```

The added smoke test checks dimensions, matched grayscale luminance, opacity/transparency, coordinate-stable variants and UV clipping arithmetic. Static asset validation was done during authoring; no Godot executable was available in the authoring environment, so engine import, screenshot and smoke tests still require local execution. This is an incremental visual preview, not a claim of a passing game test.

## Next artwork batches

- Review current ground/walls in actual gameplay before finalizing style; additional wall edge/corner silhouettes may be useful.
- Replacement chameleon single-pose approval first, then eight directions and walk frames.
- Jungle terrain atlas (slow mud, slippery leaves, four conveyor arrows, teleport pairs, traps with safe/warning/active frames, explosive/armed/hole, water/platform), then portal and enemy sprites, then the thirteen pickup icons and four weapon visuals.
- Do not change simulation or generator to activate unimplemented mechanics just because artwork exists. Keep decorative assets visually separate from required tiles and pickups.
