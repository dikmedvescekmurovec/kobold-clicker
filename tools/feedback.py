"""Prints what players sent from the game's feedback popup (the live database's `feedback`), newest last. Read-only.

    python tools/feedback.py [--last 50] [--after ID]

Each message under its id, when (UTC), who (the board name of a signed-in player, else the device's random id, which
`tools/beta_history.py` joins to that device's play), and the build and platform it came from; then each topic tapped
with what was typed under it, and the line at the foot. First, how "Are you enjoying the game?" has been answered.
"""
import argparse, datetime, json, sys

from beta_history import query


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--last", type=int, default=50, help="how many of the newest to print")
    parser.add_argument("--after", type=int, default=0, help="only messages with a higher id (the last one read)")
    args = parser.parse_args()
    sql = ("SELECT f.id, f.sent_at, f.player_id, p.name, f.device, f.live, f.topics, f.text FROM feedback f "
           f"LEFT JOIN players p ON p.id = f.player_id WHERE f.enjoying IS NULL AND f.id > {args.after} "
           f"ORDER BY f.id DESC LIMIT {args.last}")
    sys.stdout.reconfigure(encoding="utf-8")
    answers = {row["enjoying"]: row["n"] for row in
               query("SELECT enjoying, COUNT(*) AS n FROM feedback WHERE enjoying IS NOT NULL GROUP BY enjoying")}
    yes, better = answers.get("yes", 0), answers.get("better", 0)
    share = f" ({100 * yes // (yes + better)}% yes)" if yes + better else ""
    print(f"Enjoying the game? {yes} yes, {better} could be better{share}\n")
    for row in reversed(query(sql)):
        live = json.loads(row["live"])
        when = datetime.datetime.fromtimestamp(row["sent_at"] / 1000, datetime.UTC).strftime("%Y-%m-%d %H:%M")
        who = row["name"] or (f"player {row['player_id']}" if row["player_id"] else row["device"] or "anonymous")
        print(f"#{row['id']}  {when}  {who}  {live.get('build', '?')} {live.get('platform', '')}")
        for topic, detail in json.loads(row["topics"]).items():
            print(f"    [{topic}] {detail}".rstrip())
        if row["text"]:
            print("    " + row["text"].replace("\n", "\n    "))
        print()


if __name__ == "__main__":
    main()
