"""The dungeon's art, cut from Admurin's packs: the cave creatures, Gollux and the cave's layers.

The creature pack draws each animation as a grid of 64 px cells, four across; EnemyRoster wants one
row, so every grid is laid out end to end and its empty trailing cells dropped. Gollux is already
in strips, but all but his idle leave an empty 128 px cell either side of him for effects he never
uses, so only the painted cells are kept. Every creature frame is then given the hero's outline
(`INK`, one pixel round the outside, `outlined`): Admurin draws without one, and a bat with no edge
vanished into the dark cave beside the outlined hero. The cave's layers are whole pictures, copied as they are:
1 to 7, numbered from the front. The pack's 0 is all seven put together, a preview, and is left behind.
Under the nearest goes `under/1.png`, the floor a fight held upright shows below the picture
(`CombatScene._underfoot`): the pack's own front rocks stacked in rows (`floor`), the user's pick
2026-12-10 over boulders and rubble drawn from nothing, neither of which read as this pack.

No arguments writes the preview `tools/qa/cave_dungeon.png` only -- a common, an elite and the boss
standing in the cave at the fight's own proportions -- and prints each creature's frame and crop
for `EnemyRoster`. `--export` writes `Assets/Enemies/<name>/<animation>.png` and
`Assets/Area/cave/<n>.png` with `under/1.png`. Run the Godot import after it.
"""
import argparse
import shutil
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
PACK = ROOT / "Assets/Potential/Admurin Free"
GALORE = PACK / "Enemy_Galore_I"
GOLLUX = ROOT / "Assets/Bosses/Bosses_Gollux/Gollux"
CAVE = PACK / "Parallax_Backgrounds_Cave"
ENEMIES_OUT = ROOT / "Assets/Enemies"
CAVE_OUT = ROOT / "Assets/Area/cave"
PREVIEW = ROOT / "tools/qa/cave_dungeon.png"
CELL = 64
NEAREST, FARTHEST = 1, 7
GROUND = 0.915  # CombatScene.CAVE_GROUND: where the fighters' feet are, down the view
INK = (19, 19, 19, 255)  # the hero's own outline (Assets/Player), and the bought packs' near-black

# name -> (source folder, {animation: grid file}). An animation the pack does not draw is left out.
GRIDS = {
    "Rat": ("Rat", {"idle": "Rat_Idle", "walk": "Rat_Run", "attack": "Rat_Attack",
                    "hurt": "Rat_Hit", "death": "Rat_Death"}),
    # The bat and the skull never land: their flight is how they stand still.
    "Bat": ("Bat", {"idle": "Bat_Fly", "walk": "Bat_Fly", "attack": "Bat_Attack",
                    "hurt": "Bat_Hit", "death": "Bat_Death"}),
    "Pebble": ("Pebble", {"idle": "Pebble_Idle", "walk": "Pebble_Run", "hurt": "Pebble_Hit",
                          "death": "Pebble_Death"}),
    "Spiked Slime": ("Slime", {"idle": "Slime_Spiked_Idle", "walk": "Slime_Spiked_Run",
                               "attack": "Slime_Spiked_Ability", "hurt": "Slime_Spiked_Hit",
                               "death": "Slime_Spiked_Death"}),
    "Crab": ("Crab", {"idle": "Crab_Idle", "walk": "Crab_Run", "attack": "Crab_AttackA",
                      "hurt": "Crab_Hit", "death": "Crab_Death"}),
    "Skull": ("Skull", {"idle": "Bones_SingleSkull_Idle", "walk": "Bones_SingleSkull_Fly",
                        "hurt": "Bones_SingleSkull_Hit", "death": "Bones_SingleSkull_Death"}),
    "Golem": ("Golem/No Armor", {"idle": "Golem_IdleA", "walk": "Golem_Run",
                                 "attack": "Golem_AttackA", "hurt": "Golem_HitA",
                                 "death": "Golem_DeathA"}),
    # It has no death of its own: its armour coming off is the nearest thing the pack draws.
    "Armored Golem": ("Golem/Armored", {"idle": "Golem_Armor_Idle", "walk": "Golem_Armor_Run",
                                        "attack": "Golem_Armor_AttackA", "hurt": "Golem_Armor_Hit",
                                        "death": "Golem_Armor_ArmorBreak"}),
}
STRIPS = {"Gollux": {"idle": "gollux_idle", "walk": "gollux_move", "attack": "gollux_attack_A",
                     "hurt": "gollux_hit"}}


def strip_of(grid: Image.Image) -> Image.Image:
    """A grid's cells in reading order as one row, without the empty ones the grid ends on."""
    cells = [grid.crop((x, y, x + CELL, y + CELL))
             for y in range(0, grid.height, CELL) for x in range(0, grid.width, CELL)]
    while cells and cells[-1].getbbox() is None:
        cells.pop()
    strip = Image.new("RGBA", (CELL * len(cells), CELL))
    for i, cell in enumerate(cells):
        strip.paste(cell, (i * CELL, 0))
    return strip


def painted(strip: Image.Image, side: int) -> Image.Image:
    """A strip without the cells nothing is drawn in."""
    cells = [strip.crop((x, 0, x + side, side)) for x in range(0, strip.width, side)]
    cells = [cell for cell in cells if cell.getbbox()]
    kept = Image.new("RGBA", (side * len(cells), side))
    for i, cell in enumerate(cells):
        kept.paste(cell, (i * side, 0))
    return kept


def outlined(strip: Image.Image, side: int) -> Image.Image:
    """`strip` with INK on every clear pixel that touches the art on one of its four sides, frame by
    frame, so no frame's ring spills into the next. Where the art runs to its cell's edge (Gollux and
    the Skull stand on the bottom row; a burst or two is clipped by the pack) the ring stops there."""
    out = strip.copy()
    src, px = strip.load(), out.load()
    for left in range(0, strip.width, side):
        for y in range(strip.height):
            for x in range(left, left + side):
                if src[x, y][3]:
                    continue
                if any(left <= nx < left + side and 0 <= ny < strip.height and src[nx, ny][3]
                       for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1))):
                    px[x, y] = INK
    return out


def creatures() -> dict:
    """name -> {animation: strip}, every creature of the dungeon, outlined."""
    found = {}
    for name, (folder, files) in GRIDS.items():
        found[name] = {anim: outlined(strip_of(Image.open(GALORE / folder / (file + ".png")).convert("RGBA")), CELL)
                       for anim, file in files.items()}
    for name, files in STRIPS.items():
        found[name] = {anim: outlined(painted(Image.open(GOLLUX / (file + ".png")).convert("RGBA"), 128), 128)
                       for anim, file in files.items()}
    return found


def bounds_of(strips: dict, frame: int) -> tuple:
    """The part of a frame the creature uses across every animation: EnemyRoster's `bounds`."""
    boxes = [strip.crop((x, 0, x + frame, strip.height)).getbbox()
             for strip in strips.values() for x in range(0, strip.width, frame)]
    boxes = [box for box in boxes if box]
    left, top = min(b[0] for b in boxes), min(b[1] for b in boxes)
    return left, top, max(b[2] for b in boxes) - left, max(b[3] for b in boxes) - top


def lay(view: Image.Image, layers) -> None:
    """Draws those layers of the cave over `view`, at the whole-number scale that covers it."""
    scale = -(-view.height // 216)
    for n in layers:
        layer = Image.open(CAVE / f"{n}.png").convert("RGBA")
        layer = layer.resize((layer.width * scale, layer.height * scale), Image.NEAREST)
        for x in range(0, view.width, layer.width):
            view.alpha_composite(layer, (x, view.height - layer.height))


def stand(view: Image.Image, sprite: Image.Image, tall: float, x: float, mirror: bool) -> None:
    """Stands `sprite` on the fight's ground line, `tall` pixels high, as CombatActor does."""
    sprite = sprite.crop(sprite.getbbox())
    if mirror:
        sprite = sprite.transpose(Image.FLIP_LEFT_RIGHT)
    factor = tall / sprite.height
    sprite = sprite.resize((round(sprite.width * factor), round(tall)), Image.NEAREST)
    view.alpha_composite(sprite, (round(x - sprite.width / 2), round(view.height * GROUND - sprite.height)))


def preview(found: dict) -> None:
    width, height = 1152, 648
    actor = height * 0.33  # CombatScene.ACTOR_HEIGHT, and SIZE_HEIGHT under it
    hero = Image.open(ROOT / "Assets/Player/idle.png").convert("RGBA").crop((0, 0, 148, 96))
    sheet = Image.new("RGBA", (width, height * 3))
    for row, (name, share) in enumerate([("Rat", 0.45), ("Armored Golem", 1.0 * 1.15), ("Gollux", 1.25)]):
        # The fighters stand behind the nearest rock, as the fight draws them.
        view = Image.new("RGBA", (width, height))
        lay(view, range(FARTHEST, NEAREST, -1))
        stand(view, hero, actor, width * 0.24, False)
        frame = 128 if name in STRIPS else CELL
        stand(view, found[name]["idle"].crop((0, 0, frame, frame)), actor * share, width * 0.72,
              True)
        lay(view, [NEAREST])
        sheet.paste(view, (0, row * height))
    PREVIEW.parent.mkdir(exist_ok=True)
    sheet.save(PREVIEW)
    print("wrote", PREVIEW.relative_to(ROOT))


## The floor's rows (`floor`): how deep `under/1.png` is -- an upright fight shows about 48 under the
## picture, as under a backdrop (`sideview.UNDER`) -- and the band of the nearest layer stacked into it.
FLOOR_ROWS = 64
FLOOR_BAND = (165, 216)
## Each row's foot in the floor and how many steps of `FLOOR_RAMP` darker it is: the nearer, the darker.
FLOOR_STACK = ((20, 0), (36, 1), (52, 1), (70, 2))
FLOOR_SEED = 2
## The pack's cave colours from black up, which a row is stepped down.
FLOOR_RAMP = ((0, 0, 0), (16, 14, 19), (23, 20, 28), (31, 27, 41), (40, 38, 56), (56, 60, 77))


def floor() -> Image.Image:
    """The floor under the nearest layer: its own rocks (`FLOOR_BAND`) stacked in `FLOOR_STACK`'s rows,
    each slid round and every other flipped by a seeded draw, the nearer a tone darker, black under
    each row's foot. Opaque, and as wide as the layer, so it repeats round as the layer does."""
    import random
    rng = random.Random(FLOOR_SEED)
    layer = np.asarray(Image.open(CAVE / f"{NEAREST}.png").convert("RGBA"))
    band = layer[FLOOR_BAND[0]:FLOOR_BAND[1]]
    width = layer.shape[1]
    ramp = np.array(FLOOR_RAMP)
    out = np.zeros((FLOOR_ROWS, width, 3), np.uint8)
    for foot, steps in FLOOR_STACK:
        piece = np.roll(band, rng.randrange(width), axis=1)
        if rng.random() < 0.5:
            piece = piece[:, ::-1]
        near = ((piece[..., None, :3].astype(int) - ramp) ** 2).sum(-1).argmin(-1)
        rgb = ramp[np.maximum(0, near - steps)].astype(np.uint8)
        top = foot - piece.shape[0]
        lo, hi = max(0, top), min(FLOOR_ROWS, foot)
        shown = piece[lo - top:hi - top, :, 3] > 0
        out[lo:hi][shown] = rgb[lo - top:hi - top][shown]
        out[foot:] = 0
    return Image.fromarray(out, "RGB")


def export(found: dict) -> None:
    for name, strips in found.items():
        out = ENEMIES_OUT / name
        out.mkdir(parents=True, exist_ok=True)
        for anim, strip in strips.items():
            strip.save(out / f"{anim}.png")
    CAVE_OUT.mkdir(parents=True, exist_ok=True)
    for n in range(NEAREST, FARTHEST + 1):
        shutil.copyfile(CAVE / f"{n}.png", CAVE_OUT / f"{n}.png")
    (CAVE_OUT / "under").mkdir(exist_ok=True)
    floor().save(CAVE_OUT / "under" / f"{NEAREST}.png")
    print("exported", len(found), "creatures and", FARTHEST - NEAREST + 1, "layers")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--export", action="store_true", help="also write Assets/Enemies/<name>/ and Assets/Area/cave/")
    args = parser.parse_args()
    all_of_them = creatures()
    for who, its in all_of_them.items():
        side = 128 if who in STRIPS else CELL
        print(f'"{who}": frame ({side}, {side}), bounds {bounds_of(its, side)}, '
              + ", ".join(f"{anim} {strip.width // side}" for anim, strip in its.items()))
    preview(all_of_them)
    if args.export:
        export(all_of_them)
