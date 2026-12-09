"""The six rune icons (`RuneTable.RUNES`), drawn in code at the 16 px the orb tray shows them: a tumbled labradorite
stone off the user's reference photo (2026-12-04) with a gold-cut glyph that shows what the rune does
(the user's picks, 2026-12-09, which replaced Elder Futhark letters).

Plain Python and Pillow, no Godot. With no arguments it writes the preview `tools/qa/runes.png` (8x, 1x and 2x) only;
`--export` also writes `Assets/Runes/<rune name>.png`. Run the Godot import after it.

The user approved this look as drawn (2026-12-04): the stone's seeds are each rune's place in `GLYPHS`, so reordering
it redraws every stone's flecks and sheen.
"""
import argparse
import os
import random

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "Assets", "Runes")
QA = os.path.join(ROOT, "tools", "qa")
S = 16


def hx(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


INK = hx("1e211f")
STONE = [hx(h) for h in ("3a3f3b", "515852", "687068", "838b82", "a7ada3")]  # dark to light
GLOSS = hx("c3c8bd")
SHEEN = [hx("5a7f8a"), hx("6f98a3")]  # labradorite's blue flash
GOLD = hx("ffc825")

# At most 7 by 7, '#' a cut, centred on the stone. Keyed by the rune's name in `RuneTable.RUNES`, which is the file's name.
GLYPHS = {
    "Rune of Shifting": """
.#.....
###..#.
.#...#.
.#...#.
.#...#.
.#..###
.....#.
""",  # up and down: the tiers move
    "Rune of Upheaval": """
....#..
.....#.
#######
.......
#######
.#.....
..#....
""",  # swap: each modifier for another
    "Rune of Unrest": """
.....#.
....###
..#..#.
..#....
#####..
..#....
..#....
""",  # plus and a spark: a new modifier
    "Rune of Stillness": """
#...#
.#.#.
..#..
.#.#.
#...#
""",  # cross: one taken away
    "Rune of Depth": """
..#..
.#.#.
.....
.###.
#.#.#
#####
.#.#.
""",  # skull under a chevron: the enemies a level up
    "Rune of Ascent": """
...#...
.#...#.
..###..
#.###.#
..###..
.#...#.
...#...
""",  # sun: ascended
}


def inside(x, y):
    """A tumbled stone: a squarish ellipse, a little taller than wide."""
    return abs((x - 7.5) / 6.4) ** 2.7 + abs((y - 7.5) / 7.3) ** 2.7 <= 1


def stone(seed):
    rng = random.Random(seed)
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    for y in range(S):
        for x in range(S):
            if not inside(x, y):
                continue
            nx, ny = (x - 7.5) / 6.4, (y - 7.5) / 7.3
            shade = 0.55 - 0.55 * (nx * 0.6 + ny * 0.8) - 0.35 * (nx * nx + ny * ny) + rng.uniform(-0.04, 0.04)
            i = 4 if shade > 0.75 else 3 if shade > 0.45 else 2 if shade > 0.15 else 1
            if not inside(x + 1, y + 1) or not inside(x, y + 1):
                i = 0
            im.putpixel((x, y), STONE[i])
    for _ in range(4):
        x, y = rng.randint(4, 11), rng.randint(4, 12)
        if inside(x + 1, y + 1) and im.getpixel((x, y))[3]:
            im.putpixel((x, y), STONE[max(0, STONE.index(im.getpixel((x, y))) - 2)])
    for p in ((4, 3), (3, 4), (5, 3)):
        im.putpixel(p, GLOSS)
    fx, fy = rng.choice([(10, 10), (4, 10), (10, 5)])
    for (dx, dy), c in zip(((0, 0), (1, 0), (0, 1), (1, 1)), (SHEEN[0], SHEEN[1], SHEEN[0], SHEEN[0])):
        if inside(fx + dx + 1, fy + dy + 1):
            im.putpixel((fx + dx, fy + dy), c)
    out = im.copy()
    for y in range(S):
        for x in range(S):
            if im.getpixel((x, y))[3] == 0 and any(
                    0 <= x + dx < S and 0 <= y + dy < S and im.getpixel((x + dx, y + dy))[3]
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                out.putpixel((x, y), INK)
    return out


def carve(im, rune):
    rows = GLYPHS[rune].strip("\n").split("\n")
    ox, oy = 8 - (len(rows[0]) + 1) // 2, 8 - (len(rows) + 1) // 2
    cut = {(ox + x, oy + y) for y, r in enumerate(rows) for x, c in enumerate(r) if c == "#"}
    for (x, y) in cut:  # the cut's shadow, down and right of each stroke
        for dx, dy in ((1, 1), (0, 1), (1, 0)):
            p = (x + dx, y + dy)
            if p not in cut and inside(*p):
                im.putpixel(p, STONE[0])
    for p in cut:
        im.putpixel(p, GOLD)
    return im


def preview(runes):
    z, pad = 8, 20
    out = Image.new("RGBA", (len(runes) * (S * z + pad) + pad, S * z + 70), hx("251a1e"))
    d = ImageDraw.Draw(out)
    for i, (rune, im) in enumerate(runes.items()):
        x0 = pad + i * (S * z + pad)
        out.alpha_composite(im.resize((S * z, S * z), Image.NEAREST), (x0, pad))
        out.alpha_composite(im, (x0, S * z + pad + 12))
        out.alpha_composite(im.resize((S * 2, S * 2), Image.NEAREST), (x0 + 24, S * z + pad + 6))
        d.text((x0 + 64, S * z + pad + 16), rune.removeprefix("Rune of "), fill=hx("f6ca9f"))
    return out


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--export", action="store_true", help="also write Assets/Runes/")
    args = parser.parse_args()
    runes = {rune: carve(stone(i * 7 + 3), rune) for i, rune in enumerate(GLYPHS)}
    os.makedirs(QA, exist_ok=True)
    preview(runes).save(os.path.join(QA, "runes.png"))
    if args.export:
        os.makedirs(OUT, exist_ok=True)
        for rune, im in runes.items():
            im.save(os.path.join(OUT, rune + ".png"))
    print(len(runes), "runes", "exported" if args.export else "previewed")


if __name__ == "__main__":
    main()
