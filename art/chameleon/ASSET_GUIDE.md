# Asset guide / Godot 4

All runtime assets are original draft 16×16 indexed-pixel artwork exported to transparent RGBA PNG. `source/pixels.json` records exact palette and per-cell matrices. No prior game art is used.

## Player
`sprites/chameleon.png` — 48×128 pixels. Columns 0/1/2 = idle / walk A / walk B. Rows 0–7 = N, NE, E, SE, S, SW, W, NW, in Godot screen coordinates (positive Y down). North and west etc. derive from rotated top-down poses; diagonal art is a separate hand-drawn base. The idle and walk silhouettes differ only by small foot shifts; review this first-pass animation visually. A matching `sprites/chameleon_frames.tres` provides `idle_n`, `walk_n`, etc., with 2-frame looping walks at 8 fps.

## Other atlases
| File | Size | Cells from left to right |
|---|---|---|
| tiles/forest.png | 64×16 | unpainted, painted, wall, void |
| sprites/objects.png | 48×16 | ink patrol, score crystal, paint pellet |
| effects/paint_splash.png | 48×16 | impact, spread, fade |
All atlas coordinates are (column × 16, row × 16, 16, 16). Splash can play once at 12–16 fps and then disappear; it is visual only.

## Godot integration (future, not performed)
1. Pull the repo and open the existing project in Godot. Textures import automatically. Set the visual node's Texture Filter to Nearest (or CanvasItem.TEXTURE_FILTER_NEAREST), mipmaps off, lossless import. No global project settings changed in this commit.
2. Add an AnimatedSprite2D and assign `res://art/chameleon/sprites/chameleon_frames.tres` to sprite_frames. Select idle_s to inspect. Use the existing facing vector mapped to the closest 45-degree direction, with movement selecting walk_<direction>; idle retains last facing. At 44 px per cell choose a 32 px sprite display (2×) initially, center at the existing player position. Use a 16×16 atlas for TileSet/TileMapLayer or draw_texture_rect_region for the current custom _draw renderer. Keep existing camera clipping and coordinates.
3. Map logical walls/dirty/clean to atlas columns 2/0/1, respectively. Use void only when needed. Never infer paintability from texture. On newly cleaned cells, optionally play the splash once, leaving the clean tile stable.
4. Preserve Rules.paint_overlaps, collision, timer, combat, score and seed verification. Test with the existing headless smoke commands in the repo README after any gameplay integration.

## Provenance / status
These PNGs, pixel matrices and SVG previews were newly authored for this project in this conversation. Earlier generated concept boards guided the direction but are not identical to the native sprites. They are not bundled in this initial pack. No third-party sprites, fonts or audio are included. Native sprites are draft candidates; Godot import/playtest and visual approval are still required. Preview SVGs are illustrations, not gameplay screenshots.
