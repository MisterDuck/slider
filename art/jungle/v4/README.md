# Tropical Jungle v4 — environmental polish

> Current default includes [connected floor and scenery v5](../floor_v5/README.md); v4 backdrop and HUD remain in use.

Draft polish pass following the user's v3 gameplay screenshot. Retains v2 ground, v3 interior obstacles and v3 mascot, the 32px native/64px display scale, 12×12 board, current 1024×896 canvas and existing gameplay rules.

![Native atlas preview](preview.png)

## New assets and rendering

- `backdrop.png`: 256×128, four 64×64 dense jungle panels in dark muted and richer restored states. Drawn behind the board at 2×, in fixed screen coordinates, not part of the level grid. Only visible margins matter; the board stays opaque. Background follows the existing scenery fade on victory.
- `boundaries.png`: 512×128. Four horizontal 128×32 scenes in muted/full pairs (rows y=0/32); four upright vertical sequences in muted/full pairs (y=64/96). The vertical strips are drawn as native upright 32×128 scenes then packed into four horizontal atlas slices. Larger overlapping palms, foliage clusters, rocks, roots and vines cross the internal four-cell seams. No painting/collision changes. The existing v3 stable world-coordinate mapping is reused, restricted to the outer blocked cells.
- `pixels.json`: exact editable palette-index matrices for both new runtime PNGs. Original assets, no external art.
- `jungle_polish.gd`: draws backdrop, board frame, new boundary art, subtle pixel-stepped player shadow and split HUD. Original 5×7 bitmap glyphs are drawn at integer scale (no third-party font). Dark green framed panels and small leaf accents. Current timer/lives/level/tiles and basic weapon icon remain accurate. Interior obstacles already have native shadow details; no added cover over walkable cells. No new active effects or gameplay systems.

Toggle `USE_JUNGLE_V4 := false` in `scripts/graybox.gd` to compare the v3 appearance, including its HUD. The previous independent mascot/terrain/HUD switches remain. No modifications to project viewport settings, simulation, maps, code entry, seeds, collision or timers.

## Local checks

Pull main and import in Godot. Review gameplay in a normal window at 1024×896 or a larger display. Check that backdrop is confined visually behind the board, foliage scrolls with the level while the backdrop is fixed, the shadow follows the mascot, labels remain legible at rest and while moving, and victory recolors scenery. Check generated mode's seed text and the existing menus. Run the existing smoke scripts and:

```powershell
godot --headless --path . --script res://tests/jungle_v4_smoke.gd
```

The added test checks imported atlas dimensions/opacity, source UV ranges, bitmap glyph coverage and HUD/board integration. Static checks decoded both committed PNGs and matched all 98,304 pixels to their editable source matrices with zero mismatches; both atlases are opaque, and all currently used HUD characters have glyphs. Actual Godot runtime testing remains pending; no engine executable available in authoring environment. After this visual pass, move on to core gameplay cleanup and special terrain artwork/mechanics rather than repeatedly redesigning the jungle. Do not claim unimplemented terrain is playable.
