"""Each line's weight in the build search's store: how much a modifier, unique, capstone or weapon kind
multiplies a metric, the rest of the build held alike. Fitted over every build in one folder's builds.csv
(`tools/build_search.gd`, which appends to it each run) by ridge regression on the log of the metric, so a weight
reads as "x1.30: builds with it score 30% more". R^2 says how much of the spread the lines explain; the rest is
rarity, rolled values and where the points went. Prints the table and writes it to weights.txt beside the store.

Usage: python tools/build_weights.py build/build_search/L100_D60_R1 [--top 15] [--least 1]
"""
import argparse
import csv
import math
from collections import Counter
from pathlib import Path

import numpy as np

# The user's two (2026-12-09). An older store's gold, xp and loot columns are read past, and its rows still count.
METRICS = ["idle", "click"]
# How hard the fit pulls a weight towards x1.00: enough that a line seen in few builds cannot run away.
RIDGE = 1.0
# The fewest builds a feature must be in, whatever --least says.
FLOOR = 20


def weights(rows, features, metric):
    """Feature -> fitted log-multiplier on `metric`, and the fit's R^2. Builds scoring 0 are left out."""
    y = np.array([float(row[metric]) for row in rows])
    ok = y > 0
    x = features[ok] - features[ok].mean(0)
    target = np.log(y[ok])
    target -= target.mean()
    beta = np.linalg.solve(x.T @ x + RIDGE * np.eye(x.shape[1]), x.T @ target)
    left = target - x @ beta
    return beta, 1.0 - (left @ left) / (target @ target)


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0],
                                     formatter_class=argparse.ArgumentDefaultsHelpFormatter)
    parser.add_argument("folder", type=Path,
                        help="a run folder of build_search.gd, e.g. build/build_search/L100_D60_R1")
    parser.add_argument("--top", type=int, default=15, help="strongest features shown a metric")
    parser.add_argument("--least", type=float, default=1.0, help="percent of builds a feature must be in")
    args = parser.parse_args()
    with open(args.folder / "builds.csv", encoding="utf-8", newline="") as file:
        rows = list(csv.DictReader(file))
    found = [row["features"].split(";") if row["features"] else [] for row in rows]
    counts = Counter(feature for features in found for feature in features)
    least = max(FLOOR, len(rows) * args.least / 100)
    kept = sorted(feature for feature, count in counts.items() if count >= least)
    column = {feature: at for at, feature in enumerate(kept)}
    table = np.zeros((len(rows), len(kept)))
    for at, features in enumerate(found):
        for feature in features:
            if feature in column:
                table[at, column[feature]] = 1.0
    out = [f"{len(rows)} builds in {args.folder}, {len(kept)} features in at least {least:.0f} of them"]
    for metric in METRICS:
        beta, r2 = weights(rows, table, metric)
        order = np.argsort(-beta)
        out += ["", f"== {metric} == (R^2 {r2:.2f}; weight, builds with it, feature)"]
        out += [f"  x{math.exp(beta[at]):5.2f}  {counts[kept[at]]:6d}  {kept[at]}" for at in order[:args.top]]
        out += ["  weakest:"] + [f"  x{math.exp(beta[at]):5.2f}  {counts[kept[at]]:6d}  {kept[at]}"
                                 for at in order[-5:]]
    text = "\n".join(out)
    print(text)
    (args.folder / "weights.txt").write_text(text + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
