# Layered Jungle v1 — testable art foundation

![Static sample of underlying art and independent decorations](preview.png)

This is a separate runtime experiment, not the rejected V3 composition or a final-art claim. The floor and clean vegetation contain no baked decorative flowers, raised rocks or vines. Native 32px pixels, 2× display. Assets are original procedural template art, not copied game assets.

- materials.png (480×384): flat grass/stone underlay, paired states; finer clusters, subtle mineral seams.
- foliage.png (512×384): clean leaf silhouettes and connected panels.
- backdrop.png (256×128): dark vegetation, no flower stripes.
- decorations.png (448×64): fourteen 32px paired sprites. 0–2 and 11–12 flat flowers, 3 leaf litter, 4–5 raised rocks, 6–7 vines, 8–10 embedded pebbles, 13 clover.
- decoration_layer.gd: independent deterministic world-cell seed and editable percentage constants. Flowers 32%, litter 10%, pebbles 26%, clover 10%, interior blocked rock 24%, single vines 30% of remaining wall slots, long vines 85% of eligible wall groups. Floor ornaments get bounded position jitter; never spawn raised ornaments on floor.
- build_pack.cjs: deterministic generator; run `node build_pack.cjs` in this folder. Preview uses atlas pieces; not a Godot screenshot.

From default Layered, T/controller Y selects Classic, then SNES V2, then Layered. U disables/enables decorations; I reshuffles decorative placements only. Both preserve underlay, camera, timer, objectives, lives and RNG. Config survives retries in the session; no persistence. Existing restoration masks/fades still apply. Godot runtime not verified; review the bare material first with U, then decoration density before committing to final art.


## Expanded decorations
Layered is the provisional default. T/Y cycles Layered → Classic → SNES V2 → Layered. Decorations atlas now 448×64, adding three small flush circular pebble patterns (8–10), two flower variants (11–12), clover (13). Existing 0–7 remain. `vine_runs.png` is 128×384 with two variants for each 2–4 cell length, muted/live pairs; runtime slices continuous panels and rotates vertical slices. Deterministic 85% chance per eligible contiguous wall group; horizontal groups own junctions. Floor densities: flowers 32%, litter 10%, pebbles 26%, clover 10%. Base assets unchanged. Engine review pending.

### Density and visibility pass
User screenshot showed decoration coverage looked sparse. Raised restored-floor decoration occupancy from 52% to 78%, enlarged flat flower clusters and clover, and replaced nearly grass-colored pebble marks with larger warm gray/tan circular marks. No cast shadows, bevels or dark outlines on floor motifs. Existing bare material, wall artwork, vine panels and controls unchanged. Unrestored floor remains deliberately neutral. Visual review pending.

### World-space decoration clusters
Floor decorations now use deterministic 64px world anchors (78% of anchors populated), each generating 3–5 motifs with irregular offsets and occasional mixed variants. Stamps may span tile boundaries and are clipped by the existing restoration mask; wall substrate uses the bare material. The former 78% per-tile occupancy is no longer the density metric. Long-vine placement increases to 85% of eligible wall groups, with contrasting continuous stems and brighter leaves. No collision changes; engine review pending.

### Coherent patches (current)
`floor_patches.png` is 480×384, twenty transparent overlays in 96px slots (five types: flowers, pebbles, clover, leaf litter, mixed; four shape variants: two 64×64, 96×64, 64×96). One 80px-spaced world anchor picks one overlay with deterministic jitter, clipped to the tile via shared source coordinates. Anchor probabilities: flowers 25%, pebbles 18%, clover 12%, litter 5%, mixed 10%, empty 30%. This supersedes the scattered 16px motif clusters. Vine group placement remains 85%; preferred lengths 2/3/4 have weights 20/35/45 before wall constraints. Thicker stems, branchlets and occasional blossoms. Underlay, collision, U/I/T/Y unchanged. Sample preview is an atlas composition, not an engine render.
