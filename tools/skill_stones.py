"""The skill-node stones: the user's three pixellab stones (strength red, dexterity green, intelligence blue,
`Assets/Potential/Stones/<attr>.png`) with a Roman numeral I to IX carved into each face and a small peak jutting
from each side of it for each of its connectors (none to three), and the tree's small nodes: each stone at 16 px
with no numeral or peak, and the user's fourth, grey stone (`base.png`) as the tree's root.

Plain Python and Pillow, no Godot. With no arguments it writes the previews `tools/qa/skill_stones.png` (every
carved stone at 6x on cream, then each with one to three peaks a side) and `tools/qa/skill_nodes.png` (the small
ones and the root at 6x) only; `--export` also writes `Assets/Skills/Stones/<attr>_<tier>_<connectors>.png`,
`Assets/Skills/Stones/<attr>_small.png` and `base_small.png` (an empty slot), and `Assets/Skills/root.png`. Run the
Godot import after it.

A numeral is a groove in the stone's own dark colours, deepest on the wall that faces away from the light, with a
broken lit lip on its lower and right side, where light from the top left would catch the far wall of a cut.
"""
import argparse
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "Assets", "Potential", "Stones")
OUT = os.path.join(ROOT, "Assets", "Skills", "Stones")
QA = os.path.join(ROOT, "tools", "qa")
ATTRS = ["str", "dex", "int"]
LEVELS = 9
# The grey stone, of no attribute: the root, whole, and an empty slot, small.
BASE = "base"
# The tree's node, a side: half the carved stone's 32.
SMALL = 16
# A bag stone's canvas: the stone in its middle, `SIDE_ROOM` either side for its peaks; `ItemSlot` centres it in its
# square. The peaks went from under the stone to its sides on 2026-12-11 (the user's ask).
SIDE_ROOM = 3
WIDE = 32 + 2 * SIDE_ROOM
MOST_CONNECTORS = 3
# One peak (the user's pick of mock 2, "lit, splayed", 2026-12-09): `o` the stone's outline, `l` its light, `m` its
# middle and `d` its dark: rows outward from the stone, its first lit at the top as the stone is.
PEAK = ["olmdo", ".omo.", "..o.."]
# Where the peaks jut, by count, as rows of their middles, the same on both sides (the user's, 2026-12-11): the
# side's middle, then above and below it.
PEAK_ROWS = {1: [15], 2: [10, 21], 3: [9, 15, 22]}

# Letters as a stonecutter cuts them, 9 rows tall: thick and thin strokes (a V's and an X's left-hand stroke heavy,
# the other a hairline), flared serifs, and no two I's alike -- serifs flared to either side, one cut narrow
# halfway, one short and missing its top serif. Each stroke stays straight: an I stepped sideways read as a Z.
LETTERS = {
    "I1": """
###
.##
.##
.##
..#
.##
.##
.##
###
""",
    "I2": """
###
##.
##.
##.
##.
##.
##.
##.
###
""",
    "I3": """
...
.##
.##
.##
.##
.##
.##
.##
###
""",
    "V": """
###..##
.##...#
.##..#.
..##.#.
..##.#.
..###..
...##..
...##..
...#...
""",
    "X": """
###...##
.##..#..
..##.#..
..###...
...##...
...##...
..#.##..
.#..##..
##...###
""",
}
# Which I goes where, so the I's of one numeral differ.
ROMAN = [["I1"], ["I1", "I2"], ["I1", "I3", "I2"], ["I2", "V"], ["V"], ["V", "I1"], ["V", "I1", "I3"],
         ["V", "I1", "I3", "I2"], ["I1", "X"]]


def rows(text):
    return text.strip().splitlines()


def glyph(letters):
    cells, x0 = set(), 0
    for name in letters:
        r = rows(LETTERS[name])
        cells |= {(x + x0, y) for y, line in enumerate(r) for x, c in enumerate(line) if c == "#"}
        x0 += len(r[0]) + 1
    return cells, x0 - 1, 9


def lightness(px):
    return 0.299 * px[0] + 0.587 * px[1] + 0.114 * px[2]


def carve(stone, letters):
    im = stone.copy()
    w, h = im.size
    cx, cy = (w - 1) / 2, (h - 1) / 2
    # The whole stone's ramp, its outer ring (the outline) left out: a flat face alone has no contrast to carve with.
    body = [im.getpixel((x, y)) for y in range(h) for x in range(w)
            if (x - cx) ** 2 + (y - cy) ** 2 <= 13 ** 2 and im.getpixel((x, y))[3]]
    body.sort(key=lightness)
    deep, dark = body[len(body) * DEEP // 100], body[len(body) * DARK // 100]
    light = body[-len(body) * LIGHT // 100]
    cells, gw, gh = glyph(letters)
    ox, oy = round(cx - (gw - 1) / 2), round(cy - (gh - 1) / 2)
    for x, y in cells:
        for lx, ly in ((x + 1, y), (x, y + 1)):
            # The lit lip breaks off here and there, as a worn edge does.
            if (lx, ly) not in cells and (lx * 5 + ly * 3) % 7:
                im.putpixel((ox + lx, oy + ly), light)
    for x, y in cells:
        # The wall a cut turns to the light-less top left is the deepest; the rest of the groove a step lighter.
        shadowed = (x - 1, y) not in cells or (x, y - 1) not in cells
        im.putpixel((ox + x, oy + y), deep if shadowed else dark)
    return im


def peaks(stone, count):
    """`stone` on a `WIDE` canvas with `count` peaks jutting from its sides. Each is bridged out from the stone's own
    edge at its rows, and one off the side's middle leans away from it a pixel a two columns, splayed like roots."""
    body = sorted((c for c in stone.get_flattened_data() if c[3] == 255), key=lightness)
    inks = {"o": body[0], "d": body[len(body) * DARK // 100], "m": body[len(body) // 2],
            "l": body[len(body) * 90 // 100]}
    im = Image.new("RGBA", (WIDE, stone.height))
    im.alpha_composite(stone, (SIDE_ROOM, 0))
    w = len(PEAK[0])
    for side, cy in [(side, cy) for side in (-1, 1) for cy in PEAK_ROWS.get(count, [])]:
        y0 = cy - w // 2
        lean = 0 if abs(cy - (stone.height - 1) / 2) < 2 else (1 if cy > stone.height / 2 else -1)
        edge = {y: (max if side > 0 else min)(x for x in range(stone.width) if stone.getpixel((x, y))[3])
                for y in range(y0, y0 + w)}
        x0 = (max if side > 0 else min)(edge.values()) + side
        for i, y in enumerate(range(y0, y0 + w)):
            for x in range(edge[y] + side, x0, side):
                im.putpixel((SIDE_ROOM + x, y), inks["o" if i in (0, w - 1) else PEAK[0][i]])
        for r, line in enumerate(PEAK):
            for i, ch in enumerate(line):
                if ch != ".":
                    im.putpixel((SIDE_ROOM + x0 + side * r, y0 + i + lean * ((r + 1) // 2)), inks[ch])
    return im


def small(stone):
    """`stone` at `SMALL` px: a box filter's average of each square, put back onto the stone's own colours, and its
    outer ring the stone's darkest, so the outline stays one unbroken pixel as the big one's is."""
    palette = sorted({c for c in stone.get_flattened_data() if c[3] == 255}, key=lightness)
    boxed = stone.resize((SMALL, SMALL), Image.BOX)
    out = Image.new("RGBA", (SMALL, SMALL))
    c = SMALL / 2
    for y in range(SMALL):
        for x in range(SMALL):
            d = ((x + 0.5 - c) ** 2 + (y + 0.5 - c) ** 2) ** 0.5
            if d > c:
                continue
            px = boxed.getpixel((x, y))
            out.putpixel((x, y), palette[0] if d > c - 1 else
                         min(palette, key=lambda p: sum((a - b) ** 2 for a, b in zip(p[:3], px[:3]))))
    return out


def nodes_preview(stones, base):
    """The root and the small nodes, each beside its stone, at 6x on cream."""
    scale, pad = 6, 8
    row = [base] + [stones[a] for a in ATTRS]
    sheet = Image.new("RGBA", (pad + len(row) * (32 + SMALL + 2 * pad), 32 + 2 * pad), (246, 202, 159, 255))
    x = pad
    for big in row:
        sheet.alpha_composite(big, (x, pad))
        sheet.alpha_composite(small(big), (x + 32 + pad // 2, pad + (32 - SMALL) // 2))
        x += 32 + SMALL + 2 * pad
    return sheet.resize((sheet.width * scale, sheet.height * scale), Image.NEAREST)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--export", action="store_true",
            help="also write Assets/Skills/Stones/ and Assets/Skills/root.png")
    args = parser.parse_args()
    stones = {a: Image.open(os.path.join(SRC, a + ".png")).convert("RGBA") for a in ATTRS}
    base = Image.open(os.path.join(SRC, BASE + ".png")).convert("RGBA")
    scale, pad = 6, 8
    cell, tall = WIDE * scale + pad, 32 * scale + pad
    rows = [(a, None) for a in ATTRS] + [(ATTRS[c % 3], c) for c in range(1, MOST_CONNECTORS + 1)]
    sheet = Image.new("RGBA", (pad + LEVELS * cell, pad + len(rows) * tall), (246, 202, 159, 255))
    for r, (a, count) in enumerate(rows):
        for n in range(LEVELS):
            stone = carve(stones[a], ROMAN[n])
            stone = peaks(stone, count) if count else stone
            big = stone.resize((stone.width * scale, stone.height * scale), Image.NEAREST)
            sheet.alpha_composite(big, (pad + n * cell, pad + r * tall))
    os.makedirs(QA, exist_ok=True)
    sheet.save(os.path.join(QA, "skill_stones.png"))
    nodes_preview(stones, base).save(os.path.join(QA, "skill_nodes.png"))
    if args.export:
        os.makedirs(OUT, exist_ok=True)
        for a in ATTRS:
            for n in range(LEVELS):
                stone = carve(stones[a], ROMAN[n])
                for count in range(MOST_CONNECTORS + 1):
                    peaks(stone, count).save(os.path.join(OUT, f"{a}_{n + 1}_{count}.png"))
            small(stones[a]).save(os.path.join(OUT, f"{a}_small.png"))
        small(base).save(os.path.join(OUT, f"{BASE}_small.png"))
        base.save(os.path.join(os.path.dirname(OUT), "root.png"))


# The groove's shadowed wall, the rest of it, and the lip: percentiles of the stone's lightness, from each end.
DEEP, DARK, LIGHT = 3, 14, 4

if __name__ == "__main__":
    main()
