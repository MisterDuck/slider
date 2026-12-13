# Living jungle floor — material variety and restoration

User approved genuinely different ground textures and independently drawn dormant/restored artwork rather than one green hue applied to the entire board.

![Five materials: dormant above, restored below](material_comparison.png)

## Art

materials.png is a native 480×384 PNG: five columns of 96×96 compositions, two variants of each, with dormant compositions in the top 192 pixels and restored in the bottom 192. Each composition is three by three 32px gameplay art cells.

| Column | Material | Restoration |
|---|---|---|
| 0 | Mossy stone | Stone retains neutral natural color; moss and grass grow |
| 1 | Grass | Dead stubs turn into healthy green blades and leaves |
| 2 | Exposed earth | Warm natural soil with new green grass patches |
| 3 | Roots and leaf litter | Brown roots, fallen leaves and new foliage |
| 4 | Flowering ground | Dormant buds reveal small pink, yellow and lilac blooms |

All dormant pixels are grayscale. Restored compositions use natural greens, stone, earth, leaf and flower colors, independently drawn from matched material/plant anchors; they are not a hue filter. The existing fade reveals the new growth without particles or changing logical terrain. Original art, editable source pixels.json.

## Runtime

living_renderer.gd assigns cosmetic materials in irregular broad world-coordinate patches using nearest jittered centers. This avoids a random single-cell checkerboard; neighboring cells can sample contiguous portions of a larger composition. It is a draft region assignment, not a seamless texture-blending shader: abrupt material transitions or repeated composition boundaries may still be visible. All five materials are normal walkable floor, not slow terrain or special mechanics. Existing wall/portal art is unchanged.

Each cell independently samples its 32px slice and existing restoration fade. The old white corner restoration marker is removed from both renderers; the artwork and remaining-tile count communicate restoration. Layout, collision, movement, timers, objective logic, camera, RNG and gameplay do not change. Connected blockers, border, backdrop and v6 corner joins remain. Set USE_LIVING_FLOOR false in art/jungle/floor_v5/connected_renderer.gd to compare the previous floor without changing other art.

Run tests/jungle_living_floor_smoke.gd after importing in Godot, along with previous smoke tests. Engine runtime and visual approval remain pending. Check that exposed soil and stone still read as restored, that material boundaries are pleasing, and that the mascot and future hazards remain easy to see.
