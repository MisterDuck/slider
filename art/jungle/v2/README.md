# Tropical Jungle v2 — 32px layered visual slice

> The current default uses [v3 obstacle, mascot and HUD art](../v3/README.md), retaining v2 ground textures and board geometry. This document records the earlier comparison version.

**Status:** draft integrated for in-engine review. User approved proceeding with the 32px/64px rendering direction after reviewing the first jungle screenshot. The native assets are real runtime textures, not generated concept images. Neither the new look nor mascot has final visual approval.

![Board preview](board_preview.png)

![East-facing mascot candidate on gray and green floor](mascot_comparison.png)

## Art and geometry

- Native 32×32 terrain; 64×64 displayed cells on a 1024×896 design canvas. Board is still 12×12 cells (768×768), anchored at (128,96). Default window override 1024×896; smaller windows use fractional scaling, so perfect integer scaling applies at the internal canvas and integer output sizes, not every resized window.
- Logical coordinates, map rows, normalized 4-tile/s movement, 0.68-tile footprint, 60% overlap and projectile simulation are untouched. Existing camera follows horizontally with identical tile bounds. Only display-pixel coordinates change.
- Floor/wall base pass uses `terrain.png` (256×256, 8×8 cells): row 0 grayscale floor, 1 matching colored floor, 2 muted wall bases, 3 full wall bases, 4 muted transparent canopy, 5 full canopy, 6 decoration sprites, 7 reserved transparent. Stable 8 variants per row. Color states preserve geometry.
- `canopy_pairs.png` (256×64) contains four 64×32 paired foliage panels, muted row and full-color row. Overlay pass chooses two-cell panels only over adjacent wall pairs in world coordinates, otherwise uses individual canopy. This creates larger continuous silhouettes without blocking or covering gameplay. Actual sprite layering is base terrain, scenery overlay constrained to walls, existing objects/projectiles, then existing AnimatedSprite2D. Multi-height/overhanging foreground outside blocked cells is deliberately deferred until visual readability is established.
- `chameleon_candidate_e.png` is one original 32×32 east-facing candidate, not a full direction/animation atlas. Review at 2× in comparison preview before approval. The current animated mascot is temporarily enlarged to 4× its existing 16px canvas, keeping its eight directional animations. No collision changes. Do not use the candidate for all directions or claim a replacement animation set exists.
- `pixels.json` preserves exact RGBA palette-index matrices. All art original; no third-party game assets. Decorative sprites not automatically placed, no new collision or collectible types.

## Reversible code

`scripts/graybox.gd`: `USE_JUNGLE_V2 := true` selects v2; false selects v1 at the same new board geometry for comparison. `USE_JUNGLE_ART := false` selects original rectangle terrain. To undo both art and canvas changes, use version control rather than changing simulation constants. Godot project uses viewport stretch, keep aspect, nearest texture filtering on the renderer. Existing portal/enemy/clock/projectile/HUD are placeholders. Both prototype modes currently share the preview theme.

## Local review and tests

Pull main and open project in Godot to import textures. Start campaign level 1, move, scroll and restore tiles; check clipping, subtle boundaries, immediate logical marker, matched grayscale/full-color floor, foreground staying off walkable cells, and victory recoloring. Compare to v1 and review the single-pose mascot PNG separately. At smaller or editor-embedded window sizes the internal 2× pixels may be resampled; compare at 1024×896 if possible.

Run the existing five gameplay smoke scripts plus `tests/jungle_art_smoke.gd` and `tests/jungle_v2_smoke.gd`. After editor import:
```powershell
godot --headless --path . --script res://tests/jungle_v2_smoke.gd
```
Static validation compared all 82,944 runtime/candidate pixels against the saved indexed source matrices with zero mismatches; grayscale and paired alpha states also matched. No Godot runtime was available during authoring; engine import, compile, actual screenshots and smoke test execution remain pending. Preserve the old tests (including legacy score) until the approved gameplay cleanup phase.

Next: review actual board and candidate; refine art from feedback. Only then create the full replacement 8-direction animation set and special terrain assets. Do not mass-produce 99 levels or new gameplay mechanics in this visual phase.
