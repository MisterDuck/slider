# Connected jungle artwork — floor v5

> Current default uses the [v6 palette and corner polish](../palette_v6/README.md), keeping these connected shapes and blocker assets.

User requested better-looking grey-to-green floor artwork, then asked that visuals cross square boundaries in the floor, borders and interior blockers. This is a reversible visual draft, using the current 32px native / 64px display grid.

![Connected board preview](connected_board_preview.png)

The preview is a raster composition of the actual assets, not a Godot screenshot. The earlier single-cell floor comparison is [here](board_comparison.png).

## Native assets and usage

- floor.png (512×64): sixteen 32px matching gray/green mossy stone ground variants. Irregular shading, fine fissures and clustered moss, reduced artificial grid bevel. Gray is exactly luminance-desaturated from the green state.
- floor_panels.png (256×128): four 64×64 floor compositions in gray and green. Each spans a 2×2 group of required floor cells. Stable, sparse world-coordinate selection only when all four are ordinary floor. Cross-cell moss and root patterns are flat ground detail. Each quadrant is drawn using its own cell's fade, so no neighbor is restored automatically.
- blocker_pairs.png (256×128): four horizontal 64×32 and four upright vertical 32×64 object compositions, packed in 32px slices and matching muted/full-color rows. Connected palms, boulders and roots occupy existing adjacent blocked cells only; horizontal pairs take precedence over vertical, otherwise fall back to the v3 standalone object. No changes to wall layouts.
- edge_overlays.png (256×128): eight transparent two-sided root/leaf overlays, two variants for each cardinal direction. Row 0 muted wall, row 1 full wall, row 2 grayscale floor, row 3 green floor. Each crosses a wall-floor edge with a small matching continuation into the neighboring floor, at most eight native pixels inward. Both halves share world-coordinate selection, including interior blockers and outer border. Floor-side art follows its own restoration fade; wall-side art follows scenery fade. No collider or occlusion; the immediate clean-state marker and player remain above the detail.
- pixels.json and connected_pixels.json: editable exact RGBA palette matrices. All original art.
- connected_renderer.gd: stable grouping and clipped texture draws; no state mutation, random-number consumption or logical rules.

The existing v4 four-cell boundary panels, surrounding backdrop, v3 mascot and HUD stay intact. The new irregular edge overlays soften border and blocker silhouettes without covering the center of a required tile or pretending decorative foliage is a new obstacle. Existing camera, maps, hitboxes, movement, painting and timers are unchanged.

Toggle USE_CONNECTED_JUNGLE in scripts/graybox.gd to compare the prior v4 appearance; other art switches remain. Static verification decoded all four committed atlases: 131,072 pixels match source data, grayscale pairs and transparent masks match, and decorative floor-side extensions reach no more than six native pixels (12 display pixels). Godot import and actual runtime review remain pending. Added tests/jungle_connected_smoke.gd checks atlas sizes, gray/green correspondence, transparent edge extent, group selection and board dimensions after local import. Run existing smoke scripts too. Verify mixed-state 2×2 patches, scrolling, restored tile marker, walking near roots and victory scenery fade. No final art approval claimed.
