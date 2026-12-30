"""Reproduce the P6 tests using only synthetic journeys, in a new folder."""
import argparse
import concurrent.futures
import datetime
import os
from pathlib import Path
import re
import subprocess
import shutil
import zipfile

ROOT = Path(__file__).resolve().parents[1]
DEFAULT = r"E:\Godot_v471\Godot_v4.7.1-stable_win64_console.exe"


def jobs():
    for i in range(1, 61, 6):
        yield ("baseline", i, i + 6)
    for group, first in (("primary", 1), ("release", 71)):
        for i in range(first, first + 30, 5):
            yield ("matrix", group, i, i + 5)
    yield ("rescue",)
    for first in range(61, 71, 2):
        yield ("forks", first)
    for index in range(1, 13):
        yield ("pairs", f"U{index:02d}")
    for i in range(4):
        yield ("branches", i)
    for mode in "control pairs limit save pivot guns thorns bones".split():
        yield ("matrix", "final_" + mode, 61, 71)
    for mode in "pets solo frost strike chain time heal invert".split():
        yield ("matrix", "final_" + mode, 61, 66)


def frozen():
    # Read only the accepted reference project. Export the same observations
    # with today's file naming and never rewrite the old combat implementation.
    archive = dest / "c49d382.zip"
    original = dest / "original"
    subprocess.run(["git", "archive", "--format=zip", "-o", str(archive),
                    "c49d3825dc1257b10f0edcaa8c058cfda830ae1c", "--",
                    "project.godot", "main.tscn", "src", "tests"], cwd=ROOT, check=True)
    with zipfile.ZipFile(archive) as stream:
        stream.extractall(original)
    for test in ("p6_baseline.gd", "p6_output.gd"):
        shutil.copyfile(ROOT / "tests" / test, original / "tests" / test)
    return original


def run(job):
    name, *params = map(str, job)
    log = dest / ("-".join([name, *params]) + ".log")
    cmd = [args.engine, "--headless", "--path", ".", "--log-file", str(log),
           "--script", "res://tests/p6_" + name + ".gd", "--", *params]
    code = subprocess.run(cmd, cwd=project, env=dict(os.environ, AUTOFIGHT_P6_RUN=args.tag),
                          stdout=subprocess.DEVNULL, stderr=subprocess.STDOUT,
                          creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0), timeout=2700).returncode
    text = log.read_text(encoding="utf-8")
    if (code or re.search(r"^(ERROR:|SCRIPT ERROR:|FAIL )", text, re.M)
            or not re.search(r"^P6 .*(failures=0|errors=0| 0 failures)$", text, re.M)):
        raise RuntimeError(str(log))
    print(log.name, text.strip().splitlines()[-1], flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--engine", default=os.getenv("GODOT_471") or DEFAULT)
    parser.add_argument("--jobs", type=int, default=4, choices=range(1, 17))
    parser.add_argument("--tag", default="matrix_" + datetime.datetime.now().strftime("%Y%m%d_%H%M%S"))
    parser.add_argument("--reference-only", action="store_true", help="Rebuild the 0.6.0 control group only")
    args = parser.parse_args()
    if not re.fullmatch(r"[A-Za-z][A-Za-z0-9_]{0,47}", args.tag):
        parser.error("Use a simple ASCII run name")
    dest = ROOT / "qa-output" / "p6" / args.tag
    dest.mkdir(parents=True, exist_ok=False)
    print(dest, flush=True)
    (dest / ".gdignore").touch()
    project = frozen() if args.reference_only else ROOT
    with concurrent.futures.ThreadPoolExecutor(max_workers=args.jobs) as pool:
        if args.reference_only:
            list(pool.map(run, (j for j in jobs() if j[0] == "baseline")))
            for first in range(1, 61, 6):
                source = project / "qa-output" / "p6" / args.tag / f"release-{first:03d}.jsonl"
                shutil.copyfile(source, dest / f"base-{first:03d}.jsonl")
            print("P6 REFERENCE COMPLETE", flush=True)
            raise SystemExit(0)
        list(pool.map(run, jobs()))
        # Resimulate exactly the same board inputs under both curves.
        pairs = [("bells", group, i) for group, first in (("primary", 1), ("release", 71))
                 for i in range(first, first + 30, 5)]
        list(pool.map(run, pairs))
    print("P6 MATRIX COMPLETE", flush=True)
