# Layered Jungle v1 — testable art foundation

![Static sample of underlying art and independent decorations](preview.png)

This is a separate runtime experiment, not the rejected V3 composition or a final-art claim. The floor and clean vegetation contain no baked decorative flowers, raised rocks or vines. Native 32px pixels, 2× display. Assets are original procedural template art, not copied game assets.

- materials.png (480×384): flat grass/stone underlay, paired states; finer clusters, subtle mineral seams.
- foliage.png (512×384): clean leaf silhouettes and connected panels.
- backdrop.png (256×128): dark vegetation, no flower stripes.
- decorations.png (256×64): eight 32px paired sprites. 0–2 flat flowers, 3 leaf litter, 4–5 raised rocks, 6–7 vines.
- decoration_layer.gd: independent deterministic world-cell seed and editable percentage constants. Flowers 20%, litter 8%, interior blocked rock 24%, vine 30% of wall slots not occupied by rocks. Floor ornaments get bounded position jitter; never spawn raised ornaments on floor.
- build_pack.cjs: deterministic generator; run `node build_pack.cjs` in this folder. Preview uses atlas pieces; not a Godot screenshot.

From default SNES V2, T/controller Y selects Layered, then Classic, then V2. U disables/enables decorations; I reshuffles decorative placements only. Both preserve underlay, camera, timer, objectives, lives and RNG. Config survives retries in the session; no persistence. Existing restoration masks/fades still apply. Godot runtime not verified; review the bare material first with U, then decoration density before committing to final art.
