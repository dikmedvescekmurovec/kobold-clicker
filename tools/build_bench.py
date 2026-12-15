"""The bench: builds bred once at the game's breakpoints and kept (`tools/build_bench.gd`), and what each skill node
line is worth in them at today's numbers (`ModifierTable.NODES`). Breeding takes hours and is done once; after a
change to the numbers only `evaluate` is run again, over the same builds.

Usage: python tools/build_bench.py make [--count 200] [--lanes 7]
       python tools/build_bench.py evaluate [--lanes 7]
  make      tops every breakpoint up to --count builds in build/build_search/bench/<breakpoint>/; stopped half way,
            it goes on from what is there. For a fresh set, move that folder away first.
  evaluate  scores them all and writes build/build_search/bench/eval_<time>.txt
"""
import argparse
import json
import math
import random
import subprocess
import sys
import time
from collections import Counter
from concurrent.futures import ThreadPoolExecutor, as_completed
from pathlib import Path

from check import GODOT, ROOT

BENCH = ROOT / "build" / "build_search" / "bench"
# `POINTS` in build_bench.gd, by name and in its order.
POINTS = ["L40_D24_R1", "L100_D60_R2", "L180_D100_R3", "L250_D140_R4"]
# Builds a process breeds: few enough that the last lanes end together, and a multiple of the three `STOPS`.
BATCH = 6
# A line whose typical worth is nearer 1 than this does nothing for swing damage.
NOTHING = 0.002


def godot(*flags: str) -> str:
    """Runs build_bench.gd and returns what went wrong, or nothing."""
    run = subprocess.run([GODOT, "--headless", "--path", str(ROOT), "-s", "res://tools/build_bench.gd", "--", *flags],
                         capture_output=True, text=True, errors="replace")
    bad = [line for line in (run.stdout + run.stderr).splitlines()
           if "ERROR" in line or line.startswith(("Left out", "No breakpoint", "Needs", "Not a flag"))]
    return "\n".join(bad) or ("" if run.returncode == 0 else f"exit code {run.returncode}")


def run_all(jobs: list, lanes: int) -> None:
    """Runs each job's flags, `lanes` at once, a line as each ends; stops the tool if any went wrong."""
    started = time.time()
    failed = 0
    with ThreadPoolExecutor(lanes) as pool:
        waiting = {pool.submit(godot, *flags): name for name, flags in jobs}
        for done, job in enumerate(as_completed(waiting), 1):
            wrong = job.result()
            failed += bool(wrong)
            print(f"{(time.time() - started) / 60:5.1f} min  {done} / {len(jobs)}  {waiting[job]}"
                  + (f"  FAILED: {wrong}" if wrong else ""), flush=True)
    if failed:
        sys.exit(f"{failed} of {len(jobs)} failed")


def kept(point: str) -> int:
    return sum(len(file.read_text(encoding="utf-8").splitlines()) for file in (BENCH / point).glob("*.jsonl"))


def make(count: int, lanes: int) -> None:
    jobs = []
    # The deepest first: they take longest, so none is left to finish alone.
    for at in reversed(range(len(POINTS))):
        short = count - kept(POINTS[at])
        while short > 0:
            jobs.append((POINTS[at], [f"--make={min(BATCH, short)}", f"--point={at}",
                                      f"--seed={random.randrange(1, 2 ** 31)}"]))
            short -= BATCH
    run_all(jobs, lanes)
    for point in POINTS:
        print(f"{point}: {kept(point)} builds")


def middle(values: list, share: float = 0.5) -> float:
    return sorted(values)[min(len(values) - 1, int(len(values) * share))]


def short(value: float) -> str:
    return f"{value:,.0f}" if value < 1e6 else f"{value:.2e}"


def evaluate(lanes: int) -> None:
    files = [(point, file) for point in POINTS for file in sorted((BENCH / point).glob("*.jsonl"))]
    if not files:
        sys.exit("No builds kept yet: python tools/build_bench.py make")
    for old in (BENCH / "eval").glob("*.json"):
        old.unlink()
    run_all([(f"{point} {file.stem}", ["--evaluate=res://" + file.relative_to(ROOT).as_posix()])
             for point, file in files], lanes)
    builds = {point: [] for point in POINTS}
    lines = {point: {} for point in POINTS}
    for file in (BENCH / "eval").glob("*.json"):
        part = json.loads(file.read_text(encoding="utf-8"))
        builds[part["point"]] += part["builds"]
        lines[part["point"]] = part["lines"]
    out = report([point for point in POINTS if builds[point]], builds, lines)
    path = BENCH / time.strftime("eval_%Y-%m-%d_%H%M%S.txt")
    path.write_text(out + "\n", encoding="utf-8")
    print(out)
    print(f"Written to {path}")


def report(points: list, builds: dict, lines: dict) -> str:
    out = ["The kept builds at today's numbers: swing damage a second, conditional damage counted half the time", "",
           f"{'breakpoint':<14} {'builds':>6} {'10th':>12} {'median':>12} {'90th':>12} {'90th/10th':>10}"
           f" {'since bred':>10} {'alike':>6}  worn most"]
    for point in points:
        rows = builds[point]
        scores = [row["swing"] for row in rows]
        worn = Counter(name[7:] for row in rows for name in row["features"] if name.startswith("unique "))
        sets = [set(row["features"]) for row in rows]
        pairs = [(a, b) for at, a in enumerate(sets) for b in sets[at + 1:]] or [(sets[0], sets[0])]
        alike = sum(len(a & b) / len(a | b) for a, b in pairs) / len(pairs)
        low, high = middle(scores, 0.1), middle(scores, 0.9)
        moved = middle([row["swing"] / row["made"] for row in rows])
        out.append(f"{point:<14} {len(rows):>6} {short(low):>12} {short(middle(scores)):>12} {short(high):>12}"
                   f" {'x' + short(high / low):>10} {f'x{moved:.2f}':>10} {alike:>6.0%}  "
                   + ", ".join(f"{name} {count / len(rows):.0%}" for name, count in worn.most_common(3)))
    worth = {point: {id: [row["worth"][id] for row in builds[point] if id in row["worth"]] for id in lines[point]}
             for point in points}
    typical = {point: {id: middle(values) for id, values in worth[point].items() if values} for point in points}
    # The yardstick: the middle of every line that does something, as a log, so x1.21 is twice x1.10.
    yard = {point: middle([math.log(value) for value in typical[point].values() if value > 1 + NOTHING] or [1.0])
            for point in points}
    ids = sorted({id for point in points for id in typical[point]},
                 key=lambda id: -middle([math.log(max(typical[point][id], 1e-9)) / yard[point]
                                         for point in points if id in typical[point]]))
    out += ["", "What one more full node of the land's deepest tier is worth carrying a line alone, at its average roll:",
            "the median build's damage with it over without. In brackets its strength, 1.0 the middle line's there:"
            " the number to bring to 1.", "",
            f"{'line':<30}" + "".join(f"{point:>26}" for point in points)]
    for id in ids:
        cells = []
        for point in points:
            if id not in typical[point]:
                cells.append(f"{'not yet' if id not in lines[point] else '-':>26}")
                continue
            value = typical[point][id]
            strength = math.log(max(value, 1e-9)) / yard[point]
            cells.append(f"{lines[point][id]['roll']:>9.1f}  {f'x{value:.2f}':>7} ({strength:4.1f})".rjust(26))
        if all(abs(typical[point].get(id, 1) - 1) <= NOTHING for point in points):
            continue
        out.append(f"{id:<30}" + "".join(cells))
    none = [id for id in ids if all(abs(typical[point].get(id, 1) - 1) <= NOTHING for point in points)]
    out += ["", "Worth nothing here: " + ", ".join(none)]
    return "\n".join(out)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0],
                                     formatter_class=argparse.ArgumentDefaultsHelpFormatter)
    parser.add_argument("what", choices=["make", "evaluate"])
    parser.add_argument("--count", type=int, default=200, help="builds kept a breakpoint (make)")
    parser.add_argument("--lanes", type=int, default=7, help="processes at once, a core each")
    args = parser.parse_args()
    if args.what == "make":
        make(args.count, args.lanes)
    else:
        evaluate(args.lanes)


if __name__ == "__main__":
    main()
