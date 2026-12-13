# Combined gameplay playtest

Status: source implementation only; no local Godot execution recorded for batches 5–10. Run the smoke suite before checking this list. Do not treat this as a passing report. All levels below are prototype fixtures, not approved final campaign layouts.

## Setup

- Pull main and launch Godot with F5. Run `python tools/run_smoke.py --godot <installed executable>` from the project folder; record the summary and any failing logs.
- Test keyboard and controller for ordinary movement, firing, pause, result navigation and code entry.
- Debug shortcuts work in campaign editor/debug builds only. Normal release controls must not grant pickups or enemies.
- For each finding, record level code, controls used, observed result and expected result. Screenshot/video optional.

## Fixture checklist

| Code | Focus | Manual checks |
|---|---|---|
| J1NG | Puff, basic movement, pickups | Spawn/kill/contact, portal cap, 1–5 weapon patterns, tighter triple shot, F1–F12 direct pickup effects, random spawns/expiry, life cap |
| G7KM | Stalker | Pursuit around walls, contact, retry, retained lives |
| R5TD | Crawler/Wisp | Cardinal patrol, wall phasing, portal spawn, key 7 wall-follow test |
| C4SP | Charger/Spitter | Warning, charge recovery, purple shots, wall/screen limits, barrier absorption |
| T5RN | Terrain | Ice direction lock/release/wall stop, slow, conveyors at idle and against input, F10 grip |
| H6ZD | Hazards | One-way and paired teleporters, no bounce-back, trap warnings and cycles, barrier but no grip immunity |
| P7FX | Dynamic floor | Fuse/chain, holes and objective accounting, platforms and disembark, falls, pause/retry reset |

## Mystery and session checks

- Key 6: random mystery. Shift+F1–F12: extra time, random weapon, speed, barrier, grip, freeze, life, lose time, reduced speed, reverse, lose weapon, spawn enemies. Ineligible forced outcomes report NOT ELIGIBLE.
- Freeze: enemies/hostile shots/portals stop for 10s + 1s warning; frozen enemies killable; normal movement/time continue.
- Speed/reduction coexist; pause freezes all gameplay timers and fades; retries reset effects and hazard state while retaining deducted lives.
- Let timer cross 30/15/10/5s; check color, chime, ticks, pulse and time pickup reversion.
- Clear a level naturally; verify two-second celebration cannot be skipped, scenery restored, results show next code and lives. F12 warp skips restoration, carries lives. Exhaust lives and check both game-over choices.
- Check camera scrolling and restored-floor edge appearance; keep current jungle assets until replacement review.

## Gate

Record results rather than assuming pass. Fix crashes, script errors, objective or life-count errors, unavoidable routes and input issues before authoring production Jungle levels. Static fixture connectivity does not certify timed or random dynamic routes. Generated maps remain certified static previews; final art/audio and balancing are separate approvals.
