#!/usr/bin/env python3
"""Run the Slider regression suite and GdUnit gameplay bots with a JSON QA report."""

from __future__ import annotations

import argparse
import datetime as dt
import json
import os
import re
import shlex
import shutil
import subprocess
import sys
import uuid
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
REPORT_ROOT = ROOT / ".godot" / "qa-reports"
ENGINE_ERROR = re.compile(r"^\s*(?:SCRIPT ERROR|FATAL ERROR|ERROR):", re.MULTILINE)


def run_stage(name: str, command: list[str], log_path: Path, timeout: int, env: dict[str, str]) -> dict:
    started = dt.datetime.now(dt.timezone.utc)
    try:
        result = subprocess.run(
            command,
            cwd=ROOT,
            env=env,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            timeout=timeout,
            check=False,
        )
        output = result.stdout.decode("utf-8", errors="replace")
        exit_code = result.returncode
        timed_out = False
    except subprocess.TimeoutExpired as error:
        captured = error.stdout or b""
        output = captured.decode("utf-8", errors="replace") if isinstance(captured, bytes) else captured
        output += f"\nQA stage timed out after {timeout}s\n"
        exit_code = 124
        timed_out = True
    except OSError as error:
        output = f"Could not start QA command: {error}\n"
        exit_code = 127
        timed_out = False

    log_path.parent.mkdir(parents=True, exist_ok=True)
    log_path.write_text(output, encoding="utf-8")
    errors = ENGINE_ERROR.findall(output)
    return {
        "name": name,
        "status": "passed" if exit_code == 0 and not errors else "failed",
        "exit_code": exit_code,
        "timed_out": timed_out,
        "duration_seconds": round((dt.datetime.now(dt.timezone.utc) - started).total_seconds(), 3),
        "command": shlex.join(command),
        "log": str(log_path.relative_to(ROOT)),
        "engine_error_lines": errors,
        "output_tail": output[-4000:],
    }


def parse_smoke_cases(output: str) -> list[dict]:
    cases: list[dict] = []
    current = None
    for line in output.splitlines():
        if line.startswith("Running ") and line.endswith("..."):
            current = {"name": line.removeprefix("Running ").removesuffix("..."), "status": "unknown"}
            cases.append(current)
        elif current is not None and line.strip() in {"PASS", "FAIL"}:
            current["status"] = "passed" if line.strip() == "PASS" else "failed"
    return cases


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", help="Godot 4.8 executable (or set GODOT_BIN)")
    parser.add_argument("--seed", type=int, default=638013314, help="Seed used by deterministic QA bots")
    parser.add_argument("--bot-profile", default="certified_witness", help="Profile name in qa/profiles/bots.json")
    parser.add_argument("--timeout", type=int, default=180, help="Seconds allowed per suite process")
    parser.add_argument("--gameplay-only", action="store_true", help="Skip visual/art smoke scripts")
    parser.add_argument("--no-gdunit", action="store_true", help="Run legacy smoke tests only")
    parser.add_argument("--visual", action="store_true", help="Capture a PNG under Xvfb after automated tests")
    args = parser.parse_args()

    executable = args.godot or os.environ.get("GODOT_BIN") or shutil.which("godot") or shutil.which("godot4")
    if not executable:
        parser.error("Godot not found; pass --godot or set GODOT_BIN.")
    executable = str(Path(executable).resolve())
    if not Path(executable).is_file():
        parser.error(f"Godot executable does not exist: {executable}")
    if args.timeout < 1:
        parser.error("--timeout must be positive")

    config = json.loads((ROOT / "qa/profiles/bots.json").read_text(encoding="utf-8"))
    profile_name = args.bot_profile or config["default"]
    if profile_name not in config["profiles"]:
        parser.error(f"Unknown bot profile {profile_name!r}; choose one of: {', '.join(config['profiles'])}")

    run_id = dt.datetime.now(dt.timezone.utc).strftime("%Y%m%dT%H%M%SZ") + "-" + uuid.uuid4().hex[:8]
    run_dir = REPORT_ROOT / run_id
    run_dir.mkdir(parents=True, exist_ok=True)
    report_path = run_dir / "report.json"
    env = os.environ.copy()

    version_result = subprocess.run([executable, "--version"], capture_output=True, text=True, timeout=15, check=False)
    engine_version = (version_result.stdout or version_result.stderr).strip()
    project_text = (ROOT / "project.godot").read_text(encoding="utf-8")
    version_match = re.search(r'config/features=PackedStringArray\("([0-9]+\.[0-9]+)"', project_text)
    expected_version = version_match.group(1) if version_match else "4.8"
    report: dict = {
        "schema_version": 1,
        "run_id": run_id,
        "started_utc": dt.datetime.now(dt.timezone.utc).isoformat(),
        "project": str(ROOT),
        "git_commit": _git_revision(),
        "environment": {
            "godot_version": engine_version,
            "expected_godot_minor": expected_version,
            "docker_container": Path("/.dockerenv").exists(),
            "seed": args.seed,
            "bot_profile": profile_name,
            "display_server": "xvfb" if shutil.which("xvfb-run") else "headless/no-xvfb",
        },
        "stages": [],
        "gameplay_statistics": None,
        "screenshots": [],
        "failures": [],
    }

    if not engine_version.startswith(expected_version + "."):
        report["failures"].append({
            "stage": "engine_version",
            "summary": f"Expected Godot {expected_version}.x, found {engine_version}",
            "reproduction": f"python3 tools/run_qa.py --godot {shlex.quote(executable)}",
        })
        _finish_report(report, report_path)
        print(f"FAIL: {report['failures'][0]['summary']}\nReport: {report_path}")
        return 1

    base = [executable, "--headless", "--path", str(ROOT)]
    print(f"Godot {engine_version}; QA run {run_id}", flush=True)
    print("Stage: headless import and GDScript parse", flush=True)
    import_stage = run_stage(
        "godot_import_parse",
        base + ["--editor", "--import", "--quit"],
        run_dir / "import.log",
        args.timeout,
        env,
    )
    report["stages"].append(import_stage)
    if import_stage["status"] != "passed":
        report["failures"].append(_failure(import_stage, executable, args))
        return _finish_and_exit(report, report_path)

    print("Stage: existing smoke regression suite", flush=True)
    smoke_command = [
        sys.executable, str(ROOT / "tools/run_smoke.py"),
        "--godot", executable, "--timeout", str(args.timeout), "--skip-import",
    ]
    if args.gameplay_only:
        smoke_command.append("--gameplay-only")
    smoke_stage = run_stage("legacy_smoke_regression", smoke_command, run_dir / "smoke.log", args.timeout * 30, env)
    smoke_output = Path(ROOT / smoke_stage["log"]).read_text(encoding="utf-8")
    smoke_stage["cases"] = parse_smoke_cases(smoke_output)
    totals = re.search(r"(\d+)/(\d+) passed", smoke_output)
    smoke_stage["passed_count"] = int(totals.group(1)) if totals else 0
    smoke_stage["case_count"] = int(totals.group(2)) if totals else 0
    if not totals or smoke_stage["passed_count"] != smoke_stage["case_count"]:
        smoke_stage["status"] = "failed"
    report["stages"].append(smoke_stage)
    if smoke_stage["status"] != "passed":
        report["failures"].append(_failure(smoke_stage, executable, args))

    if not args.no_gdunit:
        xvfb = shutil.which("xvfb-run")
        if not xvfb:
            gdunit_stage = {
                "name": "gdunit4_scene_and_bot_tests",
                "status": "failed",
                "reason": "GdUnit4 SceneRunner requires a display; install xvfb-run in this Docker container.",
            }
            report["stages"].append(gdunit_stage)
            report["failures"].append(_failure(gdunit_stage, executable, args))
        else:
            print("Stage: GdUnit4 scene/input and gameplay-bot tests", flush=True)
            gdunit_command = [
                xvfb, "-a", executable, "--path", str(ROOT),
                "--audio-driver", "Dummy",
                "-s", "res://addons/gdUnit4/bin/GdUnitCmdTool.gd",
            ]
            gdunit_command += [
                "-a", "res://qa/tests",
                "-rd", str((run_dir / "gdunit").relative_to(ROOT)),
                "-rc", "10",
            ]
            gdunit_env = env.copy()
            stats_path = run_dir / "gameplay-statistics.json"
            gdunit_env["QA_SEED"] = str(args.seed)
            gdunit_env["QA_BOT_PROFILE"] = profile_name
            gdunit_env["QA_GAMEPLAY_REPORT"] = str(stats_path)
            gdunit_stage = run_stage("gdunit4_scene_and_bot_tests", gdunit_command, run_dir / "gdunit.log", args.timeout * 10, gdunit_env)
            gdunit_stage["html_report"] = str((run_dir / "gdunit/report_1/index.html").relative_to(ROOT))
            gdunit_stage["junit_report"] = str((run_dir / "gdunit/report_1/results.xml").relative_to(ROOT))
            report["stages"].append(gdunit_stage)
            if stats_path.is_file():
                try:
                    report["gameplay_statistics"] = json.loads(stats_path.read_text(encoding="utf-8"))
                except json.JSONDecodeError as error:
                    report["failures"].append({"stage": "gameplay_statistics", "summary": str(error), "reproduction": shlex.join(gdunit_command)})
            else:
                report["failures"].append({
                    "stage": "gameplay_statistics",
                    "summary": "Bot suite produced no gameplay statistics file.",
                    "reproduction": shlex.join(gdunit_command),
                })
            if gdunit_stage["status"] != "passed":
                report["failures"].append(_failure(gdunit_stage, executable, args))

    if args.visual:
        xvfb = shutil.which("xvfb-run")
        if not xvfb:
            visual_stage = {"name": "visual_screenshot", "status": "failed", "reason": "Install xvfb-run for visual QA."}
        else:
            screenshot = run_dir / "campaign-screenshot.png"
            visual_env = env.copy()
            visual_env["QA_SCREENSHOT_PATH"] = str(screenshot)
            visual_command = [
                xvfb, "-a", executable, "--path", str(ROOT), "--audio-driver", "Dummy",
                "--rendering-method", "gl_compatibility", "--rendering-driver", "opengl3",
                "--script", "res://qa/capture_screenshot.gd",
            ]
            visual_stage = run_stage("visual_screenshot", visual_command, run_dir / "visual.log", args.timeout, visual_env)
            if screenshot.is_file():
                report["screenshots"].append(str(screenshot.relative_to(ROOT)))
        report["stages"].append(visual_stage)
        if visual_stage["status"] != "passed":
            report["failures"].append(_failure(visual_stage, executable, args))

    return _finish_and_exit(report, report_path)


def _failure(stage: dict, executable: str, args: argparse.Namespace) -> dict:
    command = f"python3 tools/run_qa.py --godot {shlex.quote(executable)} --seed {args.seed} --bot-profile {shlex.quote(args.bot_profile)}"
    if args.visual:
        command += " --visual"
    return {
        "stage": stage["name"],
        "summary": stage.get("output_tail", stage.get("reason", "QA stage failed"))[-1200:],
        "log": stage.get("log"),
        "reproduction": command,
    }


def _git_revision() -> str:
    try:
        result = subprocess.run(["git", "rev-parse", "HEAD"], cwd=ROOT, capture_output=True, text=True, timeout=5, check=False)
        return result.stdout.strip() or "unknown"
    except (OSError, subprocess.TimeoutExpired):
        return "unknown"


def _finish_report(report: dict, path: Path) -> None:
    report["status"] = "passed" if not report["failures"] else "failed"
    report["finished_utc"] = dt.datetime.now(dt.timezone.utc).isoformat()
    path.write_text(json.dumps(report, indent=2, sort_keys=True), encoding="utf-8")


def _finish_and_exit(report: dict, path: Path) -> int:
    _finish_report(report, path)
    print(f"QA {report['status'].upper()}: {len(report['stages'])} stages, {len(report['failures'])} failures")
    if report["gameplay_statistics"]:
        stats = report["gameplay_statistics"].get("stats", {})
        print(
            "Bot: seed=%s profile=%s frames=%s tiles=%s->%s completed=%s"
            % (stats.get("seed"), stats.get("profile"), stats.get("frames"),
               stats.get("tiles_before"), stats.get("tiles_after"), stats.get("completed"))
        )
    for failure in report["failures"]:
        print(f"FAIL {failure['stage']}: {failure['summary']}")
        print(f"  Reproduce: {failure['reproduction']}")
    print(f"Report: {path.relative_to(ROOT)}")
    return 0 if report["status"] == "passed" else 1


if __name__ == "__main__":
    raise SystemExit(main())
