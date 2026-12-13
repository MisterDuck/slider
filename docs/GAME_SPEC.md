# Game specification — current target design

**Authority:** consolidated through decision 158 from [the design discussion](../art/chameleon/PLAN.md), at commit 450e3f4983d15e542ecbbaceb6ef7de70290a65d. This is the target specification, not an implementation-status report. It supersedes conflicting earlier proposals. See [implementation roadmap and code audit](IMPLEMENTATION.md). Values are approved initial balance unless marked prototype/proposed/open. Do not silently convert proposed details into approved rules.

## 1. Identity and scope

Original offline single-player top-down arcade PC game, inspired by the genre of Slider/Skweek but with entirely original title, character, levels, code, art, audio and passwords. A mysterious force stole the world's colors; a magical green chameleon restores them by crossing tiles. Shadow creatures threaten him but never undo restoration. Public title and mascot name TBD. Windows/Linux are the existing project targets. Keyboard and controller.

- Campaign: 99 permanent levels, nine worlds of eleven levels, no bosses.
- Endless: new validated generated level on advancement, randomly selected world theme each level, progressively increasing difficulty until game over. Layout/theme fixed on retry.
- Internal generation, verification and manual editing/refinement tools. Public level editor deferred.
- No score, score-only items, points for kills/time/tiles, high scores, leaderboards or personal-best times. No automatic campaign save, automatic continue or world checkpoint. Level codes are selectors, not saved runs. Settings persistence separate.
- No breakable walls, wall breaker weapon, laser, standalone one-way movement tiles or switches/gates. Exploding floor is retained.

## 2. Core simulation and progression (decisions 1–6, 20–31, 85–90, 139, 145)

Continuous eight-direction movement, normal 4 tiles/sec, normalized diagonals. Retain prototype geometry for initial implementation: 0.68-tile square collision footprint, paint at 60% footprint overlap, swept steps no larger than 0.08 tile. Geometry is a starting tuning hypothesis, not an immutable art or gameplay constant. Restore starting eligible tile. Current viewport is square 12×12 cells with full map height visible and horizontal camera follow clamped to map bounds; variable map dimensions are approved, but variable-height camera/scale policy is open. Preserve existing view while validating changes.

Ordinary floor, slow terrain, conveyor tiles and exploding floor are required objectives. Walls, scenery, shadow portals, slippery terrain, teleporters, traps and moving platforms are non-required. Each required tile is resolved exactly once. Restoration changes logical count immediately; color fade is independent. Count never increases within an attempt. Ordinary walls and holes block traversal; projectile and enemy actions cannot paint/unpaint. Destruction of an unresolved explosive tile resolves it, but never decrements twice. Normal victory at zero unresolved objectives. Warp is separate.

Designer-assigned countdown, default 120s; uncapped extra time. Active gameplay advances game timers; pause freezes simulation and fades. Low-time HUD warnings: 30s yellow, 15s orange and sound, 10s red and ticks, 5s pulse; return to appropriate tier if time increases.

Start 3 lives, cap 9. One otherwise damaging hit costs one life; protective barrier rules below. Timeout costs one life even with barrier; negative time outcome can cause timeout. When lives remain, full restart of same level: player position, terrain, objective state, timer, enemies, portals, pickup schedules and pending events. Retain deducted life stock; keep endless layout/theme. Clear temporary effects on normal transitions and full restarts (consistent with individual effect rules; general reset edge cases listed in section 10). At zero lives game over. Normal success and warp carry lives forward, reset timer and effects, basic weapon. No remaining-time bonus. New campaign starts level 1 with 3 lives; valid code starts fresh at its level with 3 lives.

## 3. Combat (11–14, 32–34, 45–53, 59–61, 70–71, 99, 118)

All player weapons: unlimited ammunition, manual one firing action per press (no hold), shared 0.5s cooldown per volley, projectile speed 8 tiles/sec. No arbitrary range limit within visible playfield. Shots end on applicable wall, enemy, map boundary or current visible viewport edge; never hit offscreen enemies. At first enemy impact kill every enemy overlapping that projectile at impact, then consume shot; no piercing separated enemies. All six regular enemies die in one damaging weapon hit.

| Weapon | Pattern |
|---|---|
| Basic | Single magical color projectile facing direction |
| Triple shot | Three projectiles at −25°, 0°, +25° relative to facing (provisional playtest tuning, reduced from ±45° after user feedback) |
| Four-direction | Fixed N/E/S/W simultaneously |
| Eight-direction | All eight directions simultaneously |
| Bouncing | Ricochet against actual walls, max 5 rebounds; sixth wall impact consumes projectile; never bounce at viewport edge |

Four special weapons each last 20s. Exclusive active weapon slot; different replaces, same refreshes, expiry returns basic. No reserve inventory. Attack while sliding uses slide facing; fixed volleys unchanged. Projectiles never alter tile color. Special weapon pickups are colored orbs with distinct simple symbols. Remove wall breaker and laser entirely, including mystery weapon pool.

## 4. Enemies and portals (7–10, 18, 25, 61–83, 108–113)

| Enemy | Speed tiles/sec | Behavior |
|---|---:|---|
| Shadow Puff | 1.5 | Eight-way random valid direction every 1–3s or wall impact; no chase |
| Shadow Stalker | 3 | Constant eight-way pursuit around walls; no LOS requirement |
| Shadow Crawler | 2.5 | Four-way two-point patrol, wall-follow or waypoint loop, designer chooses; no chase |
| Shadow Wisp | 1.75 | Direct free-angle pursuit through walls/obstacles; respect map boundaries |
| Shadow Charger | 2 normal, 7 charge | Eight-way movement; trigger on unobstructed alignment along one of 8 directions |
| Shadow Spitter | 1.5 | Eight-way movement; aim fixed projectile nearest of 8 directions |

Charger: stop and flash 0.5s, charge straight without steering until wall or 1s maximum, stationary recovery 1s, resume normal movement with 3s cooldown. Spitter: 3s firing interval, 6-tile detection range and line of sight, 0.5s warning, stop moving while firing; projectile speed 5 tiles/sec; no homing; stops on walls/current viewport edge, no friendly fire. Purple with bright center, distinct from player shots.

- Enemy contact hurts player; enemy-enemy physical collision disabled. Enemies ignore slippery, slow, conveyor and ordinary traps; do not activate teleporters or explosive floors. Explosions can damage them. Ordinary walls/holes block ordinary enemies; Wisp exception. No drops, scores or unpainting.
- Offscreen enemies still move/pursue/patrol; cannot initiate charge/fire offscreen. Existing projectiles obey viewport limits; already-started attack behavior at boundary open. Portals still spawn offscreen.
- Preplaced enemies plus shadow portals. Designer interval default 15s per portal; weighted enemy pool per portal. Level active cap default 10, includes preplaced/spawned enemies. Stop spawning at cap, resume when capacity available. 0.5s warning pulse before spawn. Portal floor neutral, walkable, nonrequired, not itself damaging. Spawn regardless of player overlap; normal contact damage immediately.
- Mystery spawns separate: up to 2 enemies at random valid visible positions at least 3 tiles from player when selected, current level roster only, 0.5s shadow warning. One available slot -> one enemy; zero -> reroll negative effect. Never exceed cap.

## 5. Pickups and mystery orbs (16–17, 32–44, 92–113)

Only one uncollected pickup exists at a time. First spawn after random 0–50s; after collection OR expiration, mandatory 15s gap plus random 0–50s (15–65s total). Spawn on eligible walkable terrain within visible gameplay screen (restored or not). Lifetime 7.5s, progressively faster blinking for final 3s. If offscreen, remain at original position with timer running; no relocation or pause. Collection immediately applies effect/removes instance. No fixed placements or enemy drops. Pause freezes timers. Pickup lifetime distinct from acquired effect duration.

Global base spawn weights (sum 100%; no per-level overrides approved):

| Pickup | Weight | Effect |
|---|---:|---|
| Bronze hourglass | 20% | +10s |
| Silver hourglass | 4% | +20s |
| Gold hourglass | 2% | +30s |
| Triple shot | 10% | 20s |
| Four-direction shot | 8% | 20s |
| Eight-direction shot | 5% | 20s |
| Bouncing shot | 8% | 20s |
| Speed boost | 10% | ×1.5 speed for 20s |
| Protective barrier | 10% | One hit or 20s |
| Grip shoes | 5% | Negate slipping/slow/conveyor for 20s |
| Mystery orb | 16% | Outcome below |
| Extra life | 1% | +1 life, cap 9 |
| Warp door | 1% | Advance one level |

Exclude direct extra-life pickup at 9 lives, normalize remaining weights proportionally (divide by 99). Warp allowed on every campaign level including 99; final warp ends campaign by alternate route. In endless mode advance to new generated stage (natural implementation of advance-one-level rule). Do not mark skipped objectives restored. Positive timed utilities coexist with weapon and each other; same effect refreshes full duration rather than stacking. Barrier does not add hit charges; absorbs one hit then disappears or expires after 20s. Grip shoes do not protect from traps/explosions.

Mystery orb: choose category 60% positive / 40% negative, then weighted effect. Overall weights when all eligible:

| Category | Effect | Weight | Magnitude/duration |
|---|---|---:|---|
| + | Extra time | 12% | +10/20/30s |
| + | Random weapon | 12% | One of four special weapons, 20s |
| + | Speed boost | 10% | ×1.5, 20s |
| + | Barrier | 8% | One hit or 20s |
| + | Grip shoes | 8% | 20s |
| + | Freeze enemies | 8% | 10s plus 1s resume warning |
| + | Extra life | 2% | +1 life |
| − | Lose time | 12% | −10s, can cause timeout |
| − | Reduced speed | 10% | ×0.75, 10s |
| − | Reversed controls | 8% | Invert both movement axes, 5s |
| − | Lose weapon | 5% | Return to basic |
| − | Spawn enemies | 5% | Up to 2, see section 4 |

Exclude ineligible outcomes and renormalize within selected category only, preserving 60/40. Ineligible: extra life at cap, lose weapon when basic, freeze when no active enemies, spawn at cap. Never intentional empty or direct life loss outcome; time loss may indirectly cause death. Immediate floating text/icon/sound, no pause or roulette. Persistent HUD is icon-only, separate from transient reveal.

Speed effects multiply independently: base 4, boost 6, reduced 3, both 4.5 tiles/sec. Repeat timed negatives refresh full duration, not stack or cancel. Reversal inverts both axes including diagonals; attack unchanged, uses actual facing/weapon pattern. Freeze suspends enemy movement, attacks, projectile movement and portal spawning for 10s, then 1s warning with suspension continuing. Frozen enemies are killable, no contact damage. Resume existing projectiles and pending activity after warning; player, timer and restoration continue. Frozen projectile collision rule open.

## 6. Terrain and hazards (19–25, 37–38, 72, 114–139)

| Terrain | Required? | Mechanics |
|---|---|---|
| Slippery | No | Locked slide direction, fixed 6 tiles/sec unaffected by speed effects until normal terrain or wall. Wall stops immediately, restores control, no stun/damage/bounce. Grip negates slide. Normal attacks allowed. |
| Slow | Yes | ×0.5 controlled speed; multiply with boosts/reduction: 2, 3, 1.5, 2.25 tiles/sec. Grip removes only terrain penalty. |
| Conveyor | Yes | Fixed N/E/S/W push of 2 tiles/sec additive to player velocity, full steering control including against/sideways. Grip negates push. No diagonal or reversing conveyors. |
| Teleport | No | Designer one-way destination or two-way pair. Immediate on entry; arrival cannot retrigger until leaving/re-entering. Brief pixel bursts at departure and arrival + sound; no delay. Normal arrival damage, no invulnerability/safety check. |
| Traps | No | Permanent, timed, triggered; designer chooses. Enemies immune, normal barrier/damage, grip no damage immunity. |
| Moving platforms | No | Back-and-forth, closed loop, or designer-defined multi-stop route; configurable speed default 2 tiles/sec, waits default 2s, zero allowed. Automatically carry player with full movement/attack control; may transfer/disembark. Falling off onto unsupported water/lava/pits/exploded gaps immediately costs life. |
| Exploding floor | Yes or destruction | Player entry starts 1s fuse; detonation permanently leaves impassable hole; trigger four cardinal explosive neighbors 0.25s later. Cascade, ordinary floor intact. Damage player and enemies. Resolve destroyed objective once; no double counting. |

Timed traps configurable default 3s safe / 2s dangerous. Triggered traps configurable entry delay default 0.5s, dangerous duration 2s, safe rearm 1s. Complete cycle even if player leaves. Physical warning animation and sound within existing activation timings. Permanent traps visibly dangerous. Pause freezes all timers; reset on new attempt. Exact explosion radius and damage/collision edge cases open.

## 7. Campaign and level authoring (28–30, 101–102, 140–149)

| World | Levels | Theme |
|---|---|---|
| 1 | 1–11 | Tropical Jungle |
| 2 | 12–22 | Desert |
| 3 | 23–33 | Underground Caves |
| 4 | 34–44 | Swamp |
| 5 | 45–55 | Ancient Ruins |
| 6 | 56–66 | Frozen Mountains |
| 7 | 67–77 | Volcano |
| 8 | 78–88 | Castle Ruins |
| 9 | 89–99 | Shadow Realm |

Consistent target difficulty within each world; increase between worlds. Gradually introduce enemies/terrain without mandatory intra-world difficulty escalation. Individual map dimensions vary. Generate candidates, validate solvability, manually refine, revalidate and playtest, permanently save. No copied layouts. Endless uses random theme independently of progressively increasing difficulty, retries preserve layout/theme.

Unique stable four-character alphanumeric campaign codes. Normal new game starts at 1; valid code starts fresh at associated stage, 3 lives. Show next code on victory, current code on game over. No automatic continues. Assign a level-1 code to satisfy game-over display (implementation recommendation); preserve existing mappings where practical once IDs stable. No campaign codes in endless.

Generated maps must validate using shared runtime rules. Current generator only certifies static walls/floor. Expand in stages; connectivity alone cannot prove dynamic hazards/enemies and timed solvability. Require route witness/replay or explicitly bounded guarantee plus playtest; never require random power-ups to solve a mandatory route.

## 8. HUD, menus, controls and presentation (89, 150–153, 155–158)

Customizable keyboard and controller. Default movement WASD/arrows or D-pad/left stick; attack Space/A/Cross; pause Escape/Start; menu arrows/D-pad; confirm Enter/A/Cross; back Escape/B/Circle. Separate input contexts. No mouse required.

Main menu in order: New Campaign, Enter Level Code, Endless Mode, How to Play, Settings, Credits, Exit Game.

Top HUD: level (campaign /99, endless no max), time, lives. Bottom: required tiles remaining, weapon icon, active positive/negative effects icons. No labels or numeric durations for weapon/effect icons, no progress bars; blink final 3s, remove expired effects, revert weapon icon to basic. Timer warnings as section 2.

Normal victory: stop gameplay/countdown, enemies disappear, muted scenery regains color, chameleon victory animation, 2s celebration then completion screen. Show completed level/world, remaining lives, next code if applicable, Continue and Return to Main Menu. No remaining-time/score/progress stats. Warp separate presentation, not falsely marking unresolved tiles restored. Game over: level reached/world/current code if campaign, Start New Game and Main Menu; fresh runs only. Endless no code. Final level ending: animated montage of all nine worlds regaining color, chameleon celebration, credits; warp ending is story resolution, not assertion that every tile restored. Victory music/return to menu are production direction; exact timing/assets TBD.

## 9. Art and audio (1–14, 17, 44, 127, 134, 142, 154–158)

Chunky authentic 8-bit-inspired top-down sprites; compact short-bodied green chameleon, curled tail, colorful paint-splash crest (NOT feathers). Green body never changes with tile/weapon. Readable reptilian eyes and tucked feet; eye/leg proportions need art approval. No glossy/vector/smooth detailed style. The user approved a 32×32 native artwork direction with 64px displayed cells and a 12×12-tile visible board after reviewing the first 16px jungle prototype. Eight directions, idle + two walk frames remain the animation baseline. Keep collision independent of art. Review a single new mascot pose at gameplay scale before producing its full animation atlas. Current atlas is not production approved. See implementation roadmap for replacement art gate.

Natural biome scenery with subtle square playable tile boundaries. User-approved Jungle art direction (2026-12-13): retain the previous detailed Classic Jungle, and add a swappable brighter SNES-inspired theme as the provisional default to match the new chameleon. After the user rejected the first procedural attempt, use deliberately designed pixel-art plant templates and irregular flat ground clusters assembled procedurally; avoid mirrored diagonal floor patterns and repeating tiny rosettes. Walkable SNES ground must read as flat: no raised loose pebbles, raised stepping stones, or shadowed objects that imply blocked movement. User subsequently requested circular pebble decoration; allow only small flat embedded circular markings on walkable ground, with no rim or contact shadow. Layered is the provisional default. Vines may span 2–4 contiguous existing blocked cells without changing collision. Only existing blocked cells receive large raised rocks, ruins, dense foliage and other obstacle silhouettes. User requested a separate procedural decoration layer: independently adjustable deterministic flat flowers/litter on restored ground and raised rocks/vines on existing blockers, never randomly changing collision or objective counts. Base underlay must remain independently viewable and unchanged when decorative placement changes. User requested visibly multi-tile decoration patches rather than tile-centered motifs: use coherent irregular world-space floor patch overlays (64×64, 96×64 or 64×96 native pixels), exact source clipping at tile boundaries and clearly continuous wall vines. Keep decoration placement independent of restoration order; existing masks reveal the artwork. Keep ordinary restoration, tile identity, collision and camera independent of theme. Both themes share the original restoration masks and gameplay rules. Unrestored required floor predominantly grayscale, with recognizable underlying material and stable large features. User-approved diagonal readability exception (2026-12-13): two diagonally adjacent restored floor tiles may visually connect through small organic corner wedges in the two intervening unactivated floor tiles. These wedges follow the weaker neighbor's fade, never spread recursively or originate from walls/portals, leave the center and side midpoints gray, and never alter objective state, count, collision or restoration threshold. Initial cap is an 8×8 native-pixel corner patch on 32×32 artwork, with tapered color coverage; tune by visual review. User approved independently drawn restored states with new grass, leaves and blooms and natural non-green stone/earth colors, rather than a uniform hue shift; cosmetic jungle materials vary in broad blended patches (mossy stone, grass, roots/leaf litter, flowering ground; no exposed brown dirt in jungle). Restoration edges are shallow irregular shapes that join as neighboring tiles restore; fully restored areas have no gray seams. This is visual only. All ordinary materials have identical gameplay rules. Gradual texture crossfade; no ordinary restoration splash, particles, flash or trail. Prototype 0.4s fade is a proposed tuning value. Nonpaintable scenery muted at start then full color on normal victory; enemies, player and pickups stay readable. Distinct state cues not hue alone. Original 32×32 artwork and optional larger paired scenery panels, nearest filtering, no bleed/lossy compression; verify actual viewport rendering. Layer ground, blocked scenery bases, canopy overlays and gameplay objects. Keep required floor and characters readable; overlays extending across blocked cells are visual only.

Enemy sprites cute-but-sinister shadow creatures, distinct silhouettes: puff, pursuer, low crawler, floating wisp, forward charger, squat spitter. Palette proposal charcoal/deep purple with contrasting eyes; not final. Weapon orbs distinct symbols. Utility art proposals hourglass (three tier cues), feather/wing, shield, shoes, heart, magical warp door, question-mark orb. Distinguish shadow portals from beneficial warps. Biome-specific terrain artwork with consistent warning/arrow/teleport cues. Pixel bursts for teleport only as approved; trap physical animations and audio.

16-bit retro arcade music with unique tune per world; short punchy arcade SFX. Original/licensed assets only; track provenance. Jungle first art slice, then expand to nine themes. Current forest atlas and paint-splash atlas are superseded; do not integrate as final. Legacy score crystal excluded.

## 10. Open implementation decisions — not approved rules

Resolve using minimal reversible defaults, documented tests and playtesting. Escalate material gameplay changes to user; no need to ask dozens of edge-case questions.

- Same-tick damage/timeout/victory/warp ordering, shield simultaneous-hit/grace, fall interaction with shield, general restart/respawn grace and exact timing. Existing legacy architecture proposed fatal damage > timeout > victory, but not approved; centralize and test.
- Extra-life repeat farming after random spawns: fixed per-instance identity policy (91) superseded; anti-farming goal remains open. Suggested starting rule is no additional life farm lock until playtest, rather than inventing a limit. Never exceed 9.
- Random wait distribution (uniform proposed), pickup eligibility for dangerous/supported surfaces, distance from player/enemies, no valid location, expiration tie; mystery time-tier and weapon weights, insufficient enemy spawn positions, reserve pending cap slots, precise 3-tile metric and enemy type weighting. Keep category split.
- First portal spawn and cooldown semantics, Crawler patrol for spawned enemies, Charger normal AI/range/alignment/warning lock, Spitter aim lock, offscreen attack continuation, Wisp hole and inside-wall interactions, frozen projectile contact and freeze/resume collisions.
- Slippery/other-terrain transitions, diagonal wall collision, conveyor boundary, teleporter facing/momentum, trap phases/rearm when occupied, platform support overlap and enemy traversal, explosion hit radius/fuse ordering (earliest deadline and independent branches proposed), hazard visuals. Retain all approved effects/values.
- Level dimension policy vs existing horizontal-only 12-row viewport; code mapping, random-mode seeds/difficulty curve, safe generator fallback; exact content and enemy/terrain introductions. Settings and accessibility, sound/art timing and game/mascot names.

Keep this document current when a choice is made; retain historical log as provenance.
