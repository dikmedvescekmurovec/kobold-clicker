"""Clean an AI-generated "pixel art" picture (ChatGPT and the like) into true pixel art.

Its fake pixels drift in size and have soft edges, and it has thousands of blended shades. This puts it on one even
grid (the median of each cell's middle half), in `--colours` flat colours of its own (no dither), with every lone
pixel that three or more of its four neighbours outvote taken over by them. `--ink X0,Y0,X1,Y1` then turns the pure
darkest colour in that box of the cleaned 1x picture (the hero's own outline) into the fighters' ink, #131313. A
`--keep` box is left last as the grid found it, every shade and lone pixel.

Writes `<out>/<name>_1x.png` and `<name>.png` (x`--scale`, nearest). The method and what was turned down:
tools/DESIGN.md, "Cleaning AI pixel art (2026-12-16)".
"""
import argparse
from pathlib import Path

import numpy as np
from PIL import Image

INK = (0x13, 0x13, 0x13)
GLINT = 60


def measure(a):
    """The likeliest pitches across and down: lags where the picture's edges repeat best. A double of the true
    pitch can win (13 for 6.5), so read the smallest strong one."""
    for axis, name in ((1, "across"), (0, "down")):
        d = np.abs(np.diff(a.astype(float), axis=axis)).sum(axis=2).sum(axis=1 - axis)
        d -= d.mean()
        ac = np.correlate(d, d, "full")[len(d) - 1:]
        ac /= ac[0]
        best = sorted(range(3, 24), key=lambda p: -ac[p])[:4]
        print(name, ", ".join(f"{p} ({ac[p]:.2f})" for p in best))


def cells(a, pitch):
    h, w = a.shape[:2]
    cols, rows = round(w / pitch), round(h / pitch)
    xs, ys = np.linspace(0, w, cols + 1), np.linspace(0, h, rows + 1)
    out = np.zeros((rows, cols, 3), np.uint8)
    for j in range(rows):
        m = (ys[j + 1] - ys[j]) / 4
        y0, y1 = int(ys[j] + m), int(ys[j + 1] - m)
        for i in range(cols):
            n = (xs[i + 1] - xs[i]) / 4
            x0, x1 = int(xs[i] + n), int(xs[i + 1] - n)
            out[j, i] = np.median(a[y0:max(y1, y0 + 1), x0:max(x1, x0 + 1)].reshape(-1, 3), axis=0)
    return out


def despeckle(idx, light=None, passes=2):
    """`light`, each palette entry's lightness, spares a lone pixel brighter than all four neighbours by
    `GLINT`: a snowflake or a star one pixel wide reads as a speck too."""
    for _ in range(passes):
        p = np.pad(idx, 1, mode="edge")
        nb = np.stack([p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]])
        out = idx.copy()
        for y, x in zip(*np.nonzero((nb != idx).all(axis=0))):
            if light is not None and light[idx[y, x]] - light[nb[:, y, x]].max() > GLINT:
                continue
            v, c = np.unique(nb[:, y, x], return_counts=True)
            if c.max() >= 3:
                out[y, x] = v[c.argmax()]
        idx = out
    return idx


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("picture")
    ap.add_argument("--pitch", type=float, help="screen pixels per art pixel (fractions are fine); leave out to "
                    "print the likely ones and stop")
    ap.add_argument("--colours", type=int, default=32)
    ap.add_argument("--kmeans", type=int, default=0, help="k-means passes over the palette after it is picked: a "
                    "soft gradient (a curtain, a rug) gets its own middle shades rather than blotches of two")
    ap.add_argument("--scale", type=int, default=6, help="the upscaled copy's factor")
    ap.add_argument("--ink", help="X0,Y0,X1,Y1 on the cleaned 1x picture: its darkest colour becomes #131313")
    ap.add_argument("--keep", action="append", default=[], help="X0,Y0,X1,Y1 on the 1x picture left as the grid "
                    "found it, every shade and lone pixel (a face whose small marks are the drawing); may repeat")
    ap.add_argument("--snow", action="store_true", help="keep lone pixels far brighter than their neighbours "
                    "(falling snow, stars)")
    ap.add_argument("--out", default="build/repix")
    args = ap.parse_args()

    a = np.asarray(Image.open(args.picture).convert("RGB"))
    if args.pitch is None:
        measure(a)
        return
    small = Image.fromarray(cells(a, args.pitch))
    q = small.quantize(args.colours, method=Image.Quantize.MAXCOVERAGE, kmeans=args.kmeans,
                       dither=Image.Dither.NONE)
    pal = np.array(q.getpalette()[:args.colours * 3]).reshape(-1, 3)
    light = pal @ (0.299, 0.587, 0.114) if args.snow else None
    clean = Image.fromarray(despeckle(np.asarray(q), light), "P")
    clean.putpalette(q.getpalette())
    rgb = np.array(clean.convert("RGB"))
    if args.ink:
        x0, y0, x1, y1 = (int(v) for v in args.ink.split(","))
        box = rgb[y0:y1, x0:x1]
        # The darkest colour there: pure black off one picture, #000206 off the next.
        darkest = min({tuple(c) for c in box.reshape(-1, 3)}, key=lambda c: sum(map(int, c)))
        box[(box == darkest).all(axis=2)] = INK
    for box in args.keep:
        x0, y0, x1, y1 = (int(v) for v in box.split(","))
        rgb[y0:y1, x0:x1] = np.asarray(small)[y0:y1, x0:x1]
    out = Image.fromarray(rgb)
    folder = Path(args.out)
    folder.mkdir(parents=True, exist_ok=True)
    stem = Path(args.picture).stem
    out.save(folder / f"{stem}_1x.png")
    out.resize((out.width * args.scale, out.height * args.scale), Image.NEAREST).save(folder / f"{stem}.png")
    print(folder / f"{stem}.png", out.size)


if __name__ == "__main__":
    main()
