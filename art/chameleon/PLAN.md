# Theme and art production plan

## 1. Creative brief
**Approved core theme:** a mysterious force has stolen the world's colors. A magical green chameleon restores them, one tile at a time. Enemies try to stop him, not undo his work. Every eligible square becomes painted as the chameleon moves. Normal completion means no unpainted squares remain; the approved warp door is a separate stage-skip route whose scoring and presentation remain open. The timer is the arcade challenge. A story villain or explanation for the timer is intentionally not locked. Game name and mascot name are TBD.

### Confirmed by discussion
- **Non-weapon power-ups (decision 16): seven approved types.** Extra time, Speed boost, Protective barrier, Grip shoes, Extra life, Warp door and Mystery orb. These are approved for the overall game design, not necessarily all for the first playable slice. Their individual timing, stacking, exact effects, visual designs and availability remain subject to subsequent decisions. No power-up may remove restored color; a warp is an explicit alternate stage-clear route, not an unpainting mechanic. Generated-mode additions require appropriate verification.
- **Scoring (decision 15): simplified scoring, no dedicated score collectibles.** Do not add food, gems, insects, coins or other pickups whose sole purpose is awarding points. Score is intended to come from restoring tiles, defeating enemies and remaining time upon victory; exact point values and formulas remain open. Functional pickups such as temporary weapon orbs and extra-time items are separate from score collectibles. The existing graybox score pickup and draft crystal sprite predate this decision and are superseded for the target design; remove or repurpose them during later integration, not in this documentation change.
- **Weapon orb identification (decision 14): color plus simple symbol.** Each weapon orb has a distinct color and a tiny readable symbol representing its effect. Do not rely on hue alone; verify recognition at native sprite scale and against grayscale, muted and restored terrain. Example candidates: red/beam for laser, cyan/snowflake for freeze, yellow/bolt for rapid fire, purple/angled arrow for bounce, rainbow/radial star for eight-direction fire. Exact mappings, weapon roster, durations and final sprites are not yet approved. Reuse the same symbol in the HUD if practical.
- **Weapon pickup appearance (decision 13): color orbs.** Special weapons appear as small floating magical color orbs, distinct from other functional pickups, enemies and projectiles. Keep their silhouettes compact and their details simple enough for 8-bit gameplay. Floating animation and exact size remain to be tested.
- **Weapon upgrades (decision 12, provisional approval): temporary timed weapons.** Collecting a special weapon activates it for a limited duration, after which the basic directional color projectile automatically returns. Duration starts on collection, counts only during active gameplay, and pauses with the game. Suggested initial tuning: triple shot 20 s, four-direction shot 15 s, eight-direction shot 10 s, rapid fire 20 s, laser 15 s, freeze shot 20 s, bouncing projectile 20 s. These are candidate weapons and playtest values, not an approved roster or verified historical Slider durations. Exact weapon replacement/refresh rules, carryover, icons and HUD presentation remain open. Weapons never restore or remove tile color. Existing graybox gameplay is unchanged.
- **Basic attack (decision 11): color projectile.** The chameleon fires a small magical ball of color in the direction he faces to defeat or damage enemies. The projectile does not restore, remove or otherwise modify tile colors; traversal remains the tile-restoration mechanic. Keep the projectile simple, compact and readable in the 8-bit style. Fire rate, range, damage, ammo rules, palette, and weapon upgrades are not yet approved; the current graybox projectile is a starting point for playtesting.
- **Shadow Puff movement (decision 10): slow wandering.** It roams somewhat unpredictably rather than following a fixed patrol route or actively chasing the player. Proposed implementation: choose valid directions at intervals, respect walls and avoid erratic frame-by-frame direction changes; speed, turn cadence, animation and spawn rules are to be tuned. It never removes restored color. Keep new enemy behavior out of certified generated maps until supported by the verifier.
- **Basic enemy (decision 9): Shadow Puff.** The first common enemy is a small, jagged, puff-shaped shadow creature with a cute-but-sinister expression. Keep the silhouette compact, the detail minimal, and the eyes contrasting; dark purple/charcoal is the proposed palette. Final sprite and animation remain open.
- **Enemy appearance (decision 8): simple, cute but sinister.** Favor compact, playful silhouettes with a slightly eerie or mischievous expression, rendered as very simple classic 8-bit arcade sprites. Use minimal detail, chunky pixels, few flat colors and no gradients or elaborate shading. Each creature must read immediately at gameplay size and be distinguishable by silhouette rather than palette swaps alone. Dark charcoal/deep purple bodies and bright cream/yellow eyes are a proposed shared palette to test, not individually approved color choices. Avoid horror realism, overly elaborate anatomy, and details that disappear at 16×16. Final sprites and individual enemy mechanics remain open.
- **Enemy identity (decision 7): varied shadow creatures.** Enemies are a family of shadow creatures associated with the mysterious force that stole the world's colors. Create several genuinely distinct silhouettes, movement animations and gameplay roles, rather than merely recoloring one sprite. A shared dark palette and contrasting eyes/accents are proposed visual cues, subject to sprite review; follow the simple, cute-but-sinister style of decision 8. Individual enemy types, attacks and behavior remain proposals until approved. No enemy can undo tile restoration or remove color from the world during play.
- **Faded world presentation (decision 6):** at level start, nonpaintable environmental scenery (trees, walls, rocks and similar obstacles) retains muted, partially desaturated colors, while unvisited playable floor tiles are grayscale. Restored playable tiles regain their vibrant natural palette via the approved gradual fade. Upon successful level completion, surrounding scenery gradually regains its full natural colors as a visual reward, without altering collision, objectives, scoring or the logical victory time. No splash, particles, flash or paint trail for restoration. The mascot remains green with its rainbow crest; enemies and pickups retain distinct readable gameplay palettes. Exact saturation levels and completion fade duration are playtest tuning, not approved constants.
- **First world (decision 5): tropical jungle.** Establish the visual standard with dense tropical vegetation, vines, vibrant flowers and moss-covered stone. Ancient ruins can provide visual variety as levels progress; the specific level layouts, terrain palette and obstacles are still open. Retain subtle playable tile boundaries, gradual natural color restoration and strong contrast around the green mascot.
- **Hybrid environment appearance (decision 4):** playable floor cells retain subtle square boundaries so individual uncolored tiles, routes and remaining objectives are easy to identify at arcade speed. Terrain textures and surrounding scenery (trees, rocks, walls, roots and other obstacles) should look natural and belong to the biome rather than resembling a uniform checkerboard. Use restrained pixel borders or texture edges, not thick high-contrast grid lines; keep the boundaries readable in both desaturated and restored states and throughout gradual color restoration. Scenery must not obscure playable cells or suggest that nonwalkable obstacles are paintable. Decoration does not alter collision or gameplay rules.
- **Initial world direction (decision 3): traditional adventure.** Begin with natural and classic fantasy environments such as forests, deserts, caves, swamps, frozen mountains, volcanoes and castles. Whimsical, modern, sci-fi and surreal worlds are deferred possibilities, not prohibited for future expansion. Exact world order after the first jungle world and total count are not yet approved.
- **Gradual natural color restoration, without a splash (decision 2, revised):** unpainted terrain retains its original recognizable texture, shape, and material in a desaturated palette. When an eligible tile is successfully crossed, its existing pixels gradually regain their natural vibrant colors. Fade from the desaturated palette to the restored palette over a short interval, even after the player moves away. No splash, particles, paint trail, or flash accompanies tile restoration. Do not replace stone with grass, add new terrain, or change collision as a consequence of painting. Keep the before/after silhouette and material consistent; add a subtle redundant visual cue for state readability without changing terrain identity. The transition is visual only: the tile counts as restored immediately when the existing overlap rule succeeds, and the fade completes independently of further movement. Multiple tiles may fade concurrently. The rainbow paint-splash-shaped crest remains a static mascot design feature; it is not a restoration effect. Decorative elements associated with paintable floor cells follow their cell's grayscale-to-color restoration; nonpaintable scenery starts muted and restores at victory only, and is never an objective.
- **Permanent painting within an attempt:** once a tile is painted, it stays painted until the level is reset/restarted. No enemy, hazard, or other mechanic can remove color from an already painted tile. Enemies may threaten or obstruct the player, subject to later enemy-design decisions. The remaining unpainted count never increases during an attempt.
- Retro arcade / Game Gear-inspired 8-bit look, not modern detailed pixel art or smooth/vector character rendering.
- Top-down camera; compact sprite, short body, curled tail.
- Body remains green even when the painted surface or power-up color changes.
- Colorful paint-splash crest instead of feather-like hair; hard stepped pixels, not gloss.
- Eyes and legs are still open to iteration: favor smaller reptilian eyes and tucked feet, not tall limbs or large cartoon eyes.
- Original identity and assets; do not use Slider's actual art.

### Initial proposal, subject to review
Use native 16×16 tiles and sprite cells; one-pixel dark outline, flat palette, no gradients/AA, modest two-green shading. Sprite art should fit a tile; its visual footprint is not the collision box. Use 8 directions and a two-frame walk cycle plus idle; use a fixed palette of lime/dark green, dark ink, cream, pink, yellow, blue, purple. Add one or two orange accents only when useful. Preserve silhouette and readability on all backgrounds. The attached pixel matrices are a draft, not the final eye/leg design.

## 2. Mechanics translated into art
| Existing mechanic | Theme interpretation | Visual design |
|---|---|---|
| Unvisited floor | Color drained | Desaturated version of the same material and texture |
| Painted floor | Color restored | Original vibrant palette, same material and texture; redundant state cue |
| Wall | Impassable stone | Dark outlined raised block |
| Basic projectile | Magical color ball (approved basic attack) | Small, readable colored projectile; palette and animation TBD |
| Special weapon pickup | Temporary color-powered attack | Floating color orb with distinct hue and simple ability symbol; readable duration indicator; final artwork TBD |
| Basic enemy | Shadow Puff (slow wandering) | Compact jagged shadow silhouette, contrasting eyes; final sprite pending |
| Dedicated score pickup | Excluded (decision 15) | Legacy crystal draft is superseded; no new score-only pickup art |
| Time limit | Race to restore | HUD countdown; low-time cue later |
| Level complete | Color restored | Completion presentation TBD; no tile-restoration splash |
| Possible future enemies | Varied shadow creatures | Distinct silhouettes and behavior; pursue, patrol or obstruct without removing painted tiles |
| Possible future hazard | Slippery wet paint / ice | Distinct icon and texture; behavior TBD |

Painting is a visual response to the existing overlap rule, not a new paint trail mechanic. The gradual palette fade is visual only, not authoritative state. Initial fade duration to playtest: 0.4 seconds (proposed, not approved); use nearest-neighbor filtering and preserve the pixel grid. Pause freezes ongoing fades; restart clears them; on victory allow any remaining visual fades to finish without delaying the logical win. Recoloring or unpainting tiles is explicitly excluded from all modes. Generated levels remain on their certified ruleset until any new hazards or enemies can be verified.

### Approved non-weapon power-up roster (decision 16)
| Power-up | Intended effect | Open design questions |
|---|---|---|
| Extra time | Adds seconds to the level countdown | Amount, cap, icon |
| Speed boost | Temporarily increases movement speed | Multiplier, duration, stacking |
| Protective barrier | Temporarily protects against enemies | Hit limit versus timed immunity, duration |
| Grip shoes | Negates slippery and directional tile effects | Exact special-tile interactions and duration |
| Extra life | Grants an additional life | Lives/continues system, limits |
| Warp door | Skips to the next level | Eligibility, scoring, transition, final-stage handling |
| Mystery orb | Random positive or negative effect | Allowed effects, odds, duration, feedback |

The mystery orb cannot remove restored tiles, and its effects must respect existing gameplay constraints. No score-only collectibles. Pickup appearance, rules for simultaneous effects and stage availability are pending. Warp doors should not imply the skipped level was fully restored; normal victory still requires all eligible tiles restored. Treat this as an art/design roster, not a change to the current Godot implementation.

### Enemy family concepts (proposed, not approved individually)
| Candidate | Silhouette | Potential behavior |
|---|---|---|
| Shadow Puff (approved first enemy) | Compact, jagged puff | Slow wandering; no active chase |
| Shadow Blob (candidate) | Round, squat blob | Simple patrol |
| Shadow Stalker | Narrow, pointed, hunched creature | Pursues the player |
| Shadow Crawler | Low, wide creature with short legs | Scuttles along a route |
| Shadow Brute | Broad, blocky body | Slow, difficult-to-defeat threat |
| Shadow Wisp | Floating, tapered form | Drifts over obstacles, if rules permit |
| Shadow Serpent | Short segmented silhouette | Straight-line bursts |

Only Shadow Puff and its slow-wandering movement are approved; other entries are candidates, not a required roster or committed mechanics. Give each an identifiable silhouette at native resolution, not color alone. Introduce types gradually and retain the certified generated-mode restrictions. None may unpaint tiles.

## 3. World concepts (traditional adventure direction approved; examples proposed)
| World | Unpainted | Painted | Obstacles / decoration |
|---|---|---|---|
| Tropical jungle (first world, approved) | Desaturated tropical ground, flowers or mossy stone | Same ground, flowers or mossy stone in natural colors | Tropical plants, vines, roots, moss-covered stones; possible ancient ruins |
| Desert | Desaturated sand and sandstone | Same sand and sandstone in warm ochre/gold | Rocks, cacti, ruins |
| Crystal caves | Desaturated stone and mineral seams | Same stone and vivid mineral seams | Boulders, stalagmites |
| Swamp | Desaturated moss and earth | Same moss and earth in natural greens and browns | Roots, reeds, water |
| Ice | Desaturated ice/crystalline pattern | Same ice/crystals in vivid cyan | Snowbanks, ice blocks |
| Volcano | Desaturated volcanic stone with veins | Same stone with naturally warm colors and vivid veins | Lava gaps, obsidian |
| Castle / ancient ruins | Desaturated patterned stone | Same stone in warm natural colors | Pillars, masonry, gates |
Each world can share the same gameplay IDs and have a separate tileset. Tropical jungle is the approved first world and first art vertical slice. Other listed environments are ideas, not committed content or a fixed progression order. Candy, cyber, toy and other nontraditional worlds are deferred for possible later expansion. Keep seeded layout and gameplay independent of skins. Existing forest draft PNG and mockup predate decisions 2, 4 and 5 and must be revised to matching before/after materials, subtle boundaries and tropical jungle scenery before integration. The old paint-splash atlas and splash shown in the mockup are superseded, retained for reference only and not to be integrated.

## 4. Asset milestones
1. **Now / draft pack**: actual 16×16 PNG atlas for 8 directions × idle/walk A/walk B; forest tile atlas; one ink enemy, legacy score crystal (superseded), pellet; legacy paint splash effect (superseded; reference only); editable pixel source; visual mockup; import instructions.
2. **Mascot approval**: compare alternate eye shapes and leg silhouettes at native scale on gray, grass, pink and cyan backgrounds; tune crest size; ensure true north shows the back of the character and direction changes read immediately. Approve one version before polishing frames.
3. **Tropical jungle vertical slice**: integrate textures into a separate visual renderer; preserve collision, scoring, camera and generator. Replace basic shapes, add a gradual per-tile palette fade on newly restored cells (instant restoration as a reduced-motion option; no splash). Check animation cadence while moving and stopped, clipping at scroll edges, tile alignment, UI readability.
4. **Polish**: additional tile variants, enemy animation, projectile hit, functional pickup presentation, victory/hit states, pixel-font HUD, sound effects; test accessibility (shape/pattern vs color, reduced motion).
5. **Additional worlds**: build one tileset at a time, reuse mascot and game mechanics, preview each against the same layout. Maintain asset inventory and rights/provenance.

## 5. Acceptance criteria for integration
- Review enemy sprites at native and gameplay scale: each has a simple, distinct silhouette, minimal pixel detail, and a cute-but-sinister expression; ensure strong contrast against grayscale, muted and restored scenery without relying on color alone.
- Verify grayscale unvisited floor contrasts with muted scenery and fully colored restored floor; scenery remains muted until logical victory, then regains full color without affecting gameplay. Restart resets both presentation states. Check that enemies, pickups and the green mascot remain readable throughout.
- Test hybrid tile readability at gameplay scale: individual uncolored cells are recognizable, borders remain subtle in both palette states, natural scenery is distinct from playable floor, and decorations do not hide objectives, enemies or collision boundaries.
- Verify paired unpainted/restored tiles preserve material and major texture features, with clear state differentiation even without color. Verify the tile fades gradually to its original palette without splash, particles, trail, or flash; the fade is independent of simulation, does not delay the remaining-tile count or victory, and cannot revert painted tiles.
- All runtime atlas cells are exactly 16×16 RGBA and transparent where appropriate, integer aligned with no bleed.
- Use nearest filtering, no mipmaps, no lossy compression. Test current 44 px graybox cell rendering and an optional 3× integer 48 px logical cell in a separate visual pass; don't silently change current camera geometry.
- Player visual center matches existing player_pos. Preserve 0.68-cell logical footprint and 60% overlap rule; no sprite-based collisions. Generated maps use the same logic as before.
- Add a regression check when new enemy or hazard behavior is integrated: painted cells are never removed and remaining unpainted count never increases within an attempt, including enemy contact. Restart may reset progress normally.
- Existing graybox, campaign and generator smoke tests continue to pass after future integration.
- Visually inspect every direction and walk pose, and test native and enlarged sprite at gameplay speed. Do not present v0.1 as production-approved.
