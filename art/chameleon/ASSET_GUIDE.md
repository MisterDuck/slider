# Asset guide / Godot 4

All runtime assets are original draft 16×16 indexed-pixel artwork exported to transparent RGBA PNG. `source/pixels.json` records exact palette and per-cell matrices. No prior game art is used.

## Player
`sprites/chameleon.png` — 48×128 pixels. Columns 0/1/2 = idle / walk A / walk B. Rows 0–7 = N, NE, E, SE, S, SW, W, NW, in Godot screen coordinates (positive Y down). North and west etc. derive from rotated top-down poses; diagonal art is a separate hand-drawn base. The idle and walk silhouettes differ only by small foot shifts; review this first-pass animation visually. A matching `sprites/chameleon_frames.tres` provides `idle_n`, `walk_n`, etc., with 2-frame looping walks at 8 fps.

## Other atlases
| File | Size | Cells from left to right |
|---|---|---|
| tiles/forest.png | 64×16 | unpainted, painted, wall, void |
| sprites/objects.png | 48×16 | ink patrol, score crystal, paint pellet |
| effects/paint_splash.png | 48×16 | superseded draft; reference only, do not integrate |
All atlas coordinates are (column × 16, row × 16, 16, 16). The legacy splash atlas is not an approved runtime effect. The forest atlas and mockup are also older drafts; replace mismatched tile pairs with identical pixel textures in desaturated and restored palettes.

## Godot integration (sprite integrated; final terrain pending)
1. Pull the repo and open the existing project in Godot. Textures import automatically. Set the visual node's Texture Filter to Nearest (or CanvasItem.TEXTURE_FILTER_NEAREST), mipmaps off, lossless import. No global project settings changed in this commit.
2. **Implemented in the prototype:** an AnimatedSprite2D uses `res://art/chameleon/sprites/chameleon_frames.tres` at 2× (32 px), maps facing to the closest 45-degree animation and keeps the visual centered on the player's existing world position as the camera scrolls. The sprite uses nearest filtering. Its appearance remains draft-quality; do not derive collision from sprite pixels.
3. **Prototype visual transition only:** the current custom renderer draws temporary procedurally textured floor and walls, not the older `forest.png` atlas (its desaturated/restored pair does not yet meet the approved same-material requirement). On logical restoration, the cell gets a 0.4-second visual fade from muted to colored, with a persistent small status marker; logical counts and score change immediately. Multiple fades proceed independently, pause freezes them and restart clears them. Walls gain color after victory. Replace these shapes with a matched tropical jungle tileset after visual approval; never add the superseded splash or paint trail.
4. Preserve Rules.paint_overlaps, collision, timer, combat, score and seed verification. Test with the existing headless smoke commands in the repo README after any gameplay integration.

## Provenance / status
These PNGs, pixel matrices and SVG previews were newly authored for this project in this conversation. Earlier generated concept boards guided the direction but are not identical to the native sprites. They are not bundled in this initial pack. No third-party sprites, fonts or audio are included. Native sprites are draft candidates; Godot import/playtest and visual approval are still required. Preview SVGs are illustrations, not gameplay screenshots.
