# Chameleon / paint restoration — art direction v0.1

**Status:** exploratory, not final branding or integrated gameplay. See [PLAN.md](PLAN.md) for decisions and milestones, [ASSET_GUIDE.md](ASSET_GUIDE.md) for atlas layouts and Godot usage.

![First forest gameplay color study](previews/forest_mockup.svg)

## Current direction
A small green chameleon restores color to a faded world simply by moving across its tiles. A short rainbow paint-splash crest and a curled green tail distinguish the mascot. The original game is a gameplay reference only; all assets here are newly drawn.

## Contents
- `sprites/` — native-size transparent PNG atlases and a Godot SpriteFrames resource.
- `tiles/` — 16×16 forest tile atlas.
- `effects/` — three-frame paint splash atlas.
- `previews/` — enlarged original pixel-art studies (not runtime assets).
- `source/pixels.json` — editable indexed pixel matrices and palette for every atlas.
- `ASSET_GUIDE.md` — coordinates, import settings, integration notes and provenance.

No existing gameplay scripts, scenes, or project settings were changed. Artwork is a first playable candidate, not a claim of final approved art.
