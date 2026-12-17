"""Cut the game's 9-slice UI sprites out of the Craftpix "2D Pixel UI" pack.

The pack ships finished panels and buttons, not a slice kit, so this is the file that says which
rectangle of which sheet is which sprite and where its nine-slice margins fall. Every margin here
was measured off the pixels, not guessed: a StyleBoxTexture tiles the edge and centre cells, so a
margin is only correct if the rows and columns it leaves in the centre are uniform. `check()` holds
that -- it re-reads each sprite and fails on a single row or column that is not.

Both panels are the pack's own art, cut whole. The one thing that is not is the button: the pack has
one colour and three states, so the danger and disabled faces are palette swaps of it, the way
slimes.py recolours the blue slime -- the ramp is mapped by hue and saturation with the lightness of
each step kept, so a red button is the green button's shading in another key.

Run from the project folder:  python tools/ui_kit.py
Writes Assets/UI/ (the sheet, the loose sprites and ui_sheet.json) and tools/qa/ui_kit_tiling.png.
"""

import argparse
import colorsys
import io
import json
import math
import os
import sys
import zipfile

from PIL import Image, ImageDraw

SRC = "Assets/Potential/2D Pixel UI/PNG"
POTENTIAL = "Assets/Potential"
OUT = "Assets/UI"
GEAR_OUT = "Assets/Gear"
ORB_OUT = "Assets/Orbs"
QA = "tools/qa"
SHEET = "ui_sheet.png"

# name -> (sheet, x, y, w, h, (left, top, right, bottom))
#
# Main_tiles is laid out as a family: four colourways (brown or green header, over a cream or a brown
# body) by three frame weights, plus header-less versions and a set of loose parts. These are the two
# header-less bodies, which is what a plain PanelContainer wants. The pack gives the cream body a
# darker, thicker frame than the brown one -- that is its design, not an oversight, so the two are cut
# at different margins rather than forced to match.
PANELS = {
    "ui_panel_wood": ("Main_tiles", 107, 144, 26, 37, (4, 4, 4, 4)),
    "ui_panel_white": ("Main_tiles", 208, 196, 48, 40, (5, 5, 5, 5)),
    # The green title bar, cut off the headered panel rather than taken with it. The pack draws the
    # bar and its body as one sprite, which fixes the bar at 13 px -- and Pixellari needs 16 px to
    # stay legible, so a fixed 13 px bar could never hold a title. Cut on its own the bar is a
    # nine-slice like any other and grows to whatever the title needs, with the body panel under it.
    "ui_bar_green": ("Main_tiles", 203, 0, 26, 13, (4, 2, 4, 2)),
}
# The cream body as it stands *under* the bar in the pack's own composed panels (Inventory.png, the
# blank one at x 7..104): the pack draws bar and body as one sprite, and under the bar there is no
# frame at all -- one dark-green drop line, one tan row, then cream. ui_panel_white stacked under the
# bar put its full top frame there, and the bar's dark bottom over the frame's dark top read as a
# thick seam under every title. This one is assembled from that panel's notch-free stretches: left
# and right bands of columns x0..x1, and the rows of each band (top, middle, bottom) -- the notches
# and the edge's colour shifts (see NOTCHES) lie between them. margin (left, top, right, bottom).
HEADED = ("ui_panel_headed", "Inventory", [(7, 19), (93, 105)], [(13, 16), (48, 64), (95, 101)],
          (5, 3, 5, 6))

# The blank buttons, four to a row 48 px apart: normal, pressed, hover, hover-pressed. The pack
# draws each one twice, once with a brown drop shadow to stand on wood and once with a bone one to
# stand on the light panel -- which is exactly the project's two button surfaces.
BUTTON_ROW = {"wood": 96, "light": 112}
BUTTON_STATE_X = {"normal": 3, "pressed": 51, "hover": 99}
BUTTON_SIZE = (42, 16)
BUTTON_MARGIN = (4, 5, 4, 4)

# The pack's close button, cut off the green title bar. It draws the same 9x10 icon on every panel
# size and tints it to whatever it sits on -- dark green on a green bar, dark brown on a wood header
# -- so this is the green one, for the green bar. Unlike everything else here it is not a nine-slice:
# the X is drawn, not stretched, so it is placed at its own size and never scaled.
CLOSE = ("Main_tiles", 267, 2, 9, 10)
# The bar's face shows through the button's cut corners, so in the crop those pixels are background.
BAR_FACE = (0x50, 0xA9, 0x78, 0xFF)
# What the pack brightens by on hover, measured off its own button: the face steps #50a978 -> #68c97e
# and the shade #478773 -> #50a978, which is the same lift in lightness to within a rounding. The X's
# frame is its surface darkened, so on hover it is the brighter surface darkened by the same amount.
HOVER_LIFT = 1.22
GREEN_FAMILY = ["#38605b", "#478773"]

# The green face, shading and all, as the pack draws it. Anything not in here -- the outline, the
# drop shadow -- is terrain the recolours leave alone.
GREEN_RAMP = ["#50a978", "#57c767", "#478773", "#6ae356", "#68c97e", "#80e87c", "#a1f28d"]
# The key each recolour plays that ramp in. DANGER is the pack's own red (#c0443a sits between its
# #b82b28 and #d74427); DISABLED is a pale tan, lifted toward the cream it stands on so a dead button
# sinks into its panel. It was grey until 2026-09-30, the one cold colour in the interface, which read
# as a different kind of button rather than a dead one.
DANGER_HUE, DANGER_SAT = 0.017, 0.55
DISABLED_HUE, DISABLED_SAT, DISABLED_DIM = 0.07, 0.55, 1.45
# GOLD is the landing page's Golden door, lettered in ink as the green face is.
GOLD_HUE, GOLD_SAT, GOLD_DIM = 0.12, 0.95, 1.15
# BROWN is the pack's own square button, read off it: the pack draws one at Buttons.png (336, 339),
# 11x12, in four states on a 16 px pitch -- and that sprite cannot be used. Its face is a diagonal
# gradient, so no margin leaves a centre flat enough for check() to pass, and at 11x12 it could not
# hold a 12 px icon anyway. What it is good for is its colour: this hue and saturation, at 0.62 of
# the green face's lightness. Played on the green button's flat, tileable face the base step comes
# out #714c2a against the pack's own #70492a -- the pack's brown square, on a face that nine-slices.
BROWN_HUE, BROWN_SAT, BROWN_DIM = 0.08, 0.46, 0.62

# The interface in ENDESGA 64 (the user's call, 2026-09-30): every sprite written to Assets/UI goes through
# `hexlib.to_e64` last (`_e64`), each colour to its nearest in OKLab -- except these, picked by hand, the
# pack's chrome, whose place in the palette decides how the whole interface reads. The cream is the
# palette's second warm step and the slot's tan the third (the user's pick over the paler f9e6cf); the wood and the
# brown face its middle brown;
# the green face its mid green lettered in ink; the red face its red; the outline its warm near-black.
# Palette.gd's PANEL_CREAM, SLOT_TAN, SLOT_TAN_DK and BUTTON_BROWN are these same hexes, since a slot
# drawn in code has to match the panel it sits on. Gear, orb, skill and spell icons are not interface.
UI_FIXED = {
    # The cream body and the slot's tan.
    "#e5d6a1": "#f6ca9f", "#cda677": "#e69c69",
    # The frame and the brown face, with its bevel: shadow, face, light.
    "#583126": "#5d2c28", "#70492a": "#8a4836", "#714c2a": "#8a4836", "#5d3f22": "#5d2c28",
    "#815730": "#bf6f4a", "#8e5f34": "#bf6f4a",
    # The brown face lit under the cursor.
    "#8a5d33": "#bf6f4a", "#a16c3c": "#e69c69", "#ad7540": "#e69c69", "#8b6231": "#8a4836",
    # The red face and its bevel, and lit.
    "#c14638": "#c42430", "#a03a2e": "#891e2b", "#cd5e51": "#ea323c", "#d37166": "#ea323c",
    "#d16c60": "#ea323c", "#dc9088": "#f68187", "#e2a49d": "#f68187",
    # The green face and the title bar, and lit.
    "#50a978": "#33984b", "#478773": "#1e6f50", "#57c767": "#5ac54f", "#6ae356": "#99e65f",
    "#3f7168": "#1e6f50", "#68c97e": "#5ac54f", "#80e87c": "#99e65f", "#a1f28d": "#d3fc7e",
    # The outline every face and bar is drawn round with.
    "#294040": "#1c121c",
    # A mark's outline on a brown face (BONE_RAMP), a step darker than the face so the mark keeps its
    # edge; and the close button's teal frame, kept teal.
    "#6b4a30": "#5d2c28", "#38605b": "#134c4c",
}
# The lost fight's title bar is the green one played in the red face's colours, once it is in ENDESGA 64.
GREEN_TO_RED = {"#33984b": "#c42430", "#1e6f50": "#891e2b", "#5ac54f": "#ea323c", "#99e65f": "#f68187",
                "#134c4c": "#571c27"}


def _e64(image):
    """A sprite of the interface's in ENDESGA 64 (`hexlib.to_e64`), its chrome as `UI_FIXED` picks it."""
    sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "AI-sprites-generator"))
    import hexlib
    return hexlib.to_e64(image, UI_FIXED)


# The gear icons are not theme sprites: they go to Assets/Gear as loose PNGs for LootTable.ROOT to
# load by path, and never enter ui_sheet.png or ui_sheet.json. They are assembled here all the same
# (BASE_KINDS, UNIQUE_GEAR), because this is the file that records which rectangle of which bought
# sheet is which sprite, and a second script saying the same thing a second way is how the two drift
# apart. The table that stood here, GEAR, wrote the first four -- two of them a ring and an amulet
# doubled off Icons.png -- and is gone: every base is BASE_KINDS' now, and a second table writing
# the same file names after it would put a bordered or a doubled copy back over the finished one.
#
# a source 6-tuple: (sheet under Assets/Potential, x, y, w, h, scale); see _cut for a sheet in a zip
# Every gear icon is drawn on a square of this side, centred, because ItemSlot draws a fixed 32x32
# rect and a test holds every icon to it.
GEAR_SIDE = 32
# The lightest a recoloured pixel may come out. It was set when every icon wore the pack's white
# border, which had to stay the lightest thing in the sprite; the border is ink now (_outlined), and
# what the ceiling still does is keep a lifted recolour -- glass, bleached bone -- from burning out
# to paper white on the socket.
GREY_CEILING = 0.88
# The lightest the outline ink may be: see _outlined.
OUTLINE_INK = 0.16
# Every base and unique icon is put into the game's palette last (`_paletted`, 2026-09-30, the user's call): the
# nearest colour in OKLab with lightness counted this many times over hue and chroma, so each shade keeps its value
# and the drawing's forms survive even where its hue has no match (the palette has no dark purple: those go maroon or
# navy). Neighbours further apart in lightness than PALETTE_KEEP_APART are never merged into one colour.
PALETTE_LIGHT_WEIGHT = 2.0
# And every colour is lifted first, L' = L ** PALETTE_LIFT in OKLab (1 leaves it be): the pieces as drawn sat too
# dark on the cream bag and the brown doll ("everything is too dark", the user, 2026-09-30). A power keeps every
# shade in its order and lifts the darks most, so the forms stay and only the whole piece comes up. 0.75 left the
# navy masterworks near black; 0.5 washed the light pieces out; 0.6 was chosen off a sheet of the darkest pieces,
# then 0.8 (the user) once the shine shader had stopped darkening every rare-and-better icon a second time.
PALETTE_LIFT = 0.8
PALETTE_KEEP_APART = 0.035
# The least of an icon's edge that has to be that ink for a base to be written or shown. Not 1.0:
# the pack leaves the odd edge pixel out of its border, one or two an icon.
OUTLINE_FLOOR = 0.97
_FOUR = ((1, 0), (-1, 0), (0, 1), (0, -1))
_EIGHT = _FOUR + ((1, 1), (1, -1), (-1, 1), (-1, -1))

# The unique items' icons, keyed by `UniqueTable`'s ids and written to Assets/Gear/Unique: every one is
# the user's own pixellab piece.
#
# id -> (a source 6-tuple, [(hue_low, hue_high, hue_add, sat_mul, light_mul), ...][, (grey_hue, grey_sat)])
# The recolour list names the band of hues `_shift` moves, what it adds to the hue, and what it
# multiplies the saturation and the lightness by: a part, never the whole sprite.
_RPG = "Pixel Art Icon Pack - RPG/"
# The user's own 32 px pixellab pieces, one file an id. They come with an outline of their own, which
# `_outlined(own_edge=True)` repaints in ink where it stands: a ring added outside would not fit 32.
PIXELLAB = "Unique/"
_PIXELLAB_IDS = [
    "metronome", "headsman", "knucklebone_ring", "the_tithe", "hourglass_amulet", "meadowstriders", "hunters_lantern",
    "sunscorched_cowl", "rimeplate", "stonebreaker", "gravediggers_charm", "berserkers_band", "glass_edge",
    "gamblers_die", "ascetics_cord", "last_gasp", "duelists_buckler", "overflowing_chalice", "dominoes",
    "snowball", "packmule", "bulwark", "heartwood_plate", "spiked_helm", "magpies_band", "lucky_wound",
    "rag_and_bone_sack", "serpents_eye",
    # The attribute uniques (2026-09-28).
    "ogres_knuckle", "fencers_signet", "scholars_circlet", "sages_abacus", "crown_of_accord", "zealots_brand",
    "patchwork_coat", "purists_seal", "brawlers_wraps", "butchers_cleaver", "quickdraw_boots", "heirlooms_echo",
    # The starters (2026-09-28).
    "squires_blade", "wayfarers_torch", "novices_cap", "couriers_boots", "beginners_luck", "worry_stone",
    # The veteran uniques (2026-09-30).
    "nightwalkers", "dreadmask",
    # The lairs' (2026-10-29).
    "banner_of_challenge", "three_headed_torc", "labrys", "giants_leafwrap", "hoardheart", "masons_chisel",
    # The gear rework's two (2026-11-06).
    "treasure_hunters_spade", "riposte",
]
UNIQUE_GEAR = {name: ((PIXELLAB + name, 0, 0, 32, 32, 1), []) for name in _PIXELLAB_IDS}
UNIQUE_OUT = "Assets/Gear/Unique"
# What the pixellab pieces replaced, still written beside them for the settings' dev tick "Show old
# unique icons" (`UniqueTable.icon`): RPG pack pieces, and the ten the generator draws.
UNIQUE_OLD = {
    "metronome": ((_RPG + "Weapon & Tool/Silver Sword", 0, 0, 32, 32, 1), []),
    "headsman": ((_RPG + "Weapon & Tool/Axe", 0, 0, 32, 32, 1), []),
    "stonebreaker": ((_RPG + "Weapon & Tool/Hammer", 0, 0, 32, 32, 1), []),
    "glass_edge": ((_RPG + "Weapon & Tool/Iron Sword", 0, 0, 32, 32, 1), [], (0.55, 0.5)),
    # The nearest thing to a chalice running over.
    "overflowing_chalice": ((_RPG + "Food/Beer", 0, 0, 32, 32, 1), []),
    "meadowstriders": ((_RPG + "Equipment/Iron Boot", 0, 0, 32, 32, 1), []),
    "ascetics_cord": ((_RPG + "Material/Rope", 0, 0, 32, 32, 1), []),
    "duelists_buckler": ((_RPG + "Weapon & Tool/Iron Shield", 0, 0, 32, 32, 1), []),
    # The gear rework's redraws (2026-11-06) replaced the user's own pixellab pieces of the helmets and the
    # body armour, kept in Unique/Retired.
    **{name: ((PIXELLAB + "Retired/" + name, 0, 0, 32, 32, 1), []) for name in [
        "novices_cap", "scholars_circlet", "dreadmask", "last_gasp", "snowball", "sunscorched_cowl", "rimeplate",
        "crown_of_accord", "patchwork_coat", "packmule", "rag_and_bone_sack", "giants_leafwrap"]},
    # The base piece's own wood, stained to the red of the heart of the tree.
    "heartwood_plate": ((_RPG + "Equipment/Wooden Armor", 0, 0, 32, 32, 1), [(0.0, 0.2, -0.06, 1.35, 0.8)]),
    "spiked_helm": ((_RPG + "Equipment/Iron Helmet", 0, 0, 32, 32, 1), []),
    "lucky_wound": ((_RPG + "Misc/Candle", 0, 0, 32, 32, 1), []),
    "hunters_lantern": ((_RPG + "Misc/Lantern", 0, 0, 32, 32, 1), []),
}
# The old ones AI-sprites-generator/gear.py draws (its UNIQUES, by the same ids): what replaced the
# doubled Icons.png art, until the pixellab pieces replaced them in turn.
UNIQUE_OLD_DRAWN = ["knucklebone_ring", "the_tithe", "berserkers_band", "magpies_band", "hourglass_amulet",
                    "gravediggers_charm", "gamblers_die", "dominoes", "bulwark"]
UNIQUE_OLD_OUT = UNIQUE_OUT + "/Old"
# Whether the icons are written into the game or only onto the preview. Off until the preview has been
# looked at: `UniqueTable.icon` falls back to the base piece's picture while a file is missing.
UNIQUE_EXPORT = True

# The item bases: fifteen kinds a slot can draw, each in four tiers, plus the torch's two and the
# seven pieces of jewellery. Sixty-nine names in all.
#
# The user chose one look for all of them -- the RPG pack's, which is what the leather and wooden
# pieces the game shipped with are -- and asked two more things of it: no white border, and a higher
# tier that is a more intricate *drawing*, not the same one in another colour. So a cell here comes
# from one of two places and both end the same way, through `_outlined`:
#
#   a 6-tuple  cut from the pack, where it draws the right object at its own resolution. The six
#              leather and wooden pieces the game shipped with are these too, cut from the pack
#              again rather than read back out of Assets/Gear: a build that reads what it wrote
#              outlines an outline on its second run. Two of them, the sword and the shield, are
#              not among the unpacked files any more and come straight out of the pack's zip;
#   DRAWN      generated by AI-sprites-generator/gear.py in the pack's look, measured off the pack
#              (see gearlib.py). The pack draws about twenty pieces of gear, so this is most cells,
#              and it is every ring and amulet: the two on disk are 12 px art doubled, which is the
#              other thing this sheet was sent back for, so they are replaced with the rest.
#
# Two rounds before this one recoloured a single silhouette per kind (`MATERIALS`, `_tighten`) and
# filled the gaps from the Raven Fantasy Icons pack and Icons.png. Both were turned down. Raven's
# 32x32.png is its 16x16.png doubled pixel for pixel, so beside the RPG pack's 1 px art it reads as
# another game, exactly as the doubled Icons.png jewels did; and four colours of one drawing do not
# say four tiers. `_doubled` is asked of every cell now and a build stops on a yes.
#
# A unique may share its base's picture, as it would in the game this borrows its items from: the
# pack's Iron Helmet, Helm, Iron Armor and Iron Boot are also spiked_helm, sunscorched_cowl,
# rimeplate and meadowstriders, which wear a gold frame and a name of their own. Where the pack has
# a second drawing to give the base instead it does -- the shield is drawn, because the pack's one
# shield is duelists_buckler.
#
# kind -> (slot, [(item name, source[, tint]), ...])
DRAWN = "drawn"
# A piece with no art yet: the "!" below, on the square every base stands on, so the game shows the
# gap rather than hiding it. Swapped for a source as the user's art arrives. The masterworks are
# made a piece at a time this way (tools/DESIGN.md, *Pixellab prompts*).
MISSING = "missing"
MISSING_MARK = """
    .ooooo.
    ollccco
    olcccco
    olcccco
    olcccco
    .olccco
    .olcco.
    .olcco.
    .olcco.
    .olcco.
    .olcco.
    ..olco.
    ..olco.
    ..oooo.
    .......
    .......
    ..ooo..
    .olcco.
    .occco.
    ..ooo..
"""
# The user's own pixellab bases, one file an item, finished like the pixellab uniques
# (`_outlined(own_edge=True)`, their colours kept as drawn: the saturation ceiling they were muted to was lifted
# on 2026-09-30, the user's call). They are being made a kind at a time: tools/DESIGN.md, *Pixellab prompts*.
PIXELLAB_BASES = "Bases/"
# Pixellab pieces stretched until their longer side fills the square, before they are finished: on the doll a
# piece that came back small looks lighter than the pieces beside it (the user's call, 2026-09-23). Nearest-neighbour
# at a small factor (the Wooden Armor is x1.19), so a few rows and columns are doubled; kept to the pieces that need it.
BASE_FILL = {"Wooden Armour", "Iron Armour", "Steel Plate", "Golden Plate", "Masterwork Plate",
             "Hide Jerkin", "Leather Jerkin", "Studded Jerkin", "Shadow Leathers", "Masterwork Jerkin"}
# Pixellab sometimes leaves a seam as a see-through slit (the Masterwork Plate had a 2 px and a 3 px one between its
# shoulder guards and chest, 2026-09-23): an enclosed clear patch this small or smaller is filled (`_plugged`). The
# holes a drawing means -- the gap between a pair of boots, a ring's middle -- are far bigger.
BASE_HOLE_MOST = 4
# Every dagger points its tip to the bottom-left, the other way from every sword, so the two read apart at a glance (the
# user's call, 2026-09-24). A pixellab piece that came back tip up-right is mirrored across the top-left diagonal, which
# keeps the light on its upper-left; the source file stays as drawn.
BASE_TRANSPOSE = {"Bone Knife", "Masterwork Dagger", "Bone Parrier", "Steel Main-Gauche",
                  "Masterwork Parrying Dagger"}
# The torches' fire (2026-09-24). The user asked for a glow round every flame, which pixellab never drew, so the
# flame is found (`_fire`) and `_glowed` adds it after the outline: apricot (the charts' #f5ac5d) at these two alphas
# on the two pixels outside the flame.
BASE_FIRE = {"Wooden Torch", "Blazing Torch", "Masterwork Torch", "Broken Torch"}
FIRE_GLOW = (245, 172, 93)
FIRE_GLOW_ALPHAS = (150, 70)
_RPG_ZIP = "Pixel Art Icon Pack - RPG.zip!"
BASE_KINDS = {
    # All five the user's pixellab swords (2026-09-24), one silhouette at five strengths; what they replaced -- the
    # pack's wooden, iron and golden swords and the generator's steel one -- is in BASE_OLD.
    "sword": ("Weapon", [
        ("Wooden Sword", (PIXELLAB_BASES + "Wooden Sword", 0, 0, 32, 32, 1)),
                ("Iron Sword", (PIXELLAB_BASES + "Iron Sword", 0, 0, 32, 32, 1)),
        ("Steel Sword", (PIXELLAB_BASES + "Steel Sword", 0, 0, 32, 32, 1)),
                ("Golden Sword", (PIXELLAB_BASES + "Golden Sword", 0, 0, 32, 32, 1)),
        ("Masterwork Sword", (PIXELLAB_BASES + "Masterwork Sword", 0, 0, 32, 32, 1))]),
    # The user's pixellab daggers (2026-09-24), told from the swords by pointing the other way (BASE_TRANSPOSE); the
    # generator's four they replaced are in BASE_OLD.
    "dagger": ("Weapon", [
        ("Bone Knife", (PIXELLAB_BASES + "Bone Knife", 0, 0, 32, 32, 1)),
                ("Iron Dagger", (PIXELLAB_BASES + "Iron Dagger", 0, 0, 32, 32, 1)),
        ("Steel Stiletto", (PIXELLAB_BASES + "Steel Stiletto", 0, 0, 32, 32, 1)),
        ("Golden Kris", (PIXELLAB_BASES + "Golden Kris", 0, 0, 32, 32, 1)),
        ("Masterwork Dagger", (PIXELLAB_BASES + "Masterwork Dagger", 0, 0, 32, 32, 1))]),
    # The user's pixellab maces (2026-09-24); the generator's four they replaced are in BASE_OLD. The Iron Mace is a
    # grey morningstar from the steel tries, picked by the user for the iron.
    "mace": ("Weapon", [
        ("Wooden Club", (PIXELLAB_BASES + "Wooden Club", 0, 0, 32, 32, 1)),
                ("Iron Mace", (PIXELLAB_BASES + "Iron Mace", 0, 0, 32, 32, 1)),
        ("Steel Morningstar", (PIXELLAB_BASES + "Steel Morningstar", 0, 0, 32, 32, 1)),
        ("Golden Sceptre", (PIXELLAB_BASES + "Golden Sceptre", 0, 0, 32, 32, 1)),
        ("Masterwork Mace", (PIXELLAB_BASES + "Masterwork Mace", 0, 0, 32, 32, 1))]),
    # The user's pixellab greatsword line (2026-09-24), built on the Masterwork's blade that widens to a broad slanted
    # tip; the generator's four they replaced are in BASE_OLD.
    "greatsword": ("Weapon", [
        ("Wooden Greatsword", (PIXELLAB_BASES + "Wooden Greatsword", 0, 0, 32, 32, 1)),
        ("Iron Claymore", (PIXELLAB_BASES + "Iron Claymore", 0, 0, 32, 32, 1)),
        ("Steel Zweihander", (PIXELLAB_BASES + "Steel Zweihander", 0, 0, 32, 32, 1)),
        ("Golden Greatsword", (PIXELLAB_BASES + "Golden Greatsword", 0, 0, 32, 32, 1)),
        ("Masterwork Greatsword", (PIXELLAB_BASES + "Masterwork Greatsword", 0, 0, 32, 32, 1))]),
    # The player's first find (LootTable.FIRST_DROP), which wore the Wooden Sword's picture until the user drew it one
    # (2026-09-24).
    "broken_sword": ("Weapon", [("Broken Sword", (PIXELLAB_BASES + "Broken Sword", 0, 0, 32, 32, 1))]),

    # The user's pixellab shields (2026-09-24): one heater at five strengths, each material a device of its own on the
    # face; the pack's wooden one and the generator's three are in BASE_OLD.
    "shield": ("Offhand", [
        ("Wooden Shield", (PIXELLAB_BASES + "Wooden Shield", 0, 0, 32, 32, 1)),
                ("Iron Shield", (PIXELLAB_BASES + "Iron Shield", 0, 0, 32, 32, 1)),
        ("Steel Kite Shield", (PIXELLAB_BASES + "Steel Kite Shield", 0, 0, 32, 32, 1)),
        ("Golden Aegis", (PIXELLAB_BASES + "Golden Aegis", 0, 0, 32, 32, 1)),
        ("Masterwork Shield", (PIXELLAB_BASES + "Masterwork Shield", 0, 0, 32, 32, 1))]),
    "buckler": ("Offhand", [
        ("Hide Buckler", (PIXELLAB_BASES + "Hide Buckler", 0, 0, 32, 32, 1)),
        ("Iron Buckler", (PIXELLAB_BASES + "Iron Buckler", 0, 0, 32, 32, 1)),
        ("Steel Targe", (PIXELLAB_BASES + "Steel Targe", 0, 0, 32, 32, 1)),
        ("Golden Buckler", (PIXELLAB_BASES + "Golden Buckler", 0, 0, 32, 32, 1)),
        ("Masterwork Buckler", (PIXELLAB_BASES + "Masterwork Buckler", 0, 0, 32, 32, 1))]),
    # Two tiers. The second was the pack torch with its own flame grown by code (`_blaze`), and was
    # turned down twice for still being the first one: it is drawn now, a caged brand with a fire
    # three times the size.
    "torch": ("Offhand", [
        ("Wooden Torch", (PIXELLAB_BASES + "Wooden Torch", 0, 0, 32, 32, 1)),
        ("Blazing Torch", (PIXELLAB_BASES + "Blazing Torch", 0, 0, 32, 32, 1)),
        ("Masterwork Torch", (PIXELLAB_BASES + "Masterwork Torch", 0, 0, 32, 32, 1))]),
    "broken_torch": ("Offhand", [("Broken Torch", (PIXELLAB_BASES + "Broken Torch", 0, 0, 32, 32, 1))]),
    # The user's pixellab Steel Main-Gauche (2026-11-06); the bone and masterwork tiers are it recoloured part by part
    # onto the Bone Knife's and Masterwork Dagger's ramps, with a chipped edge and a notch (the user approved them).
    "parrier": ("Offhand", [
        ("Bone Parrier", (PIXELLAB_BASES + "Bone Parrier", 0, 0, 32, 32, 1)),
        ("Steel Main-Gauche", (PIXELLAB_BASES + "Steel Main-Gauche", 0, 0, 32, 32, 1)),
        ("Masterwork Parrying Dagger", (PIXELLAB_BASES + "Masterwork Parrying Dagger", 0, 0, 32, 32, 1))]),
    # The user's pixellab books, shovels and bags (2026-11-06), which replaced the RPG pack's stand-ins.
    "book": ("Offhand", [
        ("Tattered Book of Magic", (PIXELLAB_BASES + "Tattered Book of Magic", 0, 0, 32, 32, 1)),
        ("Bound Book of Magic", (PIXELLAB_BASES + "Bound Book of Magic", 0, 0, 32, 32, 1)),
        ("Masterwork Book of Magic", (PIXELLAB_BASES + "Masterwork Book of Magic", 0, 0, 32, 32, 1))]),
    "shovel": ("Offhand", [
        ("Wooden Spade", (PIXELLAB_BASES + "Wooden Spade", 0, 0, 32, 32, 1)),
        ("Iron Shovel", (PIXELLAB_BASES + "Iron Shovel", 0, 0, 32, 32, 1)),
        ("Masterwork Shovel", (PIXELLAB_BASES + "Masterwork Shovel", 0, 0, 32, 32, 1))]),
    "bag": ("Bag", [
        ("Belt Pouch", (PIXELLAB_BASES + "Belt Pouch", 0, 0, 32, 32, 1)),
        ("Travel Satchel", (PIXELLAB_BASES + "Travel Satchel", 0, 0, 32, 32, 1)),
        ("Masterwork Rucksack", (PIXELLAB_BASES + "Masterwork Rucksack", 0, 0, 32, 32, 1))]),

    # The user's own pixellab set (PIXELLAB_BASES): one helmet at four strengths, grown from the
    # leather cap. What it replaced is in BASE_OLD.
    "helm": ("Helmet", [
        ("Leather Helmet", (PIXELLAB_BASES + "Leather Helmet", 0, 0, 32, 32, 1)),
                ("Iron Helmet", (PIXELLAB_BASES + "Iron Helmet", 0, 0, 32, 32, 1)),
        ("Steel Helm", (PIXELLAB_BASES + "Steel Helm", 0, 0, 32, 32, 1)),
                ("Golden Helm", (PIXELLAB_BASES + "Golden Helm", 0, 0, 32, 32, 1)),
        ("Masterwork Helm", (PIXELLAB_BASES + "Masterwork Helm", 0, 0, 32, 32, 1))]),
    "hood": ("Helmet", [
        ("Hide Hood", (PIXELLAB_BASES + "Hide Hood", 0, 0, 32, 32, 1)),
        ("Leather Hood", (PIXELLAB_BASES + "Leather Hood", 0, 0, 32, 32, 1)),
        ("Studded Hood", (PIXELLAB_BASES + "Studded Hood", 0, 0, 32, 32, 1)),
        ("Shadow Hood", (PIXELLAB_BASES + "Shadow Hood", 0, 0, 32, 32, 1)),
        ("Masterwork Hood", (PIXELLAB_BASES + "Masterwork Hood", 0, 0, 32, 32, 1))]),

    # Pixellab too, each piece matched to the helmet of its tier. What it replaced is in BASE_OLD.
    "plate": ("Body", [
        ("Wooden Armour", (PIXELLAB_BASES + "Wooden Armor", 0, 0, 32, 32, 1)),
                ("Iron Armour", (PIXELLAB_BASES + "Iron Armor", 0, 0, 32, 32, 1)),
        ("Steel Plate", (PIXELLAB_BASES + "Steel Plate", 0, 0, 32, 32, 1)),
                ("Golden Plate", (PIXELLAB_BASES + "Golden Plate", 0, 0, 32, 32, 1)),
        ("Masterwork Plate", (PIXELLAB_BASES + "Masterwork Plate", 0, 0, 32, 32, 1))]),
    # The pack calls a strapped backpack its leather armour (it is rag_and_bone_sack), so all drawn.
    "jerkin": ("Body", [
        ("Hide Jerkin", (PIXELLAB_BASES + "Hide Jerkin", 0, 0, 32, 32, 1)),
        ("Leather Jerkin", (PIXELLAB_BASES + "Leather Jerkin", 0, 0, 32, 32, 1)),
        ("Studded Jerkin", (PIXELLAB_BASES + "Studded Jerkin", 0, 0, 32, 32, 1)),
        ("Shadow Leathers", (PIXELLAB_BASES + "Shadow Leathers", 0, 0, 32, 32, 1)),
        ("Masterwork Jerkin", (PIXELLAB_BASES + "Masterwork Jerkin", 0, 0, 32, 32, 1))]),

    "boot": ("Boots", [
        ("Leather Boots", (PIXELLAB_BASES + "Leather Boot", 0, 0, 32, 32, 1)),
        ("Studded Boots", (PIXELLAB_BASES + "Studded Boot", 0, 0, 32, 32, 1)),
        ("Ranger's Boots", (PIXELLAB_BASES + "Ranger's Boot", 0, 0, 32, 32, 1)),
        ("Shadow Boots", (PIXELLAB_BASES + "Shadow Boot", 0, 0, 32, 32, 1)),
        ("Masterwork Boots", (PIXELLAB_BASES + "Masterwork Boot", 0, 0, 32, 32, 1))]),
    "greaves": ("Boots", [
        ("Iron Greaves", (PIXELLAB_BASES + "Iron Greaves", 0, 0, 32, 32, 1)),
        ("Steel Greaves", (PIXELLAB_BASES + "Steel Greaves", 0, 0, 32, 32, 1)),
                ("Golden Greaves", (PIXELLAB_BASES + "Golden Greaves", 0, 0, 32, 32, 1)),
        ("Masterwork Greaves", (PIXELLAB_BASES + "Masterwork Greaves", 0, 0, 32, 32, 1))]),

    # Untiered, so here the drawing parts one piece from the next rather than one tier from the
    # last: a stone on a gold band, a broad riveted band, a ring cut from jade, a milky stone on
    # silver, a pearl on a post; three pendants of three shapes. All pixellab (2026-09-24); what the
    # generator drew is in BASE_OLD. (The hat, robe, slippers and Sapphire Amulet went with energy
    # shield, 2026-09-21; their drawings are still in gear.py and their icons still in Assets/Gear, unused.)
    "ring": ("Ring",
            [("Gold Ring", (PIXELLAB_BASES + "Gold Ring", 0, 0, 32, 32, 1)),
                    ("Iron Band", (PIXELLAB_BASES + "Iron Band", 0, 0, 32, 32, 1)),
                            ("Jade Ring", (PIXELLAB_BASES + "Jade Ring", 0, 0, 32, 32, 1)),
        ("Opal Ring", (PIXELLAB_BASES + "Opal Ring", 0, 0, 32, 32, 1)),
                ("Pearl Ring", (PIXELLAB_BASES + "Pearl Ring", 0, 0, 32, 32, 1))]),
    "amulet": ("Amulet", [
        ("Ruby Amulet", (PIXELLAB_BASES + "Ruby Amulet", 0, 0, 32, 32, 1)),
                ("Gold Amulet", (PIXELLAB_BASES + "Gold Amulet", 0, 0, 32, 32, 1)),
                        ("Emerald Amulet", (PIXELLAB_BASES + "Emerald Amulet", 0, 0, 32, 32, 1))]),
}
# The one dye a cut piece takes, as `_shift` wants it: the pack's warm band landed on a hue, and the
# greys given the same. Everything drawn is dyed where it is drawn (gearlib.TINTS).
#
# tint -> ([(hue_low, hue_high, hue_add, sat_mul, light_mul), ...], (grey_hue, grey_sat, grey_light_mul))
BASE_TINTS = {
    "silk": ([(0.0, 0.25, 0.51, 1.9, 1.05)], (0.6, 0.45, 1.05)),
}
# Whether the base icons are written into the game or only onto the preview. It was off through five
# rounds of that preview, which is this project's standing rule for art, and the user turned it on.
# Turn it off again before trying a new look: every source is under Assets/Potential or drawn, never
# a file this writes, so a run is the same the second time as the first.
BASES_EXPORT = True
# What the pixellab bases replaced, still written to Assets/Gear/Old for the settings' dev tick "Show old
# icons" (`LootTable.icon_path`), finished as they were: the pack's three helmets, which were a ladder as
# they stood -- a cap, an open-faced helmet, a great helm -- and an earlier pixellab golden helm; the pack's
# wooden and iron armour, and the steel and golden plate the generator drew.
BASE_OLD = {
    "Leather Helmet": (_RPG + "Equipment/Leather Helmet", 0, 0, 32, 32, 1),
    "Iron Helmet": (_RPG + "Equipment/Iron Helmet", 0, 0, 32, 32, 1),
    "Steel Helm": (_RPG + "Equipment/Helm", 0, 0, 32, 32, 1),
    "Golden Helm": ("golden-helm", 0, 0, 32, 32, 1),
    "Wooden Armour": (_RPG + "Equipment/Wooden Armor", 0, 0, 32, 32, 1),
    "Iron Armour": (_RPG + "Equipment/Iron Armor", 0, 0, 32, 32, 1),
    "Steel Plate": DRAWN,
    "Golden Plate": DRAWN,
    "Leather Boots": (_RPG + "Equipment/Leather Boot", 0, 0, 32, 32, 1),
    "Iron Greaves": (_RPG + "Equipment/Iron Boot", 0, 0, 32, 32, 1),
    "Steel Greaves": DRAWN,
    "Golden Greaves": DRAWN,
    "Gold Ring": DRAWN,
    "Iron Band": DRAWN,
    "Jade Ring": DRAWN,
    "Ruby Amulet": DRAWN,
    "Gold Amulet": DRAWN,
    "Emerald Amulet": DRAWN,
    "Wooden Sword": (_RPG_ZIP + "Weapon & Tool/Wooden Sword", 0, 0, 32, 32, 1),
    "Iron Sword": (_RPG + "Weapon & Tool/Iron Sword", 0, 0, 32, 32, 1),
    "Steel Sword": DRAWN,
    "Golden Sword": (_RPG + "Weapon & Tool/Golden Sword", 0, 0, 32, 32, 1),
    "Wooden Club": DRAWN,
    "Iron Mace": DRAWN,
    "Steel Morningstar": DRAWN,
    "Golden Sceptre": DRAWN,
    "Bone Knife": DRAWN,
    "Iron Dagger": DRAWN,
    "Steel Stiletto": DRAWN,
    "Golden Kris": DRAWN,
    "Wooden Greatsword": DRAWN,
    "Iron Claymore": DRAWN,
    "Steel Zweihander": DRAWN,
    "Golden Greatsword": DRAWN,
    "Wooden Shield": (_RPG_ZIP + "Weapon & Tool/Wooden Shield", 0, 0, 32, 32, 1),
    "Iron Shield": DRAWN,
    "Steel Kite Shield": DRAWN,
    "Golden Aegis": DRAWN,
    "Hide Buckler": DRAWN,
    "Iron Buckler": DRAWN,
    "Steel Targe": DRAWN,
    "Golden Buckler": DRAWN,
    "Wooden Torch": (_RPG + "Weapon & Tool/Torch", 0, 0, 32, 32, 1),
    "Blazing Torch": DRAWN,
    "Hide Jerkin": DRAWN,
    "Leather Jerkin": DRAWN,
    "Studded Jerkin": DRAWN,
    "Shadow Leathers": DRAWN,
    "Hide Hood": DRAWN,
    "Leather Hood": DRAWN,
    "Studded Hood": DRAWN,
    "Shadow Hood": DRAWN,
    "Studded Boots": DRAWN,
    "Ranger's Boots": DRAWN,
    "Shadow Boots": DRAWN,
}
BASE_OLD_OUT = GEAR_OUT + "/Old"

# The six orbs, off "OreAndGem" -- a 10x5 grid of 50 gems on an exact 32 px pitch, so an entry is
# only ever a cell of it. The picks are made for distinctness across the tray as much as for the
# colours Path of Exile trained the idea into: the six stand side by side in one row, so no two of
# them may read as the same stone at a glance.
#
# name -> (sheet under Assets/Potential, x, y, w, h, scale), a source 6-tuple
ORBS = {
    "Orb of Transmutation": ("OreAndGem/OreGemSpritesheet", 9 * 32, 1 * 32, 32, 32, 1),
    "Orb of Augmentation": ("OreAndGem/OreGemSpritesheet", 7 * 32, 1 * 32, 32, 32, 1),
    "Orb of Alchemy": ("OreAndGem/OreGemSpritesheet", 9 * 32, 3 * 32, 32, 32, 1),
    "Orb of Chaos": ("OreAndGem/OreGemSpritesheet", 6 * 32, 2 * 32, 32, 32, 1),
    "Orb of Exaltation": ("OreAndGem/OreGemSpritesheet", 5 * 32, 1 * 32, 32, 32, 1),
    "Orb of Divinity": ("OreAndGem/OreGemSpritesheet", 8 * 32, 2 * 32, 32, 32, 1),
}
# What OrbSlot draws an orb at: half the source, which is the whole reason the centring below is
# fussier than the gear's. Written here because the preview has to show that size to be worth looking
# at -- the halving is the only thing about these icons that can go wrong.
ORB_DRAWN = 16

# The equipment screen's own furniture, cut off the UI pack's Equipment.png and written loose to
# Assets/UI for the main scene to load by path -- like the gear icons, and for the same reason: none
# of it is a nine-slice, so none of it belongs in the theme sheet.
#
# The doll is drawn apart (`doll()`, DOLL_SOURCE), brown on brown so it reads as the panel rather than as
# a picture on it; the sockets are laid over it. The other two are the pack's empty-socket marks, and
# it is no accident that it draws exactly these two: which socket is the weapon and which the boots
# is obvious from where it sits on a body, and which is a ring is not.
PARTS = {
    "ui_socket_amulet": ("2D Pixel UI/PNG/Equipment", 99, 337, 10, 13, 1),
    "ui_socket_ring": ("2D Pixel UI/PNG/Equipment", 99, 354, 11, 12, 1),
}

# The pack's frames are not clean: along every edge the outline wobbles, the brown shifts a shade
# for a stretch and swells a pixel or three into the cream, which is what makes its panels look
# torn rather than drawn. A nine-slice cannot carry that (check() refuses a tiled row that is not
# one colour), so the wobbles are cut off the composed Inventory panel as patches -- each the whole
# frame depth plus a little cream -- for UITheme.notched to lay over a panel's edges at a pitch.
# Cut whole, never trimmed: a patch's size is its placement. The frame under them is ui_panel_white's
# own (same five columns, pixel for pixel), so a patch's frame pixels vanish into the frame they
# cover and only the wobble shows. Where the pack chips the outer outline inward (a clear pixel at
# the very edge) the frame's own outline shows through instead: a knot, not a chip.
NOTCHES = {
    "ui_notch_left_a": ("2D Pixel UI/PNG/Inventory", 7, 32, 7, 16, 1),
    "ui_notch_left_b": ("2D Pixel UI/PNG/Inventory", 7, 64, 7, 16, 1),
    "ui_notch_right_a": ("2D Pixel UI/PNG/Inventory", 98, 16, 7, 16, 1),
    "ui_notch_right_b": ("2D Pixel UI/PNG/Inventory", 98, 80, 7, 16, 1),
    "ui_notch_bottom_a": ("2D Pixel UI/PNG/Inventory", 17, 95, 8, 6, 1),
    "ui_notch_bottom_b": ("2D Pixel UI/PNG/Inventory", 36, 95, 12, 6, 1),
    "ui_notch_bottom_c": ("2D Pixel UI/PNG/Inventory", 64, 94, 15, 7, 1),
    # The bar's: its top highlight breaks for two pixels and then drops a row under a run of shade.
    "ui_notch_bar_a": ("2D Pixel UI/PNG/Inventory", 9, 0, 13, 4, 1),
}

# The marks the corner's two square buttons wear, off Icons.png -- the same 6-column, 16 px grid the
# ring and the amulet come off, with rows that are not evenly spaced, so each y and height here is
# that one icon's measured extent rather than a cell. The chest is row 1, column 3 and the star is
# row 2, column 2. Scale 1, unlike the gear: these stand on theme art, which is drawn at one source
# pixel per panel pixel, and doubling them would put a second pitch on the same button.
#
# name -> (sheet under Assets/Potential, x, y, w, h, scale), a source 6-tuple
ICONS = {
    "ui_icon_chest": ("2D Pixel UI/PNG/Icons", 34, 3, 12, 11, 1),
    "ui_icon_star": ("2D Pixel UI/PNG/Icons", 18, 18, 13, 12, 1),
    # The pack's own trophy, row 3, column 1: what the leaderboard's medals are coloured from (`MEDALS`).
    # No button wears it since the achievements took the rosette (2026-10-11).
    "ui_icon_trophy": ("2D Pixel UI/PNG/Icons", 18, 50, 13, 13, 1),
    # Either side of an elite's name on the fight's nameplate: the pack's skull, row 1, column 1.
    "ui_icon_skull": ("2D Pixel UI/PNG/Icons", 3, 2, 11, 11, 1),
}
# Both icons are centred on one square, so both buttons come out the same size whatever they wear.
ICON_SIDE = 14

# The leaderboard's top three: the trophy's six browns, dark to light, played in a metal's ramp off
# hexlib's palette (outline first). name -> six "#rrggbb", in the order of TROPHY_RAMP.
TROPHY_RAMP = ["#3e1f1d", "#583126", "#603928", "#70492a", "#825c2f", "#88682d"]
MEDALS = {
    "ui_icon_trophy_gold": ["#3a2521", "#8e7a3c", "#c0a45c", "#e9b640", "#f2d492", "#fbeac0"],
    "ui_icon_trophy_silver": ["#23263a", "#4f5568", "#6c7283", "#a6aabb", "#cfd3de", "#f6faff"],
    "ui_icon_trophy_bronze": ["#3a2521", "#754e33", "#8c5438", "#b37649", "#d19a5a", "#e5b970"],
}

# The keys the item card names at its foot, off the keyboard pack's extras sheet: a 4 x 8 grid of
# 32 x 16 cells, the top four rows the unpressed keys (white face) and the bottom four the pressed
# ones (blue face). Cut at their own size and never recoloured: they stand on the cream card beside
# 10 px body text, and each is 12 px tall and as wide as its word. name -> (column, row).
KEY_SHEET = "Keyboard/Keyboard Extras"
KEY_CELL = (32, 16)
KEYS = {
    "ui_key_shift": (0, 1),
    "ui_key_ctrl": (0, 2),
    "ui_key_alt": (1, 2),
}
# The corner buttons' hotkeys, shown on their tooltip cards (`TipCard.KEY`), off the same pack's letters
# sheet: an 8 x 14 grid of 16 px keys, the top seven rows unpressed (arrows, F1-F12, then A-Z and
# symbols) and the bottom seven the same keys pressed. Cut the way the keys above are. name -> (column, row).
LETTER_SHEET = "Keyboard/Keyboard Letters and Symbols"
LETTER_CELL = (16, 16)
LETTERS = {
    "ui_key_c": (2, 2),
    "ui_key_g": (6, 2),
    "ui_key_h": (7, 2),
    "ui_key_i": (0, 3),
    "ui_key_j": (1, 3),
    "ui_key_k": (2, 3),
    "ui_key_l": (3, 3),
    "ui_key_o": (6, 3),
    "ui_key_p": (7, 3),
    "ui_key_r": (1, 4),
    "ui_key_y": (0, 5),
}

# The marks no pack draws, for the fight's two square buttons and the corner's bounty journal: drawn
# here in Icons.png's own
# brown ramp and shading (a dark outline, light from the top left), so that they go through the
# same BONE_RAMP and the same square as the two cut above and cannot be told apart from them.
# o is the outline, 1-4 the ramp from dark to light, . is clear.
ICON_KEY = {"o": "#3e1f1d", "1": "#603928", "2": "#70492a", "3": "#825c2f", "4": "#88682d",
            # The close button's own colours, which BONE_RAMP leaves alone: its teal frame, its cream
            # face, the light along that face's top left, and the black of its X. For ui_icon_info.
            "t": "#38605b", "c": "#e5d6a1", "l": "#fbf5bd", "k": "#151419",
            # LinkedIn's blue in ENDESGA 64, its edge a step darker, and the white of its "in". For ui_icon_linkedin.
            "D": "#00396d", "B": "#0069aa", "W": "#ffffff"}
ICONS_DRAWN = {
    # Auto (a level's autodiscard): the count's chest struck through -- what drops at this level is not
    # kept. The user's pick of seven candidates (2026-09-25), redrawn 2026-09-30 as a square chest
    # (lid, seam, lock) under a dark strike: the rounded one with a light band read as a leaf.
    "ui_icon_auto": """
        .............o
        ...oooooooo.oo
        ..o44444444oo.
        .o33333334ooo.
        .o3333334oo3o.
        .o333334oo33o.
        .o11114oo111o.
        .o2224oo2222o.
        .o224oo22222o.
        .o24oo222222o.
        .o4oo2222222o.
        .4oo22222222o.
        .ooooooooooo..
        oo............
    """,
    # Rename, beside the name on the character page: a pencil, eraser up and point down.
    "ui_icon_pencil": """
        ..........oo..
        .........o44o.
        ........o4443o
        .......o1143o.
        ......o4311o..
        .....o4322o...
        ....o4322o....
        ...o4322o.....
        ..o4422o......
        .o4433o.......
        .o44oo........
        o11o..........
        o1o...........
        .o............
    """,
    # Terminate: a flag on its pole -- leave the field and keep the haul.
    "ui_icon_flag": """
        ooo..........
        o4oooooooo...
        o4o444443ooo.
        o4o443333332o
        o3o333333222o
        o3o332222221o
        o3o2222211oo.
        o2o21ooooo...
        o2ooo........
        o2o..........
        o2o..........
        o1o..........
        ooo..........
    """,
    # The loot counter: a tied sack.
    "ui_icon_sack": """
        ...oo..oo...
        ...o4oo3o...
        ....o44o....
        ....o32o....
        ...oo21oo...
        ..o443332o..
        .o44333322o.
        o4433333221o
        o4333333221o
        o3333332221o
        o2222222211o
        .o22222111o.
        ..oooooooo..
    """,
    # The bounty journal: a notice off the board, rolled at both ends with two lines of writing on it.
    # Wider than it is tall, unlike the chest and the star, so it reads as paper rather than as a thing.
    "ui_icon_scroll": """
        ooooooooooooo
        o22222222221o
        ooooooooooooo
        .o444444444o.
        .o4ooooo444o.
        .o444444444o.
        .o4oooooo44o.
        .o444444444o.
        ooooooooooooo
        o22222222221o
        ooooooooooooo
    """,
    # The town's counters, one mark a tab (the board wears the scroll above). Gear: a sword, guard across.
    "ui_icon_sword": """
        ..........ooo
        .........o44o
        ........o443o
        .......o443o.
        .o....o443o..
        o3o..o443o...
        .o3oo443o....
        ..o3443o.....
        ...o33o......
        ..o21o3o.....
        .o21o.o3o....
        o21o...o3o...
        ooo.....oo...
    """,
    # Orbs: a cut gem, table facet over the pavilion.
    "ui_icon_gem": """
        ..ooooooooo..
        .o444o333o2o.
        o4444o333o22o
        ooooooooooooo
        o333o22222o1o
        .o33o2222o1o.
        ..o3o222o1o..
        ...o3o2o1o...
        ....o321o....
        .....o1o.....
        ......o......
    """,
    # The smith: his anvil, horn to the left and the square heel to the right, as a real one is --
    # a symmetrical one reads as an hourglass. A hammer at this size is a letter T.
    "ui_icon_anvil": """
        ....ooooooooo
        oooo44444444o
        o33333333333o
        .ooo3333333oo
        ....oo3333oo.
        .....o3333o..
        .....o3333o..
        ....o222222o.
        ...o22222222o
        ...o11111111o
        ...oooooooooo
    """,
    # Clear a level out of the bag: a bin, lid and ribs.
    "ui_icon_trash": """
        ....ooo....
        ...o444o...
        ooooooooooo
        o444444433o
        ooooooooooo
        .o4o4o3o2o.
        .o4o4o3o2o.
        .o4o4o3o2o.
        .o4o4o3o2o.
        .o4o4o3o2o.
        .o4443322o.
        ..ooooooo..
    """,
    # Sell a level to the merchant, the bin's place at a counter: two stacks of coins, edge on.
    "ui_icon_coins": """
        .......oooo.
        ......o4443o
        ......o2221o
        ......o4443o
        .oooo.o2221o
        o4443oo4443o
        o2221oo2221o
        o4443oo4443o
        o2221oo2221o
        .oooo..oooo.
    """,
    # Auto: a funnel -- what is found at this level is filtered out before it reaches the bag.
    "ui_icon_filter": """
        ooooooooooooo
        o44444444433o
        .o444444332o.
        ..o4444332o..
        ...o44332o...
        ....o432o....
        ....o432o....
        ....o432o....
        ....o32oo....
        ....ooo......
    """,
    # Back, out of an open piece to the bag's grid.
    "ui_icon_back": """
        ....oo.....
        ...o4o.....
        ..o44oooooo
        .o44444443o
        o444333332o
        .o33222221o
        ..o32oooooo
        ...o2o.....
        ....oo.....
    """,
    # Info, on the collection log: an "i" on a disc in the close button's colours (12x12), worn by no
    # button -- it stands on the panel and says its piece in a tooltip. Mockup: qa/info_icon_m2.png, C.
    "ui_icon_info": """
        ....tttt....
        ..ttlllltt..
        .tllckkccct.
        .tlcckkccct.
        tlccccccccct
        tlcckkkcccct
        tlccckkcccct
        tlccckkcccct
        .tlcckkccct.
        .tcckkkkcct.
        ..ttcccctt..
        ....tttt....
    """,
    # LinkedIn, beside the developer's name in the credits: "in" on a blue square (12x12), worn by a bare
    # button that opens the profile.
    "ui_icon_linkedin": """
        .DDDDDDDDDD.
        DBBBBBBBBBBD
        DBWWBBBBBBBD
        DBWWBBBBBBBD
        DBBBBBBBBBBD
        DBWWBWWWWBBD
        DBWWBWWBWWBD
        DBWWBWWBWWBD
        DBWWBWWBWWBD
        DBWWBWWBWWBD
        DBBBBBBBBBBD
        .DDDDDDDDDD.
    """,
    # Swap, on the bag's comparison: two arrows chasing each other round -- the other ring finger.
    "ui_icon_swap": """
        ....ooooo.....
        ..ooo444oooo..
        .oo44ooo4o4oo.
        .o4ooo.oo444oo
        oo4o...o44444o
        o3oo...ooooooo
        o3o........o3o
        o3o........o3o
        ooooooo...oo3o
        o22222o...o2oo
        oo222oo.ooo2o.
        .oo2o2ooo22oo.
        ..oooo222ooo..
        .....ooooo....
    """,
    # Hide the comparison: a caret pointing back at the bag it folds into.
    "ui_icon_caret_left": """
        ...ooo
        ..oo4o
        .oo44o
        oo44oo
        o33oo.
        oo33oo
        .oo22o
        ..oo2o
        ...ooo
    """,
    # And show it again: the same caret pointing out to where it opens.
    "ui_icon_caret_right": """
        ooo...
        o4oo..
        o44oo.
        oo44oo
        .oo33o
        oo33oo
        o22oo.
        o2oo..
        ooo...
    """,
    # Settings, the corner's fourth button: a cog, four teeth square and four on the slant.
    "ui_icon_cog": """
        .....ooo.....
        ..oo.o4o.oo..
        .o4ooo4ooo3o.
        .o444444333o.
        ..o44ooo33o..
        ooo4o...o3ooo
        o444o...o322o
        ooo3o...o2ooo
        ..o33ooo22o..
        .o333322222o.
        .o3ooo2ooo1o.
        ..oo.o2o.oo..
        .....ooo.....
    """,
    # Either side of a boss's name on the fight's nameplate: a three-pointed crown on its band.
    "ui_icon_crown": """
        .o....o....o.
        o4o..o4o..o3o
        o4oo.o4o.oo3o
        o44oo444oo32o
        o44444433322o
        o44433333222o
        ooooooooooooo
        o33332222211o
        ooooooooooooo
    """,
    # The fight's count of the fallen (2026-09-30): two swords crossed. The skull it wore was the Last
    # Gasp's own icon, and a skull is also what a curse costs and what marks an elite.
    "ui_icon_kills": """
        .oo.......oo.
        o43o.....o34o
        .o43o...o34o.
        ..o43o.o34o..
        ...o43o34o...
        ...oo434oo...
        ..o2o343o2o..
        ...o24o42o...
        ...oo2o2oo...
        ..o1oo2oo1o..
        .o1o..o..o1o.
        o3o.......o3o
        .o.........o.
    """,
    # The fortuneteller's tab (2026-09-30): a crystal ball on its stand, in place of a question mark
    # that read as a help button.
    "ui_icon_crystal": """
        ....ooooo....
        ...o44443o...
        ..o4444333o..
        .o444433322o.
        .o444333222o.
        .o443332221o.
        .o433322211o.
        .o333222111o.
        ..o3222111o..
        ...o22111o...
        ...ooooooo...
        ..o2222111o..
        ...ooooooo...
    """,
    # The collection log's corner button: a tome with a gem on its cover, pale so it stands off the wood
    # (the user's pick, 2026-10-11; the flat closed book before it read as a slab).
    "ui_icon_book": """
        .oooooooooo.
        o1444444443o
        o1444444443o
        o1444o44443o
        o144o1o4433o
        o14o121o433o
        o144o1o3333o
        o1444o33333o
        o1443333332o
        o1433333322o
        o1oooooooooo
        o144444444o.
        .ooooooooo..
    """,
    # The leaderboard's corner button: a winner on a podium of three low blocks (the user's pick,
    # 2026-10-11). Three tall bars with no figure read as a chart; one joined block as a thumbs-up.
    "ui_icon_podium": """
        .....ooo.....
        .....o4o.....
        ....ooooo....
        ....o443o....
        ....ooooo....
        ....o444o....
        ooooo433o....
        o444o433ooooo
        o433o433o444o
        o433o433o433o
        o322o322o322o
        ooooooooooooo
    """,
    # The skill tree's corner button: nodes branching down from a root, the page's own picture (the
    # user's pick, 2026-10-11, in place of the star, which read as favourites or rewards).
    "ui_icon_tree": """
        ....ooooo....
        ....o443o....
        ....o432o....
        ....o322o....
        ....ooooo....
        .....o3o.....
        .ooooo3ooooo.
        .o333333333o.
        .o3ooooooo3o.
        ooooo...ooooo
        o443o...o443o
        o432o...o432o
        ooooo...ooooo
    """,
    # The achievements' corner button and an unreached rank's mark on an item card: a rosette (the
    # user's pick, 2026-10-11: they did not want the cup).
    "ui_icon_rosette": """
        ..ooooooo..
        .o4444433o.
        o444ooo333o
        o44o444o32o
        o44o443o32o
        o43o433o22o
        o333ooo222o
        .o3322222o.
        .ooooooooo.
        .o33o.o22o.
        .o33o.o22o.
        .o3oo.oo2o.
        .oo.....oo.
    """,
    # The heroes' corner button, the roster being a store: a market stall, striped awning over an open
    # front and its counter (the user's pick, qa/menu_icons_m3.png A, 2026-12-08). Shaded by `_edged`.
    "ui_icon_stall": """
        ..oooooooooo..
        .o4444444442o.
        o411331133112o
        o411331133112o
        o432222222232o
        .o4oooooooo4o.
        .o4o......o4o.
        .o4oooooooo4o.
        o422222222222o
        o4oooooooooo4o
        o442222222242o
        o42oooooooo42o
        .oo........oo.
    """,
    # The feedback corner button: a plain speech bubble (the user's pick, simplified from
    # qa/feedback_mark_m1.png A, 2026-12-17). Shaded by `_edged`.
    "ui_icon_feedback": """
        ..oooooooooo..
        .o4444444442o.
        o433333333332o
        o433333333332o
        o433333333332o
        o433333333332o
        o433333333332o
        .o4332222222o.
        ..o42ooooooo..
        ..o4o.........
        ...o..........
    """,
}
# The heirlooms' corner button is the items' chest with this gleam on its top right corner (the user's
# pick, 2026-10-11). `HEIRLOOM_GLEAM_AT` is where it goes on the ICON_SIDE square.
HEIRLOOM_GLEAM = """
    ...o...
    ..o4o..
    .oo4oo.
    o44443o
    .oo3oo.
    ..o3o..
    ...o...
"""
HEIRLOOM_GLEAM_AT = (7, 0)
# The bag's filter tabs (BagPage.FILTERS), one an equipment slot -- the weapon's is the sword above --
# and "all", a two-by-two grid. Silhouettes shaded by `_edged`, as the character panel's marks
# are; H
# is the ramp's dark, k a gap in the outline's dark (the user's pick, qa/bag_filter_m1_b.png, 2026-10-07).
SLOT_MARKS = {
    "ui_icon_slot_all": [
        "XXXX.XXXX",
        "XXXX.XXXX",
        "XXXX.XXXX",
        "XXXX.XXXX",
        ".........",
        "XXXX.XXXX",
        "XXXX.XXXX",
        "XXXX.XXXX",
        "XXXX.XXXX",
    ],
    "ui_icon_slot_offhand": [
        "XXXXXXXXXXX",
        "XXXXXHXXXXX",
        "XXXXXHXXXXX",
        "XXHHHHHHHXX",
        "XXXXXHXXXXX",
        "XXXXXHXXXXX",
        ".XXXXHXXXX.",
        "..XXXHXXX..",
        "...XXHXX...",
        "....XXX....",
        ".....X.....",
    ],
    "ui_icon_slot_helmet": [
        "....XXXX....",
        "..XXXXXXXX..",
        ".XXXXXXXXXX.",
        ".XXXXXXXXXX.",
        "XXXXXXXXXXXX",
        "XXkkkkkkkkXX",
        "XXXXXkkXXXXX",
        "XXXXXkkXXXXX",
        "XXXXXkkXXXXX",
        ".XXXX..XXXX.",
    ],
    "ui_icon_slot_body": [
        ".XXX....XXX.",
        "XXXXX..XXXXX",
        "XXXXXXXXXXXX",
        "XXXXXXXXXXXX",
        "XXXXXXXXXXXX",
        "..XXXXXXXX..",
        "..XXXXXXXX..",
        "..HHHHHHHH..",
        "..XXXXXXXX..",
        "..XXXXXXXX..",
    ],
    "ui_icon_slot_boots": [
        "..XXXXX....",
        "..XXXXX....",
        "..XXXXX....",
        "..XXXXX....",
        "..XXXXX....",
        "..XXXXXX...",
        "..XXXXXXXX.",
        ".XXXXXXXXXX",
        ".XXXXXXXXXX",
        ".HHHHHHHHHH",
    ],
    "ui_icon_slot_ring": [
        "....XXX....",
        "...XXHXX...",
        "....XXX....",
        "..XXXXXXX..",
        ".XX.....XX.",
        "XX.......XX",
        "XX.......XX",
        "XX.......XX",
        ".XX.....XX.",
        "..XXXXXXX..",
    ],
    "ui_icon_slot_amulet": [
        "X.........X",
        "X.........X",
        ".X.......X.",
        "..X.....X..",
        "...X...X...",
        "....XXX....",
        "...XXXXX...",
        "..XXXHXXX..",
        "..XXHHHXX..",
        "...XXHXX...",
        "....XXX....",
    ],
}

# The capstone stones' badges (`SkillTree.CAPSTONES`, Assets/Skills/<id>.png): what is left of the three skill
# trees the player's own tree of stones replaced (2026-10-08). Since 2026-12-16 (the user's pick, mock C of
# `tools/qa/capstone_m3.png`) each is its base's own node stone (`CAPSTONE_STONES`, the stones skill_stones.py
# carves, kept in their own colours so a badge matches the tree's nodes) with its face sunk flat (`_sunk`) and the
# user's pixellab symbol (2026-09-25) recoloured onto it (`_capstone_ink`), 32 px. The fortuneteller's spells still
# wear the old grey frame (`SKILL_FRAME`) in her tint.
SKILL_OUT = "Assets/Skills"
# The pack's whole 16 px icons, which a fortuneteller's spell with no symbol of its own still wears.
SKILL_ROOT = "Ability Icons/Icons (All)/"
SKILL_SIDE = 16
# capstone id -> the base of the node it is (`SkillTree.CAPSTONES`): the stone it is drawn on.
SKILLS = {
    "assassin": "str", "whirlwind": "str", "titan": "str",
    "collector": "int", "midas": "int", "alchemist": "int",
    "phantom": "dex", "bastion": "dex", "undying": "dex",
    # The user's three unique nodes (2026-12-15), drawn from `CAPSTONE_SYMBOLS` in pixellab_prompts.py.
    "warlord": "str", "duelist": "dex", "archmage": "int",
    # The user's Prospector (2026-12-16), its pixellab symbol a sack.
    "prospector": "int",
}
SKILL_PIXELLAB = "Skills/"
SKILL_FRAME = SKILL_PIXELLAB + "frame"
SKILL_BADGE = 32
CAPSTONE_STONES = "Stones/"
# The stone's body, whose colours are its ramp: inside this radius of the centre, past its outline.
CAPSTONE_BODY = 13
# The sunk face's radius; one ring past it is its wall, shadowed top-left and lit bottom-right as a numeral's groove
# is (skill_stones.py), and the symbol is cut off at that ring. The field, the wall's shadow and its lit lip are
# shares of the ramp, darkest first.
CAPSTONE_RECESS = 12.0
CAPSTONE_FIELD, CAPSTONE_DEEP, CAPSTONE_LIP = 0.3, 1 / 12, 0.9
# The symbol's highlights climb past the stone's lightest to an ENDESGA 64 tint of the base (`_capstone_ink`).
CAPSTONE_PALE = {"str": "#f6ca9f", "dex": "#d3fc7e", "int": "#94fdff"}
# The frame's lightness, measured: its outer ring ~0.06, the field ~0.15, the border's shade ~0.45 and light ~0.73,
# mapped onto a tint's colours so the bevel keeps its light and shade and only the hue moves.
SKILL_TINTS = {
    # The fortuneteller's spells: purple, hers alone (the user, 2026-09-25), as the pack's placeholders were.
    "teller": [(0.0, "#2f3236"), (0.06, "#221931"), (0.15, "#34264a"), (0.45, "#574175"), (0.73, "#7b70ad"),
            (1.0, "#c1b5cf")],
}
# Her spells' pixellab symbols (`Fortune/<reading>.png`), laid on the same frame in the "teller" tint; a reading not
# listed keeps its pack icon.
FORTUNE_PIXELLAB = "Fortune/"
FORTUNE_SYMBOLS = {"roads", "treasure", "relic", "appraise", "scour", "homecoming", "transcend"}
# How far from each corner the frame's near-black rounding is cleared, and how dark a pixel must be to go.
SKILL_CORNER_REACH = 3
SKILL_CORNER_DARKEST = 0.09

# Hunt and Dissolve are drawn, not listed here: tools/fortune_marks.py, written by main().
# The fortuneteller's seven spells, off the same pack in the one colourway neither skill tree uses:
# purple is hers alone, so a spell on her grid is never mistaken for a skill. Placeholder art -- the
# pack draws no fortuneteller, and these stand in until something is drawn for her.
#
# reading (FortuneTeller's own names) -> file under "Ability Icons/Icons (All)"
FORTUNE_OUT = "Assets/Fortune"
FORTUNE = {
    "roads": "Purple12",
    "treasure": "Purple14",
    "relic": "Purple1",
    "appraise": "Purple15",
    "scour": "Purple8",
    # An arch to walk back through, which is the nearest thing in the pack to a road home.
    "homecoming": "Purple11",
    # The way out: the user's own cracked orb (2026-09-25), a pixellab symbol with no pack stand-in.
    "transcend": None,
}
# What the face pads its icon by. The game's own copy is UITheme.ICON_FACE_MARGIN -- padding is a
# decision the theme makes, the way UITheme.BUTTON_MARGIN is; this one is here so the preview draws
# the button at the size the game will, which is the only size worth judging the icons at.
ICON_PAD = 4
# Icons.png is drawn in the wood panel's own brown ramp: the pack means these marks to be engraved
# on wood, which is why ui_doll above is cut from the same family. On the brown button face they
# would barely read, so the ramp is mapped onto the pack's cream -- the two lightest steps are the
# cream panel's own #cda677 and #e5d6a1 (Palette.SLOT_TAN and PANEL_CREAM), and the outline stays a
# mid brown rather than going white, so the icon keeps an edge against the face it sits on.
BONE_RAMP = {
    "#3e1f1d": "#6b4a30",
    "#603928": "#a98b5e",
    "#70492a": "#cda677",
    "#825c2f": "#e5d6a1",
    "#88682d": "#f4ecc6",
}
# The marks that stand bare on the cream body, with no face behind them -- the way the pack lays its
# speaker and its note beside the settings' sliders and its three craft tabs on the panel's frame.
# These keep Icons.png's own brown ramp ("_brown"), and the tabs come a second time in the pack's
# green ("_green") for the one that is open: the pack turns the open craft tab's mark green and
# changes nothing else. GREEN_KEY is measured off Icons.png, which draws its T, its pot and its
# scissors in both colourways: 603928 -> 2c4645, 70492a -> 3f7168, 88682d -> 50a978, a07f2d ->
# 57c767 -- the outline to the close button's teal family and the ramp to the bar's green.
BARE = ["ui_icon_auto", "ui_icon_filter", "ui_icon_trash", "ui_icon_coins", "ui_icon_scroll", "ui_icon_sword",
        "ui_icon_chest",
        "ui_icon_gem", "ui_icon_anvil", "ui_icon_crystal", "ui_icon_kills", "ui_icon_pencil", *SLOT_MARKS]
GREEN_TABS = ["ui_icon_auto", "ui_icon_filter", "ui_icon_scroll", "ui_icon_sword", "ui_icon_gem", "ui_icon_anvil",
              "ui_icon_crystal", "ui_icon_chest", *SLOT_MARKS]
GREEN_KEY = {"#3e1f1d": "#2c4645", "#603928": "#3f7168", "#70492a": "#478773", "#825c2f": "#50a978",
             "#88682d": "#57c767"}

# The character panel in the top-left corner, off the UI pack's character_panel.png. The pack draws
# it eight times over -- with and without a portrait, with empty and with filled bars -- so the frame
# is the empty-circle, empty-trough one, and each bar is cut off the filled variant beside it at the
# very rectangle it fills, which is what makes a bar land in its trough to the pixel. The loose bars
# at the foot of the sheet are the same colours but not the same lengths as the troughs, so they are
# not used.
#
# Every x and y here is measured: the frame's bbox in its 96x32 block, and each bar by diffing the
# empty panel against the filled one -- exactly the pixels that change.
#
# The pack's top two troughs are health and mana, which the player has neither of, so they are painted
# into one dark band that holds the name and level (mockup: qa/char_panel_m1.png, A): the light line
# between them and the second trough's stepped end are filled with the trough's own dark, rows
# CHAR_BAND_ROWS from x CHAR_BAND_LEFT to just inside the rim, the rim being each row's last three
# pixels.
CHAR_SHEET = "2D Pixel UI/PNG/character_panel"
CHAR_FRAME = (2, 34, 84, 30)
# name -> (x, y, w) in the frame; every bar is two pixels tall. The filled panel is 96 px to the right.
CHAR_BARS = {"xp": (29, 18, 38)}
CHAR_BAND_ROWS = range(11, 16)
CHAR_BAND_LEFT = 29
# The level's badge under the portrait (2026-10-03, mockup qa/char_plate_m2.png): the ring's outline,
# its rim and the band's dark, its corners cut, at the frame's own pixel -- the game widens it by its
# middle column to the number, as it does the frame. o outline, r rim, f the band's dark.
CHAR_BADGE = """
    .ooooooooo.
    orrrrrrrrro
    orfffffffro
    orfffffffro
    orfffffffro
    orfffffffro
    orrrrrrrrro
    .ooooooooo.
"""
CHAR_BADGE_KEY = {"o": "#391f21", "r": "#bf6f4a", "f": "#5d2c28"}
# The two marks of the band's damage line, where the name stood (the user's picks, 2026-10-04, off
# qa/char_hand_m3.png and qa/char_sword_m4.png): a hand for a click, and for a second of the weapon on
# its own a sword with a clock in its corner. In the corner marks' manner and creamed like them
# (`_edged`), at the interface's pixel, not the frame's, since they stand beside the small font's
# figures. X is lit by its edges, H is the grip (the ramp's dark), k a gap in the outline's dark.
# The hand is the cursor pack's own pointing hand (tile 137) without its two-pixel outline: a
# straight two-pixel finger and the thumb a pixel apart, which is what made it crisp where a hand
# drawn freely was not.
CHAR_HAND = [
    "...XX.......",
    "...XX.......",
    "...XX.......",
    "...XX.XX....",
    "...XXXXXXXX.",
    "XX.XXXXXXXXX",
    "XXXXXXXXXXXX",
    ".XXXXXXXXXXX",
    "..XXXXXXXXXX",
    "...XXXXXXXX.",
    "...XXXXXXXX.",
    "....XXXXXX..",
]
# The bag's sword pose, its guard shorter, drawn on the same rule as the hand.
CHAR_SWORD = [
    "..........XX",
    ".........XXX",
    "........XXX.",
    ".......XXX..",
    "......XXX...",
    ".X...XXX....",
    ".XX.XXX.....",
    "..XXXX......",
    "...XX.......",
    "..H.XX......",
    ".H...XX.....",
    "X...........",
]
# Its clock, in the sword's bottom-right corner: the hands at twelve and three.
CHAR_CLOCK = [
    ".XXXX.",
    "XXkXXX",
    "XXkXXX",
    "XXkkXX",
    "XXXXXX",
    ".XXXX.",
]
# The swing mark's square: the sword in its top left, the clock in its bottom right.
CHAR_SWING_SIDE = (16, 15)
CHAR_RIM = 3
CHAR_BAR_HEIGHT = 2
CHAR_FILLED_DX = 96
# A point inside the portrait circle; the circle is whatever transparent run is joined to it.
CHAR_CIRCLE_SEED = (14, 14)
# The ring's middle column, which the badge is centred on: its foot is the four pixels 13 to 16.
# CharacterPanel.CIRCLE_MIDDLE.
CHAR_CIRCLE_MIDDLE = 14.5
# The player's portrait: the kobold's first idle frame, framed so the eye and the tip of the snout sit
# in the circle -- the head is twice the circle's width, and the snout is what says kobold -- on the
# pack's own lilac disc, which the blue hide stands off where the pack's paler blue would not.
CHAR_KOBOLD = ("Assets/Player/idle.png", 58, 38)
CHAR_DISC = (120, 124, 195, 255)
# The XP gem: row 8, column 6 of Icons.png, its whole 6x6 extent.
XP_GEM = ("2D Pixel UI/PNG/Icons", 85, 117, 6, 6, 1)

def _rgb(text):
    """One "#rrggbb" as the opaque RGBA tuple the images are keyed by."""
    return tuple(int(text[i:i + 2], 16) for i in (1, 3, 5)) + (255,)


def _recolor(hue, sat, dim=1.0):
    """A colour map over GREEN_RAMP: the same lightness, another hue and saturation."""
    table = {}
    for text in GREEN_RAMP:
        r, g, b = (int(text[i:i + 2], 16) for i in (1, 3, 5))
        _, light, _ = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
        out = colorsys.hls_to_rgb(hue, min(1.0, light * dim), sat)
        table[(r, g, b, 255)] = tuple(round(v * 255) for v in out) + (255,)
    return table


BROWN = _recolor(BROWN_HUE, BROWN_SAT, BROWN_DIM)
# Every lettered button is played in the icon buttons' brown, so a word and a mark sit on the same
# face; only the destructive ones keep the pack's red.
VARIANTS = {
    "normal": BROWN,
    "danger": _recolor(DANGER_HUE, DANGER_SAT),
    "gold": _recolor(GOLD_HUE, GOLD_SAT, GOLD_DIM),
}
# A variant cut on only some surfaces; the rest go on every one. The gold door stands on no panel, so
# it takes the wood row's drop shadow, as the brown face does.
VARIANT_SURFACES = {"gold": ("wood",)}
# The pack's own green, unrecoloured, for the one press a counter is there for (Buy, Accept, Claim,
# Upgrade): brown says "a thing you can do", green says "the thing to do here". Cream surface only --
# no wood panel carries one.
GO_SURFACES = ("light",)
DISABLED = _recolor(DISABLED_HUE, DISABLED_SAT, DISABLED_DIM)
# The order a button's four states are read in, which is the order the previews lay them out in.
STATE_ORDER = ["normal", "hover", "pressed", "disabled"]


def _lift(colors, factor):
    """A colour map that raises each colour's lightness, keeping its hue and saturation."""
    table = {}
    for text in colors:
        r, g, b = (int(text[i:i + 2], 16) for i in (1, 3, 5))
        hue, light, sat = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
        out = colorsys.hls_to_rgb(hue, min(1.0, light * factor), sat)
        table[(r, g, b, 255)] = tuple(round(v * 255) for v in out) + (255,)
    return table


def _grey(image):
    """Every colour drained to its own lightness, for a dead icon."""
    out = image.copy()
    pixels = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, alpha = pixels[x, y]
            if alpha == 0:
                continue
            _, light, _ = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
            grey = colorsys.hls_to_rgb(DISABLED_HUE, light * DISABLED_DIM, DISABLED_SAT)
            pixels[x, y] = tuple(round(v * 255) for v in grey) + (alpha,)
    return out


def _sink(icon):
    """Pressed, the pack's way: the face drawn a pixel lower with its drop shadow gone."""
    out = Image.new("RGBA", icon.size, (0, 0, 0, 0))
    out.paste(icon.crop((0, 0, icon.width, icon.height - 1)), (0, 1))
    return out


def _cut_out(image, background):
    """The background showing through a cut corner is not part of the sprite."""
    out = image.copy()
    pixels = out.load()
    for y in range(out.height):
        for x in range(out.width):
            if pixels[x, y] == background:
                pixels[x, y] = (0, 0, 0, 0)
    return out


def _map_colors(image, table):
    if not table:
        return image.copy()
    out = image.copy()
    pixels = out.load()
    for y in range(out.height):
        for x in range(out.width):
            pixels[x, y] = table.get(pixels[x, y], pixels[x, y])
    return out


def check(name, image, margin):
    """Every row and column a StyleBoxTexture tiles has to be uniform, or the seams show."""
    left, top, right, bottom = margin
    pixels = image.load()
    mid_x = range(left, image.width - right)
    mid_y = range(top, image.height - bottom)
    bad = []
    for y in range(image.height):
        if len({pixels[x, y] for x in mid_x}) > 1:
            bad.append("row %d" % y)
    for x in range(image.width):
        if len({pixels[x, y] for y in mid_y}) > 1:
            bad.append("column %d" % x)
    if bad:
        raise SystemExit("%s does not tile: %s is not one colour" % (name, ", ".join(bad)))


def build():
    sources = {}
    sprites = {}
    margins = {}

    def sheet(name):
        if name not in sources:
            sources[name] = Image.open(os.path.join(SRC, name + ".png")).convert("RGBA")
        return sources[name]

    for name, (src, x, y, w, h, margin) in PANELS.items():
        sprites[name] = sheet(src).crop((x, y, x + w, y + h))
        margins[name] = margin

    name, src, columns, rows, margin = HEADED
    width = sum(x1 - x0 for x0, x1 in columns)
    height = sum(y1 - y0 for y0, y1 in rows)
    headed = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    dy = 0
    for y0, y1 in rows:
        dx = 0
        for x0, x1 in columns:
            headed.paste(sheet(src).crop((x0, y0, x1, y1)), (dx, dy))
            dx += x1 - x0
        dy += y1 - y0
    sprites[name] = headed
    margins[name] = margin

    w, h = BUTTON_SIZE
    for surface, row in BUTTON_ROW.items():
        for variant, table in VARIANTS.items():
            if surface not in VARIANT_SURFACES.get(variant, BUTTON_ROW):
                continue
            for state, x in BUTTON_STATE_X.items():
                crop = sheet("Buttons").crop((x, row, x + w, row + h))
                name = "ui_btn_%s_%s_%s" % (surface, variant, state)
                sprites[name] = _map_colors(crop, table)
                margins[name] = BUTTON_MARGIN
            # The pack has no dead face, so it is the normal one drained of colour.
            x = BUTTON_STATE_X["normal"]
            name = "ui_btn_%s_%s_disabled" % (surface, variant)
            sprites[name] = _map_colors(sheet("Buttons").crop((x, row, x + w, row + h)), DISABLED)
            margins[name] = BUTTON_MARGIN
        if surface in GO_SURFACES:
            for state, x in BUTTON_STATE_X.items():
                name = "ui_btn_%s_go_%s" % (surface, state)
                sprites[name] = sheet("Buttons").crop((x, row, x + w, row + h))
                margins[name] = BUTTON_MARGIN
            x = BUTTON_STATE_X["normal"]
            sprites["ui_btn_%s_go_disabled" % surface] = _map_colors(
                    sheet("Buttons").crop((x, row, x + w, row + h)), DISABLED)
            margins["ui_btn_%s_go_disabled" % surface] = BUTTON_MARGIN

    # The brown face, which is the same rectangle in another key. It has no surface of its own: it
    # stands on the map rather than on a panel, so it takes the wood row's drop shadow and stops
    # there -- one family of four rather than the two-by-two above. Its dead face is the same grey
    # every other family's is, because a switched-off button is not brown any more than it is green.
    for state, x in BUTTON_STATE_X.items():
        name = "ui_btn_brown_%s" % state
        sprites[name] = _map_colors(sheet("Buttons").crop((x, BUTTON_ROW["wood"], x + w,
                                                           BUTTON_ROW["wood"] + h)), BROWN)
        margins[name] = BUTTON_MARGIN
    x = BUTTON_STATE_X["normal"]
    sprites["ui_btn_brown_disabled"] = _map_colors(
            sheet("Buttons").crop((x, BUTTON_ROW["wood"], x + w, BUTTON_ROW["wood"] + h)), DISABLED)
    margins["ui_btn_brown_disabled"] = BUTTON_MARGIN

    src, x, y, w, h = CLOSE
    close = _cut_out(sheet("Buttons" if src == "Buttons" else src).crop((x, y, x + w, y + h)), BAR_FACE)
    icons = {
        "ui_close_normal": close,
        "ui_close_hover": _map_colors(close, _lift(GREEN_FAMILY, HOVER_LIFT)),
        "ui_close_pressed": _sink(close),
        "ui_close_disabled": _grey(close),
    }

    # An icon is drawn, never stretched, so it has no margins and nothing to check for tiling.
    for name, image in sprites.items():
        check(name, image, margins[name])
    for name, image in icons.items():
        sprites[name] = image
        margins[name] = (0, 0, 0, 0)
    return sprites, margins


def _cut(entry, trim=True):
    """One rectangle off a pack sheet, trimmed to what is actually drawn and scaled.

    Nothing cut this way is checked for tiling: it is drawn at its own size and never stretched, so
    it has no nine-slice and no rows to keep uniform -- the same reason the close button skips check().

    `trim` is what an icon wants and a frame or a notch does not: those have to keep the rectangle's
    own size, whether or not their art reaches its edge.
    """
    src, x, y, w, h, scale = entry
    if ".zip!" in src:
        # A sheet still inside its pack's zip: "<the zip>!<the path in it>". Nothing is unpacked.
        archive, inner = src.split("!")
        with zipfile.ZipFile(os.path.join(POTENTIAL, archive)) as pack_zip:
            sheet = Image.open(io.BytesIO(pack_zip.read(inner + ".png")))
    else:
        sheet = Image.open(os.path.join(POTENTIAL, src + ".png"))
    art = sheet.convert("RGBA").crop((x, y, x + w, y + h))
    box = art.getbbox() if trim else None
    if box:
        art = art.crop(box)
    if scale != 1:
        art = art.resize((art.width * scale, art.height * scale), Image.NEAREST)
    return art


def _squared(name, art):
    """`art` centred on a GEAR_SIDE square. Centred rather than left where the measurement found it:
    an icon sitting off-centre in its square reads as a mistake once there is a grid of them."""
    if art.width > GEAR_SIDE or art.height > GEAR_SIDE:
        raise SystemExit("%s is %dx%d, too big for a %d square"
                         % (name, art.width, art.height, GEAR_SIDE))
    square = Image.new("RGBA", (GEAR_SIDE, GEAR_SIDE), (0, 0, 0, 0))
    square.alpha_composite(art, ((GEAR_SIDE - art.width) // 2, (GEAR_SIDE - art.height) // 2))
    return square


def _outlined(art, own_edge=False):
    """`art` ending in a dark outline one pixel thick, all the way round: the finish every base wears.

    Where the outline goes is where the RPG pack puts its white border. Measured off all 105 of its
    icons, that border is pure (255, 255, 255), one pixel thick, and it is every opaque pixel that
    touches clear on one of its four sides plus the odd corner fill that touches it only diagonally.
    So it is found from the outside in -- a pure white pixel with clear among its eight neighbours
    -- and never by colour over the whole sprite: the pack also puts pure white on a blade glint and
    in the heart of the torch flame, a handful of pixels an icon, and none of them touches clear.
    Every pixel of that ring is painted ink. The pack ships some pieces without the border (four of
    the six originals in Assets/Gear are those: the sword, the shield, the boot, the wooden armour),
    and a drawing may come with none, so where under half the edge is white the ring is *added*: the
    clear pixels on the four sides of the art. Either way the art inside is never touched and the
    outline stands outside it, inside the 32 square.

    An earlier version cleared a border pixel wherever what it stood against was already dark, to
    keep the line thin. It was turned down: the pack shades towards its edge in mid browns that are
    dark enough to pass that test and nowhere near as dark as ink, so a cut piece ended in 56% ink
    on average (the leather boot in 1%) where a drawn one ended in 88%, and the two read as two
    finishes on one sheet. One rule now, and tools and qa both count it: every opaque pixel that
    touches clear is ink.

    The ink is the sprite's own: the hue and saturation of its darkest twentieth, no lighter than
    OUTLINE_INK -- on the pack's pale pieces (the bow, the skull, the candle) the darkest tone is a
    mid brown, and a mid brown line on a tan socket is no line at all. The pack's few ghost pixels
    (alpha under 14, round the hammer) are cleared first.
    """
    out = art.copy()
    px = out.load()
    w, h = out.size
    for y in range(h):
        for x in range(w):
            if px[x, y][3] < 128:
                px[x, y] = (0, 0, 0, 0)

    def around(x, y, ways):
        return [(x + dx, y + dy) for dx, dy in ways]

    def clear(spot):
        return not (0 <= spot[0] < w and 0 <= spot[1] < h) or px[spot][3] == 0

    solid = {(x, y) for y in range(h) for x in range(w) if px[x, y][3]}
    if not solid:
        return out
    ring = {spot for spot in solid if px[spot][:3] == (255, 255, 255)
            and any(clear(near) for near in around(*spot, _EIGHT))}
    edge = [spot for spot in solid if any(clear(near) for near in around(*spot, _FOUR))]
    if own_edge:
        # The art's own outline, recoloured: see PIXELLAB.
        ring = set(edge)
    elif 2 * len(ring) < len(edge):
        # No border to repaint, so the ring is added -- on a canvas a pixel bigger each way if the
        # art runs to the edge of this one; the callers centre whatever comes back on the square.
        if any(x in (0, w - 1) or y in (0, h - 1) for x, y in solid):
            grown = Image.new("RGBA", (w + 2, h + 2), (0, 0, 0, 0))
            grown.alpha_composite(out, (1, 1))
            return _outlined(grown)
        ring = {near for spot in edge for near in around(*spot, _FOUR) if near not in solid}
    inside = sorted(solid - ring, key=lambda spot: colorsys.rgb_to_hls(*[v / 255 for v in px[spot][:3]])[1])
    if not inside:
        return out
    dark = inside[:max(1, len(inside) // 20)]
    mean = [sum(px[spot][k] for spot in dark) / len(dark) / 255 for k in range(3)]
    hue, lightness, sat = colorsys.rgb_to_hls(*mean)
    ink = tuple(round(v * 255) for v in colorsys.hls_to_rgb(hue, min(lightness, OUTLINE_INK), sat)) + (255,)
    for spot in ring:
        px[spot] = ink
    return out


def outline_share(art):
    """How much of `art`'s edge -- its opaque pixels that touch clear -- is outline ink, 0 to 1."""
    px = art.load()
    w, h = art.size
    edge = [px[x, y] for y in range(h) for x in range(w) if px[x, y][3] and any(
        not (0 <= x + dx < w and 0 <= y + dy < h) or px[x + dx, y + dy][3] == 0 for dx, dy in _FOUR)]
    inked = [p for p in edge if colorsys.rgb_to_hls(*[v / 255 for v in p[:3]])[1] <= OUTLINE_INK + 0.02]
    return len(inked) / max(1, len(edge))


def _oklab(rgb):
    """sRGB rows (0-255) to OKLab, the space the palette is matched in: its steps are even to the eye."""
    import numpy as np
    c = np.asarray(rgb, float) / 255
    c = np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
    lms = np.cbrt(c @ np.array([[0.4122214708, 0.2119034982, 0.0883024619],
                                [0.5363325363, 0.6806995451, 0.2817188376],
                                [0.0514459929, 0.1073969644, 0.6299787005]]))
    return lms @ np.array([[0.2104542553, 1.9779984951, 0.0259040371],
                           [0.7936177850, -2.4285922050, 0.7827717662],
                           [-0.0040720468, 0.4505937099, -0.8086757660]])


def _paletted(art):
    """`art` in the game's own colours (`hexlib.PALETTE`, the map's and the backdrops'), its alpha untouched
    so no shape moves: see PALETTE_LIGHT_WEIGHT. The outline goes to the palette's ink. Two neighbouring
    colours a clear step apart in lightness that would land on one palette colour are kept apart -- the
    one farther from it takes its next nearest on its own side -- so a fold or a rim does not melt away."""
    import numpy as np
    palette, lab = _palette()
    out = art.copy()
    px = out.load()
    w, h = out.size
    solid = {(x, y) for y in range(h) for x in range(w) if px[x, y][3]}
    edge = {(x, y) for x, y in solid if any((x + dx, y + dy) not in solid for dx, dy in _FOUR)}
    colours = sorted({px[spot][:3] for spot in solid - edge})
    have = _oklab(colours) if colours else np.zeros((0, 3))
    have[:, 0] = np.clip(have[:, 0], 0, 1) ** PALETTE_LIFT
    gap = lab[None] - have[:, None]
    gap[..., 0] *= PALETTE_LIGHT_WEIGHT
    order = np.argsort((gap ** 2).sum(-1), axis=1)
    at = {c: i for i, c in enumerate(colours)}
    pick = dict.fromkeys(colours, 0)
    apart = {tuple(sorted((px[a][:3], px[b][:3])))
             for a in solid - edge for b in ((a[0] + 1, a[1]), (a[0], a[1] + 1)) if b in solid and b not in edge
             and px[a][:3] != px[b][:3]
             and abs(have[at[px[a][:3]], 0] - have[at[px[b][:3]], 0]) > PALETTE_KEEP_APART}

    def chosen(c):
        return order[at[c]][pick[c]]

    for _ in range(6):
        clashes = [(p, q) for p, q in apart if chosen(p) == chosen(q)]
        if not clashes:
            break
        for p, q in clashes:
            if chosen(p) != chosen(q):
                continue
            shared = lab[chosen(p), 0]
            mover, other = (p, q) if abs(have[at[p], 0] - shared) > abs(have[at[q], 0] - shared) else (q, p)
            above = have[at[mover], 0] > have[at[other], 0]
            k = pick[mover] + 1
            while k < len(palette) and (lab[order[at[mover]][k], 0] > shared) != above:
                k += 1
            if k < len(palette):
                pick[mover] = k
    ink = palette[_palette_ink()]
    for spot in solid:
        colour = ink if spot in edge else palette[chosen(px[spot][:3])]
        px[spot] = colour + (px[spot][3],)
    return out


def _palette():
    """The generator's palette, clear left out, as RGB tuples and as OKLab rows."""
    sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "AI-sprites-generator"))
    import hexlib
    colours = [tuple(int(code[i:i + 2], 16) for i in (1, 3, 5)) for name, code in hexlib.PALETTE if name != "clear"]
    return colours, _oklab(colours)


def _palette_ink():
    """Where the palette's `ink` is in `_palette`'s list."""
    import hexlib
    return [name for name, _ in hexlib.PALETTE if name != "clear"].index("ink")


def _doubled(art):
    """Whether `art` is smaller art blown up: every 2x2 block of it, from its own corner, one colour.

    The preview asks this of every cell, because it is the one thing about a source the eye gets
    wrong at 3x and right at 1x: a doubled icon beside a true one reads as a different game.
    """
    box = art.getbbox()
    if not box:
        return False
    art = art.crop(box)
    if art.width % 2 or art.height % 2:
        return False
    half = art.resize((art.width // 2, art.height // 2), Image.NEAREST)
    return half.resize(art.size, Image.NEAREST).tobytes() == art.tobytes()


def _shift(art, bands, grey=None):
    """`art` with every pixel whose hue falls in a band moved: see UNIQUE_GEAR. Greys are left alone --
    the outline and the amulet's cord have no hue worth the name.

    `grey` is (hue, saturation) and may name a third number, what to multiply those pixels' lightness
    by. Without it an iron piece and a steel one come out the same value wherever a pack drew its
    metal colourless, which is most of the armour in them: the band's own light_mul never reaches
    those pixels, and hue and saturation alone cannot say dark.
    """
    out = art.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            hue, light, sat = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
            if a == 0:
                continue
            if sat < 0.2:
                # Steel has no hue to move, so it is given one: only where `grey` asks, and never the
                # white outline or the black line, which a hue would do nothing to anyway.
                if grey and 0.15 < light < 0.95:
                    dim = grey[2] if len(grey) > 2 else 1.0
                    # Never past the white outline: a pack that draws its steel bright already sits
                    # near the ceiling, and a steel recipe that suits the RPG pack turns Raven's
                    # morningstar into a snowball without this.
                    px[x, y] = tuple(round(c * 255) for c in colorsys.hls_to_rgb(
                            grey[0], min(light * dim, GREY_CEILING), grey[1])) + (a,)
                continue
            for low, high, add, sat_mul, light_mul in bands:
                if low <= hue <= high:
                    moved = colorsys.hls_to_rgb((hue + add) % 1.0,
                                                min(light * light_mul, GREY_CEILING),
                                                min(sat * sat_mul, 1.0))
                    px[x, y] = tuple(round(c * 255) for c in moved) + (a,)
                    break
    return out


def _generator():
    """AI-sprites-generator/gear.py, which draws what no pack does."""
    sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "AI-sprites-generator"))
    import gear
    return gear


def unique_gear():
    """The unique items' icons, each on its own GEAR_SIDE square."""
    out = {}
    for name, entry in UNIQUE_GEAR.items():
        out[name] = _squared(name, _paletted(_shift(_outlined(_cut(entry[0]), own_edge=True), *entry[1:])))
    return out


def _fire(art):
    """The flame of a torch: its bright warm pixels (value 0.85 up), grown into the orange beside them, and of those
    only the biggest connected patch, so a lit knot on the haft is not taken for fire. See BASE_FIRE."""
    px = art.load()
    w, h = art.size

    def warm(spot, hue_most, sat_least, value_least):
        if not (0 <= spot[0] < w and 0 <= spot[1] < h) or not px[spot][3]:
            return False
        hue, sat, value = colorsys.rgb_to_hsv(*[v / 255 for v in px[spot][:3]])
        return hue <= hue_most and sat >= sat_least and value >= value_least

    def around(spot):
        return [(spot[0] + dx, spot[1] + dy) for dx in (-1, 0, 1) for dy in (-1, 0, 1)]

    grown = {(x, y) for y in range(h) for x in range(w) if warm((x, y), 0.17, 0.3, 0.85)}
    frontier = list(grown)
    while frontier:
        for spot in around(frontier.pop()):
            if spot not in grown and warm(spot, 0.14, 0.45, 0.6):
                grown.add(spot)
                frontier.append(spot)
    best, seen = set(), set()
    for start in grown:
        if start in seen:
            continue
        patch, frontier = {start}, [start]
        seen.add(start)
        while frontier:
            for spot in around(frontier.pop()):
                if spot in grown and spot not in seen:
                    seen.add(spot)
                    patch.add(spot)
                    frontier.append(spot)
        best = max(best, patch, key=len)
    return best


def _glowed(art, fire):
    """`art` with FIRE_GLOW on the clear pixels one and two steps outside the flame and its outline, the nearer
    ring the stronger (FIRE_GLOW_ALPHAS)."""
    out = art.copy()
    px = out.load()
    w, h = out.size
    body = {(x + dx, y + dy) for x, y in fire for dx in (-1, 0, 1) for dy in (-1, 0, 1)
            if 0 <= x + dx < w and 0 <= y + dy < h and px[x + dx, y + dy][3] == 255}
    for step, alpha in enumerate(FIRE_GLOW_ALPHAS, 1):
        ring = {(x + dx, y + dy) for x, y in body for dx in range(-step, step + 1) for dy in range(-step, step + 1)}
        for x, y in ring:
            if 0 <= x < w and 0 <= y < h and px[x, y][3] == 0:
                px[x, y] = FIRE_GLOW + (alpha,)
    return out


def unique_old():
    """The icons the pixellab pieces replaced, made as they were: see UNIQUE_OLD."""
    # A retired pixellab piece (`PIXELLAB + "Retired/"`) is finished as it was while it was the icon, as `unique_gear`.
    out = {name: _squared(name, _paletted(_shift(_outlined(_cut(entry[0]), own_edge=True), *entry[1:])))
           if entry[0][0].startswith(PIXELLAB) else _squared(name, _shift(_outlined(_cut(entry[0])), *entry[1:]))
           for name, entry in UNIQUE_OLD.items()}
    out.update(unique_drawn(UNIQUE_OLD_DRAWN))
    return out


def unique_drawn(names):
    """The drawn unique icons, finished the way every base is."""
    draw = _generator().UNIQUES
    out = {}
    for name in names:
        art = _outlined(draw[name]())
        if _doubled(art) or outline_share(art) < OUTLINE_FLOOR:
            raise SystemExit("%s: doubled, or its edge is not outline ink" % name)
        out[name] = _squared(name, art.crop(art.getbbox()))
    return out


def unique_preview(cut):
    """Every unique icon on the bag's tan socket inside the gold ring a unique wears, and under it the
    same square blacked out, which is how the collection log draws one not yet found."""
    socket, gold = (0x8A, 0x6F, 0x4E, 0xFF), (0xE8, 0xB8, 0x3C, 0xFF)
    side, pad, cols = GEAR_SIDE + 8, 6, 9
    rows = (len(cut) + cols - 1) // cols
    band = 2 * side + 3 * pad
    out = Image.new("RGBA", (pad + cols * (side + pad), rows * band), (0xE8, 0xDC, 0xC0, 0xFF))
    for i, name in enumerate(cut):
        x, y = pad + (i % cols) * (side + pad), (i // cols) * band
        out.paste(Image.new("RGBA", (side, side), gold), (x, y + pad))
        out.paste(Image.new("RGBA", (side - 4, side - 4), socket), (x + 2, y + pad + 2))
        out.alpha_composite(cut[name], (x + 4, y + pad + 4))
        out.paste(Image.new("RGBA", (side, side), socket), (x, y + side + 2 * pad))
        dark = Image.new("RGBA", cut[name].size, (0, 0, 0, 0xFF))
        dark.putalpha(cut[name].getchannel("A"))
        out.alpha_composite(dark, (x + 4, y + side + 2 * pad + 4))
    return out.resize((out.width * 3, out.height * 3), Image.NEAREST)


def base_gear():
    """Every base, cut, drawn or marked missing as BASE_KINDS says, every one through `_outlined`.

    Nothing is read out of Assets/Gear, which is where these are written. A doubled icon stops the
    build, and so does one whose edge is not outline ink: see `_doubled` and `outline_share`.
    """
    generator = _generator()
    out = {}
    for _slot, tiers in BASE_KINDS.values():
        for tier in tiers:
            name, source = tier[0], tier[1]
            if source == DRAWN:
                art = _outlined(generator.ICONS[name]())
            elif source == MISSING:
                art = _outlined(_drawn(MISSING_MARK), own_edge=True)
            elif source[0].startswith(PIXELLAB_BASES):
                art = _plugged(_cut(source), BASE_HOLE_MOST)
                if name in BASE_TRANSPOSE:
                    art = art.transpose(Image.TRANSPOSE)
                if name in BASE_FILL:
                    art = _filled(art)
                fire = _fire(art) if name in BASE_FIRE else set()
                art = _outlined(art, own_edge=True)
            else:
                art = _outlined(_cut(source))
            if len(tier) > 2:
                art = _shift(art, *BASE_TINTS[tier[2]])
            art = _paletted(art)
            if _doubled(art):
                raise SystemExit("%s is doubled art: every 2x2 block of it is one colour" % name)
            if outline_share(art) < OUTLINE_FLOOR:
                raise SystemExit("%s: only %d%% of its edge is outline ink" % (name, 100 * outline_share(art)))
            if name in BASE_FIRE:
                # After the ink check: the glow is meant to sit outside the outline.
                art = _glowed(art, fire)
            out[name] = _squared(name, art.crop(art.getbbox()))
    return out


def _plugged(art, most):
    """`art` with every enclosed clear patch of at most `most` pixels filled with the darkest colour beside it: the
    shadow of the seam the drawing meant. A patch that reaches the edge of the art is outside it, and left alone."""
    out = art.copy()
    px = out.load()
    w, h = out.size
    clear = {(x, y) for y in range(h) for x in range(w) if px[x, y][3] < 128}
    seen = set()
    for start in sorted(clear):
        if start in seen:
            continue
        patch, todo, open_edge = [start], [start], False
        seen.add(start)
        while todo:
            x, y = todo.pop()
            if x in (0, w - 1) or y in (0, h - 1):
                open_edge = True
            for dx, dy in _FOUR:
                near = (x + dx, y + dy)
                if near in clear and near not in seen:
                    seen.add(near)
                    patch.append(near)
                    todo.append(near)
        if open_edge or len(patch) > most:
            continue
        rim = [px[x + dx, y + dy] for x, y in patch for dx, dy in _FOUR
               if 0 <= x + dx < w and 0 <= y + dy < h and (x + dx, y + dy) not in clear]
        fill = min(rim, key=lambda c: sum(c[:3]))
        for spot in patch:
            px[spot] = fill[:3] + (255,)
    return out


def _filled(art):
    """`art` stretched, nearest-neighbour, until its longer side is GEAR_SIDE: see BASE_FILL."""
    art = art.crop(art.getbbox())
    factor = GEAR_SIDE / max(art.size)
    return art.resize((round(art.width * factor), round(art.height * factor)), Image.NEAREST)


def base_old():
    """The icons the pixellab bases replaced, made as they were: see BASE_OLD."""
    out = {}
    for name, source in BASE_OLD.items():
        art = _outlined(_generator().ICONS[name]() if source == DRAWN else _cut(source))
        out[name] = _squared(name, art.crop(art.getbbox()))
    return out


def base_preview(cut):
    """Every base: a row to a kind, a column to a tier, grouped under their slot.

    Drawn at this size because the question is whether four tiers of one kind can be told apart at
    the 32 px the bag draws them at, whether a drawn piece can be picked out from a cut one, and
    whether a dagger still reads smaller than a sword. So the rows put a family side by side, and a
    cell says under its name where it came from.

    And at the right of every row the same four again at 1x, on the socket at the size the bag
    actually draws it. That strip is the one that settles it: three times life size flatters a
    drawing, and a tier that only separates when it is enlarged has not separated.
    """
    cream, socket, ink = (0xE8, 0xDC, 0xC0, 0xFF), (0x8A, 0x6F, 0x4E, 0xFF), (0x3B, 0x2A, 0x1E, 0xFF)
    faint = (0x8A, 0x78, 0x60, 0xFF)
    zoom, gutter, pad, label, head = 3, 104, 8, 24, 22
    side, life = (GEAR_SIDE + 8) * zoom, GEAR_SIDE + 8
    cell_w, cell_h = side + pad, side + label + pad
    columns = max(len(tiers) for _s, tiers in BASE_KINDS.values())
    slots = [slot for slot, _t in BASE_KINDS.values()]
    height = pad + len(BASE_KINDS) * cell_h + len(set(slots)) * head
    strip = pad + columns * (life + 2)
    out = Image.new("RGBA", (gutter + columns * cell_w + strip + pad, height), cream)
    draw = ImageDraw.Draw(out)
    y, shown = pad, None
    for kind, (slot, tiers) in BASE_KINDS.items():
        if slot != shown:
            draw.line([(pad, y + head - 6), (out.width - pad, y + head - 6)], fill=ink)
            draw.text((pad, y + 4), slot.upper(), fill=ink)
            draw.text((gutter + columns * cell_w + pad, y + 4), "AT 1X", fill=ink)
            y += head
            shown = slot
        draw.text((pad, y + side // 2 - 4), kind, fill=ink)
        for i, tier in enumerate(tiers):
            name, source = tier[0], tier[1]
            x = gutter + i * cell_w
            out.paste(Image.new("RGBA", (side, side), socket), (x, y))
            art = cut[name]
            out.alpha_composite(art.resize((GEAR_SIDE * zoom,) * 2, Image.NEAREST), (x + 4 * zoom, y + 4 * zoom))
            lx = gutter + columns * cell_w + pad + i * (life + 2)
            ly = y + (side - life) // 2
            out.paste(Image.new("RGBA", (life, life), socket), (lx, ly))
            out.alpha_composite(art, (lx + 4, ly + 4))
            draw.text((x, y + side + 2), name, fill=ink)
            draw.text((x, y + side + 13), {DRAWN: "drawn", MISSING: "no art yet"}.get(source, "cut from the pack")
                      if isinstance(source, str) else "pixellab" if source[0].startswith(PIXELLAB_BASES)
                      else "cut from the pack", fill=faint)
        y += cell_h
    return out


def orbs():
    """The orb icons, on the same GEAR_SIDE square the gear uses -- but centred on an even offset.

    That is the one thing the gear icons do not have to care about. OrbSlot draws an orb at half size, and
    a 2:1 step keeps whichever pixel column is even; an odd offset shifts the art into the other
    phase and the icon loses a column it did not have to lose. So the art is nudged to an even x and
    y, which costs at most one pixel of centring and is invisible beside what it buys.
    """
    out = {}
    for name, entry in ORBS.items():
        art = _cut(entry)
        if art.width > GEAR_SIDE or art.height > GEAR_SIDE:
            raise SystemExit("%s is %dx%d, too big for a %d square"
                             % (name, art.width, art.height, GEAR_SIDE))
        square = Image.new("RGBA", (GEAR_SIDE, GEAR_SIDE), (0, 0, 0, 0))
        square.alpha_composite(art, (((GEAR_SIDE - art.width) // 2) & ~1,
                                     ((GEAR_SIDE - art.height) // 2) & ~1))
        out[name] = square
    return out


def orb_preview(cut):
    """Every orb twice: at source size, and at the 16 px the tray actually draws it.

    Two rows rather than one because the question these icons raise is not whether they look good --
    they are a bought pack -- but whether they survive being halved, and whether eight of them in a
    row still read as eight different stones at that size. Only the bottom row can answer that.
    """
    socket = (0xCD, 0xA6, 0x77, 0xFF)
    order = list(ORBS)
    big, small, pad = GEAR_SIDE + 8, ORB_DRAWN + 8, 6
    width = pad + len(order) * (big + pad)
    out = Image.new("RGBA", (width, big + small + 3 * pad), (0xE5, 0xD6, 0xA1, 0xFF))
    for i, name in enumerate(order):
        x = pad + i * (big + pad)
        out.paste(Image.new("RGBA", (big, big), socket), (x, pad))
        out.alpha_composite(cut[name], (x + 4, pad + 4))
        # The tray's own size, on the tray's own square, centred under the big one.
        half = cut[name].resize((ORB_DRAWN, ORB_DRAWN), Image.NEAREST)
        sx = x + (big - small) // 2
        sy = big + 2 * pad
        out.paste(Image.new("RGBA", (small, small), socket), (sx, sy))
        out.alpha_composite(half, (sx + 4, sy + 4))
    return out.resize((out.width * 3, out.height * 3), Image.NEAREST)


def skills():
    """The capstones' badges: each symbol on its base's node stone. The tree's root is the user's grey stone
    (`tools/skill_stones.py`)."""
    out = {}
    for name, attr in SKILLS.items():
        stone = _cut((CAPSTONE_STONES + attr, 0, 0, SKILL_BADGE, SKILL_BADGE, 1), trim=False)
        ramp = _stone_ramp(stone)
        symbol = _capstone_ink(_cut((SKILL_PIXELLAB + name, 0, 0, SKILL_BADGE, SKILL_BADGE, 1)), ramp, attr)
        badge = _sunk(stone, ramp)
        at = ((SKILL_BADGE - symbol.width) // 2, (SKILL_BADGE - symbol.height) // 2)
        middle = (SKILL_BADGE - 1) / 2
        for y in range(symbol.height):
            for x in range(symbol.width):
                if math.hypot(x + at[0] - middle, y + at[1] - middle) >= CAPSTONE_RECESS + 1:
                    symbol.putpixel((x, y), (0, 0, 0, 0))
        badge.alpha_composite(symbol, at)
        out[name] = badge
    for name, image in out.items():
        if image.size != (SKILL_BADGE, SKILL_BADGE):
            raise SystemExit("%s is %dx%d, not %d square" % (name, image.width, image.height, SKILL_BADGE))
    return out


def _stone_ramp(stone):
    """The stone body's colours (inside CAPSTONE_BODY), darkest first."""
    middle = (SKILL_BADGE - 1) / 2
    body = {stone.getpixel((x, y))[:3] for y in range(stone.height) for x in range(stone.width)
            if math.hypot(x - middle, y - middle) <= CAPSTONE_BODY and stone.getpixel((x, y))[3] == 255}
    return sorted(body, key=_lightness)


def _sunk(stone, ramp):
    """`stone` with its face cut down to a flat field inside CAPSTONE_RECESS, ringed by its wall."""
    n = len(ramp)
    field, deep, lip = (ramp[int(n * share)] for share in (CAPSTONE_FIELD, CAPSTONE_DEEP, CAPSTONE_LIP))
    out = stone.copy()
    middle = (SKILL_BADGE - 1) / 2
    for y in range(out.height):
        for x in range(out.width):
            r = math.hypot(x - middle, y - middle)
            if r < CAPSTONE_RECESS:
                out.putpixel((x, y), field + (255,))
            elif r < CAPSTONE_RECESS + 1:
                out.putpixel((x, y), (deep if x + y < 2 * middle else lip) + (255,))
    return out


def _capstone_ink(symbol, ramp, attr):
    """`symbol` with each pixel put by the rank of its lightness among the symbol's own onto seven steps: the stone's
    darkest, four up its ramp to its lightest, then halfway to and at the base's pale tint (CAPSTONE_PALE)."""
    n, pale = len(ramp), _rgb(CAPSTONE_PALE[attr])[:3]
    stops = [ramp[0], ramp[n // 5], ramp[n // 2], ramp[n * 4 // 5], ramp[-1],
             tuple((a + b) // 2 for a, b in zip(ramp[-1], pale)), pale]
    out = symbol.copy()
    px = out.load()
    values = sorted({_lightness(px[x, y]) for y in range(out.height) for x in range(out.width) if px[x, y][3]})
    rank = {v: i / max(len(values) - 1, 1) for i, v in enumerate(values)}
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            if a:
                px[x, y] = stops[min(int(rank[_lightness((r, g, b))] * len(stops)), len(stops) - 1)] + (a,)
    return out


def _lightness(pixel):
    return (0.299 * pixel[0] + 0.587 * pixel[1] + 0.114 * pixel[2]) / 255


def _corners_cut(frame):
    """The skill frame with the near-black pixels its rounded corners leave outside the border cleared, flooding
    in from each corner but no further than SKILL_CORNER_REACH along either edge, so the dark ring down the sides
    stays as its edge."""
    out = frame.copy()
    px = out.load()
    w, h = out.size
    for cx, cy in ((0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)):
        todo, seen = [(cx, cy)], set()
        while todo:
            x, y = todo.pop()
            if (x, y) in seen or not (0 <= x < w and 0 <= y < h):
                continue
            seen.add((x, y))
            if (abs(x - cx) >= SKILL_CORNER_REACH or abs(y - cy) >= SKILL_CORNER_REACH
                    or _lightness(px[x, y]) > SKILL_CORNER_DARKEST):
                continue
            px[x, y] = (0, 0, 0, 0)
            todo += [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
    return out


def _badge(frame, tree, symbol):
    """`symbol` (trimmed) centred on the frame tinted for `tree`: every pixel's lightness mapped along
    SKILL_TINTS[tree], so the bevel keeps its light and shade in the tree's colours."""
    out = frame.copy()
    px = out.load()
    stops = [(at, _rgb(colour)[:3]) for at, colour in SKILL_TINTS[tree]]
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            if not a:
                continue
            v = _lightness((r, g, b))
            colour = stops[-1][1]
            for (l0, c0), (l1, c1) in zip(stops, stops[1:]):
                if v <= l1:
                    t = 0.0 if l1 == l0 else min(max((v - l0) / (l1 - l0), 0.0), 1.0)
                    colour = tuple(round(c0[i] + (c1[i] - c0[i]) * t) for i in range(3))
                    break
            px[x, y] = colour + (a,)
    out.alpha_composite(symbol, ((out.width - symbol.width) // 2, (out.height - symbol.height) // 2))
    return out


def skill_preview(cut):
    """The capstones in a row on the cream panel, at 2x."""
    cream, pad = (0xE5, 0xD6, 0xA1, 0xFF), 8
    out = Image.new("RGBA", (pad + len(cut) * (SKILL_BADGE + pad), SKILL_BADGE + 2 * pad), cream)
    for i, name in enumerate(SKILLS):
        out.alpha_composite(cut[name], (pad + i * (SKILL_BADGE + pad), pad))
    return out.resize((out.width * 2, out.height * 2), Image.NEAREST)


# The doll behind the sockets: the user's pixellab knight (2026-09-23, 128x128, low detail), which took the place
# of the pack's 43x46 figure ("2D Pixel UI/PNG/Equipment", 50, 336) so the backdrop has the new gear's shading.
# It is put onto the old figure's six browns by lightness -- equal shares darkest to lightest, so it keeps its
# relief and loses its colours and its contrast, which a backdrop behind translucent sockets must -- and stretched
# to DOLL_SIDE high, nearest-neighbour (x1.13), so its shield, head, body and feet sit under the sockets. It is
# drawn at 1x (Doll.SCALE), the icons' own pixel size.
# The user's kobold (2026-12-04, first of a 16-up pixellab sheet, 59x60) took the knight's place: drawn at x2, so
# its pixels are twice the icons'. The knight is still `doll-pixellab.png`.
DOLL_SOURCE = "doll-kobold.png"
DOLL_SIDE = 128
DOLL_RAMP = [(0x51, 0x2C, 0x24), (0x58, 0x31, 0x26), (0x60, 0x39, 0x28),
             (0x67, 0x40, 0x28), (0x70, 0x49, 0x2A), (0x78, 0x51, 0x2C)]


def doll():
    """The doll figure: DOLL_SOURCE in DOLL_RAMP's browns, filling a DOLL_SIDE square top to bottom."""
    src = Image.open(os.path.join(POTENTIAL, DOLL_SOURCE)).convert("RGBA")
    px = src.load()
    spots = sorted(((x, y) for y in range(src.height) for x in range(src.width) if px[x, y][3] >= 128),
                   key=lambda spot: colorsys.rgb_to_hls(*[v / 255 for v in px[spot][:3]])[1])
    figure = Image.new("RGBA", src.size, (0, 0, 0, 0))
    for i, spot in enumerate(spots):
        figure.putpixel(spot, DOLL_RAMP[i * len(DOLL_RAMP) // len(spots)] + (255,))
    figure = figure.crop(figure.getbbox())
    factor = DOLL_SIDE / figure.height
    if factor >= 2:  # a small source at a whole factor: x2.13 would make some rows 2 px and others 3
        factor = int(factor)
    figure = figure.resize((round(figure.width * factor), round(figure.height * factor)), Image.NEAREST)
    out = Image.new("RGBA", (DOLL_SIDE, DOLL_SIDE), (0, 0, 0, 0))
    out.alpha_composite(figure, ((DOLL_SIDE - figure.width) // 2, (DOLL_SIDE - figure.height) // 2))
    return out


def parts():
    """The equipment screen's furniture, each at its own size -- nothing here sits in a grid."""
    out = {name: _cut(entry) for name, entry in PARTS.items()}
    out["ui_doll"] = doll()
    return out


def _drawn(rows, key=ICON_KEY):
    """One ICONS_DRAWN mark as an image in Icons.png's colours, or in `key`'s."""
    lines = [line.strip() for line in rows.strip().splitlines()]
    art = Image.new("RGBA", (max(len(line) for line in lines), len(lines)), (0, 0, 0, 0))
    for y, line in enumerate(lines):
        for x, char in enumerate(line):
            if char != ".":
                art.putpixel((x, y), _rgb(key[char]))
    return art


def _edged(shape):
    """A silhouette shaded the corner marks' way, as ICON_KEY rows: lit (4) on its left edges and the tops
    nothing covers, darker (2) on its right and bottom edges, the ramp's middle (3) inside, H the grip
    (1), k a gap in the outline's dark -- and a one-pixel outline round the lot."""
    def solid(x, y):
        return 0 <= y < len(shape) and 0 <= x < len(shape[0]) and shape[y][x] in "XH"

    grid = [["."] * (len(shape[0]) + 2) for _ in range(len(shape) + 2)]
    for y, line in enumerate(shape):
        for x, part in enumerate(line):
            if part == "H":
                grid[y + 1][x + 1] = "1"
            elif part == "k":
                grid[y + 1][x + 1] = "o"
            elif part == "X":
                grid[y + 1][x + 1] = ("4" if not solid(x - 1, y)
                                      else "2" if not solid(x + 1, y) or not solid(x, y + 1)
                                      else "4" if not solid(x, y - 1) else "3")
    h, w = len(grid), len(grid[0])
    for y in range(h):
        for x in range(w):
            if grid[y][x] == "." and any(0 <= y + dy < h and 0 <= x + dx < w and grid[y + dy][x + dx] not in ".o"
                                         for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                grid[y][x] = "o"
    return ["".join(row) for row in grid]


def char_marks():
    """The damage line's hand and its sword-and-clock, creamed by BONE_RAMP like the corner marks. The
    clock stands in the sword's corner with a ring of the outline's dark round it, so the two stay apart
    where it covers the guard."""
    sword, clock = _edged(CHAR_SWORD), _edged(CHAR_CLOCK)
    w, h = CHAR_SWING_SIDE
    grid = [["."] * w for _ in range(h)]
    for y, row in enumerate(sword):
        for x, letter in enumerate(row):
            grid[y][x] = letter
    ox, oy = w - len(clock[0]), h - len(clock)
    for y, row in enumerate(clock):
        for x, letter in enumerate(row):
            if letter != ".":
                for dx in (-1, 0, 1):
                    for dy in (-1, 0, 1):
                        if 0 <= oy + y + dy < h and 0 <= ox + x + dx < w:
                            grid[oy + y + dy][ox + x + dx] = "o"
    for y, row in enumerate(clock):
        for x, letter in enumerate(row):
            if letter != ".":
                grid[oy + y][ox + x] = letter
    cream = {_rgb(dark): _rgb(light) for dark, light in BONE_RAMP.items()}
    out = {}
    for name, rows in (("ui_char_click", _edged(CHAR_HAND)), ("ui_char_swing", ["".join(r) for r in grid])):
        art = _map_colors(_drawn("\n".join(rows)), cream)
        out[name] = art.crop(art.getbbox())
    return out


def icons():
    """The square buttons' marks, recoloured to the pack's cream and centred on one ICON_SIDE square.

    Centred on a shared square rather than left at their measured sizes because a Button takes its
    minimum size from its icon: the chest is 12x11 and the star 13x12, so two buttons wearing them
    raw would be two different sizes standing side by side.
    """
    table = {_rgb(dark): _rgb(light) for dark, light in BONE_RAMP.items()}
    marks = {name: _cut(entry) for name, entry in ICONS.items()}
    marks.update({name: _drawn(rows) for name, rows in ICONS_DRAWN.items()})
    marks.update({name: _drawn("\n".join(_edged(shape))) for name, shape in SLOT_MARKS.items()})
    # A whole square, so `_squared_mark` moves nothing: the chest stands pixel for pixel where the items'
    # does (the user's rule, 2026-10-11) and only the gleam is new.
    marks["ui_icon_heirloom"] = _squared_mark(marks["ui_icon_chest"])
    marks["ui_icon_heirloom"].alpha_composite(_drawn(HEIRLOOM_GLEAM), HEIRLOOM_GLEAM_AT)
    green ={_rgb(dark): _rgb(lit) for dark, lit in GREEN_KEY.items()}
    out = {}
    for name, art in marks.items():
        if art.width > ICON_SIDE or art.height > ICON_SIDE:
            raise SystemExit("%s is %dx%d, too big for a %d square"
                             % (name, art.width, art.height, ICON_SIDE))
        out[name] = _squared_mark(_map_colors(art, table))
        # Bare on cream the mark keeps the pack's own brown, and an open tab turns green.
        if name in BARE:
            out[name + "_brown"] = _squared_mark(art)
        if name in GREEN_TABS:
            out[name + "_green"] = _squared_mark(_map_colors(art, green))
    for name, ramp in MEDALS.items():
        medal = {_rgb(brown): _rgb(metal) for brown, metal in zip(TROPHY_RAMP, ramp)}
        out[name] = _squared_mark(_map_colors(marks["ui_icon_trophy"], medal))
    return out


def _squared_mark(art):
    square = Image.new("RGBA", (ICON_SIDE, ICON_SIDE), (0, 0, 0, 0))
    square.alpha_composite(art, ((ICON_SIDE - art.width) // 2, (ICON_SIDE - art.height) // 2))
    return square


def notches():
    """The frame's wobbles, each patch cut whole at its own size."""
    return {name: _cut(entry, trim=False) for name, entry in NOTCHES.items()}


def bare_preview(cut, sprites, margins):
    """Every bare mark on the cream body, brown over green, at 1x and 3x: do they read with no face?"""
    pad = 4
    names = [name for name in cut if name.endswith("_brown")]
    cell = ICON_SIDE + pad
    out = nine_slice(sprites["ui_panel_white"], margins["ui_panel_white"],
                     (2 * pad + len(names) * cell, 2 * pad + 2 * cell))
    for col, name in enumerate(names):
        out.alpha_composite(cut[name], (pad + col * cell, pad))
        lit = name[:-len("_brown")] + "_green"
        if lit in cut:
            out.alpha_composite(cut[lit], (pad + col * cell, pad + cell))
    big = out.resize((out.width * 3, out.height * 3), Image.NEAREST)
    both = Image.new("RGBA", (out.width + pad + big.width, big.height), (0, 0, 0, 0))
    both.alpha_composite(out, (0, 0))
    both.alpha_composite(big, (out.width + pad, 0))
    return both


# The pitch UITheme.notched lays the patches at, in panel pixels, and this file's copy of the
# arithmetic so the preview shows what the game will: left and right alternate their two patches
# down the edge, staggered against each other, and the bottom cycles its three along. A patch is
# placed only where it fits clear of the corners.
NOTCH_PITCH = 40
NOTCH_STAGGER = 20
NOTCH_BOTTOM_PITCH = 36
NOTCH_START = 10
NOTCH_CLEAR = 8
NOTCH_BAR_PITCH = 56


def notch_places(cut, size, bar=False):
    places = []
    w, h = size
    if bar:
        patch = cut["ui_notch_bar_a"]
        x = NOTCH_START
        while x + patch.width <= w - NOTCH_CLEAR:
            places.append(("ui_notch_bar_a", x, 0))
            x += NOTCH_BAR_PITCH
        return places
    for side, start in (("left", NOTCH_START), ("right", NOTCH_START + NOTCH_STAGGER)):
        y, i = start, 0
        while True:
            name = "ui_notch_%s_%s" % (side, "ab"[i % 2])
            patch = cut[name]
            if y + patch.height > h - NOTCH_CLEAR:
                break
            places.append((name, 0 if side == "left" else w - patch.width, y))
            y += NOTCH_PITCH
            i += 1
    x, i = NOTCH_START, 0
    while True:
        name = "ui_notch_bottom_%s" % "abc"[i % 3]
        patch = cut[name]
        if x + patch.width > w - NOTCH_CLEAR:
            break
        places.append((name, x, h - patch.height))
        x += NOTCH_BOTTOM_PITCH
        i += 1
    return places


def notch_preview(cut, sprites, margins):
    """A headed body under its bar with the patches laid along its edges as UITheme.notched lays
    them, beside the same body bare, at 3x: the one question is whether a patch vanishes into the
    frame it covers."""
    size = (120, 150)
    pad = 6
    out = Image.new("RGBA", (2 * size[0] + 3 * pad, size[1] + 13 + 2 * pad), (0x2A, 0x28, 0x32, 0xFF))
    for col in range(2):
        x = pad + col * (size[0] + pad)
        bar = nine_slice(sprites["ui_bar_green"], margins["ui_bar_green"], (size[0], 13))
        body = nine_slice(sprites["ui_panel_headed"], margins["ui_panel_headed"], size)
        if col == 1:
            for name, dx, dy in notch_places(cut, (size[0], 13), bar=True):
                bar.alpha_composite(cut[name], (dx, dy))
            for name, dx, dy in notch_places(cut, size):
                body.alpha_composite(cut[name], (dx, dy))
        out.alpha_composite(bar, (x, pad))
        out.alpha_composite(body, (x, pad + 13))
    return out.resize((out.width * 3, out.height * 3), Image.NEAREST)


def keys():
    """The item card's keys and the hotkeys' letters, trimmed to their own faces."""
    w, h = KEY_CELL
    out = {name: _cut((KEY_SHEET, col * w, row * h, w, h, 1)) for name, (col, row) in KEYS.items()}
    w, h = LETTER_CELL
    out.update({name: _cut((LETTER_SHEET, col * w, row * h, w, h, 1)) for name, (col, row) in LETTERS.items()})
    return out


def key_preview(cut, sprites, margins):
    """Each key on the cream card and on wood, at 1x and 3x: does a dark key read beside body text?"""
    pad = 4
    widest = max(image.width for image in cut.values())
    tallest = max(image.height for image in cut.values())
    cell = (widest + 2 * pad, tallest + 2 * pad)
    out = Image.new("RGBA", (2 * cell[0], len(cut) * cell[1]), (0, 0, 0, 0))
    for col, panel in enumerate(("ui_panel_white", "ui_panel_wood")):
        face = nine_slice(sprites[panel], margins[panel], (cell[0], len(cut) * cell[1]))
        out.alpha_composite(face, (col * cell[0], 0))
        for row, image in enumerate(cut.values()):
            out.alpha_composite(image, (col * cell[0] + pad, row * cell[1] + pad))
    big = out.resize((out.width * 3, out.height * 3), Image.NEAREST)
    both = Image.new("RGBA", (out.width + pad + big.width, big.height), (0, 0, 0, 0))
    both.alpha_composite(out, (0, 0))
    both.alpha_composite(big, (out.width + pad, 0))
    return both


def character():
    """The character panel's frame, portrait and three bars, plus the XP gem, each at its own size."""
    sheet = Image.open(os.path.join(POTENTIAL, CHAR_SHEET + ".png")).convert("RGBA")
    fx, fy, fw, fh = CHAR_FRAME
    frame = sheet.crop((fx, fy, fx + fw, fy + fh))
    dark = frame.getpixel((CHAR_BAND_LEFT, CHAR_BAND_ROWS[0] - 1))
    for y in CHAR_BAND_ROWS:
        last = max(x for x in range(fw) if frame.getpixel((x, y))[3])
        for x in range(CHAR_BAND_LEFT, last - CHAR_RIM + 1):
            frame.putpixel((x, y), dark)
    out = {"ui_char_frame": frame}
    for name, (x, y, w) in CHAR_BARS.items():
        sx, sy = fx + CHAR_FILLED_DX + x, fy + y
        bar = sheet.crop((sx, sy, sx + w, sy + CHAR_BAR_HEIGHT))
        if bar.getchannel("A").getextrema()[0] == 0:
            raise SystemExit("ui_char_bar_%s has a hole -- the bar rectangle is off" % name)
        if frame.crop((x, y, x + w, y + CHAR_BAR_HEIGHT)).tobytes() == bar.tobytes():
            raise SystemExit("ui_char_bar_%s is the empty trough -- the filled panel moved" % name)
        out["ui_char_bar_" + name] = bar

    # The circle: every transparent pixel joined to the seed.
    alpha = frame.getchannel("A")
    circle, todo = set(), [CHAR_CIRCLE_SEED]
    while todo:
        x, y = todo.pop()
        if (x, y) in circle or not (0 <= x < fw and 0 <= y < fh) or alpha.getpixel((x, y)):
            continue
        circle.add((x, y))
        todo += [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
    left = min(x for x, _ in circle)
    top = min(y for _, y in circle)
    width = max(x for x, _ in circle) - left + 1
    height = max(y for _, y in circle) - top + 1
    path, kx, ky = CHAR_KOBOLD
    kobold = Image.open(path).convert("RGBA")
    portrait = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    for x, y in circle:
        pixel = Image.new("RGBA", (1, 1), CHAR_DISC)
        pixel.alpha_composite(Image.new("RGBA", (1, 1), kobold.getpixel((kx + x - left, ky + y - top))))
        portrait.putpixel((x - left, y - top), pixel.getpixel((0, 0)))
    out["ui_char_portrait"] = portrait
    out["xp_gem"] = _cut(XP_GEM, trim=False)
    out["ui_char_badge"] = _drawn(CHAR_BADGE, CHAR_BADGE_KEY)
    out.update(char_marks())
    return out, (left, top)


def character_preview(cut, portrait_at):
    """The assembled panel at full, half and nearly empty XP with the level's badge under the circle,
    and the gem and the damage line's two marks at 1x and 4x."""
    frame = cut["ui_char_frame"]
    badge = cut["ui_char_badge"]
    shares = [1.0, 0.5, 0.05]
    pad = 6
    loose = ["xp_gem", "ui_char_click", "ui_char_swing"]
    marks_wide = sum(cut[name].width * 5 + 6 for name in loose)
    out = Image.new("RGBA", (max(frame.width, marks_wide) + 2 * pad,
                             len(shares) * (frame.height + pad) + pad + 50), (0x3C, 0x5A, 0x3C, 0xFF))
    for i, share in enumerate(shares):
        y0 = pad + i * (frame.height + pad)
        panel = frame.copy()
        panel.alpha_composite(cut["ui_char_portrait"], portrait_at)
        for name, (x, y, w) in CHAR_BARS.items():
            bar = cut["ui_char_bar_" + name]
            shown = w if name != "xp" else max(1, round(w * share))
            panel.alpha_composite(bar.crop((0, 0, shown, CHAR_BAR_HEIGHT)), (x, y))
        panel.alpha_composite(badge, (round(CHAR_CIRCLE_MIDDLE - badge.width / 2), frame.height - badge.height))
        out.alpha_composite(panel, (pad, y0))
    x, gy = pad, pad + len(shares) * (frame.height + pad)
    for name in loose:
        mark = cut[name]
        out.alpha_composite(mark, (x, gy))
        out.alpha_composite(mark.resize((mark.width * 4, mark.height * 4), Image.NEAREST), (x + mark.width + 2, gy))
        x += mark.width * 5 + 6
    return out.resize((out.width * 4, out.height * 4), Image.NEAREST)


def pack(sprites, margins):
    """One grid, cells as wide and tall as the largest sprite. Panels first, then the buttons."""
    order = sorted(sprites, key=lambda n: (not n.startswith("ui_panel"), n))
    cell_w = max(s.width for s in sprites.values())
    cell_h = max(s.height for s in sprites.values())
    columns = 6
    rows = (len(order) + columns - 1) // columns
    out = Image.new("RGBA", (columns * cell_w, rows * cell_h), (0, 0, 0, 0))
    meta = []
    for i, name in enumerate(order):
        col, row = i % columns, i // columns
        x, y = col * cell_w, row * cell_h
        out.paste(sprites[name], (x, y))
        left, top, right, bottom = margins[name]
        meta.append({
            "name": name, "col": col, "row": row,
            "x": x, "y": y, "w": sprites[name].width, "h": sprites[name].height,
            "margin": {"left": left, "top": top, "right": right, "bottom": bottom},
            "kind": _kind(name),
        })
    return out, meta, (cell_w, cell_h, columns, rows)


def _kind(name):
    if name.startswith("ui_panel") or name.startswith("ui_bar"):
        return "panel"
    return "icon" if name.startswith("ui_close") else "button"


def icon_preview(cut, sprites, margins):
    """Both marks on the brown face, in all four states, on grass.

    On grass rather than on a flat swatch because that is where these two buttons stand -- the map,
    not a panel -- and the question they raise is whether a cream mark on a brown face reads there.
    The face is nine-sliced to the size the game draws it at, so the preview also shows the one
    thing a wrong margin would give away: a seam down the middle of a square button.
    """
    side = ICON_SIDE + 2 * ICON_PAD
    pad = 6
    names = list(cut)
    out = Image.new("RGBA", (pad + len(STATE_ORDER) * (side + pad), pad + len(names) * (side + pad)),
                    (0x3A, 0x54, 0x34, 0xFF))
    for row, name in enumerate(names):
        for col, state in enumerate(STATE_ORDER):
            sprite = "ui_btn_brown_" + state
            face = nine_slice(sprites[sprite], margins[sprite], (side, side))
            # Pressed draws the face a pixel lower, so the mark on it drops with it.
            face.alpha_composite(cut[name], (ICON_PAD, ICON_PAD + (1 if state == "pressed" else 0)))
            out.alpha_composite(face, (pad + col * (side + pad), pad + row * (side + pad)))
    return out.resize((out.width * 4, out.height * 4), Image.NEAREST)


def nine_slice(image, margin, size):
    """What Godot's StyleBoxTexture will draw: corners kept, edges and centre tiled."""
    left, top, right, bottom = margin
    w = max(size[0], left + right + 1)
    h = max(size[1], top + bottom + 1)
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    cuts_x = [(0, left, 0, left),
              (left, image.width - right, left, w - right),
              (image.width - right, image.width, w - right, w)]
    cuts_y = [(0, top, 0, top),
              (top, image.height - bottom, top, h - bottom),
              (image.height - bottom, image.height, h - bottom, h)]
    for sx0, sx1, dx0, dx1 in cuts_x:
        for sy0, sy1, dy0, dy1 in cuts_y:
            piece = image.crop((sx0, sy0, sx1, sy1))
            if piece.width == 0 or piece.height == 0:
                continue
            for dy in range(dy0, dy1, piece.height):
                for dx in range(dx0, dx1, piece.width):
                    out.alpha_composite(piece.crop((0, 0, min(piece.width, dx1 - dx),
                                                    min(piece.height, dy1 - dy))), (dx, dy))
    return out


def preview(sprites, margins):
    """Every sprite stretched to a few shapes, so a seam has somewhere to show."""
    sizes = [(24, 24), (72, 28), (140, 44), (56, 104)]
    pad = 8
    order = sorted(sprites, key=lambda n: (not n.startswith("ui_panel"), n))
    tall = max(h for _, h in sizes)
    out = Image.new("RGBA", (pad + sum(w + pad for w, _ in sizes), pad + len(order) * (tall + pad)),
                    (0x2A, 0x28, 0x32, 0xFF))
    y = pad
    for name in order:
        x = pad
        if _kind(name) == "icon":
            # Drawn at its own size, over the bar it belongs on, so the cut corners have something
            # to show through.
            for size in sizes:
                bar = nine_slice(sprites["ui_bar_green"], margins["ui_bar_green"], size)
                bar.alpha_composite(sprites[name], (2, max(0, (size[1] - sprites[name].height) // 2)))
                out.alpha_composite(bar, (x, y))
                x += size[0] + pad
        else:
            for size in sizes:
                out.alpha_composite(nine_slice(sprites[name], margins[name], size), (x, y))
                x += size[0] + pad
        y += tall + pad
    return out.resize((out.width * 2, out.height * 2), Image.NEAREST)


def main():
    argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter).parse_args()
    # Every path here is from the project folder, wherever this is run from.
    os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
    # Nothing is written into Assets/ until everything below that can refuse a sprite has run: a late
    # refusal used to leave the folders half new. Each write waits here, in the order it was asked for.
    writes = []
    sprites, margins = build()
    sprites = {name: _e64(image) for name, image in sprites.items()}
    # The lost fight's bar, and the body under it with the bar's drop line in the same red.
    to_red = {_rgb(green): _rgb(red) for green, red in GREEN_TO_RED.items()}
    for green, red in (("ui_bar_green", "ui_bar_red"), ("ui_panel_headed", "ui_panel_headed_red")):
        sprites[red] = _map_colors(sprites[green], to_red)
        margins[red] = margins[green]
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(QA, exist_ok=True)
    preview(sprites, margins).save(os.path.join(QA, "ui_kit_tiling.png"))

    for name, image in parts().items():
        writes.append((_e64(image), os.path.join(OUT, name + ".png")))

    unique = unique_gear()
    unique_preview(unique).save(os.path.join(QA, "ui_kit_uniques.png"))
    if UNIQUE_EXPORT:
        os.makedirs(UNIQUE_OUT, exist_ok=True)
        for name, image in unique.items():
            writes.append((image, os.path.join(UNIQUE_OUT, name + ".png")))
        os.makedirs(UNIQUE_OLD_OUT, exist_ok=True)
        for name, image in unique_old().items():
            writes.append((image, os.path.join(UNIQUE_OLD_OUT, name + ".png")))


    bases = base_gear()
    base_preview(bases).save(os.path.join(QA, "ui_kit_bases.png"))
    if BASES_EXPORT:
        for name, image in bases.items():
            writes.append((image, os.path.join(GEAR_OUT, name + ".png")))
        os.makedirs(BASE_OLD_OUT, exist_ok=True)
        for name, image in base_old().items():
            writes.append((image, os.path.join(BASE_OLD_OUT, name + ".png")))

    # Loose as well, and for the same reason the parts are: a mark is drawn at its own size and the
    # face behind it is what stretches.
    mark = {name: _e64(image) for name, image in icons().items()}
    icon_preview(mark, sprites, margins).save(os.path.join(QA, "ui_kit_icons.png"))
    bare_preview(mark, sprites, margins).save(os.path.join(QA, "ui_kit_bare.png"))
    for name, image in mark.items():
        writes.append((image, os.path.join(OUT, name + ".png")))

    # Loose too: a patch is laid over a frame at its own size, never stretched.
    notch = {name: _e64(image) for name, image in notches().items()}
    # The red title bar's own patch (`UITheme.danger_bar`), the green one's twin.
    notch["ui_notch_bar_red_a"] = _map_colors(notch["ui_notch_bar_a"],
                                              {_rgb(green): _rgb(red) for green, red in GREEN_TO_RED.items()})
    notch_preview(notch, sprites, margins).save(os.path.join(QA, "ui_kit_notches.png"))
    for name, image in notch.items():
        writes.append((image, os.path.join(OUT, name + ".png")))

    # Loose too, and at their own size: a key is drawn beside a word, never on a button.
    key = {name: _e64(image) for name, image in keys().items()}
    key_preview(key, sprites, margins).save(os.path.join(QA, "ui_kit_keys.png"))
    for name, image in key.items():
        writes.append((image, os.path.join(OUT, name + ".png")))

    # Their own folder, not Assets/Gear: an orb is not a piece of gear and OrbTable loads it by its
    # own ROOT. Unlike GEAR_OUT this one is made here, because it did not exist before this chunk.
    os.makedirs(ORB_OUT, exist_ok=True)
    orb = orbs()
    orb_preview(orb).save(os.path.join(QA, "ui_kit_orbs.png"))
    for name, image in orb.items():
        writes.append((image, os.path.join(ORB_OUT, name + ".png")))

    # Their own folder too: SkillTree loads them by path, and a capstone's badge is neither gear nor an orb.
    os.makedirs(SKILL_OUT, exist_ok=True)
    skill = skills()
    skill_preview(skill).save(os.path.join(QA, "ui_kit_skills.png"))
    for name, image in skill.items():
        writes.append((image, os.path.join(SKILL_OUT, name + ".png")))

    # Hers, in their own folder for the same reason: TownPage loads them by path, and a reading is
    # neither a skill nor an orb. Cut like the skills -- whole files, their own frame, nothing trimmed.
    os.makedirs(FORTUNE_OUT, exist_ok=True)
    frame = _corners_cut(_cut((SKILL_FRAME, 0, 0, SKILL_BADGE, SKILL_BADGE, 1), trim=False))
    for name, src in FORTUNE.items():
        if name in FORTUNE_SYMBOLS:
            spell = _badge(frame, "teller", _cut((FORTUNE_PIXELLAB + name, 0, 0, SKILL_BADGE, SKILL_BADGE, 1)))
        else:
            spell = _cut((SKILL_ROOT + src, 0, 0, SKILL_SIDE, SKILL_SIDE, 1), trim=False)
        writes.append((spell, os.path.join(FORTUNE_OUT, name + ".png")))
    # The two drawn in code (tools/fortune_marks.py), 32 px in the badge's own pixels, so `_badge` lays them
    # down unmoved; Hunt's bare symbol again for the map's pointer at the boss (`main_scene._lair_pointer`).
    import fortune_marks
    for name, symbol in fortune_marks.symbols().items():
        writes.append((_badge(frame, "teller", symbol), os.path.join(FORTUNE_OUT, name + ".png")))
    writes.append((fortune_marks.hunt(), os.path.join(FORTUNE_OUT, "hunt_mark.png")))

    # Loose as well: the frame and its bars are drawn at their own size, and the bars are clipped
    # rather than stretched as they empty.
    char, portrait_at = character()
    # The hero's face is a portrait, not interface.
    char = {name: image if name == "ui_char_portrait" else _e64(image) for name, image in char.items()}
    character_preview(char, portrait_at).save(os.path.join(QA, "ui_kit_character.png"))
    for name, image in char.items():
        writes.append((image, os.path.join(OUT, name + ".png")))
    print("character panel: portrait at %s, %s" % (portrait_at, ", ".join(
        "%s %dx%d" % (n, i.width, i.height) for n, i in char.items())))

    sheet_image, meta, (cell_w, cell_h, columns, rows) = pack(sprites, margins)
    writes.append((sheet_image, os.path.join(OUT, SHEET)))
    for name, image in sprites.items():
        writes.append((image, os.path.join(OUT, name + ".png")))
    for image, path in writes:
        image.save(path)
    with open(os.path.join(OUT, "ui_sheet.json"), "w") as f:
        json.dump({
            "meta": {
                "image": SHEET,
                "source": "Assets/Potential/2D Pixel UI (Craftpix; see its License.txt)",
                "cell_size": [cell_w, cell_h],
                "columns": columns,
                "rows": rows,
                "sheet_size": [sheet_image.width, sheet_image.height],
                "nine_slice": "StyleBoxTexture with each sprite's own margin; tile the edges and the"
                              " centre, never stretch them",
                "states": "a Button needs all four styles: normal, hover, pressed, disabled. The pack"
                          " draws pressed a pixel lower with its drop shadow gone, so the sprite"
                          " already holds the sink and the style must not add one",
                "surfaces": "wood buttons sit on ui_panel_wood, light buttons on ui_panel_white",
                "texture_filter": "nearest",
            },
            "sprites": meta,
        }, f, indent=2)
    print("wrote %s (%dx%d, %d sprites) and %s/ui_kit_tiling.png"
          % (SHEET, sheet_image.width, sheet_image.height, len(sprites), QA))
    print("wrote %d unique icons %s and %s/ui_kit_uniques.png"
          % (len(unique), "to %s/" % UNIQUE_OUT if UNIQUE_EXPORT else "to the preview only", QA))
    print("wrote %d base icons %s and %s/ui_kit_bases.png"
          % (len(bases), "to %s/" % GEAR_OUT if BASES_EXPORT else "to the preview only", QA))
    print("wrote %d orb icons to %s/ and %s/ui_kit_orbs.png" % (len(orb), ORB_OUT, QA))
    print("wrote %d button marks to %s/ and %s/ui_kit_icons.png" % (len(mark), OUT, QA))
    print("wrote %d keys to %s/ and %s/ui_kit_keys.png" % (len(key), OUT, QA))


if __name__ == "__main__":
    main()
