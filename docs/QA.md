# Automated gameplay QA

## Framework evaluation and selection

Two Godot-native options were evaluated against this project:

| Framework | Fit for this project | Version constraint observed |
|---|---|---|
| [GUT](https://github.com/bitwes/Gut) | Lightweight GDScript unit tests, doubles, CLI and JUnit XML. Good for pure rule tests; it does not document a scene/input runner comparable to GdUnit4's. | GUT 9.7.1's published compatibility is Godot 4.7.x; the main branch documentation currently describes 4.6.x. |
| [GdUnit4](https://github.com/godot-gdunit-labs/gdUnit4) | GDScript assertions, `SceneRunner` keyboard/action/touch input, controlled frame simulation/time factor, async signal tests, engine-error monitoring, HTML/JUnit reports and CLI. This is the best fit for real gameplay-scene and automated-player tests. | Pinned to MIT-licensed [6.2.3](https://github.com/godot-gdunit-labs/gdUnit4/releases/tag/v6.2.3). Its release compatibility list ends at Godot 4.7.1, while GdUnit4 master mentions 4.8.dev7. This exact release was imported and its SceneRunner/bot suite was smoke-run under this repo's Godot **4.8 stable**. Re-run this compatibility check when upgrading either version. |

**Selection: GdUnit4 6.2.3** for scene, controller-action and bot integration tests. Existing `tests/*_smoke.gd` scripts remain the fast, dependency-free rule/regression layer and continue to run with the same Godot 4.8 binary. This adds useful scene tooling without rewriting the 23 existing scripts. The addon is pinned in `addons/gdUnit4/` with its license; it is not enabled as a game runtime plugin.

## Run in the OpenCode Docker container

Use the project's Godot 4.8 binary (or set `GODOT_BIN`) and install Xvfb once if it is not already available:

```bash
apt-get update && apt-get install -y xvfb
python3 tools/run_qa.py --godot /tmp/opencode/Godot_v4.8-stable_linux.x86_64
```

For a visual artifact as part of a QA run:

```bash
python3 tools/run_qa.py --godot /tmp/opencode/Godot_v4.8-stable_linux.x86_64 --visual
```

`tools/run_qa.py` validates the Godot minor version, performs a headless editor import to catch GDScript parse/import errors, runs every `tests/*_smoke.gd` script, runs GdUnit4 under `xvfb-run`, optionally captures an in-engine campaign screenshot, and writes a structured report. If the game subagent has changed gameplay, invoke the dedicated read-only OpenCode agent with `/qa` after the run.

GitHub Actions runs the same command on pushes and pull requests (`.github/workflows/qa.yml`). It downloads the pinned Godot 4.8 stable binary, installs Xvfb for GdUnit's SceneRunner, and uploads the structured `.godot/qa-reports/` folder as a workflow artifact, including on failed runs.

## Automated player bots

Bot profiles live in `qa/profiles/bots.json`; set a bot profile and reproduction seed explicitly:

```bash
python3 tools/run_qa.py \
  --godot /tmp/opencode/Godot_v4.8-stable_linux.x86_64 \
  --bot-profile certified_witness --seed 638013314

python3 tools/run_qa.py \
  --godot /tmp/opencode/Godot_v4.8-stable_linux.x86_64 \
  --bot-profile seeded_wander --seed 638013314
```

- `certified_witness` loads a generator-certified route and replays it through the production InputMap and actual game movement/painting/physics callback. It records edges, ticks, simulated seconds, blocked inputs, objectives and outcome.
- `seeded_wander` chooses deterministic cardinal controls from its own seeded PRNG and checks that the player remains on valid terrain. It is for collision/state stress, not a promise that a random bot clears a level.
- Both drive the real gameplay `_physics_process` with a fixed 1/60-second tick and no wall-clock sleeps. That accelerates the current hand-swept grid simulation while preserving its per-tick math. If the game adopts physics-engine bodies, replace direct ticking with GdUnit4 fixed-frame simulation rather than bypassing the physics server.
- QA settings are supplied only via test environment variables (`QA_SEED`, `QA_BOT_PROFILE`, and `QA_GAMEPLAY_REPORT`) and test-only scripts; no bot control branch is added to the shipped gameplay.

## Results and reproducibility

Each run writes `.godot/qa-reports/<run-id>/report.json`, per-stage logs, GdUnit4 HTML/JUnit output, and gameplay statistics including engine version, Git revision, profile, seed, frames, simulated time, objective counts, final state and position. Failures include the failing stage, log, and a reproduction command with seed/profile. Optional screenshots are saved in the same ignored run directory. `tools/run_smoke.py` retains standalone per-script logs in `.godot/smoke-logs/`.

Generated reports, screenshots, test source and the GdUnit addon are excluded from the Windows/Linux export presets; they stay in the development repository only. The current QA suite checks deterministic mechanics and scenarios, not subjective controller feel, game balance, sound or final art. Use [PLAYTEST.md](PLAYTEST.md) for manual review.
