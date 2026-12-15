"""Pulls the beta's balancing history (the live database's `history`, one row an upload) into a CSV. Read-only.

    python tools/beta_history.py [--out build/beta_history.csv]
    python tools/beta_history.py --saves build/beta_saves --player 2

The first writes a row an upload or report: the player (empty for one not signed in), the device's random id (which
joins a device's play before signing in to the account after), when (UTC), whether the whole save was kept, and the
numbers with `tally.*`, `orbs.*`, `runes.*` and the game's own `live.*` (build, platform, damage, the health it faces)
flattened into columns. The second writes that player's whole saves
as `<folder>/<player>/<history id>/inventory.json` and `map.json`, to load headless on a scratch `user://`.
"""
import argparse, csv, datetime, gzip, json, pathlib, subprocess

ROOT = pathlib.Path(__file__).resolve().parent.parent
BACKEND = ROOT / "backend" / "leaderboard"


def query(sql: str) -> list:
    out = subprocess.run(f'npx wrangler d1 execute DB --remote --json --command "{sql}"', cwd=BACKEND, shell=True,
                         check=True, capture_output=True, text=True).stdout
    return json.loads(out)[0]["results"]


def flatten(value, key: str, row: dict) -> None:
    if isinstance(value, dict):
        for name, inner in value.items():
            flatten(inner, f"{key}.{name}", row)
    else:
        row[key] = value if not isinstance(value, list) else json.dumps(value)


def history(out: pathlib.Path) -> None:
    rows = []
    sql = "SELECT player_id, device, uploaded_at, data IS NOT NULL AS whole, stats FROM history ORDER BY id"
    for record in query(sql):
        row = {"player": record["player_id"], "device": record["device"], "whole_save": record["whole"],
               "uploaded": datetime.datetime.fromtimestamp(record["uploaded_at"] / 1000, datetime.UTC).isoformat()}
        for key, value in json.loads(record["stats"]).items():
            flatten(value, key, row)
        rows.append(row)
    columns = list(dict.fromkeys(key for row in rows for key in row))
    out.parent.mkdir(parents=True, exist_ok=True)
    with out.open("w", newline="", encoding="utf-8") as file:
        writer = csv.DictWriter(file, columns)
        writer.writeheader()
        writer.writerows(rows)
    devices = {row["device"] or row["player"] for row in rows}
    print(f"{len(rows)} rows from {len(devices)} devices or players -> {out}")


def saves(folder: pathlib.Path, player: int) -> None:
    records = query(f"SELECT id, hex(data) AS h FROM history WHERE player_id = {player} AND data IS NOT NULL")
    for record in records:
        files = json.loads(gzip.decompress(bytes.fromhex(record["h"])))
        target = folder / str(player) / str(record["id"])
        target.mkdir(parents=True, exist_ok=True)
        (target / "inventory.json").write_text(files["inventory"], encoding="utf-8")
        (target / "map.json").write_text(files["map"], encoding="utf-8")
    print(f"{len(records)} whole saves -> {folder / str(player)}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=pathlib.Path, default=ROOT / "build" / "beta_history.csv")
    parser.add_argument("--saves", type=pathlib.Path, help="write one player's whole saves here (with --player)")
    parser.add_argument("--player", type=int)
    args = parser.parse_args()
    if args.saves and args.player is None:
        parser.error("--saves needs --player")
    if args.saves:
        saves(args.saves, args.player)
    else:
        history(args.out)
