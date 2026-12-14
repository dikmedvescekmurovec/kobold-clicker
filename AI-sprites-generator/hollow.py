"""The cave of the chase comic: vault behind vault, every one black against the red light where Gollux went (the user's
pick of eight, 2026-12-14). `vaults()` is the page, `vaults(tall=True)` the same for a window held upright.

All of it is in `TONES`, seven steps of the revenge page's reds, and a level is a place on them: 0 black, 6 pink.
"""
import numpy as np
from PIL import Image, ImageDraw

import sideview as sv

SS = 4
PAGE, TALL = (384, 216), (288, 624)
TONES = np.array([sv.rgb(c) for c in ("0e071b", "1c121c", "571c27", "891e2b", "c42430", "ea323c", "f5555d")])
DICE = np.random.default_rng(77).random((64, 64, 5))
LAMP = np.array((-0.55, -0.83))  # what little light there is this side, over the reader's left shoulder
grow = sv.grow


def canvas(w, h):
    """Sets the picture's size for everything below."""
    global W, H, YY, XX, BY, FORM
    W, H = w, h
    YY, XX = np.mgrid[0:h, 0:w]
    BY = np.tile(sv.BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w]
    FORM = [sv.noise2(90 + i, w, h, 62) for i in range(3)]  # the big shapes of a wall


def poly(points):
    img = Image.new("L", (W * SS, H * SS), 0)
    ImageDraw.Draw(img).polygon([(x * SS, y * SS) for x, y in points], fill=255)
    return np.array(img.resize((W, H), Image.BOX)) > 120


def moved(m, dx, dy):
    out = np.zeros_like(m)
    out[max(0, dy): H + min(0, dy), max(0, dx): W + min(0, dx)] = \
        m[max(0, -dy): H + min(0, -dy), max(0, -dx): W + min(0, -dx)]
    return out


def tone(a, m, level, soft=0.5):
    """`level` (0 black, 6 pink) as the reds' steps, dithered across `soft` of each."""
    a[m] = TONES[np.clip(np.floor(level + (BY - .5) * soft + .5), 0, 6).astype(int)][m]


def crag(a, m, u, v, level, seed):
    """Cut rock over `m`: facets one unit across in the coordinates (u, v), each tilted its own way to the lamp, lit
    along the edge it turns to it and cracked along the other."""
    iu, iv = np.floor(u).astype(int), np.floor(v).astype(int)
    best = np.full(u.shape, 1e9)
    lean, cell = np.zeros(u.shape), np.zeros(u.shape, int)
    for di in (-1, 0, 1):
        for dj in (-1, 0, 1):
            d = DICE[(iu + di + seed * 7) % 64, (iv + dj + seed * 13) % 64]
            far = (u - iu - di - .1 - .8 * d[..., 0]) ** 2 + (v - iv - dj - .1 - .8 * d[..., 1]) ** 2
            near = far < best
            best = np.where(near, far, best)
            th = d[..., 2] * 2 * np.pi
            lean = np.where(near, (np.cos(th) * LAMP[0] + np.sin(th) * LAMP[1]) * (.45 + .55 * d[..., 3]), lean)
            cell = np.where(near, (iu + di) * 997 + iv + dj, cell)
    _, flat = np.unique(cell, return_inverse=True)
    flat = flat.reshape(cell.shape)
    count = np.maximum(np.bincount(flat[m], minlength=flat.max() + 1), 1)

    def mean(v):
        return (np.bincount(flat[m], v[m], minlength=flat.max() + 1) / count)[flat]

    # Neighbours turn together with the wall's big shapes, and only a little each their own way.
    lean = .5 * lean + 1.9 * mean(FORM[(seed * 37) % 3] - .5)
    level = .75 * mean(level) + .25 * level
    lev = level + lean
    dx, dy = int(np.sign(LAMP[0])), int(np.sign(LAMP[1]))
    up, left = np.roll(cell, -dy, 0) != cell, np.roll(cell, -dx, 1) != cell
    down, right = np.roll(cell, dy, 0) != cell, np.roll(cell, dx, 1) != cell
    lev = lev + np.where((up | left) & (lean > .12), .9, 0) - np.where((down | right) & (lean <= .12), .6, 0)
    tone(a, m, lev)


def wall(a, m, size, level, seed):
    """`crag` face on, its facets `size` across."""
    crag(a, m, XX / size + 20, YY / (size * 1.5) + 20, level, seed)


def ground(a, m, eye, mid, level, least):
    """`crag` laid flat: slabs running to the horizon at row `eye`; `least` keeps the far ones from going to grit."""
    z = np.hypot(np.maximum(YY - eye, 0), least)
    crag(a, m, (XX - mid) / z * 3.25 + 30, 10 * least / z + 20, level, 20)


def jag(points, rough, seed, step):
    """A line broken into short rock-hewn lengths."""
    r = np.random.default_rng(seed)
    out = []
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        long = np.hypot(x1 - x0, y1 - y0)
        n = max(1, int(round(long / step)))
        nx, ny = -(y1 - y0) / max(long, 1), (x1 - x0) / max(long, 1)
        for i in range(n):
            t = (i + (r.uniform(-.3, .3) if i else 0)) / n
            q = r.uniform(-rough, rough)
            out.append((x0 + (x1 - x0) * t + nx * q, y0 + (y1 - y0) * t + ny * q))
    return out + [points[-1]]


def gate(cx, top, foot, half, seed, rough, step):
    """A cave mouth's outline: a ragged vault on walls that splay to a flat floor."""
    r = np.random.default_rng(seed)
    h = foot - top
    side = [(1.12, 1), (1.0, .8), (1.04, .55), (.84, .3), (.5, .09), (.16, 0)]
    left = [(cx - half * (x + r.uniform(-.07, .07)), top + h * y) for x, y in side]
    right = [(cx + half * (x + r.uniform(-.07, .07)), top + h * y) for x, y in side[::-1]]
    return jag([*left, *right, left[0]], rough, seed, step)


def rim(a, m, lit, way=None):
    """Light on the edge of a shape, all of it or the side turned `way`."""
    edge = m & grow(~m) & (XX > 0) & (XX < W - 1) & (YY > 0) & (YY < H - 1)
    if way is not None:
        edge &= ~moved(m, -way[0], -way[1])
    a[edge] = TONES[lit]


def spike(a, cx, base, tip, w, seed, tone_at, edge):
    """A stalactite, stepped down its length: a flat shape with the light behind it on its edge."""
    r = np.random.default_rng(seed)
    n = max(4, int(abs(tip - base) / 22))
    left, right = [], []
    for i in range(n):
        y = base + (tip - base) * i / n
        half = w / 2 * (1 - i / n) ** .85
        k = r.uniform(.86, 1.08)
        left += [(cx - half * k, y), (cx - half * k * .93, y + (tip - base) / n * r.uniform(.6, .85))]
        right += [(cx + half * r.uniform(.86, 1.08), y), (cx + half * .9, y + (tip - base) / n * r.uniform(.5, .85))]
        r.uniform()
    m = poly([*left, (cx, tip), *right[::-1]])
    a[m] = TONES[tone_at]
    rim(a, m, edge)


def boulder(a, cx, cy, w, h, seed, level=.9):
    """A block on the ground: flat planes round a corner, each as lit as it is turned to the lamp."""
    r = np.random.default_rng(seed)
    n = 8
    th = 2 * np.pi * (np.arange(n) + r.uniform(-.28, .28, n)) / n
    pts = [(cx + w / 2 * np.cos(t) * q, cy + h / 2 * max(-1, min(.72, np.sin(t))) * q)
           for t, q in zip(th, r.uniform(.88, 1.08, n))]
    m = poly(pts)
    a[grow(grow(m)) & ~m] = TONES[0]
    top = [(cx + (x - cx) * .5 - w * .04, cy + (y - cy) * .42 - h * .12) for x, y in pts]
    a[m] = TONES[max(0, int(level - 1))]
    for i in range(n):
        p, q, s, t = pts[i], pts[(i + 1) % n], top[(i + 1) % n], top[i]
        mx, my = (p[0] + q[0]) / 2 - cx, ((p[1] + q[1]) / 2 - cy) * w / h
        d = np.hypot(mx, my) or 1
        tone(a, poly([p, q, s, t]) & m, np.full((H, W), level + 1.5 * (mx * LAMP[0] + my * LAMP[1]) / d), 0)
    tone(a, poly(top) & m, np.full((H, W), level + .75), 0)
    a[m & ~moved(m, 1, 1) & (YY < cy)] = TONES[min(6, int(level + 2))]
    return m


def vaults(tall=False):
    """The way he went. The farthest vault first: each its middle, top, foot and half its width, and the teeth in it
    (where, how wide, how long). Upright, the light stands in the middle 180x330, the least a window shows of it."""
    canvas(*(TALL if tall else PAGE))
    a = np.zeros((H, W, 3), np.uint8)
    if tall:
        doors = ((176, 290, 384, 30, ()), (158, 250, 408, 50, ((146, 12, 30), (178, 9, 20))),
                 (136, 200, 444, 74, ((108, 16, 40), (150, 20, 62), (178, 14, 30))),
                 (152, 130, 496, 100, ((104, 26, 70), (140, 18, 40), (200, 30, 96))),
                 (144, 50, 566, 128, ((66, 34, 60), (112, 30, 106), (180, 24, 60), (226, 36, 110))))
        blocks = ((30, 592, 112, 110, 3), (96, 610, 46, 36, 14), (264, 604, 92, 80, 4))
        light, eye, mid, least, rise, cut = (176, 345), 345, 150, 34, 34, 8
    else:
        doors = ((226, 76, 132, 24, ()), (210, 58, 142, 46, ((192, 9, 16), (226, 7, 12))),
                 (182, 40, 155, 76, ((136, 13, 22), (170, 16, 34), (208, 11, 18), (228, 12, 28))),
                 (198, 20, 174, 116, ((118, 18, 34), (158, 14, 22), (236, 20, 44), (274, 15, 24))),
                 (190, 2, 200, 164, ((74, 24, 44), (112, 17, 24), (204, 18, 22), (270, 22, 40), (314, 26, 56))))
        blocks = ((28, 194, 92, 74, 3), (88, 206, 38, 26, 14), (352, 200, 82, 60, 4))
        light, eye, mid, least, rise, cut = (226, 108), 108, 208, 24, 20, 6
    d = np.hypot(XX - light[0], (YY - light[1]) / 1.3) * 30 / doors[0][3]
    tone(a, np.ones((H, W), bool), np.interp(d, (0, 14, 26, 44), (5.6, 5, 4.2, 3.2)), .9)
    run = (H - doors[0][2]) / 240
    for i, (cx, top, foot, half, teeth) in enumerate(doors):
        near = i / (len(doors) - 1)
        opening = poly(gate(cx, top, foot, half, 60 + i, 1.5 + .8 * i, 8 + 3 * i))
        m = ~opening
        climb = rise * np.clip((np.abs(XX - cx) / half - .55) / .9, 0, 1) ** 2
        sill = m & (YY > foot - cut - climb + 2 * np.sin(XX / (4 + 2 * i)))
        hung = m & ~sill
        for k, (x, w, long) in enumerate(teeth):  # rooted in the vault, which is drawn over their tops
            base = min(int(np.argmax(opening[:, q])) for q in range(int(x - w / 2), int(x + w / 2) + 1)) - 4
            spike(a, x, base, base + 10 + long, w, 7 * i + k, max(0, 2 - i), (5, 4, 4, 3, 3)[i])
        away = np.hypot(XX - cx, (YY - (top + foot) / 2) / (1.5 if tall else .8))
        beam = np.exp(-((XX - cx) / (half * .6)) ** 2)
        shine = np.interp((YY - doors[0][2]) / run, (0, 56, 116, 196, 240), (4.2, 3.6, 2.9, 2.0, 1.4)) * beam - .1
        ground(a, sill, eye, mid, shine, least)
        lit = 2.4 - 2.0 * near - (away - half) / 60 + (0 if tall else .7 * (1 - near))
        wall(a, hung, (12 + 8 * i) * (1 if tall else .8), lit, 11 + i)
        a[hung & grow(opening)] = TONES[(5, 5, 4, 4, 3)[i]]
    for cx, cy, w, h, seed in blocks:
        rim(a, boulder(a, cx, cy, w, h, seed), 4, (1, -1) if cx < W / 2 else (-1, -1))
    return a
