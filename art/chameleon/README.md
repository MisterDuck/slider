# Chameleon / paint restoration — art direction v0.1

**Status:** draft sprite integrated into the gameplay prototype; final art and branding are still under review. See [PLAN.md](PLAN.md) for decisions and milestones, [ASSET_GUIDE.md](ASSET_GUIDE.md) for atlas layouts and Godot usage.

![Early forest gameplay color study (superseded tile transformation and splash)](previews/forest_mockup.svg)

This is an early reference only: the runtime now uses a temporary procedural grayscale-to-color fade without a splash, while this preview and older tile atlas have not yet been revised.

## Current direction
A small green chameleon restores color to a faded world simply by moving across its tiles. Tiles gradually regain their natural colors, keeping their original texture and material; no splash effect is used. A short rainbow paint-splash-shaped crest and a curled green tail distinguish the mascot. The original game is a gameplay reference only; all assets here are newly drawn.

## Contents
- `sprites/` — native-size transparent PNG atlases and a Godot SpriteFrames resource.
- `tiles/` — 16×16 forest tile atlas.
- `effects/` — superseded three-frame splash atlas retained for reference only; not approved for integration.
- `previews/` — enlarged original pixel-art studies (not runtime assets).
- `source/pixels.json` — editable indexed pixel matrices and palette for every atlas.
- `ASSET_GUIDE.md` — coordinates, import settings, integration notes and provenance.

The chameleon animation atlas is now displayed by the gameplay script. The older forest tile atlas, score crystal draft, and splash effect are not integrated. Artwork remains a first playable candidate, not a claim of final approved art.
