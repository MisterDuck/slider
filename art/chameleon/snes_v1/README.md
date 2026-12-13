# SNES-style chameleon — runtime candidate v1

The user approved the original generated concept direction after rejecting the earlier pixel candidates. Native raster artwork is a first conversion for actual gameplay review, not a final art sign-off.

- `chameleon.png`: editable indexed PNG, transparent palette entry, 96×352; 32×32 cells, 3 columns, 11 rows. Rows 0–7 N, NE, E, SE, S, SW, W, NW; columns idle, walk A, walk B. Rows 8–10 in reading order contain 8 victory frames, last cell unused. 32 occupied cells, 30 unique frames (victory starts and ends with east idle).
- Concept-derived original sprite crops were isolated from the dark background, resized onto the native grid, quantized to a consistent 27-color palette, and edited. West-facing poses are mirrored. South is hand-built with forward-facing eyes because the concept sheet repeated the north view; movement alternates the lower foot pixels. The result is intentionally a review candidate; south proportions and animation feel may need revisions.
- `chameleon_frames.tres`: 16 directional animations, one 8-frame nonlooping victory animation, preserved idle/walk names and 8 fps walk cadence. Victory frames at 4 fps; existing 2s clock controls the jump and frame sequence.
- Enable/disable via `USE_MASCOT_SNES` in graybox.gd. Existing v3 and legacy sprite resources retained. Texture filtering nearest, scale 2×, center anchor; no logical size or collision change.

Static validation: dimensions and transparency verified, 30 unique frames, preview inspected, Git blob SHA fabde31a0d1408f235f6eaf8ef1badac6b2c2504 matches local PNG. Godot not available in the assistant environment. Run the smoke suite and review the mascot in gameplay before finalizing. Original generated concept and edits made for this project; no third-party game art.
