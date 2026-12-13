# Organic jungle floor — blended materials and joining restoration

The user requested removal of brown dirt, softer transitions between floor materials, and non-square restoration that joins when adjacent cells are completed.

- Active jungle floor uses only mossy stone, grass, roots/leaf litter and flowering ground. The old dirt column is retained solely in the historical comparison atlas.
- A continuous, gently distorted world-pixel blend selects between material compositions. Mirrored sampling avoids abrupt wrap seams. It blends independently drawn dormant and restored textures, retaining grayscale before restoration and natural colors/new growth after.
- Each restored cell has a ragged, shallow 2–6px native margin facing unfinished required neighbors. The shared edge fills as the neighbor's existing fade advances (three visual join steps). Concave diagonal gaps close when the diagonal neighbor restores. At full restoration, every cell is fully colored, without grid-shaped gray seams. The center of an unfinished cell is never colored by a neighbor. Walls and portals are treated as closed boundaries.
- Logical square collision, overlap threshold, required-cell count, countdown, layout, RNG and movement are unchanged. Existing border/blocker art and edge decorations remain. No white corner markers.
- The renderer caches the grayscale and living images by world cell, with one current masked texture per cell. The cache is bounded; full masks reuse the base texture. First-time texture construction is lazy, so local performance needs checking on the large generated map. Neighbor join steps are visual only, not additional objectives.
- Set USE_ORGANIC_FLOOR false in scripts/graybox.gd to compare the previous living floor. USE_LIVING_FLOOR false retains the older v6 comparison. 

![Offline rendering preview: partial restoration on left, fully restored on right](organic_preview.png)

The preview is a JavaScript reproduction of the renderer math using the committed pixel source, not an engine screenshot. Static checks tested edge/center alpha behavior across 408 world cells and confirmed all four non-dirt material selections, with zero failures.

After importing in Godot, run tests/jungle_organic_floor_smoke.gd and previous smoke tests. Check isolated painted tiles, horizontal/vertical joins, 2×2 areas, an unfinished hole surrounded by restored tiles, victory, retry and horizontal scrolling. Verify material boundaries and performance in the actual game. No Godot runtime available here; tests are added but not executed.


## Material variety follow-up
The in-game screenshot showed noticeably repeated root and stone compositions. The varied patch layout replaces the short repeating material sequence with deterministic world-anchor selections and offsets within the existing mirrored artwork. Both dormant and restored states use the same material, variant and offsets, so restoration identity and world-space blending remain intact. Patch layouts are cached; no new per-frame sampling or new assets. Set USE_VARIED_PATCH_LAYOUT false in organic_renderer.gd to compare the original layout. Added deterministic selection, valid source bounds and variation regression checks. Godot tests and visual review remain pending.


## Rounded restoration corners
Exposed convex corners now use a small rounded profile derived from the existing irregular side margins. Radius shrinks as side neighbors restore; fully joined sides, diagonal bridges and concave notch handling are retained. The four-native-pixel maximum radius preserves the seven-pixel mask-cache border. No changes to the grey or living source images, tile state, collision or fade duration. USE_ROUNDED_RESTORATION false compares the previous shape. Added corner profile and opaque-center assertions; Godot tests and visual confirmation pending.


## Broader diagonal joins
User's second in-game screenshot showed improved diagonal connectivity but still insufficient visual clarity. The diagonal bridge now has broader shoulders: eight fully colored native pixels along each incident edge instead of three, with a tapered falloff into the existing mask. It ends before the side midpoint and stays entirely inside restored tiles. Two purely diagonal squares geometrically meet at a point; a genuinely continuous wider band across the other two squares would require coloring unactivated ground, which is deliberately avoided. No material, collision, fade or cache-border changes. USE_BROAD_DIAGONAL_JOINS permits comparison. Added shoulder-width assertions in all four directions; runtime tests and user review pending.


## Approved diagonal corner bleed
The user requested extending color slightly into the two gray corners between diagonally restored tiles. Each gray corner now requires two actual restored floor neighbors on its incident sides. A cached 8×8 native-pixel patch samples the target's own restored material and uses a tapered irregular quarter-circle mask. Strength follows the weaker donor fade; when the target itself restores, its hint fades into normal restoration. No propagation from hints, no wall/portal donors, no center or midpoint coloring and no gameplay or count changes. USE_DIAGONAL_CORNER_BLEED toggles the overlay. The rule supersedes earlier strictly gray-only statements for this narrow exception. Runtime review pending.
