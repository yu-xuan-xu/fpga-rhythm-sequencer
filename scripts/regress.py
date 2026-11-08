#!/usr/bin/env python3
import json
import os
import subprocess
import sys
from datetime import datetime, timezone
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
RESULTS = ROOT / "results"


def run(name: str, command: list[str], env: dict[str, str]) -> None:
    completed = subprocess.run(
        command,
        cwd=ROOT,
        env=env,
        text=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
    )
    (RESULTS / f"{name}.log").write_text(completed.stdout)
    if completed.returncode:
        print(completed.stdout)
        raise SystemExit(f"{name} failed; see results/{name}.log")


def main() -> int:
    RESULTS.mkdir(exist_ok=True)
    env = os.environ.copy()
    env.setdefault("SEED", "2600")
    env.setdefault("REGRESSION_RUNS", "100")
    env.setdefault("RANDOM_EVENTS", "500")
    env["RHYTHM_RESULTS_DIR"] = str(RESULTS)

    started = datetime.now(timezone.utc)
    run("core_regression", ["make", "test-core"], env)
    run("protocol_regression", ["make", "test-protocol"], env)
    run("system_regression", ["make", "test-system"], env)
    finished = datetime.now(timezone.utc)

    summary_path = RESULTS / "regression_summary.json"
    summary = json.loads(summary_path.read_text())
    summary.update({
        "directed_core_tests": 3,
        "protocol_tests": 1,
        "full_system_tests": 1,
        "started_utc": started.isoformat(),
        "finished_utc": finished.isoformat(),
        "elapsed_seconds": round((finished - started).total_seconds(), 3),
    })
    summary_path.write_text(json.dumps(summary, indent=2) + "\n")
    print(
        f"PASS: {summary['runs']} seeds, {summary['total_events']} randomized "
        f"events, protocol and full-system suites passed"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
