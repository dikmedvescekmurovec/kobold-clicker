"""The fortuneteller's two drawn spell symbols, Hunt (a skull in a gunsight's ring) and Dissolve (an orb falling
apart to dust), picked by the user from mockups on 2026-12-09 (tools/qa/fortune_new_spell_options.png and
fortune_orb_options_4.png: "3, Skull in sights" and "J11 smaller, 2 px down").

Each is drawn on a 32 px canvas in the badge's own pixels, so `ui_kit._badge` lays it on her frame unmoved: the orb
sits 2 px below where centring would put it, and its dust stops above the frame's bottom bevel (row 29). The colours
are her crown's (`Assets/Potential/Fortune/relic.png`). `ui_kit.py` imports `symbols()` and writes the icons; run
alone this writes the preview `tools/qa/fortune_marks.png` only. Plain Python and Pillow, no Godot.

The pixels are the approved ones: the seeds and the order every random number is drawn in are part of the look.
"""
import argparse
import math
import os
import random

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
QA = os.path.join(ROOT, "tools", "qa")
S = 32


def hx(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


INK = hx("3e233d")
RAMP = [hx(h) for h in ("572d5e", "7c477c", "9f7395", "c9a0c4", "e3b9da", "fbe6f5")]  # dark to light
HOLE = hx("2a1530")

SKULL = """
....######....
..##########..
.############.
##############
##############
##############
##..####..####
##...##...####
##...##...####
.############.
..##########..
...#.#..#.#...
...########...
"""
SKULL_EYES = [(2, 6), (3, 6), (2, 7), (3, 7), (4, 7), (2, 8), (3, 8), (4, 8),
              (8, 6), (9, 6), (8, 7), (9, 7), (10, 7), (8, 8), (9, 8), (10, 8)]


def _mask(draw):
    m = Image.new("L", (S, S), 0)
    draw(ImageDraw.Draw(m))
    return m


def _rows(text, at):
    lines = text.strip("\n").split("\n")

    def draw(d):
        for y, line in enumerate(lines):
            for x, ch in enumerate(line):
                if ch == "#":
                    d.point((at[0] + x, at[1] + y), 255)
    return draw


def _shade(img, m, lift=0.0):
    """Fills mask `m`: lit top-left, a step darker along its bottom-right edge, ringed in INK where it meets clear."""
    px, mp = img.load(), m.load()
    inside = {(x, y) for y in range(S) for x in range(S) if mp[x, y] > 127}
    xs, ys = [p[0] for p in inside], [p[1] for p in inside]
    cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
    span = max(max(xs) - min(xs), max(ys) - min(ys), 1)
    for (x, y) in inside:
        t = 0.55 + lift - 0.55 * ((x - cx) + (y - cy)) / span
        if (x + 1, y) not in inside or (x, y + 1) not in inside:
            t -= 0.3
        if (x - 1, y) not in inside or (x, y - 1) not in inside:
            t += 0.18
        px[x, y] = RAMP[max(0, min(len(RAMP) - 1, round(t * (len(RAMP) - 1))))]
    for (x, y) in inside:
        for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= q[0] < S and 0 <= q[1] < S and q not in inside and px[q][3] == 0:
                px[q] = INK


def _sphere(img, cx, cy, r):
    """A round orb lit from the top-left, ringed in INK, with a three-pixel gleam."""
    px = img.load()
    lx, ly, lz = -0.55, -0.65, 0.5
    n = math.sqrt(lx * lx + ly * ly + lz * lz)
    lx, ly, lz = lx / n, ly / n, lz / n
    inside = set()
    for y in range(S):
        for x in range(S):
            dx, dy = (x + 0.5 - cx) / r, (y + 0.5 - cy) / r
            if dx * dx + dy * dy <= 1.0:
                inside.add((x, y))
                v = max(0.0, dx * lx + dy * ly + math.sqrt(1 - dx * dx - dy * dy) * lz)
                px[x, y] = RAMP[max(0, min(len(RAMP) - 2, int(v * (len(RAMP) - 1))))]
    for (x, y) in inside:
        for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= q[0] < S and 0 <= q[1] < S and q not in inside and px[q][3] == 0:
                px[q] = INK
    gx, gy = int(cx - r * 0.45), int(cy - r * 0.45)
    for p in ((gx, gy), (gx + 1, gy), (gx, gy + 1)):
        px[p] = RAMP[-1]


def hunt():
    img = Image.new("RGBA", (S, S))
    ox, oy = 9, 10
    _shade(img, _mask(_rows(SKULL, (ox, oy))), lift=0.15)
    for x, y in SKULL_EYES + [(6, 9), (7, 9)]:
        img.putpixel((ox + x, oy + y), HOLE)
    # The ring and its four ticks, which run out to the canvas's edge and so onto the frame's bevel.
    _shade(img, _mask(lambda d: (d.ellipse((2, 2, 29, 29), fill=255), d.ellipse((5, 5, 26, 26), fill=0),
                                 [d.rectangle(r, fill=255) for r in ((14, 0, 17, 6), (14, 25, 17, 31),
                                                                     (0, 14, 6, 17), (25, 14, 31, 17))])), lift=0.3)
    return img


def dissolve():
    img, rng = Image.new("RGBA", (S, S)), random.Random(12)
    _sphere(img, 16, 14, 8.5)
    px = img.load()
    # Its foot eaten away, likelier lower down, and the bitten edge inked like the rest of the outline.
    for y in range(S):
        for x in range(S):
            if px[x, y][3] and not (y < 16 or rng.random() > (y - 15) / 7.5):
                px[x, y] = (0, 0, 0, 0)
    edge = [(x, y) for y in range(S) for x in range(S) if px[x, y][3] and any(
        not (0 <= q[0] < S and 0 <= q[1] < S) or not px[q][3]
        for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)))]
    for p in edge:
        px[p] = INK
    _dust(px, rng, 7, (8, 23), (22, 27), 2, lambda x, y: 1.0 - (y - 22) / 10 - abs(x - 16) / 14)
    _dust(px, rng, 6, (7, 25), (23, 28), 1, lambda x, y: 1.0 - abs(x - 16) / 14)
    return img


def _dust(px, rng, n, xs, ys, size, weight):
    placed = 0
    while placed < n:
        x, y = rng.randint(*xs), rng.randint(*ys)
        if rng.random() > weight(x, y):
            continue
        for ax in range(size):
            for ay in range(size):
                if 0 <= x + ax < S and 0 <= y + ay < S:
                    px[x + ax, y + ay] = RAMP[rng.randint(2, 4)]
        placed += 1


def symbols():
    """reading -> its symbol, 32 px in the badge's own pixels."""
    return {"hunt": hunt(), "dissolve": dissolve()}


def main():
    argparse.ArgumentParser(description=__doc__.split("\n\n")[0]).parse_args()
    marks = symbols()
    sheet = Image.new("RGBA", (len(marks) * 40 + 8, 40), (0xE5, 0xD6, 0xA1, 0xFF))
    for i, image in enumerate(marks.values()):
        sheet.alpha_composite(image, (8 + i * 40, 4))
    out = os.path.join(QA, "fortune_marks.png")
    sheet.resize((sheet.width * 4, sheet.height * 4), Image.NEAREST).save(out)
    print("wrote", out)


if __name__ == "__main__":
    main()
