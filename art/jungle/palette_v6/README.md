# Jungle palette and corner polish (v6)

The user wants the restored floor and border to belong to the same jungle, but still be easy to distinguish. This pass retains all v5 floor geometry and grayscale pixels and shifts only the restored palette toward cooler leaf-green. The floor retains its lighter, lower-density stone/moss texture. Dense vegetation and dark blocked ground remain visually distinct. Floor-side root details use the same revised hues. The existing muted/full scenery behavior is unchanged.

![Before and after palette comparison (left v5, right v6)](comparison.png)

The four dedicated 32×32 corner tiles (top-left, top-right, bottom-left, bottom-right; muted row then restored row) replace the arbitrary straight-strip crop at each actual map corner. Their inward leaf/root shapes are designed to turn between the two adjoining borders. They use the existing scenery fade. Camera edges remain clipped by design; an edge encountered during horizontal scrolling is not a map corner. This is an art join improvement, not a guarantee that every arbitrary strip-to-strip join is seamless.

All assets are native PNGs, with editable palette-index source in pixels.json. v5 textures remain intact for comparison. In art/jungle/floor_v5/connected_renderer.gd set USE_MATCHED_PALETTE false to restore v5 hues and old corner treatment, or leave it true (default). No changes to level geometry, input, collision, restoration threshold, camera, HUD or gameplay.

Static creation checks matched each new floor color to the original grayscale luminance (zero mismatches). Local engine import, runtime appearance and smoke tests still need to be run. After import run tests/jungle_connected_smoke.gd and tests/jungle_palette_smoke.gd as well as the existing tests. Review left and right world ends and victory recoloring.
