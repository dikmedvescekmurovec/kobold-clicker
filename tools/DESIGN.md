<!-- The long-form design notes for this folder: why things are the way they are. Not loaded automatically -- tools/CLAUDE.md holds the short rules and points here. -->

## Sprites cut from bought packs (`tools/ui_kit.py`)

**The interface is not generated, with one exception.** The exception is the combat nameplate's health bar: `hpbar.py` draws its nine parts (a left cap, a right cap and a track, in three tier colourways) in `hexlib.PALETTE`, `qa.py hpbar <tag>` previews and checks them, and `build_hpbar.py` writes them loose into `Assets/UI/` and reads every file back. They skip Aseprite and the atlas the way the slimes do, and they stay out of `ui_sheet.png` and `ui_sheet.json` the way the pip parts do — a part is drawn at its own size and never stretched, so it has no nine-slice, and `test_ui_theme` counts that sheet exactly. It is drawn rather than cut because no pack holds it: `Pixel UI pack 3/06.png` is the flat capsule the pips come off and its three tier bands differ only in colour, and `04.png` is on disk as `Assets/bars.png` already, turned down by `FightHud._bar` for being a glossier style than the rest of the interface. Everything else is cut from the bought Craftpix pack under `Assets/Potential/2D Pixel UI/` by `tools/ui_kit.py`, which writes `Assets/UI/` (the sheet, the loose sprites and `ui_sheet.json`) and a tiling preview at `tools/qa/ui_kit_tiling.png`. The pack ships finished panels and buttons rather than a slice kit, so that file is where it is written down which rectangle of which pack sheet is which sprite and where its nine-slice margins fall. Both panels are the pack's own art, cut whole; the one thing that is not is the button, because the pack has one colour and three states — every face the game uses is a palette swap of the green -- brown (`BROWN`, the icon buttons' key) for the ordinary lettered buttons, red for danger, grey for disabled --, mapped by hue and saturation with each step's lightness kept, the way `slimes.py` recolours the blue slime.
The pips are **drawn, not cut**, by `tools/pips.py` (2026-10-03): round pips, a bone skull and a crowned skull, the user's design from their own sketch. Until then this script cut the kill-pip bar out of a second bought pack, `Assets/Potential/Pixel UI pack 3/06.png` -- head, body and tail parts of its capsule (a rigid 4 px segment pitch, which is what let a bar of any length be butted together) in three tier colourways and an empty grey -- and the game drew them at two panel pixels a sprite pixel. That capsule read as one fat pill beside body text on a bounty board, its empty grey was one undivided run that could not be counted, and it was twice the pixel of everything round it. The reasoning behind the new shapes and their one size is in `Scenes/UI/DESIGN.md` (`KillPips`).

The same file also cuts the six **orb icons** (`ORBS`, `orbs()`) off `Assets/Potential/OreAndGem/OreGemSpritesheet.png`, a 10x5 grid of 50 gems on an exact 32 px pitch, so an entry is only ever a cell of it. They go to `Assets/Orbs/` rather than `Assets/Gear/` -- an orb is not gear and `OrbTable` loads it by its own `ROOT`. The picks are made for distinctness across the tray as much as for the colours Path of Exile trained the idea into: the six stand side by side in one row, so no two may read as the same stone at a glance. The one thing `gear()` does not have to care about is that `orbs()` centres the trimmed art on an **even** offset -- `OrbSlot` draws at half size, and a 2:1 step keeps whichever column is even, so an odd offset shifts the art into the other phase and loses a column it did not have to. `tools/qa/ui_kit_orbs.png` shows every orb twice, at source size and at the 16 px the tray draws it, because the halving is the only thing about these icons that can go wrong.

The same file also cuts the **marks the corner's square buttons wear** (`ICONS`, `icons()`; the first two described here, the trophy and the skull cut the same way since) off the same `Icons.png` the ring and the amulet come from -- a chest (row 1, column 3) and a star (row 2, column 2), each its own measured extent on that 6-column, unevenly-spaced grid. Two things are decided there. They are cut at **scale 1**, unlike the gear: these stand on theme art, which is drawn at one source pixel per panel pixel, and doubling them would put a second pitch on the same button. And they are **recoloured** through `BONE_RAMP` -- `Icons.png` is drawn in the wood panel's own brown, because the pack means these marks to be engraved on wood (which is what `ui_doll` is), and a brown chest on a brown face barely reads; mapped onto the pack's cream they do. Both are centred on one `ICON_SIDE` square, because a Button takes its minimum size from its icon and two buttons wearing raw 12x11 and 13x12 marks would be two different sizes side by side. The face behind them is `ui_btn_brown_*`, the green button's **flat, tileable** rectangle in a brown key (`BROWN_HUE/SAT/DIM`). The pack does draw its own brown square button, at `Buttons.png` (336, 339) in four states on a 16 px pitch, and it is **not cut**: its face is a diagonal gradient, so no margin leaves a centre `check()` will pass, and at 11x12 it could not hold a 12 px mark anyway. What is taken from it is its colour -- played on the green face, the base step lands on #714c2a against the pack's own #70492a. Marks no pack draws -- a flag and a sack for the fight's square buttons first, and every other mark in `ICONS_DRAWN` since -- are drawn in the same file (`ICONS_DRAWN`) as rows of letters keyed to `Icons.png`'s own outline and four-step ramp (`ICON_KEY`), so they pass through the same `BONE_RAMP` and square and cannot be told from the cut ones. An earlier try drew one-colour ink glyphs to sit beside button words, and was turned down: the lettered buttons keep plain text. `tools/qa/ui_kit_icons.png` is every mark on that face in all four states, on grass, which is where they stand.
The same file also cuts the **skill icons** (`SKILLS`, `skills()`) off `Assets/Potential/Ability Icons/`, whole 16 px files that carry their own frame: one colourway a tree -- red for Power, the gold-orange for Fortune -- plus each colourway's Locked mark, to `Assets/Skills/<skill id>.png`. `tools/qa/ui_kit_skills.png` draws both trees fresh and part-spent at the 2x they are shown at.
The same file also assembles the **gear icons** (`BASE_KINDS`, `UNIQUE_GEAR`, `base_gear()`, `unique_gear()`), because it is where it is written down which rectangle of which bought sheet is which sprite and a second script saying that a second way is how the two drift apart. They are not theme sprites: they go to `Assets/Gear/` as loose 32×32 PNGs for `LootTable.ROOT` to load by path, never into `ui_sheet.png` or `ui_sheet.json`, and they skip `check()` for the reason the close button does — an icon is drawn, never stretched, so it has no nine-slice to hold flat. `PARTS` cuts the equipment page's own furniture the same way — the pack's silhouette and its two empty-socket marks — loose into `Assets/UI/`. The first four icons were written by a table of their own, `GEAR`, two of them a ring and an amulet measured off `Icons.png` (a 6-column grid on a 16 px pitch, rows *not* evenly spaced — each entry's y and height are that one icon's measured extent) and doubled to land near the size of the RPG pack's 28 px art, which doubles their pixel too. That table is gone: every base is `BASE_KINDS`' now, and a second table writing the same file names after it would put a bordered or a doubled copy back over the finished one on the next run. The ten unique icons that were the last of that doubled art are drawn now (below).

The **item bases** (`BASE_KINDS`, `base_gear()`) took five rounds with the user, and what they settled is written here so it is not tried again. The look is the **RPG icon pack's** — the leather and wooden pieces the game shipped with are that pack's, and they are what the user pointed at — and the user asked two things of it that the pack does not do by itself: **no white border**, and **a higher tier that is a more intricate drawing, not the same one in another colour**. Rounds one and two held that a kind is a silhouette and a material a recolour of it (`MATERIALS`, a part-wise `_shift` per tier, `_tighten` to flatten a source's hue first, `_blaze` to grow the torch's flame), and filled the kinds the pack does not draw from the **Raven Fantasy Icons** pack and from `Icons.png`. Both halves were turned down. Four colours of one sword do not say four tiers. And Raven's `32x32.png` turned out to be its `16x16.png` doubled pixel for pixel (its `64x64.png` the same again), so a Raven hood beside an RPG-pack helmet is 2 px pixels beside 1 px ones — the same fault as the doubled `Icons.png` jewels, and the reason the sheet read as three packs mixed. Scale2x on the 16 px art was tried and smooths the stairs without adding the detail. So `_doubled` is asked of every base now and a build stops on a yes, and the pack that is left draws about twenty pieces of gear: three helmets, two cuirasses, two boots, three swords, one hat, one shield, no hood, robe, slipper, buckler, ring or amulet. Sixty-nine bases with four drawings a kind do not come out of that, which is **why most of them are generated rather than cut**: 14 cells are cut (13 of the pack's own art and the Golden Helm below) and 55 are drawn by `AI-sprites-generator/gear.py` to measurements taken off the pack (`gearlib.py` holds them: 235 to 557 colours an icon, painted large and reduced, a hard alpha edge, light from above and a little right, every ramp warm and hue-shifted). A drawn family shares its construction and each tier adds parts — a fuller, a guard, studs, straps, trim, a stone — and where a row is anchored by a pack piece the drawn tiers are built to that piece's pose: the boots on the Leather Boots, the greaves on the pack's plate boot, the plates on its cuirass, the hats on its hat. The Golden Helm is the exception: the user's own 32 px pixellab piece (`Assets/Potential/golden-helm.png`), cut like a pack cell. A unique may share its base's picture, as it would in the game this borrows its items from; four do, pixel for pixel.

**One outline for all of them** (`_outlined`). The pack's border is pure white, one pixel thick, and is every opaque pixel that touches clear on one of its four sides plus the odd diagonal corner fill; it is found from the outside in, never by colour over the whole sprite, because the pack also puts pure white on a blade's glint and in the heart of the torch's flame. Under it there is no outline — the pack lets the white do that job — so stripping it leaves a sprite ending in its own mid-browns. The first version painted a border pixel dark only where what it stood against was lighter than 0.3, to keep the line thin, and was turned down: the pack shades towards its edge in browns that pass that test and are nowhere near ink, so a cut piece ended with 56% of its edge in ink on average (the Leather Boots 1%, the Wooden Sword 0%) against a drawn piece's 88%, and the sheet wore two finishes. Four of the six shipped originals turned out to be the pack's *borderless* variant, with no ring to repaint at all. The rule now is one sentence: **every opaque pixel that touches clear is ink**, the sprite's own darkest twentieth in hue and saturation, lightness capped at `OUTLINE_INK` (0.16); the white ring is repainted where there is one and a ring is added on the four sides of the art where there is not. Measured after: 100% on all 69. `base_gear()` refuses an icon under `OUTLINE_FLOOR` (0.97 — the pack leaves an edge pixel or two out of its border) and `qa.py gear` counts it for cut and drawn separately. A generated icon is handed over wearing the pack's white ring precisely so that one function finishes both kinds. `GREY_CEILING` outlived the border it was written for: it now only keeps a lifted recolour from burning out to paper white.

**It is exported, and the build does not read what it writes.** `BASES_EXPORT` and `UNIQUE_EXPORT` are on, so a run writes all 72 bases (a masterwork on each of 13 kinds since 2026-09-23, and the two broken pieces) and every unique's icon, a base without the user's art yet wearing a `MISSING` "!" (`MISSING_MARK`) so the gap shows in the game. (There were 69 once before, until the hat, robe, slippers and Sapphire Amulet went with energy shield on 2026-09-21; their icons are still in `Assets/Gear`, unused, and their drawings still in `gear.py`. `BASE_TINTS`' "silk" dyed the pack's Wizard Hat and has nothing to dye now.) The six shipped originals are cut from the pack again rather than read back out of `Assets/Gear` — a source that is also an output would be outlined again on every run — and two of them, the Wooden Sword and the Wooden Shield, are no longer among the pack's unpacked files, so `_cut` reads them straight out of `Pixel Art Icon Pack - RPG.zip` (`"<zip>!<path>"`). Two runs leave every file under `Assets/` byte for byte the same. The ten unique icons that were doubled `Icons.png` art were drawn by `gear.UNIQUES` until pixellab art replaced them; the drawings are written to `Assets/Gear/Unique/Old/` only (`UNIQUE_OLD_DRAWN`), and the `Icons.png` cuts, `_RING`, `_AMULET` and the drawn-over-cut sheet are gone.

`Main_tiles.png` is laid out as a family: four colourways (a brown or green header over a cream or a brown body) by three frame weights, plus header-less bodies, a big cream panel, scrollbar rails and thumbs, close buttons and slot tiles. The game takes the header-less brown body, the big cream panel, and the green title bar **cut off its panel rather than taken with it** — the pack draws bar and body as one sprite, which fixes the bar at 13 px, and Pixellari needs 16 to stay legible. Cut on its own the bar is a nine-slice like any other and grows to whatever the title needs, with the body panel stacked under it. That is what `UITheme.titled_panel` builds, and `UITheme.body_of` hands back the VBox to fill.

The close button is the pack's own drawn X, not the letter typed on a green button: one 9×10 icon the pack uses on every panel size, tinted to the surface it sits on, so the green one is cut for the green bar. The pack draws it once, so the other three states come from the pack's own rules — pressed is the face a pixel lower with its drop shadow gone, which is how the pack presses every button it has, and hover lifts the frame's lightness by the step measured off the pack's green face (#50a978 → #68c97e, the same lift that takes its shade #478773 to #50a978).

**Three things the pack's own composed screens have that the cut sprites had lost** (2026-09-22, laid side by side with `Inventory.png`, `Settings.png` and `Craft.png`). *The seam under the title.* The pack draws bar and body as one sprite, and under its bar there is no frame: a dark-green drop line, a tan row, then cream. `ui_panel_white` stacked under the cut-off bar put its whole top frame there, so every title stood on a thick dark seam. `HEADED` is the body as it stands under the bar, assembled from the composed Inventory panel's notch-free stretches (two column bands, three row bands; the sheet's own wobbles lie between them) with a top margin of 3, and `UITheme.titled_panel` uses it. *The wobbles.* Along every edge the pack's outline steps, the brown shifts to #583126 for a stretch and swells a pixel or three into the cream, which is what makes its panels look torn rather than drawn; a nine-slice cannot carry it, `check()` being exactly the rule that forbids it. So eight patches (`NOTCHES`) are cut whole off the composed panel -- the frame's full depth plus a little cream, and one off the bar, where its top highlight breaks for two pixels and drops a row under a run of shade -- and laid by `UITheme.notched` along a cream panel's left, right and foot, or along a bar's top, at a pitch (`NOTCH_*`, the same numbers in `notch_places` here and there), only where they fit clear of the corners; never on a cream panel's top, which is its bar or a card's short edge. The panels themselves stand `UITheme.EDGE` off the window since the same day: the pack floats every panel, and one flush against the edge read as part of the window rather than as a thing in it. The frame under a patch is `ui_panel_white`'s pixel for pixel, so the patch vanishes into it and only the wobble shows. Where the pack chips the outline inward (a clear pixel at the very edge) the frame shows through and it reads as a knot; a shader to punch the hole was not worth a knot. *Marks without faces.* The pack boxes nothing that stands on cream: its speaker and its note sit bare beside the settings' sliders and its craft tabs are bare marks on the frame, the open one turned green and nothing else changed. `BARE` cuts those marks a second time in `Icons.png`'s own brown -- `BONE_RAMP` exists for a mark on a brown face and washes out on cream -- and `GREEN_TABS` a third time through `GREEN_KEY`, measured off the pack's own brown and green colourways of its T, pot and scissors. `UITheme.BARE_BUTTON` is the button with no face they stand on, and the town's tabs, the tile panel's services row and the bag's funnel and bin wear them.


## Pixellab prompts for gear icons (2026-09-23)

The user draws gear icons in **pixellab** (pixellab.ai; credits are scarce) and hands over 32x32 PNGs; `ui_kit.py` finishes them (`_outlined(own_edge=True)`; until 2026-09-30 `_muted` first scaled their saturation down, see below). On 2026-09-23 all 27 uniques and the strength kits of three slots were made this way: the helmets, the plate bodies and the Leather Boots with the greaves, each at five tiers (the three masterworks included). This section is everything that was learned doing it, so the next prompt is written from it and not rediscovered. **The prompts themselves live in `tools/pixellab_prompts.py`** (`python tools/pixellab_prompts.py` writes them all to `tools/qa/pixellab_item_prompts.md`); write new ones there, in the same shape.

### Settings

- **Uniques:** model *Pixen*, Detail *Highly detailed*. A unique has one striking feature to hang the drawing on, and Pixen draws that well.
- **Bases:** the **advanced model**. Pixen could not hold a plain piece's shape at any prompt length or detail level (a leather helmet came back as a lump, a ball, a blob).
- Always: 32x32, transparent background on, Direction and View *None*, Outline *Single color outline* (the game's ink is dark brown; `_outlined` repaints the edge anyway).
- **No reference images.** The user cannot give pixellab a style or reference image, so every likeness -- to a kind's first piece, to the same tier of another kind -- has to be written into the prompt.
- The advanced model returns a sheet of candidates at once; pick from it rather than rerolling.

### How a prompt is built

Top to bottom, each line one job:

1. **Subject** -- what the object is, its materials, and the parts that make its silhouette, in chart colour words. Never the item's name.
2. **`Look:` line** -- the tier's colour scheme in words, the same in every piece of that tier (`HELM_LOOK`, `STEEL_LOOK`, `BOOT_LOOK`).
3. **`Shape:` line** -- the kind's silhouette, word for word the same in every material's prompt (`HELM_SHAPE`, `PLATE_SHAPE`, `GREAVES_SHAPE`, `BOOT_SHAPE`).
4. **Size** -- helmets carry `HELM_SIZE` ("about 26 of the 32 pixels in height, centred, with clear space all round") in place of the shared margin line; everything else takes the margin line.
5. **Guards** -- "An empty helmet with nothing inside it: the face opening is plain dark shadow. Nothing across the face: no visor, no bars, no strap." (or the nose-guard line), "Only the empty armour: no arms, no head, no person inside it.", "A pair of matching boots: no legs, no feet, no person inside them."
6. The shared block:

```
Single game inventory icon, 32x32 pixel art in the style of a classic fantasy RPG item pack.
<view line>
<margin line: "Object fills most of the canvas with a 2-3 pixel margin, centred." -- not on a helmet>
A plain, common item: simple shapes and a clean readable silhouette, no engraving, no decoration, no gems or trim beyond what is named.
<colour line>
Palette: <the tier's measured hex, named in chart words>, pale cream highlights #faedb1.
<light line>
No text, no background, no shadow, no frame.
```

- **Colour line.** Ordinary: "Muted, dusty, faded colours like an old hand-painted item sheet; warm browns and greys dominate, every colour greyed down, never pure or bright." Top metal (golden, masterwork): "Muted, dusty colours, but polished: bright highlights and deep shadows, <the parts> clearly catching the light." Top leather: "Muted, dusty colours, but finely made: supple oiled leather with bright highlights and deep shadows, <the parts> clearly catching the light."
- **Light line.** Ordinary: "Soft light from the top-left, 2-3 shades per material, a single highlight pixel on metal." Top tiers: "3-4 shades per material, a bright highlight along each ridge and rim" (leather: "a soft highlight along each seam and edge").
- **View lines that held.** Helmet: "Front view, turned slightly to the left: the face opening sits a little left of centre and more of the right side flap shows." Body: "Front view, turned slightly to the left, standing upright as if on an armour stand; more of the right shoulder shows." Boots, a pair laid out like the user's reference: "A pair standing side by side, seen from the front and a little from the left and above: both toes point down and to the lower left; the left boot stands a little lower and in front, the right boot a little higher and behind it, overlapping it by about a third; together the pair runs from the top of the canvas to the bottom and is a little taller than it is wide." Weapon (uniques): "lying diagonally, handle at the bottom-left, head or tip at the top-right, seen slightly from the front". Ring: "seen from a slight three-quarter angle above, band forming a thick oval, the setting on top". Pendant: "hanging straight down, front view: the chain loops across the top, the pendant hangs centred below it".

### Colour names come from the charts

The user generates colour charts in pixellab -- a 64x64 4x4 grid of flat squares, no text, the names given in the prompt in reading order -- and the measured name -> hex table belongs here. **Colour words in a prompt come only from those charts; a colour not on them means asking the user to generate a new chart for it** (the user's rule, 2026-09-23). The first three charts (browns and golds; reds, purples and blues; greys, whites and greens) came back on 2026-09-23 as 4x4 grids in the order asked (the greys' circles touch along each row, so their cells are read by grid position). Many cells are shaded, so a cell is not read at its centre: **Base** is the colour covering most of the cell (the whole cell less its outer two pixels) -- what the word means -- and **Shadow** and **Light** are its 10th and 90th percentile by lightness, the ramp the model shades that colour with (left empty for a flat cell).

| Name | Base | Shadow | Light | Note |
|---|---|---|---|---|
| rust orange | `#a33814` |  |  | strongly saturated |
| burnt orange | `#c95429` |  |  |  |
| bronze | `#8e4e24` |  |  |  |
| copper | `#c15235` |  |  |  |
| warm brown | `#a0542a` |  |  | an orange brown, close to bronze |
| reddish brown | `#a24032` |  |  |  |
| dark brown | `#4e2d1f` |  |  |  |
| grey-brown | `#81746a` | `#817369` | `#81746a` |  |
| burlap tan | `#a77a3e` |  |  |  |
| sand | `#cca67b` |  |  |  |
| pale tan | `#e5cfb3` | `#e5cfb3` | `#e6d0b3` |  |
| old ivory | `#fbefe0` |  |  | near white; barely apart from pale cream and bone white |
| pale cream | `#f9f4d4` |  |  | near white; see old ivory |
| dull gold | `#c49e48` | `#9b7227` | `#c49e48` | metallic gradient |
| bright gold | `#e9bc3d` | `#b17c21` | `#e9bc3d` | metallic gradient |
| brass | `#b78932` | `#815119` | `#b78932` | metallic gradient |
| brick red | `#ba3423` | `#982a1e` | `#e24a33` |  |
| dark crimson | `#5a1122` | `#3f0e1d` | `#7e162e` |  |
| oxblood | `#7e162e` | `#671227` | `#a11939` |  |
| wine red | `#8f0d22` | `#6e0c1e` | `#b40f2d` |  |
| dusty rose | `#cc636b` | `#b14950` | `#e1828f` |  |
| plum | `#ac5376` | `#933d5d` | `#ca7194` |  |
| dusty violet | `#7e5374` | `#68425f` | `#9a6e91` |  |
| lavender | `#8e5581` | `#734068` | `#b076a3` | comes out mauve, not pale: use lavender grey for pale lavender |
| lavender grey | `#a598b4` | `#776587` | `#c1b5cf` |  |
| periwinkle | `#7b7db5` | `#57568f` | `#999dd5` |  |
| dusty blue | `#628ab9` | `#495f88` | `#84addd` |  |
| steel blue | `#546783` | `#3f4a64` | `#6b809d` |  |
| blued steel | `#777f85` | `#545b65` | `#777f85` | a plain cool grey, no blue |
| teal | `#12878a` | `#0e5e62` | `#12878a` | strongly saturated |
| dark slate teal | `#1f3139` | `#1f3139` | `#2c464d` |  |
| navy | `#1a2134` | `#171a2a` | `#24334a` |  |
| bone white | `#f3f3dc` |  |  | near white; see old ivory |
| silver | `#bdbebf` | `#848585` | `#dadbdc` | metallic gradient; same base as pale steel, deeper shadow |
| pale steel | `#bdbebf` | `#a6a7a7` | `#dadbdc` | metallic gradient; same base as silver, shallower shadow |
| light grey | `#d1d1d1` |  |  |  |
| neutral grey | `#797e80` | `#76777c` | `#797e80` | **same as warm grey** |
| warm grey | `#797e80` |  |  | **same as neutral grey; not warm** |
| iron grey | `#41454b` |  |  |  |
| slate | `#616c79` |  |  |  |
| gunmetal | `#8e8f8f` | `#555555` | `#8e8f8f` | metallic gradient from #555555 to #8e8f8f, set apart from neutral grey by its shading |
| charcoal | `#131418` | `#131418` | `#1d1e22` |  |
| near black | `#000000` | `#000000` | `#1d1e22` | pure black |
| dark grey | `#2f3236` | `#26272b` | `#2f3236` |  |
| moss green | `#69903e` | `#608434` | `#69903e` |  |
| pine green | `#226723` |  |  |  |
| olive | `#4b6327` |  |  | **same as sage** |
| sage | `#4a622f` | `#445725` | `#4a622f` | **same as olive; not a pale green** |
| apricot | `#f5ac5d` |  |  | the Leather Helmet's highlight orange |
| light orange | `#e68908` |  |  | strongly saturated |
| peach | `#f7a164` |  |  | close to apricot |
| tan orange | `#de6c0a` |  |  | strongly saturated |
| aubergine | `#30324b` |  |  | a dark navy, not purple |
| dusky plum | `#574175` |  |  | a purple |
| mulberry | `#56387f` |  |  | a purple, close to dusky plum |
| plum brown | `#90474a` |  |  | nearest to the Golden Helm's shadow, but lighter |
| pale periwinkle | `#707aad` |  |  | mid-tone, not pale |
| lilac grey | `#8f8aad` |  |  |  |
| cool lavender | `#7b70ad` |  |  |  |
| pale lilac | `#9d86ba` |  |  | mid-tone, not pale |
| taupe | `#6d5d38` |  |  | the Steel Helm's khaki bronze |
| khaki brown | `#85872e` |  |  | **same as olive brown; an olive yellow, not khaki** |
| olive brown | `#85872e` |  |  | **same as khaki brown** |
| mushroom grey | `#6f6c69` |  |  |  |

**Names that do not work:** neutral grey and warm grey came back the same grey (#797e80), and olive and sage the same green; silver and pale steel share a base and differ only in shadow; use one name of each pair, or ask for a new chart that tells them apart. Old ivory, pale cream and bone white are three near-whites. "Lavender" is mauve and "blued steel" is not blue -- the word does not mean what it says, which is the whole reason for the charts. A fourth chart (2026-09-23, the last sixteen rows, flat 8 px cells with no gaps) filled the gaps the boots found: apricot for the leather helmet's highlight, taupe for the steel helm's khaki bronze, plum brown as the nearest to the golden helm's shadow. Khaki brown and olive brown came back the same olive yellow, and "pale" does not make a colour pale -- nothing on the charts reaches the golden helm's pale lavender steel (#bcc7e2), so lavender grey stands in for it.

### Lessons

**Words**
- *Never the item's name.* "Rimeplate" or "Gambler's Die" pulls the drawing toward whatever the words suggest (the user's ruling). The same goes for a game's or another game's item: describe it.
- *The model draws exactly what the subject says.* "A simple round cap ... no face guard" came back as 64 domes -- a cap is a dome. Name the parts that make the silhouette (ear flaps, a nose guard, a shin plate, a crossguard wider than the blade, a domed boss with a flat rim) and rough proportions where they matter.
- *A named thing gets drawn -- even in a "no".* "A buckled strap between the flaps" became a visor bar; "an iron skullcap" and "a dome over the skull" came back as skulls. Say what is there ("an empty helmet with nothing inside it: the face opening is plain dark shadow") rather than what must not be, and keep body words (skull, jaw, eyes, head) out of a helmet.
- *Say what it is not, on both sides* when it has look-alikes: "a padded leather cap, not a metal helm and not a plain dome". One-sided, with "stiff" and "helmet", pulled a leather cap into a closed knight's helm.
- *Pixellab has no memory.* It sees one prompt and nothing else, so "one step sturdier than an iron one", "like every plainer boot of this line", "finer than a plain steel one" mean nothing (the user's ruling). Describe each piece on its own terms; what ties a line together is wording repeated in every prompt -- the `Shape:` line, the `Look:` line, the palette.
- *Never the word "outline"* -- anywhere in a prompt it makes pixellab add one, and an outline line put heavy dark lines through the plate armour. The Outline setting draws the edge.
- *Never straight black* (the user's ruling). "Near black" is pure #000000 on the charts; no black word and no near-black hex. The deepest shadow is dark grey (#2f3236), dark brown (#4e2d1f) or the tier's own dark.
- *Name an accent's extent, not just its colour:* "red only on the stone", "dull gold only on the gold parts". "One saturated accent" painted a whole ring red.
- *Nothing under about three pixels survives* (a feather beside a ring, a coin on a signet). Spend the words on shape and colour.
- *Prompt length is not the lever.* On Pixen the full block lost the helmet's shape, two lines were worse, seven were passable; the fix was the stronger model with the full block and a subject that names the silhouette.

**Shape and view**
- *The view line matches the reference.* The chosen leather cap faces left, so the whole set faces left; boots copy the layout of a reference the user picked.
- *The view fits the parts.* Side-view parts (a heel, a shin plate) contradict a front view.
- *Every unique its own silhouette.* The collection log draws a missing unique as a black shape; four plain hoops there are one ring four times.
- *Pixellab can leave a seam as a see-through slit.* The Masterwork Plate had a 2 px and a 3 px clear patch between its shoulder guards and chest; stretched and outlined, the tan socket showed through a ringed hole. `_plugged` fills every enclosed clear patch of at most `BASE_HOLE_MOST` (4) pixels in a pixellab base with the darkest colour beside it, before the stretch and the outline. The holes a drawing means (a ring's middle, the gap between a pair of boots, a pendant's loop) are 5 pixels and up. The uniques were left as approved, though a few carry 1-3 px holes.
- *Anything that must survive gets its own sentence.* A masterwork retry lost the family's flaring flaps until "the side flaps flare outward past the width of the dome at the bottom" said it outright.

**Colour**
- *Colour words come only from the user's colour charts* (the table above), and a colour the charts lack means asking the user for a new chart. The words do not mean what they say: "lavender" is mauve, "blued steel" plain grey, "pale" pale of nothing.
- *Measure, don't trust the asked-for palette.* Pieces come back far from their palette lines. A tier's colours are measured off the pieces that came back and exist, and every other piece of that tier is written to them -- and when a set disagrees, the user picks the piece the others follow (the Masterwork Plate for the masterworks, the Steel Helm for the steel set).
- *A material the tier's metal does not share keeps its own colours:* the Wooden Armour is natural wood browns, with the tier's leather only on its straps.
- *Pixellab paints near-pure colour however the prompt begs.* `_muted` used to scale each piece to `SAT_CEILING` (0.50, set by eye: 0.60 read loud, 0.40 faded); the user removed that rule on 2026-09-30, so every piece now keeps its drawn colour, and a loud one is fixed in its prompt. Contrast was never the ceiling's to fix, which is why the palette line stays.
- *The plainness lines flatten the top of a scale;* golden and masterwork take the polished lines.
- *Cool steel drifts blue on a top tier,* however the palette fences it; periwinkle turns a piece purple-blue.
- *The outline stays dark ink* -- lightening `_outlined`'s ring was tried on the uniques and undone.

**Sets**
- *One kind at a time, from one piece the user picks.* A list for all 70 bases at once was written three times and generated nothing usable.
- *A kind is one silhouette at rising strength* -- the `Shape:` line never changes and each material adds one part.
- *A dagger points the other way from a sword* (the user's call, 2026-09-24): tip at the bottom-left, grip at the top-right. The first dagger prompts shared the sword's words and view and came back as small swords; a triangular blade with no crossguard helped, the direction settles it. Pixellab ignores the direction about half the time, so `ui_kit`'s `BASE_TRANSPOSE` mirrors a piece across the top-left diagonal, which keeps its light on the upper-left, where a half turn would light it from below.
- *The golden tier's steel is the steel tier's* (the user's rule, 2026-09-24): the same steel colour for colour; only the gold parts differ, and only they carry golden highlights. The steel is a **light lavender grey**, measured off the golden pieces: the Golden Sword's lit half #b5afd9 to near white and shaded half #6a608f, the Golden Sceptre's #8986ab..#666286; silver highlights, lilac grey on the shaded half, iron grey only in the deepest creases and on the grip (`wp3`, `wp4`, `LIGHT_STEEL`). Tried and turned down: a neutral grey (too dark); "dusky plum" shadows and grip (pink, the Steel Stiletto came back hue 308); iron grey shadows, an aubergine grip and "deep shadows" (the Steel Zweihander's shaded half came back near-black navy with a purple edge). A steel piece has no gold to balance it, so the darkest colour in its palette becomes the shaded half of its blade.
- *A tier must feel the same in every slot.* Bodies written as their own line had the right builds but not the helmets' feel; tying every piece of a tier to one measured palette and `Look:` line fixed it, in both directions (the helmets were later rewritten from their bodies and greaves).
- *Judge on the real doll,* finished and at size, never raw files side by side (see *Seeing a piece on the doll*). Faults that hid in a sheet -- a near-white greave under brown steel, a masterwork helm of another colour, pieces lighter than the helmet over them -- were plain there.
- *Weight, not only colour.* A helmet is one solid dome; bodies have gaps and boots are two shafts, so at the same bounding box they read lighter. Helmets now ask for about 26 of 32 pixels; bodies are stretched to fill (`BASE_FILL`, nearest-neighbour, kept to the pieces that need it since odd factors double some rows).
- *Borrow a mood, never a design.* The masterwork's feel came from a helm the user likes in another game -- described, never named. **The masterwork look for every kind is the Masterwork Plate's:** navy steel (or leather), slate on the lit faces, navy in the shadows, thin light grey edges, faceted plates and short spikes, no other colour.
- *Change one line between tries,* and say which line caused a failure before changing it.

### The kits as they stand (2026-09-23)

| Tier | Scheme (`tools/pixellab_prompts.py`) | Helmet | Body | Boots |
|---|---|---|---|---|
| Leather | tan orange and bronze leather, apricot highlights (`h1`); the body natural wood browns | Leather Helmet | Wooden Armour (stretched x1.19) | Leather Boots |
| Iron | iron grey and slate on reddish brown leather (`h2`) | Iron Helmet (22x26, the smallest) | Iron Armour | Iron Greaves |
| Steel | neutral grey steel, cool pale highlights, bronze straps, pale tan buckles (`s3`, `STEEL_LOOK`) | Steel Helm | Steel Plate | Steel Greaves |
| Golden | lilac grey steel, dusky plum shadows, tan orange trim shining bright gold (`h4`) | Golden Helm | Golden Plate | Golden Greaves |
| Masterwork | navy and slate steel, dusty blue, light grey edges (`h5`) | Masterwork Helm | Masterwork Plate | Masterwork Greaves |

The eight jewels were made on 2026-09-24 from the prompts in `tools/pixellab_prompts.py` (one sheet, all kept). The five swords followed the same day: the Wooden Sword first, its build (a broad blade split into a lit and a shaded half, a guard twice its width, a ball pommel) written back into `SWORD_SHAPE`, then the other four; the Golden Sword's first try put a gold rim round the blade because its palette named bright gold as a highlight, so gold is fenced to the hilt. The swords came back cooler than the helmets' palettes (a steel blue iron, a mid-blue masterwork), so the other weapons (`wp1`..`wp5`) are written to the swords' measured colours, not the helmets'. Not yet made: the dexterity pieces (hoods, jerkins, leather boots from tier two), bucklers and torches, and the masterworks of every other kind (`MISSING` in `BASE_KINDS`).

The five shields followed on 2026-09-24: one heater seen straight on, about 24x30. A domed boss in the middle was "too much" and a face left plain "too boring" (the user); what held was the first Iron Shield's **double border** -- a broad studded rim, a narrower raised border inside it, the face sunk in a panel -- in the `Shape:` line, and **one flat device a material** on the face: a strapped cross (iron), a chevron (steel), a gold sun (golden), an arrowhead crest with spikes (masterwork). The Wooden Shield kept is the first one, boss and all; the Steel Kite Shield came back the smallest (24x28) and the Masterwork the largest (30x32), both left as drawn. The five bucklers followed the same day: the dexterity offhand as a small round shield seen straight on, so the two kinds differ by outline in the one socket; a studded border in the double border's place (a buckler is too small for two), a flat face with no raised middle, one flat device a material that repeats no shield's (a laced patch, cartwheel spokes, two rings and a star, a gold crescent, faceted plates with spikes), the shields' palettes and the Leather Helmet's leather for the hide. The first Masterwork Buckler came back gunmetal grey rather than steel blue; the user regenerated it (navy, darker than the Masterwork Shield, close to the helm) rather than tint it in `ui_kit`. The torches' prompts followed (untried): three materials and the Thick Fog's Broken Torch, laid like the weapons with the handle bottom-left, but the flame rising straight up from the head rather than along the haft. The first draft was turned back by the user for small flames and busy palettes; their rules: **big flames** (half the canvas on the Wooden Torch, the whole top-right half on the other two) and a small one only on the Broken Torch, **a simple palette** (wood in two browns and a dark, fire in bright gold and light orange), **steel only on the masterwork** (the Blazing Torch is all wood, set apart by a bundled head and a bigger fire), and **a soft glow round every flame** (an apricot halo). The ordinary colour line's "never pure or bright" is loosened to "only the fire glows" for them, and they take no cream highlight. When they come back, check the glow against `_outlined`: it inks every edge pixel, which would ring the halo in dark ink. They came back (2026-09-24) with no glow at all, and `_muted` turned every flame pale pink: it scales a piece's saturation by its 90th percentile, which on a torch is the fire. The fix tried on the preview: find the flame (bright warm pixels, value 0.85 and up, grown into the orange next to them, the biggest connected patch only so a lit knot on the haft is not fire), mute only the rest, and draw the glow in code -- apricot at two falling alphas on the two pixels outside the flame, after the outline. The Masterwork Torch came back near-black (a tenth of it pure black) because the simplified palette had dropped dusty blue, the masterworks' lit colour; dusty blue is its main colour now, with light shadows. That draw came back right, and all four are in the game with the fire kept and the glow drawn by `ui_kit` (`BASE_FIRE`, `_fire`, `_glowed`; with the muting gone, `_fire` only says where the glow goes); the Broken Torch has its own picture now, so the kind's `borrows` fallback was deleted.

The last kinds' prompts followed the same day (untried): the dexterity line -- hoods, jerkins and the leather boots from tier two -- and the Bronze Greaves, since removed from the game. The dexterity pieces share one palette a tier (`d1`..`d5`), each taken from that tier's strength kit so a hood sits right under its helmet: the Leather Helmet's tan orange, the iron kit's reddish brown leather with iron grey fittings, the Steel Helm's bronze leather with neutral grey steel, the golden kit's dusky plum as the leather with its gold on the buckles, and the Masterwork Helm's navy with slate and dusty blue. The dexterity boots' first prompts (2026-09-23) predated the steel kit's regeneration and were rewritten to these. A hood takes the helmet's size and a view line in its own words (the helmet's names a side flap), and says it is "a soft leather hood, not a metal helmet and not a plain dome"; a jerkin takes the plate's view and fill and says "soft leather, not metal plate". The five jerkins were made first: the Studded Jerkin came back as a woman's body every time, because the plate's Shape words ("shaped to a chest ... narrowing to the waist ... a short skirt") in soft leather read as a fitted top and a skirt; a boxy, stiff, straight-cut jerkin with a row of square flaps fixed it. The other four had been drawn from the first wording and read as jerkins, so they were kept. All five are stretched to fill like the plate bodies (`BASE_FILL`). The five hoods and the four leather boots followed, all kept from the first sheet and checked as whole dexterity kits on the doll. Two are weaker: the Studded Hood mutes to a grey tan rather than bronze, greyer than the jerkin and boots under it, and the Masterwork Hood's face plate reads more like a helmet than a hood.

### The gear shape the art assumes

The user's working assumption, the game design to be settled later: **tier one is one piece a slot** (Leather Helmet, Wooden Armour, Leather Boots, Wooden Sword, Wooden Shield), and **from tier two every slot has a strength piece and a dexterity piece** -- the metal line (armour) and the leather line (dodge). A leather line keeps its tier's colours in leather (`t3_leather`..`t5_leather`). Intelligence is to come (energy shield went on 2026-09-21; the clock was suggested). The game still has the old kinds (Hide Hood, Hide Jerkin, Bronze Greaves, Hide Buckler, Wooden Club, Bone Knife as tier one); a save holding one will need mapping when the kinds change.

### The doll behind the sockets (2026-09-23)

The pack's 43x46 silhouette no longer matched the gear, so the user made a new one: a 128x128 carved-wood knight (the only sizes on offer were 32, 64 and 128; 128 at 1x is the icons' own pixel size and fills the space the old figure took at 3x). What held: *Low detail* (a bolder silhouette, the helmet's flaring flaps, reads as a backdrop where the detailed one turned to noise); "the figure fills the whole 128x128 canvas: the helmet touches the top edge, the boots the bottom edge, the shield the left edge, and the sword's hand and blade the right edge" (without it the figure came back 88-96 wide and sat small between the sockets); and recolouring it in `doll()` onto the old doll's six browns by lightness rather than trusting the prompt's colours (the raw one had a white blade and dark edges that fought the gear). The sockets did not move: `Doll.SCALE` went to 1 and `Doll.SOCKETS` to three times their values. "No face details" was ignored every time; recoloured, the face is faint.

**The kobold's prompt (2026-11-05)** is `tools/qa/pixellab_doll_prompt.md`, for the seven sockets of the gear rework: the player's own kobold face on, in place of the knight (the user's pick), under the same rules. The rework's other prompts are `pixellab_rework_base_prompts.md` (12) and `pixellab_rework_unique_prompts.md` (14, the last three optional); all three are written by `tools/pixellab_prompts.py`. Not generated at the time of writing: the stand-ins in `Assets/Gear` stay until they come back. The kobold came back on 2026-12-04 as a 16-up sheet of 64 px figures; the user took the first (a big square bag mid-chest, a round shield left, the sword upright right), saved as `Assets/Potential/doll-kobold.png` beside the knight's `doll-pixellab.png`. At 59x60 it would have been stretched x2.13, some rows doubled and some tripled, so `doll()` now draws a source under half `DOLL_SIDE` at a whole factor (x2, 120 px, centred): its pixels are twice the icons'. The same day `skills()` learned to round the capstone badges (`_rounded`, `CAPSTONE_RINGS`): 7ba24a9b had rounded them by hand, so every run of `ui_kit.py` wrote them square again. The rings were measured off those files and the tool now gives back all nine pixel for pixel. (Gone 2026-12-16: the badges are drawn on the round node stones now.)

**The rework's 14 uniques came back on 2026-11-06** and are in. The 12 they redrew replaced the user's own pixellab pieces of the helmets and the body armour, which stay in `Assets/Potential/Unique/Retired/` and are the dev tick's old icons (`UNIQUE_OLD`, finished as `unique_gear` finishes, since a pixellab piece with its own edge outlined again comes out 33 px); the Snowball left `UNIQUE_OLD_DRAWN` for its retired piece.

### Seeing a piece on the doll

The truest check is the game's own bag page. A one-off script under `tests/` that extends `harness.gd` does it: instance `main_scene.tscn` with scratch `inventory_path` and `map_path`, `_on_bag_pressed()`, `Item.rolled(name, ItemRarity.Rarity.COMMON, rng)` at the default level (a level-7 roll is refused by `equip`), `inventory.add` and `inventory.equip`, then **`bag_page.refresh()`** (equipping alone does not redraw the doll), wait a few frames and `frame_post_draw`, and crop the screenshot to `bag_page._doll.get_global_rect()`. It needs a window, not `--headless`. To try a piece before wiring it, finish it with `ui_kit` into a scratch PNG and put `ImageTexture.create_from_image(Image.load_from_file(path))` into `LootTable._icons[LootTable.icon_path(name)]` -- nothing under `Assets/` changes. Old icons are one line: `Settings.old_icons = true` inside the run. Delete the script and its scratch saves after.

### Skill icons (2026-09-25)

The user asked for simpler skill icons that show what a skill does, never the pack's picture or the skill's name. The first tries drew the badge and the symbol in one prompt, and every badge came back different -- a thin red frame, a thick gold one, a blue one round a letter C -- so the two are made apart: **one frame**, drawn once in neutral greys (`Assets/Potential/Skills/frame.png`), and **each symbol alone** on a clear background in bone white. `ui_kit` clears the near-black pixels the frame's rounded corners leave outside its border (flooding in from each corner, no more than 3 px), tints it per tree by mapping each pixel's lightness onto that tree's chart colours (`SKILL_TINTS`: dark crimson and brick red, dark brown and dull gold, navy and steel blue), and centres the trimmed symbol on it. Every badge is therefore the same shape, and the colour alone says the tree. The badges are 32 px drawn at 1x; `SkillSlot` draws every icon into the same 32 px square, so they sit beside the pack's 16 px icons (drawn at 2x) without a code change, a tree at a time. **Size:** "fills about 22 of the 32 pixels" came back 25x29 and ran over the border; the user's own "the symbol fills about 3/4 width, centred, with clear empty space all round it" came back about 20 px and sits inside it. The Cleave symbol was first a slash through two targets, too much to draw at this size; one axe with a sweep line replaced it. The Power tree was the first in (all ten from the first sheet, the Giant Slayer from a second try). **No colour word that names a thing** (the user, 2026-09-25): "bone white" drew bones into the symbols, so the symbol prompts use light grey and neutral grey, the charts' only light colours that name nothing, and the subjects lost their material adjectives (gold coins, a stone wall, a cloth sack, a snowy peak). The Power symbols were made in bone white and are lighter than the rest will come back; `_badge` can lift a symbol if the trees read unevenly side by side. Light grey alone came back cool blue-grey; the user's "muted white #F1F5E7", shaded with light grey, "no blue", is the wording that worked. Fortune and Guard followed the same day; Footwork, Shield Mastery, Tenacity and Second Wind were made simpler (one plain object each; Second Wind became wind so it no longer shares Tenacity's hourglass). All 30 skills and the three locked marks (one padlock on each tree's frame, `SKILL_LOCK_SYMBOL`) are pixellab badges now. The first padlock was white, and since the game dims an open-but-unlearned skill (`SkillSlot.DIM`) and not a locked one, a fresh tree was mostly bright padlocks; the user's second padlock is dark grey and sits quietly. A locked badge then kept its full frame colour while a dimmed open one went nearly black, so `SkillSlot` now dims a locked one too (the user's pick of two): only a skill with a point in it is lit. The fortuneteller's seven spells followed in the user's simpler six-line template (the one that drew the dark padlock, no palette line), which the user found works better: one symbol for what each reading does, in "pale muted purple, shaded with deeper purple" (every purple on the charts names a thing), on the same frame tinted purple (`teller`). The house for Homecoming was replaced by the user's own portal. The signpost (Roads) and the scales (Appraise) are the dimmest on her frame.

**Tinted by base since 2026-10-09.** Once the fixed trees became the player's tree of stones, a capstone stood among
the 16 px discs of its own base, but still wore its old tree's tint: the intelligence capstones gold beside blue discs
and the dexterity ones slate beside green, so Phantom read as an intelligence stone. The frame is now tinted by the
node's base (`SKILLS`), with the intelligence and dexterity ramps taken off the user's carved stones at the frame's
lightness stops; strength kept the old red. The user approved it off `tools/qa/capstone_tints.png` (old over new, each
over its disc).

**On the node stones since 2026-12-16** (the user's ask: the source symbols as inspiration, the colours the game's and
the node's). The grey frame went; each badge is its base's own stone (`Assets/Potential/Stones/<attr>.png`, the one
`skill_stones.py` carves numerals into), left in its exact colours so it matches the tree's nodes, its face sunk flat
(`_sunk`: inside `CAPSTONE_RECESS` the field, a step under the stone's middle, then one ring of wall, shadowed top-left
and lit bottom-right as a numeral's groove) and the symbol cut off at that wall. The face was sunk because on the
stone's own cracked face the symbols were lost (`capstone_m1.png`). The symbol is recoloured by the rank of each
pixel's lightness among its own onto seven steps (`_capstone_ink`): the stone's darkest, four up its ramp, then halfway
to and at an ENDESGA 64 pale tint of the base (`CAPSTONE_PALE`: cream on strength, lime on dexterity, cyan on
intelligence). Of three mocks in `tools/qa/capstone_m3.png` the user picked C, this one, for all. Turned down: A, the
symbol in the stone's ramp alone (too faint: Archmage, Prospector and Collector vanished), and B, the symbol's own
greys put into ENDESGA 64 with its outline the stone's darkest (my pick, the most legible). Putting the stone itself
through `to_e64` left bright blue specks on the intelligence rim, so the stone keeps its own colours. Duelist's
source carries four green corner marks; the cut at the wall takes them off. The fortuneteller's spells keep the frame.

### Uniques redrawn

Every unique is pixellab art. The Sunscorched Cowl and Gambler's Die were each drawn a second time (a mummy's bandaged head became a hood; a round pendant became a die); of two Dominoes tries the shoe tipping against the other was kept. The twelve attribute uniques (2026-09-28) came from `UNIQUE_PROMPTS` in `tools/pixellab_prompts.py`, one draw each, matched to their ids by the download's file name. Two missed their prompt: the Zealot's Brand's glowing flame mutes to a pale peach (`_muted` scales by the brightest colour, as it did the torches' fire), and the Heirloom's Echo drew one locket, not two, so its outline is the Serpent's Eye's. The two veteran uniques (2026-09-30, `VETERAN_PROMPTS`) came back in one draw each: the Nightwalkers' lantern muted to pale peach like the torches' fire, so they joined the Wayfarer's Torch in `UNIQUE_FIRE` (retired with `_muted` on 2026-09-30); the Dreadmask's first prompt was rewritten before it was drawn (face on in its own `MASK` pose, fewer and bigger parts, two horns for an outline no other helmet has).

The six starters (2026-09-28) came from `STARTER_PROMPTS`, one draw each, but the Squire's Blade: its first came back a pointed steel sword for "a blunt wooden practice sword", and the user drew it again. The Wayfarer's Torch's flame muted pink like the Zealot's Brand's, so `unique_gear` kept a fire unique's flame (`UNIQUE_FIRE`, `_fire`) as the bases do, without their glow -- both went with `_muted` on 2026-09-30. The Worry Stone's outline is close to the Serpent's Eye's (a pendant on a V cord); the user kept it. The achievements' corner mark `ui_icon_medal` is drawn in `ICONS_DRAWN`, a stand-in.

### To bring one in

A unique: save it as `Assets/Potential/Unique/<unique id>.png`, add the id to `_PIXELLAB_IDS`, move what it replaces into `UNIQUE_OLD`, run `python tools/ui_kit.py`, look at `tools/qa/ui_kit_uniques.png`, then the Godot import. A base: `Assets/Potential/Bases/<Item name>.png`, its `BASE_KINDS` cell pointed at `PIXELLAB_BASES + "<Item name>"` (a masterwork replaces its `MISSING`), its old source moved into `BASE_OLD`, `BASE_FILL` if it came back small, and `tools/qa/ui_kit_bases.png` to look at -- then the doll. What either replaced is written to an `Old/` folder, which the settings' dev tick "Show old icons" wears.

## Rules and gotchas
- **A nine-slice margin is only correct if what it leaves over is flat:** a `StyleBoxTexture` repeats the centre and the four edge cells, so every row the top and bottom bands tile horizontally, and every column the side bands tile vertically, has to be one colour or the seams show. `tools/ui_kit.py check()` re-reads each sprite and refuses to export one that is not — which is how the button margins were found (bottom 3 looked right and put one pixel of the corner bevel into a tiled column).

## The interface in ENDESGA 64 (2026-09-30)
The user moved the whole interface onto ENDESGA 64, the palette every fighter pack and the side-view backdrops are drawn in. `ui_kit.py` does not redraw anything for it: `_e64` runs each finished sprite through `hexlib.to_e64` as it is written, so the pack's cutting, the recolours and the marks all stay as they were and the palette is one last step. The pack's chrome is pinned by hand (`UI_FIXED`) because where the cream, the wood and the faces land decides how every panel reads, and nearest-colour alone put the cream on the paler f9e6cf; the user then chose the pinker f6ca9f from a before/after preview built in a worktree, so nothing was exported before it was seen. Everything else takes its nearest colour in OKLab. Shades of one sprite that were clearly apart are kept apart, but a moved shade may only go to a colour of its own family (chroma counts nine times over in that step, and there is a reach past which the two simply merge): the first pass, free to go anywhere unused, moved the wood panel's lighter brown into a teal of the same lightness. A mark's outline on a brown face (6b4a30) is pinned a step darker than the face, which nearest-colour would have landed it on, and the close button's teal frame is pinned teal. The red title bar and its body are the green ones played through `GREEN_TO_RED` once they are in the palette, so no second remap can drift them.

## The corner buttons' marks (2026-10-11)
A review found the corner column drawn to one standard but only the chest, the cog and the cup saying what they open. The user picked every mark below from mock-ups on the real button face, at a monitor's and a phone's size (`tools/qa/menu_icons_*.png`).
- **Skill tree: nodes branching down from a root** (`ui_icon_tree`), the page's own picture. The star read as favourites or rewards and competed with the achievements' mark; a leafy tree was a pun that looked like the map's forest. The star is the leaderboard's beta mark.
- **Heirlooms: the items' chest with a gleam on its top right corner** (`ui_icon_heirloom`, `HEIRLOOM_GLEAM`). **The chest stands pixel for pixel where the items' does** (the user's rule): `icons()` lays the gleam over the squared chest, so only the gleam differs between the two buttons. Turned down: the stand-in crown (a king, a boss, a shop), a crowned chest, a house crest (picked first, then dropped), a sword in a stone, an acorn, an infinity sign, a banner, two chests, a trunk, the chest on steps, a column or a slab, and a plus in the gleam's place (a plus on a button reads as "add"). Drawn and thrown out as misreadings: a winged chest (a bat), armour on a stand (a person), a halo (lost at 14 px), an open chest on its hoard (a mimic's teeth), two gleams (ears), a plus over the chest (a grave).
- **Collection: a tome with a gem on its cover** (`ui_icon_book`), pale so it stands off the wood; picked over an open book. The flat closed book before it read as a slab.
- **Leaderboard: a winner on a podium of three low blocks** (`ui_icon_podium`). Three tall bars with no figure read as a bar chart; one joined block read as a thumbs-up; a "1" in laurels as a horseshoe.
- **Achievements: a rosette** (`ui_icon_rosette`): the user does not want the cup. A medal's straps read as ears when small, and the star was turned down. The item card's unreached rank IV line wears the rosette too (`ItemDetails.PEAK_ICON`); the leaderboard's gold, silver and bronze cups stay, as placings.
- **The settings' cog stands last** (`main_scene._corner_buttons`).
- **Feedback: a plain speech bubble** (`ui_icon_feedback`, 2026-12-17), the user's pick from `qa/feedback_mark_m1.png` (A), asked to be simpler: no dots, a short tail. Turned down: the bubble with dots, with "!" (a warning), a sealed letter (mail), two bubbles (mush at 14 px), and thumbs up and down (`qa/feedback_mark_m3.png`).
- **Left as they were:** the chest, the scroll, the cog. Not looked at: the transcension screen, which still wears the crown for heirlooms.
- **Heroes: a market stall** (`ui_icon_stall`, 2026-12-08), the roster being a store, in place of the bag's old helmet tab. Picked from `qa/menu_icons_m3.png` over a hanging sign, a shop front, a price tag, scales and coin stacks; the same sheet offered a second set for every other button, and the user kept all of them as they are.

## Cleaning AI pixel art (2026-12-16)
The user had ChatGPT draw the kobold before an ice wall (the prompt: the kobold's idle frame blown up x8 and attached
as the reference, his look written out part by part, "crisp retro 16-bit pixel art, dark outlines, no anti-aliasing").
What came back looked like pixel art but was not: the fake pixels drifted between about 5.7 and 6.5 screen pixels
across one picture, their edges were soft, and it held thousands of blended shades. `tools/repix.py` is how it was
cleaned, and the user approved the result. The steps, in order:
- **Find the pitch.** The edges' autocorrelation (`repix.py` with no `--pitch`) gives the lags where the picture's
  edges repeat best. The strongest can be a double of the true pitch: the wide picture's peak was 13 with 6 next, so
  its pitch was 6.5. Fitting an exact fractional pitch and phase per axis gave a different answer for each axis of
  one picture (6.25 across, 5.66 down), because the AI's grid drifts. So no grid fits exactly: pick one round pitch
  and rebuild on it.
- **Rebuild on an even grid:** each cell is the median of its middle half. The middle keeps the soft edges out, and the
  median keeps a cell one of the colours it shows, not a blend of two.
- **Flatten the colours to the picture's own** (32, max-coverage, no dither).
- **Take out lone pixels:** a pixel none of its four neighbours share, where three of them agree, takes theirs (two
  passes). Without this the ice and the ground were peppered.
- **Keep the snow** (`--snow`): a falling flake or a star one pixel wide looks exactly like a stray pixel, and the
  wall comic's first two panels lost every flake until lone pixels far brighter than all four neighbours (`GLINT`)
  were spared. It is a flag so the wall panel, approved without it, comes out as it was.
- **Keep a face as it came** (`--keep X0,Y0,X1,Y1`): where a picture is already clean pixel art, its small marks are
  the drawing, and the stray-pixel pass takes them; the box is pasted back last exactly as the grid found it.
- **Refine a soft-shaded picture's palette** (`--kmeans 4`): max-coverage spreads its colours far apart (the
  transcension's tent had no pair closer than 61), so a soft gradient in a curtain or a rug falls between two and
  flips back and forth in blotches. A few k-means passes after it give the gradient its middle shades and keep every
  accent; median cut alone smoothed the tent but lost the gold, the green flame and her lavender hair. It is a flag so
  the wall's pictures, approved without it, come out as they were.
- **A close-up may come back at double the pitch** (the wall comic's second panel: chunky 13 px pixels, with a
  snowflake on his snout drawn finer than that). Clean it at the finer pitch (6.5): the chunky pixels become 2x2
  blocks, the fine detail survives, and the panel shares the others' pixel size. At 13 the snout's flake was a smudge.
- **The outline: recolour, never add.** The hero's own outline is the darkest colour in his box (pure black off one
  picture, #000206 off another). It becomes the fighters' ink, #131313, and nothing else moves.

The wall comic's four pictures, ChatGPT's own and cleaned, are in `Assets/Potential/Comic/wall/`; each `_1x` comes
back pixel for pixel from these (`--out Assets/Potential/Comic/wall`, then the upscaled copy deleted):
`wall` `--pitch 6.5 --ink 20,75,110,140`, `wall_tall` `--pitch 6.0 --ink 20,205,90,255`,
`snow` `--pitch 6.3 --ink 17,112,76,178 --snow`, `dark` `--pitch 6.5 --ink 0,0,193,193 --snow`.
The transcension comic's four (2026-12-16; `slam`, `cards`, `pile`, `sword`) are in `Assets/Potential/Comic/transcend/`,
each `--pitch 8 --keep 0,0,157,157`: ChatGPT's own pixels, untouched (the user's, 2026-12-17). They were exact 8x
blow-ups (every 8x8 cell one colour, the grid from the top-left corner), so the 157 px picture is the drawing itself;
cleaned (32 colours, `--kmeans 4`, the outline inked), the stray-pixel pass took the small marks that draw a hand or a
face, and the user picked the originals. The first takes, soft like the wall's and cleaned at `--pitch 6.5` to 193,
are in `v1/` beside them.
The second comic's two (`rebirth`, `puddle`; 2026-12-17) are upright, a phone's whole screen, and 8x blow-ups too,
taken a cell a pixel (`a[4::8, 4::8]`, not `repix.py`: `rebirth` is 941 wide, a sliver of a last column, where an
even spread of the grid would drift), at 118x209 and 128x192.

Turned down:
- **Snapping to ENDESGA 64** (`hexlib.to_e64`) turned the ice neon: the palette's two brightest cyans (00cdf9,
  0cf1ff) are far more saturated than the AI's ice, and nearest-colour still lands on them.
- **Drawing a new outline round the hero**, a ring of ink on every background pixel touching a mask of his colours,
  was "absolutely terrible" (the user). It thickened his silhouette by a pixel. His blues are also the ice's, so the
  mask had holes, and ink landed inside him and on his knife. Change only the dark pixels he already has.

## Reference (moved here from CLAUDE.md on 2026-10-10)
The text `tools/CLAUDE.md` held until it was cut down to short rules, word for word: nothing here is newer than that date, and the sections above are where the reasoning is.

### Files in full
The scripts with no heading here (`web.py`, `recording.py`, `trailer.py`, `reels.py`, `clip_video.py`, `check.py`) had no description in the old file: their rules are under "Rules in full" and the rest is each one's docstring. `landing_media.py` (2026-10-11) is the same: its docstring says how to run it, and why the pictures are cut as they are is `Scenes/DESIGN.md`, "Landing page (2026-10-11)".

#### ui_kit.py
What each table in `ui_kit.py` cuts, with its source, its output and its preview (the old file's table, a row a block).

Panels, buttons, close button (`PANELS`, `BUTTON_*`, `CLOSE`), and the headed body (`HEADED`: the cream body as it stands under the bar in the pack's composed Inventory panel, assembled from its notch-free stretches -- no top frame, a drop line and a tan row)
- Source: `2D Pixel UI/PNG/Main_tiles.png`, `Buttons.png`, `Inventory.png`
- Output: `Assets/UI/ui_sheet.png` + `ui_sheet.json` (what `UITheme` reads)
- Preview in `tools/qa/`: `ui_kit_tiling.png`

Socket marks (`PARTS`), and the doll (`doll()`: the user's 128x128 pixellab knight `Assets/Potential/doll-pixellab.png`, put onto `DOLL_RAMP`'s six browns by lightness and stretched to `DOLL_SIDE` high; drawn at 1x, `Doll.SCALE`)
- Source: RPG pack; pixellab
- Output: `Assets/UI/`

Item base icons, all 72 (`BASE_KINDS`, `base_gear()`): every cell is a **pixellab** piece of the user's (all 72 since cbcddad, `PIXELLAB_BASES`, `Assets/Potential/Bases/<Item name>.png`, finished like the pixellab uniques with `_outlined(own_edge=True)`, colours as drawn; every enclosed clear patch of at most `BASE_HOLE_MOST` pixels is first filled with its darkest neighbour (`_plugged`), and a piece named in `BASE_FILL` is then stretched, nearest-neighbour, until its longer side fills the square (`_filled`); a dagger in `BASE_TRANSPOSE` is mirrored across the top-left diagonal so that every dagger points to the bottom-left, away from the swords).
A cell can still be a source 6-tuple **cut** from a pack, `DRAWN` by `AI-sprites-generator/gear.py` in the pack's look, or `MISSING` (no art yet: `MISSING_MARK`'s "!", so the gap shows; swap the cell for a pixellab tuple when the art lands) -- none is today. Every one ends in `_outlined`.
A tier is a more intricate *drawing*, never a recolour. What a pixellab piece replaced is still written to `Assets/Gear/Old/` (`BASE_OLD`, `base_old()`: 55 icons, 13 cut from the RPG pack and 42 drawn by `gear.py`) for the settings' dev tick "Show old icons". Written while `BASES_EXPORT` is on (it is)
- Source: pixellab; for the old icons the RPG pack (the wooden sword and shield straight out of its zip) and the generator
- Output: `Assets/Gear/<Item name>.png` (32x32), the name being `LootTable.KINDS`' tier name, apostrophes and all
- Preview in `tools/qa/`: `ui_kit_bases.png` (3x and 1x, each cell saying cut or drawn); `AI-sprites-generator/qa/gear_<tag>.png`

Unique item icons (`UNIQUE_GEAR`, keyed by `UniqueTable` id): All 48 are the user's own **pixellab** pieces (the six starters of 2026-09-28 from `STARTER_PROMPTS` in `pixellab_prompts.py`; no glow round a unique's fire, which would smudge its black outline in the log) (`PIXELLAB`, `Assets/Potential/Unique/<id>.png`), kept in the colours pixellab drew them (no saturation ceiling since 2026-09-30, the user's call) and whose own outline is repainted in ink where it stands (`_outlined(own_edge=True)`, since a ring added outside would not fit 32); what they replaced is still written to `Assets/Gear/Unique/Old/` for the settings' dev tick: RPG pack pieces (`UNIQUE_OLD`, some recoloured **by part** with `_shift`: a band of hues moved, never the whole sprite; an optional third element gives the greys a hue, which is how the iron sword became glass) and the generator's drawings (`UNIQUE_OLD_DRAWN`, `gear.UNIQUES`).
Written while `UNIQUE_EXPORT` is on (it is); `UniqueTable.icon` falls back to the base piece while a file is missing
- Source: pixellab
- Output: `Assets/Gear/Unique/<id>.png` (32x32)
- Preview in `tools/qa/`: `ui_kit_uniques.png` (each in its gold ring, and blacked out as the log draws a missing one)

Orb icons (`ORBS`): the six orbs are the sheet's stones (the six super orbs were its crystals until they went, 2026-10-30)
- Source: `OreAndGem/OreGemSpritesheet.png`, 10x5 on a 32 px pitch
- Output: `Assets/Orbs/`
- Preview in `tools/qa/`: `ui_kit_orbs.png`

Button marks (`ICONS` cut: chest, star, the trophy the leaderboard's medals are made of, the elite nameplate's skull;
`ICONS_DRAWN` drawn as letter rows: the bag's Auto (a chest struck through), the character page's pencil (brown, in `BARE`), flag, sack, scroll, the town tabs' sword, gem and anvil, and the bag's back arrow, bin, sell-all coins, Auto funnel, the comparison's swap and its two carets, the settings' cog, the fortuneteller tab's crystal ball (`crystal`), the verdict's crossed swords (`kills`), the collection log's tome (`book`), the collection log's info mark, the boss nameplate's crown, the leaderboard's podium, the skill tree's nodes (`tree`), the achievements' rosette (`rosette`), the credits' LinkedIn "in" in its own blue; and `SLOT_MARKS`, silhouettes shaded by `_edged`: the bag's filter tabs, `ui_icon_slot_<slot>` and `_all`) The marks in `BARE` come a second time in the pack's own brown (`_brown`) to stand bare on the cream, and those in `GREEN_TABS` a third time in its green (`_green`, `GREEN_KEY`, measured off the pack's own two colourways of its craft tabs) for the open tab and the funnel while Auto is on.
The trophy comes three more times in metal ramps (`MEDALS`: `ui_icon_trophy_gold` / `_silver` / `_bronze`, its browns in `TROPHY_RAMP`), the leaderboard's top three
- Source: `Icons.png`
- Output: `Assets/UI/ui_icon_*.png`
- Preview in `tools/qa/`: `ui_kit_icons.png`, `ui_kit_bare.png`

The frame's wobbles (`NOTCHES`, `notches()`): eight patches cut whole off the composed Inventory panel's left, right and bottom edges and its bar's top, for `UITheme.notched` to lay along a cream panel's edges (`notch_places` here is the same arithmetic, `NOTCH_*`)
- Source: `Inventory.png`
- Output: `Assets/UI/ui_notch_*.png`
- Preview in `tools/qa/`: `ui_kit_notches.png` (a headed body bare beside one wobbled)

The item card's keys and the corner's hotkey letters (`KEYS`, `LETTERS`, `keys()`: Shift, Ctrl, Alt off the keyboard pack's extras sheet, and C G H I J K L O P Y off its letters sheet -- an 8 x 14 grid of 16 px keys, the top seven rows unpressed -- a 4 x 8 grid of 32 x 16 cells whose top half is the unpressed keys), cut at their own size and put into ENDESGA 64 like the rest -- they stand on cream beside body text, not on a button
- Source: `Keyboard/Keyboard Extras.png`, `Keyboard Letters and Symbols.png`
- Output: `Assets/UI/ui_key_<key>.png`
- Preview in `tools/qa/`: `ui_kit_keys.png` (on cream and on wood, 1x and 3x)

The capstones' badges (`SKILLS`, capstone id -> its node's base: the base's node stone, its face sunk flat (`_sunk`), the pixellab symbol recoloured from the stone's dark to the base's pale ENDESGA 64 tint (`_capstone_ink`) and centred on it, 32 px; since 2026-12-16, a grey `SKILL_FRAME` tinted by `SKILL_TINTS` until then) (the tree's root is `skill_stones.py`'s since 2026-10-09)
- Source: `Skills/` (the symbols), `Stones/` (the stones)
- Output: `Assets/Skills/<capstone id>.png`
- Preview in `tools/qa/`: `ui_kit_skills.png`

The fortuneteller's eight spells (`FORTUNE`, the way out's cracked orb included): the user's pixellab symbols (`FORTUNE_SYMBOLS`, `Fortune/<reading>.png`) on the skills' frame in its purple "teller" tint (`SKILL_TINTS`), 32 px; a reading not listed falls back to the pack's purple 16 px icon.
Hunt and Dissolve (2026-12-09) are drawn, not pixellab: `tools/fortune_marks.py` draws each on a 32 px canvas in the badge's own pixels, so `_badge` lays it down unmoved (the user picked Dissolve's orb 2 px below centre), in her crown's colours; `main` writes them with Hunt's bare symbol again as `hunt_mark.png`, the map pointer's picture. The user picked both from mockups: `tools/qa/fortune_new_spell_options.png` (Hunt "3, Skull in sights") and `fortune_orb_options_2..4.png` (Dissolve, "J11 smaller, 2 px down")
- Source: `Ability Icons/`
- Output: `Assets/Fortune/<reading>.png`
- Preview in `tools/qa/`: `ui_town_fortune.png` (the page itself)

Character panel frame (health and mana troughs painted into one band), xp bar, portrait, xp gem (`CHAR_*`, `XP_GEM`); the level's badge (`CHAR_BADGE`, the frame's own three colours) and the damage line's hand and sword-with-clock (`CHAR_HAND`, `CHAR_SWORD`, `CHAR_CLOCK`, `char_marks`: shaded by `_edged`, the corner marks' rule, and creamed by `BONE_RAMP`), drawn here
- Source: `2D Pixel UI/PNG/character_panel`
- Output: `Assets/UI/ui_char_*.png`
- Preview in `tools/qa/`: `ui_kit_character.png`

Two things are generated rather than cut, because no pack draws them: the nameplate's health bar (`AI-sprites-generator/hpbar.py`, `build_hpbar.py`), and the gear icons the pixellab pieces replaced (`AI-sprites-generator/gearlib.py`, `gear.py`), which `ui_kit.py` imports and writes itself to `Assets/Gear/Old/` and `Assets/Gear/Unique/Old/`.

#### item_frames.py
Item frames (`tools/item_frames.py`, **drawn, not cut**, the user's design 2026-10-04: a two-pixel ring lit top-left with rounded corners, a cap on each top corner growing with rarity (`CAPS`), and on a unique the elite's cap and a crest growing with rank (`CRESTS`, 0 a starter); letter rows, each cap and crest mirrored).
No arguments writes the preview only; `--export` writes the sprites. **Every frame is 40 wide and `HEAD` (4) taller than the square**, the square's top at row 4: nothing may stand past the sides, which a scroll as wide as the grid clips
- Source: `RAMPS`, every colour ENDESGA 64's, still put through `hexlib.to_e64`
- Output: `Assets/UI/item_frame_<rarity>.png` (uncommon, rare, elite) and `item_frame_unique_<rank>.png` (0-4)
- Preview in `tools/qa/`: `item_frames.png` (every frame on a square, on the cream and on the doll's wood, at 4x)

#### pixellab_prompts.py
Pixellab prompts for the item bases (`tools/pixellab_prompts.py`, **text, not sprites**: `ITEMS` by kind and tier, the tier palettes and `Look:` lines, the `Shape:` lines)
- Source: the user's colour charts; colours measured off the pieces that came back
- Output: `tools/qa/pixellab_item_prompts.md` (every prompt, ready to paste)

#### boss_tracks.py
`tools/boss_tracks.py` draws the footprints leading in to each boss's lair (2026-10-29; the user asked for them without a look to confirm). One sheet a boss in `Assets/Map/Tracks/`, `CELL` (16) px a print, twelve across: the six hex directions on screen (k * 60 degrees, 0 east, y down) each as a left foot then a right, matched by `MapBuilder.TRACK_CELL` and its heading. Each boss's print is a few shapes in the walk's own frame (`u` forward, `v` right), supersampled and kept where over half a pixel is inside, then grown by `GROW`; one dark imprint (ENDESGA 64 darks) with a white lip under it, the golem's dusted with frost. The shapes: a sabaton (Huge Knight), a paw (Cerberus), a cloven hoof (Minotaur), a bare giant's foot (Cyclops), three talons and a spur (Dragon), a square stone foot (Frozen Golem). The map's rules held: no ink outline, two tones. No arguments writes `tools/qa/boss_tracks.png` (each sheet, and a short trail of each on its ground); `--export` writes the sheets.

#### frozen_golem.py
`tools/frozen_golem.py` turns the Stone Golem pack's outlined sheets into the Frozen Golem (2026-10-29). The user was shown three recolours: A "rimed" (dark blue-grey stone; read as a blue golem, the bands sank into the dark), B "encased" (all cyan ice; read as a golem made of ice, the rock lost) and C "icebound", which they took: the stone lightened and frost-lit, the bands and cloth bright ice, eyes ice-lit, the swing's arc in ice, two rows of snow and one of frost under every outline that faces the sky, and an icicle (3 to 6 px, its own outline) at every third spot where the outline hangs over open air above `FEET`. Every target colour is ENDESGA 64's. Only colours change and only empty pixels gain icicles, so the roster keeps the Stone Golem's `frame` and `bounds`. Ice crystals or a frozen block round the feet would need hand-drawn frames: a recolour cannot add shapes that move with him.

#### cave_dungeon.py
`tools/cave_dungeon.py` cuts the dungeon's art, all of it Admurin's: the eight creatures of `Enemy_Galore_I` (each animation a grid of 64 px cells, laid out as the one row `EnemyRoster` wants, empty trailing cells dropped), Gollux from `Assets/Bosses/` (already strips, but every one except his idle leaves an empty 128 px cell either side of him: only the painted cells are kept), every creature frame given the hero's outline (`INK`, one pixel outside, `outlined`; it stops at a cell's edge where the art reaches it) and the cave parallax's seven layers, 1 (nearest) to 7, copied whole -- **not the pack's `0.png`, which is a preview of all seven put together** and hid the rest when it was drawn as a layer.
No arguments writes `tools/qa/cave_dungeon.png` (a common, an elite and the boss in the cave at the fight's proportions, behind the nearest rock as the fight draws them; `GROUND` is `CombatScene.CAVE_GROUND`) and prints each creature's `frame` and `bounds` for the roster;
`--export` writes `Assets/Enemies/<name>/<animation>.png` and `Assets/Area/cave/<n>.png`.

#### pips.py
`tools/pips.py` **draws** the pips (the user's design, 2026-10-03, from their sketch): `SHAPES` as letter rows -- the round pip off a shaded mask (`shaded`), the user's skull for an elite, the skull under a gold crown with the Scowl's brow for a boss -- in `RAMPS` (common brown, bone, the crown's gold, and `spent`: dark greys one step above the ink, so a dead skull keeps its face), every sprite `WIDTH` (9) across and the round one centred in it, `MORE`, the caret in the rabble's brown that stands last in a bar longer than ten (`bar` previews `KillPips`' window), and `GIFT`, the box under a red bow a board's row ends in (`board_row`).
No arguments writes `tools/qa/pips.png` (the fight's bar put into three combat screenshots and a board's heading into `ui_town_board.png`, so the screenshot scripts must have run) and `pips_sheet.png`;
`--export` writes the six `Assets/UI/ui_pip_<tier>[_spent].png`, `ui_pip_more.png`, `ui_pip_reward[_spent].png` and `ui_pip_new.png` (the round pip in `red`, a corner button's "something new"). Every colour is an ENDESGA 64 hex already. It replaced the capsule `ui_kit.py` cut from "Pixel UI pack 3" (see `DESIGN.md`).

#### skill_stones.py
`tools/skill_stones.py` carves Roman numerals I to IX into the user's three pixellab skill-node stones (`Assets/Potential/Stones/<str|dex|int>.png`, 2026-10-08), the user's approved look: `LETTERS` as letter rows cut like an inscription -- heavy and hairline strokes in V and X, flared serifs, three different I's (`ROMAN` says which goes where; a stroke stepped sideways read as a Z, so every stroke stays straight) -- a groove deepest on its top-left wall and a broken lit lip below and right, all three shades taken from the whole stone's lightness (`DEEP`, `DARK`, `LIGHT`), since the green face alone is too flat to carve with.
It also draws the skill tree's nodes (the user's, 2026-10-09, mock A of `tools/qa/skill_nodes_m1.png`): `small` puts each stone, numeral-less, at `SMALL` 16 px -- a box filter's average snapped back onto the stone's own colours, its outer ring the darkest, so the outline stays one pixel -- and the user's fourth, grey stone (`Assets/Potential/Stones/base.png`, `BASE`) is the root, whole, and an empty slot, small.
**Peaks for connectors (the user's, 2026-12-09):** `peaks` hangs one short peak (`PEAK`, the stone's outline round its light, middle and dark, lit from the left as the stone is) under the stone for each connector at `PEAK_SPOTS` -- the bottom, then the lower curve either side, a side one leaning outward a pixel every two rows -- on a `TALL` (36) canvas; a leaf's is the plain stone on the same canvas, so every bag stone centres alike. The user picked "lit, splayed" (first built dark, "short, splayed", by my misreading) off two mock sheets: turned down were dots on the square's corner, gold studs and notches in the rim, and dark, slim, nub and long-fang peaks.
No arguments writes `tools/qa/skill_stones.png` (the carved stones, then rows with one to three peaks a side; under the stone until 2026-12-11, the user's ask) and `skill_nodes.png` (6x); `--export` writes `Assets/Skills/Stones/<attr>_<tier>_<connectors>.png` (the bag's), `<attr>_small.png` and `base_small.png` (the tree's) and `Assets/Skills/root.png`. At 16 px the capstones' badges are mush, so they are not drawn small.

#### runes.py
`tools/runes.py` draws the six rune icons in code (2026-12-04), after the user's pixellab tries did not come out and they asked for them to be drawn here, off a reference photo of tumbled labradorite rune stones with gold-cut glyphs. Each is 16 px, the size the orb tray shows it (`RuneTable.ICON_SIDE`), so nothing is lost to a downscale: a squarish-ellipse stone (`inside`) in five grey-greens lit from the top left, an ink edge, a three-pixel gloss on the upper-left shoulder, four dark flecks and a 2x2 patch of blue sheen placed by a seed, and a glyph of at most 7 by 7 (`GLYPHS`), centred and cut in gold with the stone's darkest shade down and right of each stroke. The first glyphs were Elder Futhark letters picked by their meaning (Eihwaz, Hagalaz, Thurisaz, Isa, Tiwaz down and up); the user found they did not match what the runes do (2026-12-09), and from a sheet of five pictograms a rune picked: arrows up and down for Shifting (the tiers move), a swap for Upheaval, a plus with a spark for Unrest (a new modifier), a cross for Stillness, a skull under a chevron for Depth (the enemies a level up; Tiwaz turned down had said the opposite) and a sun for Ascent. Turned down on that sheet: a die, tier bars, a shuffle, a cycle, a crack, a bolt, plain and ringed plus and minus, +1, chevrons, steps, a crown, a gem. The user saw two rows, gold glyphs and glyphs in each rune's `glow`, and approved the set; gold was taken, my pick, as nearest the photo and set apart from the orbs, which are all colour. The rune's `glow` is still its loot beam's colour. The PixelLab prompts for a hexagonal tablet and tinted glyphs, never made, were taken out of `pixellab_prompts.py`.
No arguments writes `tools/qa/runes.png` (8x, 1x, 2x); `--export` writes `Assets/Runes/<rune name>.png`.

#### npc_portraits.py
`tools/npc_portraits.py` cuts the dialogue portraits out of `2D enemies/NPC Pack 2D Pixel Art/Sprites/`: `PORTRAITS` is speaker -> (sheet, frame width, crop), one crop for every frame of the idle since the speaker stands still, written as one strip of frames stacked top to bottom to `Assets/NPC/<speaker>.png` for `DialogueBox`; every crop is `HEIGHT` (52, `DialogueBox.PORTRAIT_HEIGHT`) tall and as wide as the speaker needs.
The fortuneteller (the pack's enchanter) and `player`, the kobold's own `Assets/Player/idle.png` (the user picked the 52 px crop, head to the curl of his tail, over a tighter one), and `blacksmith`, 68 wide to keep his anvil (the user's ask), cut at the anvil's top so he is no taller than the rest; the pack's alchemist is there for more.

#### characters.py
`tools/characters.py` cuts the 31 other heroes out of the CraftPix packs under `Assets/Potential/Other player characters/` (eleven packs; the werewolf and mega-boss folders are there twice, and a second samurai pack holds no idle). `CHARACTERS` is a row a hero: its id (**what a save holds, never renamed**: the pack's own folder name, so the shown name beside it can change freely), the folder, and which file is its idle, its walk (the pack's run where it draws one) and its attack -- one of four frames or more with no body across a cell's edge.
A pack draws an animation as one row of square cells (128 px; 72 for the three cave bosses, which face left and are mirrored; 256 for the mega boss), the body anywhere in them and now and then over an edge (`Samurai/Idle.png`, by 2 px). `frames_of` splits a strip at the clear column nearest each cell's edge, each frame `MARGIN` wider than its cell so what reached over an edge keeps its place, and stops the tool if the cut lost or doubled a pixel.
**Registering the frames (2026-12-10, the user's report of the Green Orc jumping left and right):** the packs do not hold a body still in its cell. The orcs' and tengus' idles draw one frame 4 px aside, and many a walk or attack starts a stride off the idle (the Green Orc's attack 15 px, the Samurai's walk 15 and attack 22), so played in place the hero jumped each loop and at each change of animation. `registered` moves every idle frame onto the first, and each walk and attack whole so its first frame overlaps the idle's first most (`best_shift`: alpha overlap, x only, within `REACH`). Inside a walk or an attack nothing is moved: that motion is the animation's own (a lunge, a lean back), and frame-by-frame overlap misjudged a wing's flap (the Vampire Bat's walk, 12 px) and a gallop. Matching on the legs alone was tried for the strips and turned down: it agrees on every attack but walks a run's legs off the torso (the orcs by 11 px). A row's `shift` ({"walk": dx}) sets a strip's move by hand if overlap ever misjudges one; none does yet. The idle's first frame never moves, so the user's `feet` marks hold.
`hero` crops all three animations to the one box they fill (so nothing jumps as the animation changes) with a clear pixel round it (`GUTTER`: no neighbour bleeds in at the map token's fractional scale, and a cell's edge is always a clear column for `test_characters`).
**The standing box** is what the idle draws, less what is held over the body: the first row with `THICK` solid pixels in a run is body, and what stands `POLE` or more over it (a spear, a bow, a staff, the Hell Knight's thin flame tips) is left out of the height. A row's `top` says the row by hand where a banner is as thick as a body (the Samurai Commander, two spearmen); `foot` is the ground's row under one that floats (the Evil Eye). A box that is not simply the idle's is printed as the row's `stand`.
**The user's rulings on the first mock-up (2026-10-11):** every hero's `feet` are the centre-bottom anchor the user marked on the cards (orange dots, read off `center_1.png` and `center_2.png` in the project folder and turned into a column of the pack's cell: the packs draw their feet at about the cell's middle, which is where the marks cluster); a token stands by them on its tile over a real shadow (the first cards drew none, and the bush on the grass tile read as a wrong one: the cards now use plain sand); **the corner's face and the map's badge show the same face** -- `close_up` cuts both round one point (`head_of`'s guess, moved by a row's `head` and `face`) at one `zoom`, the badge 34 px across where the face is 22, so it only shows more round it; a face drawn back (`zoom` over 1: the skeletons, the werewolves, the knights and the rest the user named) is shrunk by `shrunk`, a box filter's average snapped back onto the art's own colours as `skill_stones.small` does; the dialogue portrait is moved apart from them (`portrait`).
The portrait is the idle's frames as 52 px windows stacked for `DialogueBox`; the face is the close-up on `ui_kit.CHAR_DISC` inside the frame's circle (`ui_kit.character()`'s own mask). The kobold is drawn beside the others from his own files for scale, and the tool asserts it measures him as the game does (standing box 27, 29, 51, 62).
No arguments writes `tools/qa/characters_fight.png` (everyone beside the kobold on a forest backdrop at the fight's snap, over the shadow the fight would lay), `characters_cards_<n>.png` (the map token on a tile at zoom 3, the portrait, the face, the badge) and `characters_strips_<n>.png` (every strip as cut), and prints the rows for `Characters.ROSTER`; `--export` writes `Assets/Characters/<id>/` and the kobold's `badge.png`, the one file of his the tool writes.

#### seeing_stone.py
`tools/seeing_stone.py` draws the Seeing Stone -- **unused since 2026-10-03**, when `CaveSense` replaced the stone, and nothing loads its files -- a stand-in until the user's pixellab stone: the orb on its stand and, apart, the light inside it (white, stepped alpha) that `main_scene` tints by `FortuneTeller.warmth`, so five temperatures are one sprite and a tint.
`--export` writes `Assets/UI/seeing_stone.png`, `seeing_stone_glow.png` and her badge `Assets/Fortune/stone.png` (the stone lit warm on `ui_kit`'s skill frame in the "teller" purple, so her hover glow rims it like her other spells instead of filling a clear square).

#### sound_levels.py
`tools/sound_levels.py` first cuts the game's sound effects out of the user's picks in `Sounds/Selected/` into `Sounds/Sfx/` (`CUTS`: out path -> pick, start, end, read off each pick's waveform -- from its onset, not the silence before it, several takes in one file split into `_1`, `_2`...;
`LOOPS`: the beam's hum as ten whole pulses with its start crossfaded into what follows its end, looped by its `.import`), Vorbis at quality 8 (at 5 a quiet, noisy pick drifted past the tolerance on every re-level); a cut is rendered from its pick at its level in one encode (`make`: each try's gain is the last's plus however far it measured off, so a spiky clink reaches its level by having its peak limited -- raising a file in place stopped at its peak, and the drops stayed quiet), and again whenever it is off its level; a cut whose window changed has to be deleted.
A cut may carry a filter run first: the jewel drop's gate, without which its level raised the pick's hiss to 11 dB under the clink.
Then it sets the mix: no `AudioStreamPlayer` in the game sets a volume (a beam's hum fades in and out, ending at the file's level), so each file's own level is how loud it is beside the others (the whole SFX bus then sits `Settings.SFX_DB` under them), and `LEVELS` (path -> target) is where it is tuned.
Music by integrated LUFS (-25, down from -20 at the user's ask, 2026-10-02), everything else by its loudest 400 ms (swing -18, punch and death -16, coins -19, footsteps -22, clicks and page flip -23; the drops -14 and a unique's -10, raised, and a coin -25 and an experience pip -27, lowered, the same day).
It rewrites the files in place, same codec, rate and bitrate; a file within 0.5 dB is left alone, and a spike already at the -1 dBTP ceiling is not raised again (click1 and footstep05 stop short of theirs). A sound added to the game gets a line in `LEVELS`.
Needs ffmpeg on the path; skips a file another program holds open.

#### pixel_flatten.py
`tools/pixel_flatten.py` is the other tool here that touches enemies: it flattens an AI-generated creature's frames to the bought packs' look (one median-cut palette across every frame, lightness stretched to the packs' range, despeckled). Preview only into `tools/qa/pixel_flatten.png`;
`--export` overwrites the sprites.

#### repix.py
`tools/repix.py` cleans one AI-generated "pixel art" picture (ChatGPT and the like) into true pixel art: an even grid,
the picture's own flat colours, lone pixels gone, and the hero's black outline turned into the fighters' ink. It writes
only into `build/repix/`, never `Assets/`. The method and what was turned down: "Cleaning AI pixel art (2026-12-16)".

#### build_search.gd
The user's ask (2026-12-09): find overpowered combinations. It surveys random builds (the lift table and
`swing.csv`), then breeds each metric's best with a genetic search in place of the hill climb it had first, so a
great weapon from one build can meet a great tree from another. Its choices:
- **The points are a gene** (path -> points), not a seed for spending them at random: a seed spends somewhere else
  on another tree, so a child inherited no allocation. The root holds whatever the nodes leave, and `_hero` writes
  back what it could spend, so a mutation moves points the build holds.
- **Crossover grafts a whole subtree** of one parent at a slot the other has: every path in it stays one its parent's
  connector opens. Swapping only the root's branches would do nothing while the root has one.
- **Tournament, not a wheel weighted by score:** one random build was 3,406x the median (L100 D36), and would take
  every ticket.
- **Bred builds never go into `swing.csv`:** `build_weights.py`'s regression needs a random sample.
- **The weapon's damage alone** (the user's, 2026-12-14; idle and click from 2026-12-09, and gold, experience and
  finds an hour before that, whose farm run was nearly all of a run's time). Read off the armed fight with no dice,
  so a build scores the same every time. Elite, first-blow and after-click damage count half the time each
  (`CONDITION_SHARE`, off the user's "conditional damage is worth about half"), over every mix of the three: until
  then a line of theirs read as worth nothing. A click line does read as nothing now; it takes its swing twin's
  numbers. `builds.csv` is the old store, idle and click.
- **300 generations by default:** at level 30 the best was still growing 100-fold past the first 30, and stopped
  near 250.
- **The swap table answers "what does wearing it do"** (the user's ask: the Abacus took their damage x3,333), which
  a weight cannot: a weight is a typical effect on the log, pulled to x1 where rare, and missed the Abacus's tail.
  Each unique goes in place of its slot's piece in the first `--swaps` random builds; the median, 90th percentile
  and best of after / before. Swapped into the bred builds it measured the piece it took off (each other amulet
  x0.00 beside a bred Abacus), so it is not.
- **The pairs went** (the user's, 2026-12-14), the lines' and the uniques': every two uniques in every build was a
  quarter to a third of a run. What they had found: attribute pairs round the Zealot's Brand (with the Brawler's
  Wraps or the Ogre's Knuckle x3.8 past the two apart, at rank IV).
- **A store is a level, a depth and a rank** (`L<level>_D<depth>_R<rank>`): a rank IV run beside a rank I one would
  mix two kinds of build into one regression. The folders from before were renamed `_R1`, every one a rank I run.

#### build_bench
`tools/build_bench.gd` and its launcher `tools/build_bench.py` (the user's ask, 2026-12-14): balancing the nodes'
numbers takes many rounds, and breeding builds for each would take hours a round. So the builds are bred once, at the
user's four breakpoints (`POINTS`), and every round scores the same ones.
- **A node's line is kept as a place in its band,** not only its number: move the band and the build moves with it.
  Gear keeps its numbers, being no part of what is balanced here.
- **A node is found along the way** (the user's, 2026-12-15; `build_search.gd`'s `_node`): its item level even from 1
  to the land's, its tier even up to that level's deepest. Until then every node was the land's own level and up to its
  deepest tier, and every tree reached the deepest slot the land allows: "not realistic".
- **Each build is bred alone,** on a land of its own, from three quarters of the uniques (`UNIQUE_CHOICE`; half until the user's 2026-12-15 rebreed) and half the weapon kinds (`CHOICE`): all
  sixteen builds bred at the old settings wore the Patchwork Satchel and the Meadowstriders. It stops after 10, 30 or
  60 generations in turn (`STOPS`), since players are not the best build there is.
- **A line is judged by a probe:** one more full node of the land's deepest tier holding that line alone at its average
  roll, over the same node bare. A line no build carries is judged too, and every line by the same points; the
  regression's weight mixes in how many points a line happened to hold and what it rolled.
- **The strength in brackets is the log of a line's worth over the middle line's:** multipliers add up as logs, so 2.0 is
  a line worth two of the middle one's nodes.
- **The bench goes stale:** its builds were bred for the numbers of their day. Breed a fresh one when a balance is
  thought done, and judge it again there.

### Rules in full

#### Keep a nine-slice's tiled rows and columns one colour
- **A nine-slice margin is only correct if what it leaves over is flat:** the centre and edge cells tile, so every tiled row and column must be one colour. `check()` re-reads each theme sprite and refuses to export one that is not. Icons and parts skip `check()`: they are drawn, never stretched.

(The longer form, and how the button margins were found: "Rules and gotchas", above.)

#### Put only theme sprites in `ui_sheet.png` / `ui_sheet.json`
- **Only theme sprites go in `ui_sheet.png` / `ui_sheet.json`.** Pips, gear, orbs, marks, skills, character parts, health-bar parts and the beam are loose files; `test_ui_theme` counts the sheet exactly.

#### Put `Assets/UI/` into ENDESGA 64
- **Everything written to `Assets/UI/` is in ENDESGA 64** (the user's call, 2026-09-30): `_e64` puts each sprite through `hexlib.to_e64` last, each colour to its nearest in OKLab and shades kept apart, with the pack's chrome pinned by hand in `UI_FIXED` (cream f6ca9f, slot e69c69, wood and brown face 8a4836, green face 33984b, red face c42430, outline 1c121c) -- keys, marks, pips and the character frame included, the hero's portrait not.
  `item_frames.py` and `build_hpbar.py` do the same. Gear, orb, skill and spell icons are not interface and keep their own colours. The red title bar and the body under it (`ui_bar_red`, `ui_panel_headed_red`, `ui_notch_bar_red_a`) are the green ones played through `GREEN_TO_RED` after the remap.

(The reason: "The interface in ENDESGA 64 (2026-09-30)", above.)

#### Swap the green button's palette for every face
- **Every button face is a palette swap of the pack's one green button** (brown, red, pale tan for a dead one -- grey until 2026-09-30), mapped by hue and saturation with each step's lightness kept -- except `ui_btn_light_go_*`, the green itself unrecoloured, cut for the cream surface only (`GO_SURFACES`).
  The pack's own brown square button is not cut: its gradient face cannot tile.

#### Cut the title bar off its panel
- **The title bar is cut off its panel,** because the pack fixes it at 13 px and Pixellari needs 16; `UITheme.titled_panel` stacks bar over body.

#### Recolour a mark by its surface
- **A mark on a brown face is recoloured through `BONE_RAMP`; one bare on the cream keeps the pack's brown (`_brown`), and an open tab is `_green`.** Marks that stand on theme art are cut at scale 1, and every one is centred on one `ICON_SIDE` square so the corner buttons come out the same size whatever they wear.
  A mark no pack draws is written into `ICONS_DRAWN` in `ICON_KEY`'s five shades (outline plus a dark-to-light ramp) and goes through the same recolour, so a drawn one cannot be told from a cut one.

#### Measure each `Icons.png` entry
- **`Icons.png` rows are not evenly spaced:** each entry's y and height are that icon's measured extent.

#### End every gear icon in one outline (`_outlined`)
- **Every gear icon ends in one outline (`_outlined`):** every opaque pixel that touches clear is ink -- the sprite's own darkest hue, lightness at most `OUTLINE_INK` (0.16) -- one pixel thick, standing where the pack's white border stood, or added round a piece that came without one.
  `base_gear()` refuses an icon with under `OUTLINE_FLOOR` (0.97) of its edge in ink, and `qa.py gear` counts the same over all of them.

#### Put every base and unique icon through `_paletted`
- **Every base and unique icon ends in the game's palette (`_paletted`, after the outline, before the checks):** each colour is lifted (`PALETTE_LIFT`, lightness to the power 0.8: the pieces sat too dark on the bag and the doll) and goes to its nearest `hexlib.PALETTE` colour in OKLab with lightness weighted `PALETTE_LIGHT_WEIGHT` over hue, so shading keeps its values; neighbours more than `PALETTE_KEEP_APART` apart in lightness are never merged; every edge pixel is the palette's `ink`; alpha is never touched, so no shape moves.
  The palette has no dark purple, so violet pieces come out maroon or navy -- append a ramp to `hexlib.PALETTE` (never insert) if that ever matters. A torch's glow is drawn after and stays apricot.

#### Allow no doubled art in a base
- **No doubled art in a base:** `_doubled` (every 2x2 block one colour) stops the build. It is what the Raven pack and `Icons.png` were turned down for.

#### Write `Assets/` last
- **`ui_kit.py` writes `Assets/` last:** `main` holds every write into `Assets/` (`writes`) until all that can refuse a sprite has run, so a refusal leaves the folders as they were; only the previews in `tools/qa/` are written as it goes.

#### Take `--help` and refuse an unknown argument
- **Every script here takes `--help`, and an argument it does not know is an error** (`argparse`, the module's docstring as the description): a typo must never start an export, a recording or a deploy. `tools/web.py` exports only; `--deploy` is what uploads and deploys. `release.py` asks before it starts.

#### Share `recording.py` between the recorders
- **The recorders (`trailer.py`, `reels.py`, `clip_video.py`) share `recording.py`:** `GODOT` (the environment's, else the 4.7.2 console build), `ready` (ffmpeg, Godot, the music and the clip's script asked for before anything is recorded) and `viewport` (the `override.cfg` a 360x640 recording leaves beside `project.godot`: made only if none is there, removed however the run ends, git-ignored;
  `tests/run_all.py` refuses to run while it exists).

#### Never read what the build writes
- **The build never reads what it writes.** Every source is under `Assets/Potential/` or drawn, so `python tools/ui_kit.py` twice leaves every file under `Assets/` byte for byte the same; a source read back out of `Assets/Gear` would be outlined again on each run.

#### Let no recolour pass `GREY_CEILING` (0.88)
- **No recolour may pass `GREY_CEILING` (0.88),** so a lifted recolour (glass, bleached bone) does not burn out to paper white.
  Both halves of `_shift` clamp to it, and the grey tuple's optional **third** number is a lightness multiplier -- without it an iron piece and a steel one come out the same value wherever a pack drew its metal colourless, which is most of the armour in them.

#### Centre orbs on an even offset
- **Orbs are centred on an even offset:** `OrbSlot` draws them at half size, and an odd offset loses a column.

#### Cut only the white colourway of the loot beam
- **Only the white colourway of the loot beam is cut:** `modulate` multiplies, so white times a rarity colour is exactly that colour.

#### Write a pixellab prompt in `tools/pixellab_prompts.py`
- **Writing a pixellab prompt for an icon:** read `DESIGN.md`'s *Pixellab prompts* section first, and write the prompt in `tools/pixellab_prompts.py` (the source of every base prompt; it writes `tools/qa/pixellab_item_prompts.md`).
  The short of it: never an item's name, a comparison, the word "outline", black, a body word in a helmet, or a colour word that names a thing ("bone white" drew bones; light grey and neutral grey are the charts' only light colours that name nothing); colour words only from the user's colour charts; one kind at a time from a piece the user picks, tied to its tier's measured colours; judge on the real doll; change one line between tries.

#### After cutting, run the Godot import
- **After cutting, run the Godot import** (`--headless --path . --editor --quit`) and commit the `.import` files.
