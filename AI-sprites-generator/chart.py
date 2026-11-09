"""The Delve chart's ground on square cells (2026-11-06): the hex map's own environment tiles, laid on a hidden
hex lattice so every region reads as the hex map did, cut into square cells with wobbling, dithered borders.

Nothing here is a new environment picture. A world pixel finds the hex of the lattice it falls in (the
lattice the tiles were drawn to tile on), and that hex's variant (`v1`-`v3`, now and then an accent that
never touches another); the environment comes from the square cell the pixel falls in, looked up a few
pixels off by a smooth noise and the Bayer matrix, so a border between two environments wanders and frays
instead of running along the cell edges. The engine does the same in a shader; this file is the previews.
The ice wall is
a straight band of `ice_wall` peaks, worked out in screen space so it is lit from the top-left either way
round. `qa.py chart <tag>` lays a sample chart out wide and upright, with the corridors, nodes and fog.
"""
import heapq
import math
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

from hexlib import C, H, PALETTE, ROW_OFFSET, STEP_X, STEP_Y, W, bayer, in_hex, light, ramp_pick, wrap
from ice_wall import BAND_HALF, ICE_RAMP, PEAK_STEP, _drift_slope, _shard, _shard_height
from terrain import ENV_ORDER, VARIANTS, can_border

CELL = 16          # a terrain cell, world pixels
SPAN = 3           # cells from one lattice point to the next
NODE = CELL * SPAN
ACCENT_CHANCE = 0.1
WOBBLE = 5.0       # how far, in pixels, a border wanders off the cell edge
WOBBLE_SCALE = 9.0
RGB = np.array([[int(h.lstrip("#")[i:i + 2], 16) for i in (0, 2, 4)] for _, h in PALETTE], dtype=np.uint8)
_MASK = np.array([[in_hex(x, y) for x in range(W)] for y in range(H)])
_BAYER = np.array([[bayer(x, y) for x in range(4)] for y in range(4)])


def _tiles():
    """Every environment tile as RGB, stacked: index ENV_ORDER.index(env) * len(VARIANTS) + variant."""
    out = []
    for env in ENV_ORDER:
        for v in VARIANTS:
            out.append(np.asarray(Image.open(f"../AI-sprites/environments/env_{env}_{v}.png").convert("RGB")))
    return np.stack(out)


def hex_of(x, y):
    """Lattice coords (i, j) and the tile pixel (lx, ly) of world pixels x, y (int arrays, any shape)."""
    j = y // STEP_Y
    ly = y - STEP_Y * j
    lx = (x - ROW_OFFSET * j) % STEP_X
    up = (ly >= H) | ~_MASK[np.minimum(ly, H - 1), lx]
    j = np.where(up, j - 1, j)
    ly = y - STEP_Y * j
    lx = (x - ROW_OFFSET * j) % STEP_X
    i = (x - ROW_OFFSET * j - lx) // STEP_X
    return i, j, lx, ly


def _roll(seed, i, j, salt):
    return random.Random(f"{seed}/{salt}/{i}/{j}").random()   # str seeds hash the same every run


def variant_at(seed, i, j):
    """v1-v3, or an accent where this hex rolls lowest of its six neighbours and under ACCENT_CHANCE."""
    roll = _roll(seed, i, j, "accent")
    near = [(i + 1, j), (i - 1, j), (i, j + 1), (i, j - 1), (i + 1, j - 1), (i - 1, j + 1)]
    pick = random.Random(f"{seed}/variant/{i}/{j}")
    if roll < ACCENT_CHANCE and all(_roll(seed, a, b, "accent") > roll for a, b in near):
        return VARIANTS.index(pick.choice([v for v in VARIANTS if v.startswith("accent")]))
    return pick.randrange(3)


def _hash2(x, y):
    return np.modf(np.sin(x * 127.1 + y * 311.7) * 43758.5453)[0] % 1.0


def _noise(px, py):
    """Gradient noise, about -0.7..0.7: the map's fog shader's, so the engine can share it."""
    ix, iy = np.floor(px), np.floor(py)
    fx, fy = px - ix, py - iy
    ux, uy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)

    def corner(cx, cy):
        a = _hash2(cx, cy) * 6.2831853
        return np.cos(a) * (px - cx) + np.sin(a) * (py - cy)
    top = corner(ix, iy) * (1 - ux) + corner(ix + 1, iy) * ux
    bot = corner(ix, iy + 1) * (1 - ux) + corner(ix + 1, iy + 1) * ux
    return top * (1 - uy) + bot * uy


BAND_PEAKS = 16    # the band repeats every BAND_PEAKS peaks along its length: the engine tiles it
BAND_PERIOD = int(BAND_PEAKS * PEAK_STEP)


def wall_band(sx, sy, along_x, at, seed=700):
    """The ice wall as a straight band in screen pixels (sx, sy int arrays): a crest of `ice_wall` peaks
    along the line x = at (along_x False) or y = at (True), shaded in screen space, so lit from the
    top-left whichever way the chart is turned. Returns palette indices, 0 where the band leaves the ground."""
    across = (sy if along_x else sx) - at + 0.5
    along = (sx if along_x else sy)
    lo, hi = int(along.min()) - 20, int(along.max()) + 20
    shards = []
    for k in range(math.floor(lo / PEAK_STEP), math.ceil(hi / PEAK_STEP) + 1):
        rng = random.Random(seed * 1000 + k % BAND_PEAKS)
        a, b = k * PEAK_STEP + PEAK_STEP / 2, at + rng.uniform(-2.0, 2.0)
        spot = (a, b) if along_x else (b, a)
        shards.append(_shard(*spot, BAND_HALF + rng.uniform(0.0, 3.0), 1.0 + 0.5 * rng.random(),
                             seed + k % BAND_PEAKS, False))
    turn = along * math.tau / BAND_PERIOD
    jitter = (np.sin(turn * 3) * 0.6 + np.sin(turn * 7 + 1.3) * 0.4) * 2.0

    def height(x, y, cross, jit):
        edge = max(0.0, 1.0 - abs(cross) / (BAND_HALF + jit))
        near = [s for s in shards if abs(s[0] - x) < 16 and abs(s[1] - y) < 16]
        return min(max([_shard_height(s, x, y) for s in near] or [0.0]), 3.0 * edge)

    out = np.zeros(sx.shape, dtype=int)
    for idx in zip(*np.nonzero(np.abs(across) < BAND_HALF + 8)):
        x, y = int(sx[idx]), int(sy[idx])
        cross, jit = across[idx], jitter[idx]
        h = height(x, y, cross, jit)
        if h > 0.04:
            def hh(ax, ay):
                c2 = (ay if along_x else ax) - at + 0.5
                return height(ax, ay, c2, jit)
            dx, dy = hh(x + 1, y) - hh(x - 1, y), hh(x, y + 1) - hh(x, y - 1)
            out[idx] = ramp_pick(0.58 + 1.6 * light(dx, dy), ICE_RAMP, x, y, band=0.0)
        elif abs(cross) < BAND_HALF + 2 + jit * 0.5 or (abs(cross) < BAND_HALF + 6 and bayer(x, y) < 0.35):
            out[idx] = C["snow"] if not any(height(x - k, y - k, cross - k, jit)
                                            > 0.06 * k + 0.1 for k in range(1, 4)) else C["ice_lt"]
    return out


# --------------------------------------------------------------------------- a sample chart, for the previews
DEPTH, HALF, WALL = 15, 9, 12
DIRS = [(1, 0), (-1, 0), (0, 1), (0, -1)]
STOP_CHANCE = 0.24     # of lattice points that get a node (none beside another)
SHORTCUT_REACH = 4     # lattice steps: two stops further apart never get a path of their own
DETOUR = 3.0           # a shortcut is laid only where the paths make the walk this many times longer


def _gap(a, b):
    return abs(a[0] - b[0]) + abs(a[1] - b[1])


class Sample:
    """A chart the way the mockups the user approved laid one out (2026-11-06): a web over about 70% of the
    lattice, extra links at 30%, three in four lattice points with two corridors or more skipped."""

    def __init__(self, seed=3):
        rng = random.Random(seed)
        self.rng = rng
        seeds = [(rng.uniform(-1, DEPTH * SPAN), rng.uniform(-HALF * SPAN, HALF * SPAN), rng.choice(ENV_ORDER))
                 for _ in range(26)]
        self.envs = {}
        for cd in range(-2, DEPTH * SPAN + 4):
            for cl in range(-HALF * SPAN - 4, HALF * SPAN + 5):
                env = min(seeds, key=lambda s: (s[0] - cd) ** 2 + (s[1] - cl) ** 2 * 1.3)[2]
                self.envs[(cd, cl)] = "grass" if abs(cd) + abs(cl) < 5 else env
        for k, env in list(self.envs.items()):   # a border the tiles cannot draw becomes dirt, which meets all
            if any(not can_border(env, self.envs.get((k[0] + a, k[1] + b), env)) for a, b in DIRS):
                self.envs[k] = "dirt"
        stops = {(0, 0)}
        for n in sorted(((d, l) for d in range(DEPTH) for l in range(-HALF, HALF + 1)), key=lambda _: rng.random()):
            if rng.random() < STOP_CHANCE and not any((n[0] + a, n[1] + b) in stops for a, b in DIRS):
                stops.add(n)
        self.edges = set()
        self.adj = {(0, 0): []}
        # nearest first: each stop joins the network by the route that lays the least new path
        todo = set(stops) - {(0, 0)}
        while todo:
            n = min(todo, key=lambda m: (min(abs(m[0] - p[0]) + abs(m[1] - p[1]) for p in self.adj), m))
            todo.discard(n)
            self._lay(self._route(n, set(self.adj), new=1.0, old=0.0))
        # then a shortcut only where the network makes two close stops walk far round
        for a_, b_ in sorted(((p, q) for p in stops for q in stops if p < q), key=lambda pq: _gap(*pq)):
            if _gap(a_, b_) <= SHORTCUT_REACH and self._steps(a_, b_) > DETOUR * _gap(a_, b_):
                self._lay(self._route(a_, {b_}, new=1.0, old=0.3))
        self.pts = set(self.adj)
        self.nodes = stops | {p for p in self.pts if p[0] == WALL}   # the wall stands wherever a path crosses it
        self.skipped = self.pts - self.nodes
        cands = sorted(self.nodes - {(0, 0)})
        rng.shuffle(cands)
        self.towns = [n for n in cands if 2 <= n[0] <= 3][:1] + [n for n in cands if 6 <= n[0] <= 10][:2]
        self.kinds = {n: tier for n, tier in zip(self.towns, ["small", "medium", "fortress"])}
        for n in cands:
            if n not in self.kinds and len(self.adj[n]) == 1 and n[0] > 1 and rng.random() < 0.5:
                self.kinds[n] = "chest"
        lair = next((n for n in cands if n not in self.kinds and 7 <= n[0] <= 10), None)
        if lair:
            self.kinds[lair] = "lair"
        for n in self.nodes:
            if n[0] == WALL:
                self.kinds[n] = "wall"
        self.charted = set(self.walk((0, 0), 40, WALL - 1))
        self.seen = set(self.charted)
        for n in self.charted & self.nodes:
            self.seen |= set(self.walk(n, 2, WALL))
        self.hero = max(self.charted & self.nodes, key=lambda n: n[0] - abs(n[1]) * 0.6)

    def _route(self, src, goals, new, old):
        """The cheapest lattice route from src to any of goals: a step on a laid path costs `old`, a new one
        `new`. Inside the sample's bounds, never behind the start."""
        cost, came, heap = {src: 0.0}, {src: None}, [(0.0, src)]
        while heap:
            c, n = heapq.heappop(heap)
            if n in goals:
                path = []
                while n is not None:
                    path.append(n)
                    n = came[n]
                return path
            if c > cost[n]:
                continue
            for a, b in DIRS:
                m = (n[0] + a, n[1] + b)
                if not (0 <= m[0] < DEPTH and -HALF <= m[1] <= HALF) or (n[0] == WALL and a == 0):
                    continue   # a path crosses the wall's column, never runs along it
                nc = c + (old if frozenset((n, m)) in self.edges else new) + self.rng.random() * 0.01
                if nc < cost.get(m, 1e9):
                    cost[m], came[m] = nc, n
                    heapq.heappush(heap, (nc, m))
        return [src]

    def _lay(self, path):
        for a, b in zip(path, path[1:]):
            self.edges.add(frozenset((a, b)))
            for p, q in ((a, b), (b, a)):
                self.adj.setdefault(p, [])
                if q not in self.adj[p]:
                    self.adj[p].append(q)
        self.adj.setdefault(path[0], [])

    def chains(self):
        """The paths as runs from stop to stop (a node, or where paths meet or end), each a list of lattice points."""
        ends = self.nodes | {p for p in self.pts if len(self.adj[p]) != 2}
        out, done = [], set()
        for a in sorted(ends):
            for b in self.adj[a]:
                if frozenset((a, b)) in done:
                    continue
                run, prev, cur = [a], a, b
                while True:
                    done.add(frozenset((prev, cur)))
                    run.append(cur)
                    if cur in ends:
                        break
                    prev, cur = cur, next(m for m in self.adj[cur] if m != prev)
                out.append(run)
        return out

    def _steps(self, a, b):
        """Lattice steps from a to b along laid paths."""
        dist, todo = {a: 0}, [a]
        for n in todo:
            if n == b:
                return dist[n]
            for m in self.adj[n]:
                if m not in dist:
                    dist[m] = dist[n] + 1
                    todo.append(m)
        return 1e9

    def env_at(self, cell):
        return self.envs.get(cell, "grass")

    def walk(self, src, limit, stop):
        """Node steps along corridors, a skipped point costing nothing, nothing past depth `stop`."""
        dist, heap = {src: 0}, [(0, src)]
        while heap:
            c, n = heapq.heappop(heap)
            if c > dist[n]:
                continue
            for m in self.adj[n]:
                nc = c + (0 if m in self.skipped else 1)
                if m[0] <= stop and nc <= limit and nc < dist.get(m, 1e9):
                    dist[m] = nc
                    heapq.heappush(heap, (nc, m))
        return dist


class Saved(Sample):
    """A chart `Scenes/Map/chart.gd` made, read from `Chart.to_dict`'s JSON: one environment a lattice point,
    charted as far as the first wall the way the sample is."""

    def __init__(self, path):
        import json
        data = json.load(open(path))
        self.rng = random.Random(1)
        legend, land = data["legend"], data["land"]
        self.envs = {}
        b = data["blocks"]
        for bx, by in zip(b[::2], b[1::2]):
            row = land[f"{bx},{by}"]
            k = 0
            for x in range(bx * 12, bx * 12 + 12):
                for y in range(by * 12, by * 12 + 12):
                    self.envs[(x, y)] = legend["0123456789abcdefghijklmnopqrstuvwxyz".index(row[k])]
                    k += 1
        p = data["paths"]
        self.edges = {frozenset(((p[i], p[i + 1]), (p[i + 2], p[i + 3]))) for i in range(0, len(p), 4)}
        self.adj = {}
        for e in self.edges:
            a, b_ = tuple(e)
            self.adj.setdefault(a, []).append(b_)
            self.adj.setdefault(b_, []).append(a)
        self.pts = set(self.adj)
        s_ = data["stops"]
        stops = {(s_[i], s_[i + 1]) for i in range(0, len(s_), 2)}
        self.nodes = stops | {q for q in self.pts if q[0] > 0 and q[0] % data["wall_step"] == 0}
        self.skipped = self.pts - self.nodes
        t = data["towns"]
        tiers = ["small", "medium", "fortress"]
        self.kinds = {(t[i], t[i + 1]): tiers[t[i + 2]] for i in range(0, len(t), 3)}
        self.towns = sorted(self.kinds, key=lambda n: (n[0], abs(n[1])))
        for n in self.nodes:
            if n[0] == WALL:
                self.kinds[n] = "wall"
        self.charted = set(self.walk((0, 0), 40, WALL - 1))
        self.seen = set(self.charted)
        for n in self.charted & self.nodes:
            self.seen |= set(self.walk(n, 2, WALL))
        self.hero = max(self.charted & self.nodes, key=lambda n: n[0] - abs(n[1]) * 0.6)

    def env_at(self, cell):
        return self.envs.get((cell[0] // SPAN, cell[1] // SPAN), "grass")


# --------------------------------------------------------------------------- the preview: one view of the chart
FOG = np.array([[0.302, 0.290, 0.361], [0.357, 0.345, 0.420], [0.416, 0.404, 0.478], [0.478, 0.467, 0.537]]) * 255


def _cloud(px, py):
    n = _noise(px, py) * 0.55
    px, py = (0.8 * px - 0.6 * py) * 2.1 + 5.3, (0.6 * px + 0.8 * py) * 2.1 + 5.3
    n += _noise(px, py) * 0.3
    px, py = (0.8 * px - 0.6 * py) * 2.1 + 9.1, (0.6 * px + 0.8 * py) * 2.1 + 9.1
    return n + _noise(px, py) * 0.15


def _fog(sx, sy):
    n = _cloud(sx / 750, sy / 300) * 0.65 + _cloud(sx / 375 + 17, sy / 150 + 17) * 0.35
    return FOG[np.clip(np.floor(n * 9 + 1.5 + _BAYER[sy % 4, sx % 4] - 0.5), 0, 3).astype(int)]


def view(chart, tall, zoom, width, height, centre):
    """One window's view: `tall` turns depth to run up the screen (sprites stay upright)."""
    ww, wh = width // zoom, height // zoom
    cd, cl = centre[0] * NODE + NODE // 2, centre[1] * NODE + NODE // 2
    sy, sx = np.mgrid[0:wh, 0:ww]
    # world pixels (depth, lateral) under each screen pixel
    if tall:
        wd, wl = cd + (wh // 2 - sy), cl + (sx - ww // 2)
    else:
        wd, wl = cd + (sx - ww // 2), cl + (sy - wh // 2)

    def to_screen(d, l):
        return ((l - cl) + ww // 2, wh // 2 - (d - cd)) if tall else ((d - cd) + ww // 2, (l - cl) + wh // 2)

    def node_px(n):
        return to_screen(n[0] * NODE + NODE // 2, n[1] * NODE + NODE // 2)
    out = _ground_world(chart, tall, wd, wl, sx, sy)
    past = wd > (WALL * NODE + NODE // 2) + BAND_HALF
    snow = np.vectorize(lambda x, y: _drift_slope(x + 0.5, y + 0.5) * 0.75)(sx, sy)
    out[past] = np.where(((snow > 1.0) | ((snow > 0.55) & (_BAYER[sy % 4, sx % 4] < 0.5)))[past][:, None],
                         RGB[C["ice_lt"]], RGB[C["snow"]])
    line = to_screen(WALL * NODE + NODE // 2, 0)
    band = wall_band(sx, sy, along_x=tall, at=line[1] if tall else line[0])
    out[band > 0] = RGB[band[band > 0]]
    # what is lit: charted corridors and nodes in full, seen ones under grey, the rest the fog
    lit, dim = Image.new("L", (ww, wh), 0), Image.new("L", (ww, wh), 0)
    ld, dd = ImageDraw.Draw(lit), ImageDraw.Draw(dim)
    runs = [(run, _curve(chart, run, node_px)) for run in chart.chains()]
    for run, curve in runs:
        if run[0] in chart.charted and run[-1] in chart.charted:
            ld.line(curve, fill=255, width=44, joint="curve")
        elif run[0] in chart.seen and run[-1] in chart.seen:
            dd.line(curve, fill=255, width=40, joint="curve")
    for n in chart.seen & chart.nodes:
        x, y = node_px(n)
        (ld if n in chart.charted else dd).ellipse([x - 26, y - 26, x + 26, y + 26], fill=255)
    lit = np.asarray(lit.filter(ImageFilter.GaussianBlur(7)), dtype=float) / 255
    dim = np.maximum(np.asarray(dim.filter(ImageFilter.GaussianBlur(7)), dtype=float) / 255, lit)
    b = _BAYER[sy % 4, sx % 4] - 0.5
    grey = out * 0.55 + np.array([120, 118, 140]) * 0.45
    shown = np.where((lit * 1.4 - 0.2 > b + 0.5)[..., None], out, grey)
    img = Image.fromarray(np.where((dim * 1.4 - 0.2 > b + 0.5)[..., None], shown, _fog(sx, sy)).astype(np.uint8))
    img = img.convert("RGBA")
    _corridors(chart, img, node_px, runs)
    return img.resize((ww * zoom, wh * zoom), Image.NEAREST)


def _ground_world(chart, tall, wd, wl, sx, sy):
    """The ground under each screen pixel: the environment from the world cell, the hex lattice and the
    wobble in screen pixels, so a picture is never turned on its side."""
    tiles = _tiles()
    dither = _BAYER[sy % 4, sx % 4] - 0.5
    ox = _noise(sx / WOBBLE_SCALE, sy / WOBBLE_SCALE) * WOBBLE * 1.4 + dither * 2
    oy = _noise(sx / WOBBLE_SCALE + 31.7, sy / WOBBLE_SCALE + 7.3) * WOBBLE * 1.4 + dither * 2
    # the wobble is a screen offset; turned back into the world's axes for the cell lookup
    od, ol = (-oy, ox) if tall else (ox, oy)
    cd_ = np.floor((wd + od) / CELL).astype(int)
    cl_ = np.floor((wl + ol) / CELL).astype(int)
    cache = {}
    envs = np.vectorize(lambda a, b: cache.setdefault((a, b), ENV_ORDER.index(chart.env_at((a, b)))))(cd_, cl_)
    i, j, lx, ly = hex_of(sx + 4000, sy + 4000)
    pairs = {}
    variant = np.vectorize(lambda a, b: pairs.setdefault((a, b), variant_at(1, a, b)))(i, j)
    return tiles[envs * len(VARIANTS) + variant, ly, lx].copy()


PATH = (248, 224, 160, 255)       # a Super Mario World map's path: cream, a dark outline, a shade along its foot
PATH_SHADE = (214, 176, 112, 255)
PATH_INK = (58, 37, 33, 255)
PATH_HALF = 4
TOWN_CLEAR = 2      # pixels the paths stop short of a settlement, round the circle its buildings fill


def _curve(chart, run, node_px, bend=7.0):
    """A run's lattice points in pixels, the middle ones nudged by a seeded few pixels and the whole cut round
    (Chaikin, three times) so a path flows instead of turning on the lattice. The ends stay put: a stop is
    where every run that meets there begins."""
    pts = []
    for k, p in enumerate(run):
        x, y = node_px(p)
        if 0 < k < len(run) - 1:
            r = random.Random(f"bend/{p}")
            x, y = x + r.uniform(-bend, bend), y + r.uniform(-bend, bend)
        if k:   # a wobbled midpoint each step, across the step, so even a straight run meanders
            (px, py), r = pts[-1], random.Random(f"mid/{run[k - 1]}/{p}")
            dx, dy = x - px, y - py
            off = r.uniform(-1, 1) * bend / max(math.hypot(dx, dy), 1)
            pts.append(((px + x) / 2 - dy * off, (py + y) / 2 + dx * off))
        pts.append((x, y))
    for _ in range(3):
        cut = [pts[0]]
        for (ax, ay), (bx, by) in zip(pts, pts[1:]):
            cut += [(ax * .75 + bx * .25, ay * .75 + by * .25), (ax * .25 + bx * .75, ay * .25 + by * .75)]
        pts = cut[:1] + cut[2:-1] + [pts[-1]] if len(cut) > 3 else cut + [pts[-1]]
    return pts


def _dots(curve, step=7.0):
    """Points every `step` pixels along a curve: an uncharted path is drawn as a row of them."""
    out, carry = [], 0.0
    for (ax, ay), (bx, by) in zip(curve, curve[1:]):
        seg = math.hypot(bx - ax, by - ay)
        t = carry
        while t < seg:
            out.append((ax + (bx - ax) * t / seg, ay + (by - ay) * t / seg))
            t += step
        carry = t - seg
    return out


def _town_circle(chart, n, node_px):
    """The circle a settlement's buildings fill, TOWN_CLEAR wider: centre and radius in screen pixels."""
    x, y = node_px(n)
    cell = (n[0] * SPAN + 1, n[1] * SPAN + 1)
    left, top, right, bottom = Image.open(f"../Assets/Towns/town_{chart.env_at(cell)}_{chart.kinds[n]}.png").getbbox()
    cx, cy = x - 42 + (left + right) / 2, y - 56 + (top + bottom) / 2
    return cx, cy, max(right - left, bottom - top) / 2 + TOWN_CLEAR


def _corridors(chart, img, node_px, runs):
    final = img
    img = Image.new("RGBA", final.size, (0, 0, 0, 0))   # the paths alone, cut round the settlements below
    draw = ImageDraw.Draw(img, "RGBA")
    solid = [c for run, c in runs if run[0] in chart.charted and run[-1] in chart.charted]
    dotted = [c for run, c in runs if c not in solid and run[0] in chart.seen and run[-1] in chart.seen]
    for curve in solid:
        draw.line(curve, fill=PATH_INK, width=PATH_HALF * 2 + 3, joint="curve")
        for x, y in (curve[0], curve[-1]):
            draw.ellipse([x - PATH_HALF - 1, y - PATH_HALF - 1, x + PATH_HALF + 1, y + PATH_HALF + 1], fill=PATH_INK)
    for curve in solid:
        draw.line([(x, y + 1) for x, y in curve], fill=PATH_SHADE, width=PATH_HALF * 2, joint="curve")
        draw.line(curve, fill=PATH, width=PATH_HALF * 2 - 2, joint="curve")
    for curve in dotted:
        for x, y in _dots(curve):
            draw.ellipse([x - 2, y - 2, x + 2, y + 2], fill=PATH_INK)
            draw.rectangle([x - 1, y - 1, x, y], fill=PATH)
    cut = ImageDraw.Draw(img)   # no blending: writes clear pixels
    for n in chart.nodes & chart.seen:
        if chart.kinds.get(n) in ("small", "medium", "fortress"):
            cx, cy, r = _town_circle(chart, n, node_px)
            cut.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(0, 0, 0, 0))
    final.alpha_composite(img)
    img, draw = final, ImageDraw.Draw(final, "RGBA")
    chest = Image.open("../Assets/Chests/Chests.png").convert("RGBA").crop((8, 4, 40, 30))
    for n in sorted(chart.nodes & chart.seen):
        x, y = node_px(n)
        kind, lit = chart.kinds.get(n), n in chart.charted
        if kind in ("small", "medium", "fortress"):
            cell = (n[0] * SPAN + 1, n[1] * SPAN + 1)
            town = Image.open(f"../Assets/Towns/town_{chart.env_at(cell)}_{kind}.png").convert("RGBA")
            img.alpha_composite(town, (int(x - 42), int(y - 56)))
            continue
        # a stop as a Mario map's level dot: yellow once charted, red while not, the wall's blue
        fill = (248, 200, 48, 255) if lit else (216, 48, 40, 255)
        if kind == "wall":
            fill = (120, 184, 240, 255)
        if kind == "lair":
            fill = (120, 24, 32, 255)
        r = 6 if kind == "lair" else 5
        draw.ellipse([x - r - 1, y - r + 1, x + r + 1, y + r + 2], fill=(20, 16, 30, 120))
        draw.ellipse([x - r - 1, y - r - 1, x + r + 1, y + r], fill=PATH_INK)
        draw.ellipse([x - r, y - r, x + r, y + r - 1], fill=fill)
        draw.rectangle([x - 2, y - 3, x - 1, y - 2], fill=(255, 255, 255, 200))
        if kind == "chest":
            img.alpha_composite(chest, (int(x - 16), int(y - 22)))
        if kind == "lair":
            draw.line([x - 3, y - 3, x + 3, y + 3], fill=(244, 238, 220, 255), width=2)
            draw.line([x - 3, y + 3, x + 3, y - 3], fill=(244, 238, 220, 255), width=2)
    hx, hy = node_px(chart.hero)
    badge = Image.open("../Assets/Characters/kobold/badge.png").convert("RGBA")
    img.alpha_composite(badge, (int(hx - 17), int(hy - 30)))


def preview(tag, only=None, saved=None):
    """qa/chart_<view>_<tag>.png: the sample chart (or `saved`, a chart the engine wrote) wide at zoom 3 and
    1, upright on a phone at 5 and 2, the first wall, and the start village."""
    chart = Saved(saved) if saved else Sample()
    hero = chart.hero
    shots = {"wide": (False, 3, 1152, 648, (hero[0] - 2, hero[1])),
             "wide_far": (False, 1, 1152, 648, (10, 0)),
             "tall": (True, 5, 1080, 2340, (hero[0] - 2, hero[1])),
             "tall_far": (True, 2, 1080, 2340, (7, 0)),
             "wall": (False, 3, 1152, 648, (WALL - 1, hero[1])),
             "wall_tall": (True, 5, 1080, 2340, (WALL - 2, hero[1])),
             "town": (False, 3, 1152, 648, chart.towns[0])}
    for name, args in shots.items():
        if only and name not in only:
            continue
        view(chart, *args).save(f"qa/chart_{name}_{tag}.png")
        print(f"  wrote qa/chart_{name}_{tag}.png")


def band_preview(tag):
    """qa/chart_band_<tag>.png: the wall's band unfogged over grass, as it runs wide (down) and upright (across)."""
    shots = []
    for along_x, (w, h) in ((False, (96, 160)), (True, (160, 96))):
        sy, sx = np.mgrid[0:h, 0:w]
        i, j, lx, ly = hex_of(sx + 4000, sy + 4000)
        out = _tiles()[ENV_ORDER.index("grass") * len(VARIANTS), ly, lx].copy()
        band = wall_band(sx, sy, along_x, (h if along_x else w) // 2)
        out[band > 0] = RGB[band[band > 0]]
        shots.append(Image.fromarray(out).resize((w * 4, h * 4), Image.NEAREST))
    sheet = Image.new("RGB", (shots[0].width + shots[1].width + 16, max(s.height for s in shots)), (40, 40, 48))
    sheet.paste(shots[0], (0, 0))
    sheet.paste(shots[1], (shots[0].width + 16, 0))
    sheet.save(f"qa/chart_band_{tag}.png")
    print(f"  wrote qa/chart_band_{tag}.png")


# --------------------------------------------------------------------------- what the engine loads (Assets/Chart/)
STOP_COLOURS = {"charted": (248, 200, 48), "seen": (216, 48, 40), "wall": (120, 184, 240), "lair": (120, 24, 32)}
WASTE_W, WASTE_H = 336, 192   # ice_wall's PERIOD_X x PERIOD_Y: the drifts' waves fit it, so it tiles


def _band_image(along_x):
    """The wall's band, BAND_PERIOD long and 48 across, centred on its line; tiles along its length."""
    across = 48
    w, h = (BAND_PERIOD, across) if along_x else (across, BAND_PERIOD)
    sy, sx = np.mgrid[0:h, 0:w]
    band = wall_band(sx, sy, along_x, across // 2)
    rgba = np.zeros((h, w, 4), dtype=np.uint8)
    rgba[band > 0, :3] = RGB[band[band > 0]]
    rgba[band > 0, 3] = 255
    return Image.fromarray(rgba)


def _waste_image():
    sy, sx = np.mgrid[0:WASTE_H, 0:WASTE_W]
    snow = np.vectorize(lambda x, y: _drift_slope(x + 0.5, y + 0.5) * 0.75)(sx, sy)
    lit = (snow > 1.0) | ((snow > 0.55) & (_BAYER[sy % 4, sx % 4] < 0.5))
    return Image.fromarray(np.where(lit[..., None], RGB[C["ice_lt"]], RGB[C["snow"]]).astype(np.uint8))


BARREN = 192   # square and periodic in both axes, so it tiles


def _barren_image():
    """The dead land past the strip's edges: cracked grey ground, its plates parted by dark fissures, a few
    pale stones. Periodic noise and a wrapped Voronoi, so it tiles every BARREN px both ways."""
    rng = np.random.default_rng(1607)
    sy, sx = np.mgrid[0:BARREN, 0:BARREN].astype(float)
    t = 2 * np.pi / BARREN
    tone = np.zeros_like(sx)
    for f in range(1, 6):
        a, b, ph = rng.integers(-f, f + 1), rng.integers(-f, f + 1), rng.uniform(0, 2 * np.pi)
        tone += np.sin((a * sx + b * sy) * t + ph) / f
    tone = (tone - tone.min()) / (tone.max() - tone.min())
    pts = rng.uniform(0, BARREN, (11, 2))
    d = np.full((2,) + sx.shape, 1e9)
    for px, py in pts:
        for ox in (-BARREN, 0, BARREN):
            for oy in (-BARREN, 0, BARREN):
                dist = np.hypot(sx - px - ox, sy - py - oy)
                d[1] = np.minimum(d[1], np.maximum(d[0], dist))
                d[0] = np.minimum(d[0], dist)
    edge = d[1] - d[0]
    dither = _BAYER[sy.astype(int) % 4, sx.astype(int) % 4]
    out = np.where((tone + dither * 0.3 > 0.6)[..., None], RGB[C["stone"]], RGB[C["slate"]])
    out = np.where((edge < 2.6)[..., None] & (edge >= 1.0)[..., None], RGB[C["slate_dk"]], out)
    out = np.where((edge < 1.0)[..., None], RGB[C["ink"]], out)
    for _ in range(40):
        x, y = rng.integers(0, BARREN, 2)
        if edge[y, x] > 6:
            out[y, x:x + 2] = RGB[C["stone_lt"]]
            out[(y + 1) % BARREN, x:x + 2] = RGB[C["slate_dk"]]
    return Image.fromarray(out.astype(np.uint8))


def _stop_image(fill, r=5):
    """A stop's dot as the previews draw it: a shadow, the ink, the colour, a glint. 15 px, centred."""
    img = Image.new("RGBA", (15, 15), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    x = y = 7
    draw.ellipse([x - r - 1, y - r + 1, x + r + 1, y + r + 2], fill=(20, 16, 30, 120))
    draw.ellipse([x - r - 1, y - r - 1, x + r + 1, y + r], fill=PATH_INK)
    draw.ellipse([x - r, y - r, x + r, y + r - 1], fill=fill + (255,))
    draw.rectangle([x - 2, y - 3, x - 1, y - 2], fill=(255, 255, 255, 200))
    return img


def build(out="../Assets/Chart"):
    """Writes the chart's pictures into Assets/Chart/ and reads each back."""
    import os
    os.makedirs(out, exist_ok=True)
    pictures = {"band_down.png": _band_image(False), "band_across.png": _band_image(True), "waste.png": _waste_image(),
                "barren.png": _barren_image()}
    for name, fill in STOP_COLOURS.items():
        pictures[f"stop_{name}.png"] = _stop_image(fill, 6 if name == "lair" else 5)
    for name, img in pictures.items():
        path = os.path.join(out, name)
        img.save(path)
        back = Image.open(path).convert(img.mode)
        assert back.tobytes() == img.tobytes(), path
        print(f"  wrote {path} {img.size}")
