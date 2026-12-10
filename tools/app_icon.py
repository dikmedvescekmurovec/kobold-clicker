"""The game's icon (the user's pick, 2026-11-09): the kobold's head before three loot beams on dusk, gold, lilac
and orange, and the game's hand cursor tilted 25 degrees as it taps. Python with Pillow, no Godot.

Without --export it writes only the preview, tools/qa/app_icon.png; --export writes icon.png at the project's root,
which project.godot's config/icon names (the window's icon and the web build's favicon and touch icon).
"""
import argparse
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
INK = (28, 18, 28, 255)
DUSK = (41, 29, 61, 255)
WHITE = (255, 255, 255)
# The beams' colours and their hot steps, as loot_beam.gd draws them.
GOLD, GOLD_HOT = (255, 200, 37), (255, 235, 87)
LILAC, LILAC_HOT = (147, 56, 143), (202, 82, 201)
ORANGE, ORANGE_HOT = (255, 80, 0), (255, 162, 20)
# Centre x, half width, colours, how far down the dither reaches (1 = 16 rows), on the 64 px grid.
BEAMS = [(14, 4, GOLD, GOLD_HOT, 0.8), (50, 4, ORANGE, ORANGE_HOT, 0.8), (32, 7, LILAC, LILAC_HOT, 1.0)]
SPARKS = [(8, 10), (57, 8)]
# Centred and nudged left so the snout clears a phone's mask (the user, 2026-12-10); the bust sits on the foot.
HEAD_AT = (3, 12)
# The hand's corner on the 64 px grid. It is turned at 2x, the icon's own pixel size: turned at 16 px it
# turned to mush.
HAND_AT = (40, 38)
TILT = 25
# Written at 256: Godot shrinks the icon to the web's touch icon (180) and favicon, and shrinking blurs less.
OUT_SIZE = 256


def beam(img, cx, half, colour, hot, fade):
    """A white core, its hot step, its colour at the edges, dithered away over the top and its outer column
    checkered, as the game's pixel beam is."""
    for y in range(64):
        for x in range(cx - half, cx + half + 1):
            edge = abs(x - cx)
            if y < 16 * fade and (x + y) % 2:
                continue
            if y < 6 and (x % 2 or y % 2):
                continue
            if edge == half and (x + y) % 2:
                continue
            img.putpixel((x, y), (WHITE if edge == 0 else hot if edge <= half // 2 else colour) + (255,))


def draw() -> Image.Image:
    img = Image.new("RGBA", (64, 64), DUSK)
    for b in BEAMS:
        beam(img, *b)
    for x, y in SPARKS:
        for dx, dy in [(0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)]:
            img.putpixel((x + dx, y + dy), WHITE + (255,))
    # The bust: the frame's tail loop, which rises beside it at the bottom left, wiped.
    kobold = Image.open(ROOT / "Assets/NPC/player.png").convert("RGBA").crop((0, 0, 52, 52))
    for x in range(14):
        for y in range(26, 52):
            kobold.putpixel((x, y), (0, 0, 0, 0))
    img.paste(kobold, HEAD_AT, kobold)

    big = img.resize((128, 128), Image.NEAREST)
    # Cursors.HAND's tile, its black outline in the icon's ink.
    hand = Image.open(ROOT / "Assets/Cursor/Tiles/tile_0137.png").convert("RGBA")
    px = hand.load()
    for y in range(hand.height):
        for x in range(hand.width):
            if px[x, y] == (0, 0, 0, 255):
                px[x, y] = INK
    hand = hand.resize((32, 32), Image.NEAREST).rotate(TILT, Image.NEAREST, expand=True)
    hx, hy = HAND_AT[0] * 2, HAND_AT[1] * 2
    big.paste(hand, (hx, hy), hand)
    # Three ticks fanned round the fingertip (the hand's topmost pixel): the tap.
    ty, tx = next((y, x) for y in range(hand.height) for x in range(hand.width) if hand.getpixel((x, y))[3])
    tx, ty = hx + tx, hy + ty
    d = ImageDraw.Draw(big)
    for (x0, y0), (x1, y1) in [((-8, 0), (-12, 0)), ((-6, -6), (-9, -9)), ((0, -8), (0, -12))]:
        d.line([(tx + x0, ty + y0), (tx + x1, ty + y1)], fill=WHITE + (255,), width=2)

    mask = Image.new("L", (128, 128), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, 127, 127), 22, fill=255)
    out = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
    out.paste(big, (0, 0), mask)
    ImageDraw.Draw(out).rounded_rectangle((0, 0, 127, 127), 22, outline=INK, width=4)
    return out.resize((OUT_SIZE, OUT_SIZE), Image.NEAREST)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--export", action="store_true", help="write icon.png at the project's root")
    args = parser.parse_args()
    icon = draw()
    path = ROOT / ("icon.png" if args.export else "tools/qa/app_icon.png")
    path.parent.mkdir(parents=True, exist_ok=True)
    icon.save(path)
    print("wrote", path)


if __name__ == "__main__":
    main()
