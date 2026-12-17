"""Writes the game's comics (`SHIPPED`, stories of `comic.py`) into Assets/Comic/, then reads every file back and
checks it.

Each panel of a page goes in as its own picture at one comic pixel a pixel, framed in its ink line; comic.json
says, a story at a time and page by page, where on the 384x216 page each picture stands, and for a page drawn again for
a window held upright (`TALL`) that picture. `Scenes/UI/comic.gd` lays the comics out from that file alone.

Like build_slimes.py this does not go through Aseprite: the pictures ship as ordinary sprites under Assets/.
Run `python comic.py <tag> --story <story>` (and `--phone`) first and look at the images; this overwrites the files.
"""
import argparse
import json
import os

import numpy as np
from PIL import Image

import comic
import hollow

# Each story under its id in the game (`Comic.ID`, `REVENGE`, `CHASE`, `WALL`, `ONE_THING`, `SCALY`), and what its
# pictures' names begin with.
SHIPPED = {"intro_comic": ("reborn", "page"), "revenge_comic": ("revenge", "revenge"),
           "chase_comic": ("chase", "chase"), "wall_comic": ("wall", "wall"),
           "transcend_comic": ("one_thing", "one"), "scaly_comic": ("still_scaly", "scaly")}
# The pages drawn a second time for a window held upright, by story and page (from 1): the picture, and the least of
# it, in rows down its middle, that still holds what it is of (`tall_needs`: the kobold at the wall's foot).
TALL = {("chase_comic", 1): (lambda: hollow.vaults(tall=True), None),
        ("wall_comic", 2): (comic.that_is_why_tall, 240),
        # A page with no panel is its upright picture alone; held upright it covers the window only while the
        # bubble to the reflection (the puddle) shows, else it stands whole as across.
        ("scaly_comic", 1): (comic.rebirth_tall, 150), ("scaly_comic", 2): (comic.kidding_tall, 170)}
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "Assets", "Comic")


def framed(cut):
    """A panel with its ink line round it, as the page draws one."""
    h, w = cut.shape[:2]
    out = np.zeros((h + 2, w + 2, 3), np.uint8)
    out[:] = comic.INK
    out[1:-1, 1:-1] = cut
    return out


def main():
    argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter).parse_args()
    os.makedirs(OUT, exist_ok=True)
    stories, written = {}, []
    for story, (drawn, prefix) in SHIPPED.items():
        pages = stories[story] = []
        for p, (panels, scenes) in enumerate(zip(*comic.STORIES[drawn]), 1):
            page = {"panels": []}
            for i, ((x, y, w, h), scene) in enumerate(zip(panels, scenes), 1):
                a, (sx, sy) = scene()
                name = f"{prefix}{p}_{i}.png"
                picture = framed(a[sy: sy + h, sx: sx + w])
                Image.fromarray(picture).save(os.path.join(OUT, name))
                written.append((name, picture))
                page["panels"].append({"file": name, "at": [x - 1, y - 1]})
            if (story, p) in TALL:
                drawn_tall, needs = TALL[(story, p)]
                name, picture = f"{prefix}{p}_tall.png", drawn_tall()
                Image.fromarray(picture).save(os.path.join(OUT, name))
                written.append((name, picture))
                page["tall"] = name
                if needs:
                    page["tall_needs"] = needs
            pages.append(page)
    with open(os.path.join(OUT, "comic.json"), "w", encoding="utf-8") as f:
        json.dump({"size": [comic.W, comic.H], "stories": stories}, f, indent="\t")
        f.write("\n")

    wrong = [name for name, picture in written
             if not np.array_equal(np.array(Image.open(os.path.join(OUT, name)).convert("RGB")), picture)]
    print(f"wrote {len(written)} pictures and comic.json to {os.path.normpath(OUT)}")
    if wrong:
        raise SystemExit(f"read back wrong: {', '.join(wrong)}")
    print("every picture read back pixel for pixel")


if __name__ == "__main__":
    main()
