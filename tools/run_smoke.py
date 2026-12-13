#!/usr/bin/env python3
"""Import the project and run each smoke script in a separate Godot process."""
import argparse
import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ERROR_LINE = re.compile(r"^\s*(?:SCRIPT ERROR|ERROR|FATAL ERROR):", re.MULTILINE)
PASS_LINE = re.compile(r"^\s*PASS:", re.MULTILINE)


def run(command, log, timeout, require_pass=False):
    try:
        process = subprocess.run(
            command, cwd=ROOT, stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT, timeout=timeout, check=False,
        )
        output = process.stdout.decode("utf-8", errors="replace")
        problems = []
        if process.returncode != 0:
            problems.append(f"exit {process.returncode}")
        if ERROR_LINE.search(output):
            problems.append("engine/script error")
        if require_pass and not PASS_LINE.search(output):
            problems.append("missing PASS marker")
    except subprocess.TimeoutExpired as error:
        output = (error.stdout or b"").decode("utf-8", errors="replace")
        problems = [f"timeout after {timeout}s"]
    except OSError as error:
        output = str(error)
        problems = ["could not launch Godot"]
    log.write_text(output, encoding="utf-8")
    return problems


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", help="Path to the Godot executable (console build on Windows)")
    parser.add_argument("--timeout", type=int, default=180, help="Seconds per process")
    parser.add_argument("--skip-import", action="store_true")
    parser.add_argument("--gameplay-only", action="store_true")
    args = parser.parse_args()
    if args.timeout <= 0:
        parser.error("--timeout must be positive")
    executable = args.godot or shutil.which("godot") or shutil.which("godot4")
    if not executable:
        parser.error("Godot not found. Supply --godot with the installed executable path.")
    if args.godot and Path(args.godot).is_file():
        executable = str(Path(args.godot).resolve())
    logs = ROOT / ".godot" / "smoke-logs"
    logs.mkdir(parents=True, exist_ok=True)
    scripts = sorted((ROOT / "tests").glob("*_smoke.gd"))
    if args.gameplay_only:
        scripts = [script for script in scripts if not script.name.startswith("jungle_")]
    if not scripts:
        parser.error("No matching smoke tests found.")
    base = [executable, "--headless", "--path", str(ROOT)]
    if not args.skip_import:
        print("Importing project...", flush=True)
        log = logs / "import.log"
        errors = run(base + ["--editor", "--import"], log, args.timeout)
        if errors:
            print(f"FAIL import: {', '.join(errors)} ({log})")
            return 1
    failures = []
    for script in scripts:
        log = logs / (script.stem + ".log")
        print(f"Running {script.name}...", flush=True)
        errors = run(base + ["--script", "res://tests/" + script.name],
                     log, args.timeout, require_pass=True)
        if errors:
            failures.append((script.name, errors, log))
            print(f"  FAIL: {', '.join(errors)}")
        else:
            print("  PASS")
    print(f"\n{len(scripts) - len(failures)}/{len(scripts)} passed")
    for name, errors, log in failures:
        print(f"FAIL {name}: {', '.join(errors)} ({log})")
    print(f"Logs: {logs}")
    return int(bool(failures))


if __name__ == "__main__":
    sys.exit(main())
