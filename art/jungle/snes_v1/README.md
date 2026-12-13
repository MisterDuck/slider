# Jungle SNES v1 — alternate visual theme

![Sample native art board](preview.png)

User-approved direction: brighter warm greens, larger broad tropical leaves, bold shading, and distinct flowers to match the new mascot. This is an initial implementation of that direction, not a pixel-for-pixel copy of the generated concept or a captured gameplay screenshot.

| Asset | Dimensions | Layout |
|---|---|---|
| materials.png | 480×384 | Five 96×96 material columns, two phase rows per state; gray top 192px, live bottom 192px; column 2 unused by existing material selector |
| foliage.png | 512×384 | Original integrated scenery atlas layout: singles, horizontal/vertical pairs, horizontal/vertical perimeter panels and true corners; muted and restored rows |
| backdrop.png | 256×128 | Four native 64×64 ambient panels, muted/full-color rows |
| preview.png | 320×224 | Sample art arrangement, not engine render |
| build_pack.cjs | source | Deterministic original indexed pixel generator; run `node build_pack.cjs` from this directory to regenerate PNGs |

The floor has no raised pebble/stepping-stone sprites or cast shadows. Flat mottling, sparse flush cracks, and small flat flecks signal traversable materials; raised rocks, ruins, plants and flowers occur on blocked cells. Classic edge overlays are intentionally omitted in SNES to avoid misleading walkable ornament. Both styles use the existing continuous material field, restoration masks including corner bleed, and integrated wall substrate/outer edge composition. All cells stay 32 native pixels / 64 displayed pixels, no collision changes.

T or controller Y toggles Classic/SNES at runtime. Default SNES; selection retained in memory through level changes, not persisted. Cache invalidation changes texture sources only and warms current viewport, with the established 2.5ms ahead-warm budget. Previous assets remain untouched. Actual in-engine look, launch and performance await local validation. Original procedural native pixels inspired by the generated concept; no third-party game assets.


**Superseded:** user rejected this v1 environment after seeing it in-game. Its artwork and generator are kept for historical comparison; active SNES theme uses [v2](../snes_v2/README.md).
