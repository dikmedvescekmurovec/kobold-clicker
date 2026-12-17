<!-- The long-form design notes for this folder: why things are the way they are. Not loaded automatically -- Scenes/Map/CLAUDE.md holds the short rules and points here. -->

## Map code (`Scenes/Map/`)
| File | Contents |
|---|---|
| `hex_grid.gd` (`HexGrid`) | Pointy-top offset grid with odd rows shifted right (same as the TileMapLayers). `Edge` enum (E, SE, SW, W, NW, NE) and `EDGES`, `neighbor`, `neighbors`, `opposite`, `distance`, `corners`, and the edge bitmask pair `edge_mask` / `mask_edges` that roads are described with |
| `sheet_meta.gd` (`SheetMeta`) | Reads `AI-sprites/spritesheet/hex_tileset.json` once per run and hands out its `meta` block, so nothing restates the rules the sprites were drawn to. `env_adjacency()` is the adjacency table, with each environment's self-entry stripped |
| `hex_tileset.gd` (`HexTileset`) | Builds the TileSet at runtime from `AI-sprites/spritesheet/hex_tileset.json` (56×64 tiles). `atlas_coords`, `road_name`, `blend_name`, `env_rank`, `can_border`, `opaque_mask` |
| `hex_map.tscn` / `hex_map.gd` (`HexMap`) | GroundLayer, one `Blend_<env>` layer per spreading environment (created in `_ready`), RoadLayer, Highlight. `set_ground` redraws the blends of the cell and its neighbors, reading the environment of cells that aren't drawn yet through the `hidden_env` Callable, so a tile looks the same however late it is charted. `get_tile_info` includes `blends` and `environments` (visible pixel share per environment). Owns the `fog` overlay and the `player` token. Signals `tile_hovered`, `tile_clicked`, and `dragged` (mouse movement while dragging, for the owner of the camera). A click selects a tile; a press that travels more than `DRAG_THRESHOLD` pans instead. `set_player_cell` moves the player token |
| `player_token.gd` (`PlayerToken`) | The player's character, an `AnimatedSprite2D` with an "idle" and a "run" animation from `Assets/Player`. The sheets' frames are wide (room for the attack swing), so one `BOUNDS` crop, the union over both sheets, cuts every frame down to the character; sharing it keeps the character still when the animation changes. Drawn at `SCALE` (half size). `walk(path)` runs it from tile to tile at `SECONDS_PER_TILE`, `advance(delta)` steps that on (tests drive it directly), `finish_walk()` jumps to the end, and `arrived` fires on the last tile. Kicks up dust every `DUST_EVERY` while walking, from `_process` so tests driving `advance` make none. `HexMap` creates it in code, after the highlight, so it draws on top |
| `fog_overlay.gd` (`FogOverlay`) | The translucent grey hex drawn over every tile that is seen but not charted. A removed cell lifts over `LIFT_TIME` (`_lifting`, drawn only -- `has_cell` is false at once). `HexMap` creates it in code, between the roads and the outlines |
| `ambient.gd` (`Ambient`) | Weather and time of day over the map, added under `HexMap` by the main scene so it hides with it during a fight. One sparse world-space `CPUParticles2D` following the camera, retuned per environment from `WEATHER` on arrival (`set_env`) -- kept to a handful of particles on purpose -- and a `CanvasModulate` cycling to `NIGHT` over `DAY_LENGTH` -- it tints only the map's canvas, never a `CanvasLayer` |
| `hex_highlight.gd` | Hover and selection outlines: a bright band with a dark ink border, readable on every terrain |
| `environment_generator.gd` (`EnvironmentGenerator`) | Random-frontier growth under `allowed()`, the sheet's `env_adjacency`: prefers neighbors, boosts regions under `MIN_REGION_SIZE`, damps regions over `MAX_REGION_SIZE`, then merges small regions, every pick and merge leaning towards the environments the new land has least of (see **Even environments**). `extend()` grows an existing map into new cells without touching the old ones (they are frozen against merging), which is how the map enlarges. Tunables are at the top |
| `town_world.gd` (`TownWorld`) | 256×256 world of towns (small 1%, medium 0.5%, fortress 0.1%, never on neighboring spots). Each town links to its 1/2/4 nearest towns (small/medium/fortress) within 20 steps, in both directions. `to_dict`/`from_dict` are the map save's copy of the whole world -- towns as flat `[x, y, tier]` against a legend of tier **names**, links once per pair with the lower spot first, and `_buckets` rebuilt rather than stored. It is written down rather than regenerated because "a pure function of its seed" is a property of this code today and not a promise to the player |
| `road_network.gd` (`RoadNetwork`) | Routes roads along the town links with A*, using only shapes the sprites have (straight, 120° curve, 3/4/6-way). Roads stop at town edges and never cross a town tile. Terrain-independent, so a world always gives the same roads. `extend()` adds the links a window brings into reach, routing each inside its own box (around its two towns), so a road never moves once laid — growing the map only ever adds edges, sometimes turning a drawn road into a junction |
| `map_builder.gd` (`MapBuilder`) | Generates the map (the hexagon of `land_radius` round cell (0, 0), which the camera centers on screen, its ice wall and `WASTE_DEPTH` rings of wasteland -- see **The ice wall** below) and draws it as the player uncovers it. `rect` is what the map has generated: it grows only when the wall falls (`_break_wall` -> `_cover`), generating the new land, its tiles and the roads it brings into reach, and redrawing the blends and roads of drawn tiles the new land touches. Everything already generated stays exactly as it is. Every cell is in one `State`: `HIDDEN` (the fog of war, nothing drawn), `UNCHARTED` (drawn under the grey fog, can't be walked to) or `CHARTED`. `create()` generates everything and draws `start_cells()`: the charted center, where the player starts, ringed by six uncharted tiles. `chart(cell, sight := 1)` takes the grey off a tile next to any charted one (`can_chart`; `chart_from` is the charted neighbour the player is fewest steps from), draws the land within `sight` steps of it as uncharted, and -- unless they already stand on it, having walked onto it to fight for it (`walk_onto`) -- sends the player walking onto it. One ring is what a player carrying nothing sees; a torch is the only thing that widens it, and it is read once, by the caller, at the moment the tile is taken — so what a tile showed when it was charted is what it showed, whatever is worn afterwards. Both it and `scour` go through `_reveal_around`, there being one answer to "take the fog off everything within n steps that the map has generated and the player has not seen". `name_of(cell)` is what the tile is called: `_show` names it the first time the player lays eyes on it -- uncharted land is land they can see, so seeing it is the encounter -- and the name is kept in `_names` and written into the save. It is stored rather than worked out again even though `TileNames.generate` is a pure function of the seed and the cell, for the reason the town world is written down: a place somebody has fought over must not be renamed by a later build widening a word list. `level_of(cell)` is the tile's level, in even bands of `LEVEL_TILES` rings (level `n` starts at `first_step(n)`; see **Walls on level edges**) -- what the side panel shows and the ceiling on what can drop there. `area_variant(cell)` says which battle backdrop the tile fights on -- its town tier if it has one, else `road` where a road runs, else `plain`. `can_farm(cell)` is any charted tile that is not a settlement, with no walk under way -- farming asks nothing about where the player stands, because a run is a thing you choose to do rather than a step you take; and a town is fought for once and then visited, never farmed or camped on, or its counters would stand beside an endless hunt. `move_to(cell)` sends the player walking to a charted tile over `route_to(cell)`, a shortest path of charted tiles (`can_move_to` refuses anything else, and anything at all while `walking`); arriving emits `arrived(cell)` and charts nothing by itself. `reveal_all()` charts the lot. `origin` is the world spot at cell (0, 0): generated environments, plus that environment's town sprite where the world has a town. Before drawing, it clears any town within `START_TOWN_DISTANCE` (5) of the center and guarantees a small town exactly that far out, which a road links to cell (0, 0); that town's world spot is `start_town`. `_spot(cell)` is the crossing from map cells to world spots. `to_save()` and `restore()` are the map save's two ends: `restore` is the mirror of `create` and shorter than it, because the saved town world already has the clearing and the start town in it and the start road is among the saved roads, so it generates nothing and touches no town. It draws through `_draw_saved`, which lays every ground and road down first and refreshes each cell's blends once, rather than through `_show` -- `set_ground` refreshes a cell **and its six neighbours**, which is seven times the work when a whole map arrives at once |
| `tile_names.gd` (`TileNames`) | What a tile is called: a made-up proper word (a head syllable and a tail one, five hundred pairs) and a feature word taken from the environment, or from the settlement's tier where there is one -- "Bralmere Keep" says more about a fortress than "Bralmere Meadow" does. `generate` is a pure function of the map seed and the cell, under its own `"name"` tag, so what a place is called has nothing to do with which sprite it is drawn with or which backdrop it fights on. It names neither `MapBuilder` nor `TownWorld` -- the caller passes the environment and the tier's name -- so it is a table and a dice roll and nothing else |
| `map_save.gd` (`MapSave`) | The explored map at `user://map.json`: the seeds, the origin, the window, the whole town world, the land, the roads, the names of the tiles the player has seen, and what they have uncovered and where they stand. Version 2 added the names, written out as a plain `"x,y"` object rather than as rows against a legend -- a name is a whole word per cell and only the cells that have been looked at have one, so there is nothing for the alphabet to index; a version 1 save simply has none and its tiles are named again as they are asked about. `_tiles` and the fog are left out, being derived. The environments and the states are **one string per map row, one character per cell**, each indexing a legend written beside it -- which keeps the save small, keeps enum positions off the disk, and makes the env rows read as a picture of the map. `fingerprint(tileset)` is the SHA-256 of the three spritesheet tables a saved map is *read through* (`env_adjacency`, `blend_priority`, `legal_road_masks`) and nothing else, so a rebuilt sheet that only adds a variant costs nobody their map. `load_from` returns **two different nulls**: an empty `problem` is a first run, and a reason in it is a refusal. Never names `MapBuilder` -- that is the cycle Godot's checker bites on, so the states are raw ints here and `STATE_NAMES` is the legend |

**The ice wall.** The land is a hexagon of radius 10 round cell (0, 0), and ring 11 is a wall of ice the player has to fight through: one body (`Encounter.for_wall`), far tougher than anything its ring would field, so it is a wall in both senses -- the edge of the map and the edge of what the player can do yet. Beating any one tile of it brings the **whole ring** down: the land reaches 20, and a new wall stands at 21 (then 31, ...). One gate per tier, like a stage boss, rather than a gap through one tile, because a hole would leave the rest of the ring as scenery and make the next stretch a corridor. Past the wall is a frozen wasteland: the player can see it (sight, torches and scours reveal it like any land), but it is snow with nothing under it, so the land beyond cannot be read, farmed, posted as a bounty or hold a chest before it is earned. The land out there is generated all the same (`WASTE_DEPTH` rings), for two reasons: the wall's own tiles blend against what is really beyond, so nothing on screen changes when it thaws, and sight cannot outrun generated land. The wall replaced edge-growth (`expand_if_needed`, the 20x11 `START_RECT` growing by 10x5 near an edge): the map now grows only when the wall falls. Saves from before the wall (version 2 and older, no `land_radius`) are **migrated rather than refused**: the wall goes on the first ring, counted the way walls fall (11, 21, 31...), past the farthest tile the player has seen, so nothing they had found is iced over. The ice and the snow are generated art (`AI-sprites-generator/ice_wall.py`, 2026-09-25, see **The wall's art** below). The wall's body in the fight is its own still picture (`Assets/Enemies/The Wall`). **How hard it is** is `Encounter.WALL_HP` -- 33 now; the history follows. It was first set to 50: the first wall is meant to fall on the first day, but only after a lot of farming. At the 6 it shipped with it fell in about 350 kills and 13 minutes, in common gear, the moment the Power tree reached Giant Slayer -- the wall is a boss -- so it checked a level and no gear. `tests/balance_wall.gd` plays a fresh player out to it: at 50 about 2100 kills and 50 minutes of fighting at five clicks a second, as a ceiling (that player ignores Fortune, orbs, vendors, the smith and uniques). The dial is a cliff past that (60 is 7000 kills, 100 is 30000), because the Power tree is full at level 24 and drops top out at the farmed tile's level, leaving rarity as the only thing still growing. Turned down: a wall Giant Slayer does nothing to, which plays out exactly as twice the figure and costs a special case; and damage that stays on the wall between attempts, which would flatten the cliff but make it a check on time rather than power -- the thing to reach for if 50 plays as a brick. **Played, 50 felt twice too strong** (2026-09-19), so it is 33: about 850 kills and 25 minutes at five clicks a second, half the time. There is a cliff right behind it -- 34 is already 1600 kills and 36 minutes, 25 to 32 all sit near 550 -- so move it a point at a time and rerun the table. **Every wall fallen multiplies the next by `WALL_GROWTH`** -- first 10, now 2.8 (see the next paragraph): the second wall is meant to be near impossible without transcending (not built yet), and on the dial alone it was not -- the played-out player held ring 20 inside two hours and had it down to 5 clicks a second after 60000 kills, or about 5000 with a Berserker's Band, a home piece and the Glass Edge on, their damage summing to five times. At 10 that same stack still wants about 15 clicks a second after twenty hours, and a transcend need only be worth five to ten times the player to open it. Turned down: 30, which asks a first transcend for thirty times or the wall never falls.

**The land past a wall steps by ten, the wall by 2.2** (history since 2026-12-08: health comes off the walls, Combat DESIGN.md "Health off the walls") (2026-09-27, the user's ruling: "wall HP is good, but monster HP should grow 10x on the first tile after the wall is felled"). `Encounter.LAND_GROWTH` (10) is the bodies' step and `WALL_GROWTH` (2.2) is kept for the walls and for the size of a blow, so a body past a wall is tougher without hitting harder. Ring 12's common is 510 health where it was 112. Measured on the day: in the farmed rares the first ring past the wall wants 21 clicks a second on gear alone and 3.5 with the whole Power tree; played with the enemies striking and the whole tree, it is won at six clicks a second and lost without the set's defence up to ten. The wall stayed exactly as it was (44.6 clicks a second in farmed rares), so a felled wall now opens land that has to be grown into rather than walked across.

**Both wall dials came down with the weapons' damage step** (2026-09-27). `LootTable.LEVEL_FLAT`'s damage went from a whole point a level to 0.4, because the first weapon off an elite one-shot the first rings (`Scenes/Items/DESIGN.md`). That took about two fifths off a farmed set's damage at item level 5-6, so the dials were moved until `balance_wall.gd` read as before, not re-decided: `WALL_HP` 33 -> 28 (a fresh player at 5 clicks a second through the first wall in 994 kills and 26.5 minutes, against 1060 and 27.3; the sweep's cliff is still there, 30 is already 1200) and `WALL_GROWTH` 2.8 -> 2.2 (the first ring past the wall wants 3.2 clicks a second of the farmed rares, against 3.3, and the second wall asks the played-out player 22.8 / 15.6 / 9.8 clicks a second at 5k / 20k / 60k kills, against 22.0 / 15.8 / 10.4). So the second wall is about 335K now, a wall eleven and a half times the last; the "half a million" below is what it was when that paragraph was written.

**The second wall is half a million** (2026-09-20). Asked for after the first was played: `WALL_GROWTH` 10 put the wall on ring 21 at 1.79e6, and the played-out farmer still wanted 30 clicks a second at it after 400,000 kills -- a first transcend would have had to be worth six times the player. At **2.8** the second wall is 502,128 (the first untouched at 34,056, the third 7.4e6, each wall about fifteen times the last once the band's own `HP_GROWTH ^ 10` is counted), and that same farmer wants 6.9 -- so a transcend worth a few times the player opens it, which is the window `WALL_GROWTH` was always aimed at. `WALL_HP` did not move: the first wall is the day's gate that was tuned by playing it, and scaling the ladder there would have given that back. What 2.8 costs is the band a wall opens. The step is still what keeps it from dying to one click, but it is the gentler half now: a wall is crossed with about fourteen times what the new band's first ring asks rather than four, so the ring past a fallen wall wants 2.0 clicks a second in the farmed rares that broke the wall (it wanted 8+) and none at all with the whole Power tree. The band's own ten rings grow it back into a frontier; the wall, not the land behind it, is the check -- which is what `test_combat` pins now (`rate > 1.0` rather than `> 8.0`, and the cliff test reads the wall's own body against a band's walk, since a 2.8 step is smaller than the 4.4 a band walks).

**The land past a wall steps with it** (2026-09-20). Played, everything behind a fallen wall died to one click: the wall had been the only thing `WALL_GROWTH` touched. The numbers say why. A wall is `WALL_HP` over a boss body -- HUGE and BOSS, an `EnemyRoster.hp_modifier` of 24 -- so about 930 commons of the ring inside it, in one minute; clearing a tile on that ring is some twelve commons in thirty seconds. So felling a wall proves about **forty times** the damage a second the land inside it asks for, while a whole band of ten rings only grows by `HP_GROWTH ^ 10`, about five. The band a wall opened could never be a fight again, in that world or any world after a transcension. So `WALL_GROWTH` moved out of `Encounter.for_wall` and into `Encounter.base_hp`, where **every wall behind a cell multiplies its bodies**: `walls_inside(cell)` counts none of a wall's own ring, so the step lands on the first ring past a wall and every wall's health is exactly what it was (ring 11 34,056; ring 21 1.79e6 -- `for_wall` needs no growth term now, because its ring's bodies carry it). The shape that buys: a wall is crossed with roughly four times what the new band's first ring wants, the band's own curve eats that over ten rings, and the next wall is again the same forty-times check -- every band the same shape as the first, which is what makes one wall a tier gate rather than the last one. Measured with `tests/balance_wall.gd`: everything up to the first wall is untouched (33 is still 1076 kills and 30 minutes at five clicks a second, the cliff still right behind it at 35), and **the second wall asks exactly what it always asked**, which is the thing to check when this dial moves. The same seeded player walked all the way out wants 99 clicks a second after 5,000 kills where they wanted 253, 80 after 20,000 where they wanted 97, and 39 after 60,000 where they wanted 41 -- the far end unchanged and the early stops easier, because a band worth ten times as much pays its levels and its drops sooner. So a transcend worth five to ten times the player still opens it, the window this was always aimed at. What the step does cost is the clock: 2,092 minutes to 60,000 kills where it was 1,284, a 10x body taking longer to put down. (An earlier note here compared that 39 against a 15 recorded further up this paragraph; the 15 is a player with a Berserker's Band, a home piece and the Glass Edge stacked, not the played-out one, and the two are not the same measurement.)

**Gold and the drop ceiling deliberately do not step with it** (user, 2026-09-20). A body past a wall is ten times the health for the purse it always carried and the level it always dropped at, so the land past a wall is not where gold an hour is won -- a tile behind you pays better per minute, and the frontier is for taking ground. The alternative for the ceiling was a bump to `MapBuilder.level_of` per wall, and matching a tenfold jump in health would take twenty levels of `LootTable.LEVEL_GROWTH` a wall (level 5 to 25 to 45), which would undo the wall as a check on power and drag the smith's cap, vendor shelves, experience and every price along with it. Gear falling behind the walk is the design (`Scenes/CLAUDE.md`, "Monsters outgrow gear on purpose") and transcension is the answer to it.

**Even environments** (2026-10-03). The user asked whether a random map shows every environment equally; it did not. Over 150 first maps the land was 27% mountains, 21% dirt, 20% grass, 14% forest, 10% desert and 9% ice, and ice was missing from the first land of 28% of worlds and desert from 17% -- which keeps their uniques and bounties off the first circle. Nothing in the weights favoured anyone; the adjacency table did. Mountains could border all five others, desert and ice only two each, so wherever two environments that may not meet came near each other the cell between had to be mountains (or dirt or grass), and the merge of small regions handed them to the neighbour allowed next to everything. Tried in the generator alone and turned down: pulling the picks towards the rarest environment (mountains stuck at 19-20% however hard it pulled, because those seams are forced picks it cannot touch), counting only regions big enough to survive the merge (it broke regions into pockets the merge then folded back), and recolouring whole regions after growth (it could only recolour regions with few neighbours, so desert and ice went to the far corners of the generated square). With every pair allowed the generator came out even by itself; the user kept desert away from ice, which leaves those two short (13% and 15%), so `SHARE_PULL` closes the rest: each weight is scaled towards the environment with the fewest cells so far, and the merge prefers the least-used neighbour. The pull moves weight among the neighbours' environments and among the new ones but never from one group to the other, so it changes which environment a cell takes and not how often a region starts -- pulling every weight alike made regions a further 10% smaller. Now each environment covers 16-17% of the generated land and 15-18% of a first map (the rest is the handful of regions one map holds). Regions are about a fifth smaller than under the old table (42 cells against 53 on a first map), which is the table's doing: more borders are allowed, so more cells start one. The new borders needed no art, since a blend is drawn per environment, not per pair; the user approved them from `qa.py blends m_alladj`. Land already generated keeps its old mix; worlds made from now on, and the land a fallen wall uncovers, are even. The sheet's fingerprint changed with the table, so `MapSave.WIDENED_SHEETS` lets maps saved under the old one load.

**Towns are laid out ring by ring** (2026-09-22). `TownWorld.generate` used to roll every spot of the world against `TIER_CHANCES`, knowing nothing of where the map's origin was, so how many settlements a ring of land held was a Poisson draw: ring 0 (331 cells) got 5 give or take 2, one ring in a world had 2 and its neighbour 9, and a fortress -- the only smith -- stood inside the first wall in about one world in three. The user asked for the same average density in every ring and a fortress in each. So the world is laid out round the origin now: the spots of each ring (counted the way `MapBuilder.ring_of` counts, in `WALL_STEP`s from `START_LAND_RADIUS`) are shuffled by the seed and each tier takes `round(spots * chance)` of them, the fortress first and floored at one, never next to another town. `TIER_CHANCES` did not move -- the fortress is floored rather than made likelier, because a smith a band is what the deep map is built on (`Scenes/Town/DESIGN.md`) and three a band would make the walk to one nothing. "Independent of the rendered map" was true only nominally: one origin is ever used and it is saved with the world, so the world may as well know it. No town is generated within `KEEP_OUT` (`START_TOWN_DISTANCE`) of the origin, which is what keeps `create`'s clearing from taking ring 0's fortress away; the guaranteed start village is still added on top. Under the Ring of Walls the five-wide rings deliberately share one fortress per ten, since the land under the extra walls is the same land. A sliver of a ring in the world's corner holds its one fortress and little else, which the test lets pass.

**Treasure chests.** `MapBuilder.has_chest(cell)` is a per-cell roll (`CHEST_CHANCE`, open land only, `CHEST_MIN_DISTANCE` from the start) that holds until the tile is charted -- derived, not saved, since a won tile is charted. `_draw_chest` puts a sprite (`CHEST_TEXTURE`/`CHEST_REGION`) on a seen chest tile under `HexMap.chests`, over the fog. `nearest_chest()` scans every generated cell, so the main scene calls it on arrival and keeps the answer; hands it to `MapPointer.target` (`map_pointer.gd`), a badge that pins itself to the window's edge in that direction. **It stands for as long as the chest does and never ducks out of the way**: it used to hide behind a `covered` Callable while any interface was up, and since the tile panel is up whenever a tile is selected -- which is nearly always -- a bought star was invisible until the next restart. Now it sits at `z_index` -1 on the interface layer, so a panel that happens to lie over it covers that corner of it and nothing more.

**The fog behind the map** (2026-09-25). Hidden cells draw nothing, and what showed there was Godot's grey clear colour, which read as unfinished rather than unknown. It is now thick fog (`backdrop.gdshader`): slow banks of grey-lavender mist, stretched wide the way fog lies, two layers drifting against each other. It is quantised to world pixels and Bayer-dithered so it is as coarse as the tiles at every zoom, and it lives on the map's canvas, so the `Ambient` night dims it with the land. A dark cloud in `Palette.INK`'s purples came first and the user turned it down: it read as a night sky, not fog. Value noise was turned down too: smoothstep flattens its slope along every grid line, so the dithered bands ran in boxes. Other directions turned down: an unfinished parchment chart (desert and wasteland wash out on tan), a whiteout (seen wasteland is already snow, so the wall would stop reading as an edge), stars (the map floats in space). The fog then laps onto the land (`EdgeFog`): every shown tile's edge that faces the unknown gets a band of the same shader, full fog at the edge thinning to none twelve pixels in, the dither and a fine drifting wobble making the edge ragged and alive. Without it the land stopped at a hard hex line and the fog read as a backdrop behind a board rather than something the land sits in -- and the grey mountains round the start sit so close to the fog in value that the hex line was all that separated them. The band starts four pixels outside the hex, because the tile sprites carry light rim pixels right on the line and they showed through as a dotted outline. The fog knows what is shown by being told cell by cell, like the ice and the veil, rather than asking the builder, which keeps it out of Godot's cycle checker.

**The wall's art** (2026-09-25). The wall is a ridge a little wider than a road, laid through wasteland snow along the ring the way a road runs through its tile, rather than a hex of ice: a full hex a cell read as a ring of blocks, however the ice was drawn, and meeting the land on a straight hex line on both sides. The ridge is a row of faceted ice peaks down its centre line, capped by the band's edge, so it rises from the snow on both sides to a crest -- an even roof-shaped profile was tried first and drew as flat stripes, a double-lined road. The peak nearest each tile edge is shared with the tile across it, so the range carries across seams and corners. The snow is not a tile with a shared edge band like the land's: at any size worth seeing, a drift in that shared band came round on every cell and drew a grid across the whole wasteland. It is one field over the map, a sum of cosines whose wavelengths fit a block of 6x4 cells, cut into 24 tiles a cell picks by position. Things lying on it (tracks, rocks, a dead shrub, ice, pebbles, dry grass) are overlays on a quarter of the cells, and the snow drifts onto every land tile beside the ice the way one environment's blend runs onto the next, so the land has no hex line against it either. The user chose the band, fewer drifts and more accents while looking at mockups; `qa.py icewall` redraws them.

**What a fallen wall leaves** (2026-10-07). Once the ring thawed nothing told it from the land either side, so a world's walls left no history on its map. The user picked **rubble** out of six mockups (`qa.py fallen`; the others were sheared-off stumps, a strip of leftover snow, meltwater pools, a dotted line of ice studs and one lone spike a tile): the band's peaks toppled into a broken line of chunks and chips, lying round the peaks' own spots so the seams match the way the peaks did. It is land now, so it sits with the land: on its own layer (`HexMap.rubble_layer`) over the blends and **under the roads and the fog** -- a road runs through it as if cleared, and uncharted rubble is veiled like the ground under it -- where the ice proper sits over the fog, being the edge of what is the player's. A settlement on the ring has none (the village stands in the breach). Its shadows are translucent ink (`hexlib.SHADE`), the one overlay on the map that casts any, because it is laid over every ground and cannot darken the one under it the way a tile's own props do. The snow, white on white, vanished on the ice ground, which is a sixth of the land; the rubble's blue and darker rims read on all six. Under the Ring of Walls the walls stood every `RING_OF_WALLS_STEP`, and a saved map draws its rubble while it loads, so `restore` is told the step rather than having it set afterwards.

## Rules and gotchas
- **Rules come from the JSON meta:** `blend_rule`, `blend_priority` and `env_adjacency`, all read through `SheetMeta` — `HexTileset.can_border` and `EnvironmentGenerator.allowed()` are the same table, so the generator cannot produce a border the sprites can't draw.
- **Map origins must be on even rows**, otherwise world neighbors don't match on-screen neighbors (`MapBuilder` asserts this).
- **Nothing on the map changes, so nothing on it is regenerated.** Both map generators are order-dependent, not seed-dependent: `EnvironmentGenerator.extend` seeds its frontier from the order cells were inserted, and `RoadNetwork._route` routes into the roads already laid and abandons a route that would merge illegally. So the same seed and the same final rect do *not* give the same land -- only replaying the identical sequence of windows would, and that would weld every save to one build of the generator. The town world is written down too, though it is a pure function of its seed today, because that is a property of the current code rather than a promise to the player.
- **A tile is named once, and the name is written down.** `MapBuilder._show` names every tile the moment it comes out of the fog and never again, and `MapSave` carries the names rather than regenerating them on load. `TileNames.generate` being a pure function of the map seed and the cell is a property of today's tables, not a promise to the player -- widening a word list or adding a seventh environment would otherwise rename places somebody has already fought over. The fight's HUD is the one place a name is read, so a rename would be read as a different tile.
- **A save that cannot be honoured stops, and is never written over.** Refusing and then generating a fresh world would destroy the old save on the first arrival, which is the one outcome worse than an error message -- the same reason `Inventory` leaves a newer-version file alone. Only a *missing* file means a new world, which is why `MapSave.load_from` has two different nulls.

## Charting blind (2026-09-21)
The Thick Fog curse takes the player's own ring of sight, so `main_scene._sight()` can be 0. Two things follow, both the user's rule: **a chart with no sight uncovers the tile taken and nothing round it** (`chart` floors at 0, no longer at 1), and **the first tile into the fog can be charted unseen** -- `can_chart` asks for generated land or wall beside a charted tile, seen or not, and never one tile further. It is not a special case for the curse: with a ring of sight or more, every tile beside a charted one has been seen already, so for everyone else the rule is what it was.

`HexMap.can_pick` (set to `can_chart` by the builder) is what lets the mouse land on a cell nothing is drawn on; the tile panel calls it "Unknown land", gives its level (which is only the walk out) and says nothing of what is there, and asking must not name it -- a tile is named as it comes out of the fog. The fight's terrain comes from `env_at`, not from what is drawn. A player can walk into the wall, a settlement's set piece or a mimic blind; that is the cost, and it is what makes the Broken Torch in the offhand a choice between seeing and blocking. The fortuneteller's scour and chest star are then the only ways to see ahead.

## Walls on level edges (2026-09-28)
The user moved the first wall to ring 12 and set the walls 12 apart (`START_LAND_RADIUS` 11, `WALL_STEP` 12; the Ring of Walls halves that to 6), and replaced the widening level bands with even ones of `LEVEL_TILES` (4) rings. The point: beating a wall should put the very next monster at a higher item level. Under the old triangular bands the walls fell mid-band, and a whole circle past the first wall was only two levels deep. Now every wall stands on a band edge (but every other one of the Ring of Walls', which is on ring 18, 30, ...) -- rings 11 and 13 are levels 3 and 4, 23 and 25 are 6 and 7 -- and a circle is three levels: 1-3, 4-6, 7-9, which is what `LootTable.CIRCLE_MATERIAL_LEVEL` gated materials on until the same change replaced it with a material every two tile levels (`TIER_MIN_LEVEL`, `Scenes/Items/CLAUDE.md`). Any ring numbers quoted above this section are the old layout's.

## Boss lairs on the map (2026-10-29)
The fight's side, and the user's rulings, are `Scenes/Combat/DESIGN.md`, "Boss lairs (2026-10-29)". The user asked for each boss to "randomly appear on the map" with footprints leading to it, "approximately 5 tile length", and for the lair itself to come later: for now the boss only stands on its tile.

- **Derived, like a chest** (`boss_at`): `LAIR_CHANCE` of open land at least `LAIR_MIN_DISTANCE` from the middle, rolled off `env_seed` and the cell, never on a chest, a settlement, the cave or a ring a wall stood on, and gone once the tile is charted -- which is how winning it clears it. Nothing is saved, so every saved map has its lairs at once. The numbers are mine.
- **Never near each other** (the user's, 2026-10-29): of two lairs rolled within `LAIR_SPACING` (10, mine) only the one nearer the middle stands, the lower roll on a tie. The rule reads only `_lair_roll`, what is fixed once the land is generated, never whether the other was charted or the cave placed, and the nearer-the-middle order means land added past a fallen wall can only lose lairs of its own: a lair once seen never moves or vanishes but by being won.
- **The trail** (`trail_of`) walks `TRAIL_LENGTH` tiles (eight, the user's, 2026-10-29; first "about five") out from the lair, each step one further from it than the last, over generated land, picked off the seed; it is cut short where the land runs out. A trail crossing a settlement or another trail is left alone. `_find_lairs` indexes every trail by the tiles it crosses (`_tracks`), after `_generate` and on a load, so drawing a tile asks a dictionary, not every lair; a wall's fall draws the tracks again on tiles already seen, which a new lair's trail may cross.
- **Drawing.** The boss is a `CombatActor` in its idle, `LAIR_TALL` map pixels tall, on `HexMap.chests` -- over the fog, as a chest is, so it reads on uncharted land. The prints (`tools/boss_tracks.py`) are `TRACK_PRINTS` a tile from its middle toward the next tile (the lair, for the last), feet in turn along the whole trail, a print a hex direction pre-drawn (the sheet's rule: no sprite is rotated in the engine). Both are drawn on seen tiles only, so a trail found at the fog's edge leads into it. Winning the lair takes the boss off and draws its trail again, which then shows nothing.
- **What was tried:** the first prints were 7 px and alpha 0.6; at the map's zoom they read as the ground's own stones. They are drawn half again as large, at 0.85, with a light lip under each.

## A lair's boss runs (2026-11-08)
The fight's side is `Scenes/Combat/DESIGN.md`, "A lair's three lives (2026-11-08)". The user: "It should run away 2 nodes after killing him once. You should kill him 3 times."

- **`lair_won(cell)`**, from the main scene's `_chart_won` once the stop is charted (it asks `boss_at` before charting, which is how it knows the fight was a lair's): a life taken, and while one is left he runs `FLEE_STEPS` node steps on along the paths (`_flight`) to an uncharted stop with nothing on it (no settlement, chest, cave, wall ring, other boss), never out of his band of land (`ring_of`), the deepest of those open, one picked off the seed. None at two steps, the nearest beyond, up to `FLEE_MOST`; none at all, he stays down where he fell. The stop and the way there are uncovered (seen, not charted) and his prints drawn along the way he ran, so he can be followed. The map is written at once after (`_save_map`): the arrival had already saved the stop charted.
- **Saved, unlike the rest of a lair** (`fled`, `MapSave.lairs`: a save without it holds no boss that ever ran): the stop his lair was rolled on -> where he stands, the lives taken, the way he ran. `_standing` maps where each boss stands back to his lair's stop; `boss_at` and the tracks read it, and he stays his own land's boss wherever he runs. A lair is still rolled where it always was, so `LAIR_SPACING` holds for the rolls, not for where a boss has run to.
- **The tile panel shows his lives** as three boss skulls under his lair's name, one struck a fall (`TilePanel._lives`).
- **He is seen running there** (the user's, 2026-12-08): `_run` puts a copy of him in his walk on `map.chests` (tagged `RUNNER`, which `_redraw` spares) and tweens it along `way` at `FLEE_PACE` times the hero's pace, facing the way he goes; `_draw_lair` leaves his new stop to it (`_running`) until he arrives and `_redraw` stands him there. The tween is bound to the runner under the map, which a fight disables, so he sets off once the map is back. None at `Anim.NONE`; a save holds only where he ended.
- This undoes the 2026-10-29 note above that a lair "never moves or vanishes but by being won".

## The chart (2026-11-06)
The user is replacing the hex map with a chart like Path of Exile's Delve, its paths drawn like a Super Mario World map. Five rounds of questions and three rounds of mock-ups settled it on 2026-11-06. The plan, in phases with the user's approval after each, is the Claude plan file `i-want-to-create-humming-mango.md`. Phase 2, which this note covers, is the model alone (`chart.gd`), built beside the hex map: nothing in the game reads it yet.

- **The user's rulings.**
  - Shape:
    - A half-plane: nothing behind the start, and endless forward and sideways.
    - Depth runs right on a wide window and up on an upright one. The view swaps axes rather than turning the picture, so every sprite stays upright.
  - Strength:
    - Monsters grow with depth only. Depth is the lattice column, so a side branch is as hard as the main line at the same depth.
    - Walls stand every 12 columns, and level bands are 4 columns wide, so the hex map's tuned numbers carry over.
  - The lattice and its paths:
    - Stops sit on a lattice every 3 terrain cells, and only about half the points the first mock-ups had are stops.
    - Paths are a web, up to four from a stop, but as few as will do: a stop joins by the route that lays the least new path, and reuses a laid one first.
    - A stop is a tile's fight, and there is no fuel.
    - Sight counts node steps along the paths.
    - A wall is a line across the chart, and breaking any of its nodes brings the line down.
  - What stands on the chart:
    - Every set piece is a stop.
    - Towns keep the hex map's density, plus a fortress in every 12x12 block.
    - Town roads are gone, since the paths lead to the towns.
  - The look:
    - The fog is the map's own shader.
    - Paths are cream with a dark outline, and run in curves.
    - A seen path is cream dots; once both ends are charted the dots touch, one thin cream line in the same
      ink. The charted path was a wide three-layer road until the user found it ugly; green dots (too like the
      cream ones) and green stitches came between (2026-11-29).
    - Stops are round dots.
- **Blocks.** Land is made `BAND` (12) columns deep and `BLOCK_WIDTH` (12) across at a time, the blocks within `REACH` of a point nearest first (`grow_around`).
  - A block's stops join the paths of the blocks made before it, so a chart depends on the order its blocks were made in. Everything is saved and nothing is ever made again: the hex map's rule, for the same reason.
  - A new step outside the block being made costs `OLD_LAND_COST` (5), so a later block lays paths in land the player may already see only where it has no other way.
- **Paths: least new path, then shortcuts.**
  - New stops join nearest first, each by the cheapest lattice route to the paths round its block: a laid step costs 0 and a new one 1. Two paths can meet mid-run, and that meeting is a point with no fight.
  - A shortcut between two stops at most `SHORTCUT_REACH` (4) apart is laid only where the paths make the walk more than `DETOUR` (3) times their gap. Its route pays `SHORTCUT_COST` (0.3) a laid step, so it still bends onto laid paths where it can.
  - A seeded hair's breadth on every step (`_jitter`) picks among equal routes.
  - A path crosses a wall's column but never runs along it, so a wall node stands wherever a path crosses (`is_node`), and those are the only wall nodes.
- **Stops.** `STOP_CHANCE` (0.24) of a block's points, never side by side, never on a wall's column.
  - Every lattice point a path runs through that is not a stop or a wall crossing is a bend or a meeting of paths: walked through, never fought, and it costs no sight (`along`).
- **Land: one environment a lattice point**, grown by `EnvironmentGenerator` with square neighbours (its `square` switch, which also counts the diagonals, so desert and ice never meet even at a corner).
  - The generator's region sizes were tuned on hexes. A lattice point is about a hex of land (48 px against 56x48), so the numbers hold.
  - The mock-ups grew land per 16 px terrain cell. Growing it per 16 px cell would have meant re-tuning the sizes ninefold, and the terrain shader frays the borders anyway.
- **Towns.** `TIER_CHANCES` is four times the hex map's per-spot chances, because a stop stands for about four lattice points. Every block with room gets a fortress: the user's 12x12. None stands within `START_TOWN_STEPS` (3) columns of the start but the start village: the stop that many node steps along the paths from the start (`along`), in that column if one is, nearest the start's line -- the third node out, the user's ask of 2026-12-10, which counts nodes as the player walks them; by depth alone a junction or a stub end in the funnel sometimes stood between. A chart saved before then has no `old_start` key and keeps its village on column 2 (`OLD_START_DEPTH`), the stop nearest the line, with the old keep-out of 2, so no player's village moves under them; `test_chart` holds both digests. These numbers are mine, unplayed.
- **The save** (`to_dict`): land a block at a time as one letter a point against a sorted legend, and paths, stops and towns as flat number lists. Every list is sorted, so a chart writes the same file whatever order it was made or read in.
  - `from_dict` checks every shape before it reads, and refuses with a reason, as `MapSave` does.
  - `test_chart`'s `GOLDEN` pins what two seeds make.

- **Drawing** (`chart_view.gd`, phase 3; not in the game until phase 4). `ChartView` takes a chart and what is charted and seen, and keeps nothing else.
  - **The ground** is one shader (`chart_ground.gdshader`) over everything. It works in whole world pixels, as the backdrop does, so it is as coarse as the art at every zoom. Per pixel it:
    - finds the hidden hex of the atlas's lattice and that hex's variant (an accent only where it rolls lowest of its six neighbours)
    - takes the environment from the lattice point a few pixels off (noise and Bayer), so borders fray
    - discards anything not seen, so the backdrop's fog shows, and greys anything seen but not charted
  - **Light** is one texel a lattice point, how far it has opened (charted in r, seen in g). The shader sums metaballs: each lit point within a step adds `(1 - (d/56)^2)^2`, and land shows where the sum, pushed by two octaves of noise, passes a half.
    - A lone point lights about 30 px round, and points side by side fill solid between them.
    - The user's two rulings (2026-11-06):
      - "the fog reveal doesn't look natural". The light read between points (bilinear) made strips and squares, and round patches a point each left fog holes where four did not quite meet.
      - "too much like a maze, should be more whole, like a blob" (with a drawing of the pockets to fill).
    - **Since 2026-11-07, the light is Delve's.** The user said "the fog should be revealed similar to what it is in poe delve", after the band below.
      - `ChartView` keeps a light per tile: 1 on a seen tile, falling over `SEEN_REACH` (10) tiles eight ways, with when it was uncovered.
      - It is spread out only from tiles new since the last draw (`_spread`, which stops where nothing brightens) and written only where it changed. Working it all out again on every charting would have cost the whole chart.
      - The shader reads it smoothly and shows land past a half, so about 80 px round everything seen, the pockets between corridors filled, one region with a rounded edge.
      - Charted land is the same at `CHARTED_REACH` (4), a band in colour inside.
      - New land opens as the shader's clock runs (`now`, `LIFT_TIME`): no texture is sent again per frame.
      - **Only what is drawn gives light** (`ChartView._drawn`): nodes, and the runs with both ends known. The user asked "why does it reach so far right?": sight had uncovered the corridor running on past the farthest node into the dark. That corridor is never drawn, so land came out round nothing.
      - Sight now ends on its farthest nodes (`MapBuilder._reveal_around` leaves the tiles a full radius off that are no node), and a save from before is lit by what is drawn.
    - *The band before it, also 2026-11-07:*
      - "Seen land is a blob" (a fill round seen lattice points, `FILL` 2, `FILL_GLOW`) and the 48 px light grid are gone.
      - The user said "make sure that the fog is uncovered only around the nodes and paths, and not too far out; it doesn't need to uncover specific squares".
      - Light is now a texel a corridor tile (16 px), with b marking a node. Every seen tile within two adds a bump `(1 - (d/34)^2)^2`, a node's 1.5 times as strong.
      - A run of tiles sums to a band about 25 px each side of the path, and a node to a patch a little wider. The edge is frayed by noise (`LIGHT_WANDER` 0.3), and no grid shows.
      - The pockets between branches stay fogged, and charted land is the same band in colour.
    - **The fog lifts:** each point's texel is how far its patch has opened (0 to 1, eased out over `ChartView.LIFT_TIME` 0.6 s from when it was first seen or charted). The patch grows out of the fog, and charted land turns from grey to colour. A load, a new chart and `Anim.NONE` show at once.
    - While anything is opening, `_process` sends the light again every frame (`_lifting`).
  - **Past the standing wall** the shader draws the wasteland (`Assets/Chart/waste.png`, ice_wall's drifts, which tile on 336x192), and on its line the band: `band_down` or `band_across`, as the chart runs. The band is shaded in screen space and so is drawn twice, and it repeats every 16 peaks.
  - **The paths** are Line2Ds (ink, the shade a pixel down, the cream) in a SubViewport the size of what the camera sees, drawn a world pixel to a pixel and shown as a sprite. Drawn straight into the world at the camera's zoom they would be finer than the art.
    - The viewport follows the camera, its corner on a whole world pixel (`_follow_camera`).
    - Runs, bends and Chaikin are `chart.py`'s.
    - A run ending at a shown town is cut at the circle its buildings fill, plus `TOWN_CLEAR` (`_trim`).
  - **Upright** is `tall`: `place` maps (depth, lateral) to (lateral, -depth), and the shader takes the same turn back. Nothing is rotated.
  - `tests/screenshot_chart.gd` renders it wide and upright.
  - Not drawn yet: the hero's token, chests, lairs and their trails, the cave, the fallen walls' rubble. Those come with phase 4.

- **In the game** (phase 4). `MapBuilder` and `HexMap` keep their names and almost every public function, built again on the chart, so the main scene, the tile panel, the town code and `Encounter` changed only where they measured hexes.
  - **Depth is the old rings.** `MapBuilder.steps_of(cell)` is `cell.x`, and `ring_of`, `level_of`, `circle_of`, `walls_inside` and the health and gold growths all read it, so every tuned number reads as it did.
  - **Neighbours are the paths.**
    - `next_nodes(cell)` searches through bends and meetings of paths to the nodes beyond. It replaced a run-follower that took one branch at a meeting, which made two nodes neighbours from one end only, and the Nightwalkers' way got lost.
    - Charting a node charts the bends on the way to it.
    - Sight is `Chart.along`, as far as the standing wall.
    - A retreat off an uncharted node may cross the bends back to the charted node beside it (`route_to`).
  - **Stop ends a walk on a node** (`PlayerToken.stops_on`), never on a bend.
  - **The Ring of Walls goes into `create`** (`step`): the chart's paths are laid for its walls, so it must be known before any land is made.
  - **Chests and lairs.** `CHEST_CHANCE` 0.12 and `LAIR_CHANCE` 0.04 are four times the hex map's: a stop stands for about four hexes of land. Mine, unplayed.
  - **Not ported:**
    - The boss prints are still the six hex directions, the nearest picked for an up or down step (a `ponytail:` note).
    - The fallen walls' rubble is not drawn.
    - The `off_path` tip ("paths lead to roads") is never due, since there are no roads.
  - **Old saves.** A map save of version 1-4 reads as `old_hex`. The main scene starts a new world and calls `Inventory.forget_hex_map`, which clears the towns' doings, the runed tiles, the fortuneteller's chest and the homeland, then saves. `farthest_land` stays, and so every wall ever fallen.
  - **Tests.**
    - `test_chart_map` holds the builder's rules on the chart.
    - `test_generation` keeps only the engine, environment, town-world and level tests.
    - `test_hex_map` and `screenshot_map.gd` are gone.
    - The harness's `_doors`, `_next_door`, `_other_door`, `_steps_out` and `_wall_node` stand in for "the tile east of the start". They prefer plain nodes, since a chest is fought apart.
  - **Left for the user:** `tests/reels.gd` and `tests/trailer.gd` stage their shots on the hex map and no longer parse. A reel is the user's to change (the user's rule), so they are untouched.

## The first band a funnel (2026-12-04)
The user, with a sketch of one line of stops that splits in two, then three, then five: "I want the map to start with as few options as possible, then gradually widen ... so that the player is nudged into exploring harder zones". Deeper is harder, so a start with no room sideways sends the player forward.

- **Column 0 holds the start alone** (`_border_nodes(0)`; it kept half its rows before, `START_COLUMN_RATE`, gone).
- **A first-band column's nodes stand only in its funnel rows** (`Chart._rows`): `MAP_H_CELLS * (column / wall_step) ^ FUNNEL_POWER` rows (2.0, mine, unplayed) round the start's row, at least one, so columns 0-11 hold 1, 1, 1, 1, 2, 3, 5, 7, 9, 11, 14, 17 rows and the first wall the whole strip (a node in every row, as every wall). Under the Ring of Walls the funnel fills its 6 columns.
- **A column of `FUNNEL_FULL` (2) rows or fewer leaves no cell empty,** so the single line never breaks; the 2x2 filler counts only squares wholly inside the funnel.
- Corridors and stubs are not held to it: they may bend a little past its edge, as the sketch's do.
- The start village is the stop three node steps out (column 2 in a chart saved before 2026-12-10), so the line runs through it. Since 2026-12-11 that holds only for an `old_funnel` chart: see "The intro line (2026-12-11)".
- `test_chart_map`'s lairs open the second band: the first holds a third of the stops it did (about 70), too few to be sure of a lair.
- The `GOLDEN` digests moved on purpose, and `MapSave` version 10 drops a version 9 chart once.

## The intro line (2026-12-11)
The user, on the game's first five nodes: "The player can go only up. Each node is exactly one level ... Fifth node is town." Up is deeper on an upright window, so the start runs as one straight line with nothing off it; what each node drops is `Scenes/DESIGN.md`'s ("The first five nodes").

- **Columns 1 to `Chart.INTRO_NODES` (5) hold one row each, the start's** (`_rows`), every node unjittered on tile row 0 (`_place_nodes`), so node n is column n and level n. Column 6 picks the funnel up where its formula stands (5 rows).
- **Nothing else stands or runs beside the line:** chunk 0's `_Made.shut_before` (5 cells of tiles) shuts every tile left of the village's column but row 0, in `open` and in `_astar`'s crossing, so no corridor, stub or crossing reaches the line from deeper in. The candidate edges already run only right and down, so the tree is the line itself.
- **The village is the fifth node** (`START_TOWN_STEPS` is `INTRO_NODES`), and no other town stands within five columns.
- **Old saves keep their chart:** `old_funnel` (absent in a save, or set by `old_start`) makes the funnel of 2026-12-04 with its village `FUNNEL_TOWN_STEPS` (3) out. `test_chart` holds both digests (`GOLDEN`, `FUNNEL_GOLDEN`) and the line itself (`_test_intro_line`).
- **Chests start past the line** (`MapBuilder.CHEST_MIN_DISTANCE`, `INTRO_NODES + 1`; it was 3), since a chest's loot would break the scripted drops. That moves no saved state: chests are derived.

## Nodes kept apart, presses that reach (2026-11-11)
The user, over a screenshot of two stops a tile or two apart: "The nodes bottom right are too close to each other. And add a wider touch/click area for nodes". Jittered cells keep their nodes 3 tiles apart at least; the crowding was the junctions made where a forced corridor crosses another, and stub ends, about 1,100 pairs closer than 3 over five seeds.

- **A crossing keeps `Chart.MIN_GAP` (3) off every node and off the route's other crossings,** and is made square-on (straight up to the corridor, over it and away), searched first (`_astar`'s `spaced`). Without the square-on rule the search slid alongside corridors to reach a legal crossing, and `test_chart`'s "corridors keep apart" failed.
- **A crowded crossing only as `_join_up`'s last resort,** when no pair can join a part of the chart otherwise (a node boxed in by corridors 2 tiles off it, as the start was on seed 1): about one pair a chunk, against leaving land unreachable; `test_chart` allows two. The tree's own edges never crowd; one they cannot lay is left to `_join_up`.
- **A stub's end keeps `MIN_GAP` off every node** (`_crowds`).
- **A press snaps to the nearest answering node within `HexMap.PICK_REACH`** (a tile and a half) of it, in `cell_at`; an aimed spell still takes the bare square.
- The `GOLDEN` digests moved on purpose, and `MapSave` version 9 drops a version 8 chart once.

## The chart's denser cells (2026-11-09)
The user: "When generating nodes on map, you can create about 30% more. And make sure every node close to the wall has a connection to the wall." A cell holds one node at most and about 85% of them held one, so filling every cell would have given only about 18% more; the user picked smaller cells over stops along the corridors, and both sides of a wall over the near side alone.

- **Cells of 5 tiles, 20 across** (`CELL_TILES`, `MAP_H_CELLS`): 100 tiles, about the 96 of 16 cells of 6, and `EMPTY_RATE` 0.10 (was 0.15). Stops a column of depth went from 16.1 to 21.1 (+31%), measured over five seeds and three wall bands; the tuning is the user's to move.
- **A node in every row of a wall's line** (`BORDER_RATE` 1.0; the start's column, no wall, kept half, `START_COLUMN_RATE`, or the map's first edge was a comb, until the funnel of 2026-12-04 left the start alone in it), so each node in a column beside a wall has one in its own row, and **its corridor to it is in the tree first and laid first** (`_wall_links`, `_choose_edges`'s `forced`), on both sides of the wall but the start's column, which is none. Laid first they run straight; laid last they found their lines taken and crossed into chains of junctions.
- **No two nodes of one border column are a candidate edge:** no corridor may run along a wall's line, and with a node in every row Kruskal picked such pairs, whose corridors could never be laid, and the network came apart.
- **What the tree still leaves apart is joined up** (`_join_up`): a tree edge no corridor could be laid for leaves a group apart; each smaller group is joined to the largest by the nearest pair of nodes within two cells that a corridor can be laid between.
- **No stub ends beside a wall** (a dead end there could not run to it), **no crossing in a wall's column** (its junction stood as a piece of the wall, off its line), and **no stub end past the strip** (`_Made.open` let a corridor's own ends through before the strip; a stub's end is one).
- `test_chart` holds it: every node beside a wall reaches the wall's line without leaving the columns between (its own corridor, or through a junction beside it), and every node in a wall's column stands on its line. The `GOLDEN` digests moved on purpose, and `MapSave` version 8 drops a version 7 chart once.

## The chart's maze (2026-11-06)
The user had another AI write a spec for the maze ("Delve-Style Maze Generation: Node Placement & Connection Spec", 2026-11-06) and asked for the chart to be made to it. That replaced the least-new-path generator in "The chart (2026-11-06)" above. Its blocks, its stops on every lattice point, its shortcuts and its land grown per lattice point are history. Its rulings on depth, walls, sight, set pieces and the look still hold.

- **The user's answers to the spec's open points.**
  - The map is a fixed strip, `MAP_H_CELLS` 20 cells of 5 tiles across (the spec's default was 8; 32 until the
    user's 16 on 2026-11-08, then 20 smaller cells on 2026-11-09 -- "The chart's denser cells (2026-11-09)" --
    each change moving every seed's paths, so older map saves are dropped once), endless only in depth.
    Past its first and last rows the ground shader draws barren land (`Assets/Chart/barren.png`, cracked grey
    plates out of `chart.py`'s `_barren_image`, a stand-in) over `ChartView.BARREN_ROWS` rows the light can reach,
    so the player sees the map ends there: the user asked for a new land saying the way goes no further.
  - Depth is the cell column, not the chunk.
  - Corridors are routed as the spec says and drawn as Mario paths: `ChartView._curve` rounds each run's corners with Chaikin, without the old random nudges.
  - Land is the spec's noise, not region growing.
- **Coordinates.**
  - A point is a tile, 16 px, a terrain cell. Cell (cx, cy) is centred on tile (5 cx, 5 cy) (`CELL_TILES` 5), so the start is tile (0, 0).
  - `Chart.depth_of` is the cell column, which is `MapBuilder.steps_of`. Everything that grew with the hex map's rings reads it.
  - The suites turn a depth into a tile column with `TILES` (the harness's `Chart.CELL_TILES`).
- **Chunks are walls.** A chunk is `wall_step` columns wide (12, or 6 under the Ring of Walls). Its border column, the shared one the spec stitches on, is the wall's line, so the border nodes are the wall's crossings.
  - Corridors never stand on a border column but at its nodes: `_Made.open` shuts it, and so does the forced route.
  - A forced route never crosses a corridor inside a wall's column (since 2026-11-09), so every node there stands on the wall's line.
- **Made from the seed alone.** A chunk reads only its own seed and the two border columns' seeds, so chunks come out the same in any order.
  - The save keeps the seed and the chunk numbers only, and `from_dict` makes them again.
  - `test_chart` holds the spec's acceptance criteria and a `GOLDEN` digest of two seeds.
- **Where the build leaves the spec.**
  - **A\* searches tiles, not (tile, heading) states**, on flat packed arrays, and prices a turn against the way a tile was reached. The exact search, kept in dictionaries, took 5 s a chunk. It is about 0.5 to 0.7 s now, of which 0.2 s is the land.
  - **A forced tree edge** (the spec's `allowCrossing`) pays `CROSS_COST` (25) to cross a corridor and `BESIDE_COST` (40) for a tile beside one. Priced alike, routes ran alongside corridors; priced apart, they cross square-on.
  - What is left is a handful of places a chunk where two corridors lie side by side, against thousands of tiles. The spec says none, and `test_chart` allows six pairs a chunk.
  - **Crossings** are not split edges: the corridors are an adjacency of tiles, so laying a route over another joins them, and the crossing tile is made a node.
- **Land.** `env_of_tile` reads three two-octave value noises a wave of `BIOME_CELLS` (7) cells:
  - heat: the coldest sixth is ice, and the hot third's dry half is desert
  - roughness: a quarter of the rest is mountains
  - wetness: what remains is dirt, grass and forest by thirds

  The thresholds come from the noises' measured quantiles, and each environment covers 16-18%. Ice and desert sit at the two ends of heat with the middle band between, so they never touch (`test_chart`).
- **Mine, unplayed:**
  - `TIER_CHANCES`, `CHEST_CHANCE` (0.1) and `LAIR_CHANCE` (0.034): the hex map's per-tile chances times the 3.4 hexes a 96 px cell holds.
  - `LAIR_SPACING` 30 and `TRAIL_LENGTH` 24 tiles: the hex map's 10 and 8 hexes.
  - `SPELL_TILES` 3, the tiles to a hex for the scour, the roads spell and a bounty board's reach.
- **Speed and drawing.**
  - The token times a step by its length (`PlayerToken.STEP_PX` 48), so 16 px corridor tiles go by at the hex map's pace.
  - The light stays a 48 px grid (`ChartView.LIGHT_TILES` 3), so the blob and the shader's metaballs read as they did.
  - Lairs are found once a growth (`MapBuilder._find_lairs` into `_lairs`). A spacing check on every draw went through every stop for every stop.

## Node level and item level (2026-11-08)
The user's: a node's level is its column (`MapBuilder.level_of`, never under 1), and item levels are no longer the node's. Every column plays as it did, so the old banded level, `1 + column / LEVEL_TILES`, lives on as `item_level_of`: the drop level and its ceiling, the materials unlocked, vendor shelves, a bounty's reward piece, town prices, experience a body, the smith's cap (`circle_level`) and the heirlooms' climb (`charted_level`) all read it. Only the tile panel, the fight's level (plus `LEVEL_TILES` a Depth rune), a bounty's chip and the Deepest leaderboard (`charted_depth` into `Inventory.deepest_level`, save version 38; an older save's and the board's scores read as their band's first column, `backend/leaderboard`'s `deepestOf` and `0008_deepest_nodes.sql`) show the node level. Enemy health and gold were already per column and did not move. On screen a piece says "Item level", a node "Level".

## Reference (moved here from CLAUDE.md on 2026-10-10)
The text `CLAUDE.md` carried until it was cut down to short rules, word for word. Its rules point here by heading.

### Files in full

#### hex_grid.gd (HexGrid)
Pointy-top offset grid, odd rows shifted right (same as the TileMapLayers). `Edge` enum (E, SE, SW, W, NW, NE), `EDGES`, `neighbor`, `neighbors`, `opposite`, `distance`, `corners`, `edge_mask` / `mask_edges`, `scatter(cell)` (a number fixed by the cell, which the rubble's version and the snow are picked off)

#### sheet_meta.gd (SheetMeta)
Reads `AI-sprites/spritesheet/hex_tileset.json` once and hands out its `meta` block. `env_adjacency()` has each environment's self-entry stripped

#### hex_tileset.gd (HexTileset)
Builds the TileSet at runtime from that JSON (56x64 tiles), plus a second source, `RUBBLE_ID`: the fallen walls' rubble off `Assets/Ice/ice_rubble.png` (laid out like `IceOverlay.BAND`, `RUBBLE_VERSIONS`).
`atlas_coords`, `road_name`, `blend_name`, `env_rank`, `can_border`, `opaque_mask`, `legal_road_masks`, `env_icon(env)` (the terrain swatch the tile panel and the bounty cards both show -- a bounty card's with `env_name(env)` in its tooltip: the tile's middle cut to the 14x16 hexagon `ENV_HEX_ROWS`, ringed one pixel in `ENV_HEX_EDGE`, cut once an environment and kept)

#### hex_map.tscn / hex_map.gd (HexMap)
GroundLayer, one `Blend_<env>` layer per spreading environment, the `Rubble` layer (`rubble_layer`, `set_rubble(cell, mask)`: a fallen wall's rubble along its ring, the version fixed by the cell; over the blends, under the roads and the fog), RoadLayer, Highlight, plus `fog`, `chests`, `towns` and the `player` token made in code.
`set_town(cell, tile_name, charted)` / `has_town` draw a settlement's buildings (`Assets/Towns/`, placed by `TOWN_ANCHOR`) on the `towns` layer, over the fog, the ice and the chests, dimmed by `TOWN_UNCHARTED` until charted.
`set_ground` redraws the blends of the cell **and its six neighbours**, reading undrawn cells through the `hidden_env` Callable.
`get_tile_info` (incl.
`blends`, `environments`).
Signals `tile_hovered` (nothing listens, and its info is worked out only for a listener), `tile_clicked`, `dragged`, `cell_aimed`.
`aim_radius` (-1 but while land is being chosen: the hover then follows the cursor over undrawn cells, `HexHighlight` outlines every cell within that radius, and a click emits `cell_aimed` instead of selecting).
`select_cell`, `deselect`, `selected_cell`, `NO_CELL`, `DRAG_THRESHOLD` (in panel pixels, times `ui_scale`, which the main scene sets; `Cursors.TOUCH_SLOP` under a finger).
Under a finger the hover is the tile last tapped, never where a drag went: a tap sets it and a finger's motion, only ever the map pulled about, does not

#### player_token.gd (PlayerToken)
The player's hero as an `AnimatedSprite2D` (idle, run). `dress(id)` (the main scene's `_wear_character`; `setup` dresses it as `Characters.FIRST`) builds both animations from the hero's sheets under its one crop (`Characters.bounds`; the sheet a fight plays as "walk" is the map's "run"), scales it to stand `TALL` (31 map pixels: the kobold's 62 at the half size he always was, and every other hero as tall, by `CombatActor.player_standing`), and shifts the crop until the hero's marked feet (`Characters.feet`, the user's own marks of 2026-10-11) stand on the tile's foot point, `FOOT_OFFSET` under its middle. Until then the kobold's crop's middle stood there, 5 map pixels right of his feet, because his tail is in the crop. `_face(west)` turns it: `flip_h` mirrors the picture in its box and leaves `offset` alone, so the shift is mirrored by hand and the feet stay where they stand. A hero dressed mid-walk plays on at its pace.
`walk(path)` (each walk asks the `move_speed` Callable once, so +100% halves `SECONDS_PER_TILE` and doubles the run cycle), `advance(delta)` (tests drive it), `finish_walk()`, `can_stop()` / `stop_walk()` (the step being walked becomes the last; never `stop`, the sprite's own), signal `arrived`.
Dust comes from `_process`, so tests make none.
Every `FOOTSTEP_EVERY` s (shortened by Move Speed) `_process` plays the next of `Sounds/Footsteps/footstep00-09.ogg` in turn on the SFX bus, and leaves a `FOOTPRINT` under the token that fades after `FOOTPRINT_HOLD` + `FOOTPRINT_LIFE` s.
A child `Sprite2D` behind it lays the combat fighters' oval (`CombatActor.shadow_texture`) under the feet, darker, `SHADOW_SHARE` of the hero's standing height across (36 px under the kobold, as it was) and centred on the marked feet, so there is nothing to mirror

#### backdrop.gdshader
The thick fog behind the map, on the `Backdrop` `Polygon2D` `HexMap` puts first (`BACKDROP_REACH` each way): gradient-noise banks, stretched wide, in four grey-lavender shades, Bayer-dithered one step per world pixel

#### cave_glow.gdshader
The dark red light out of the Gollux cave's pit, added onto the map (`blend_add`) on a `Polygon2D` `HexMap.set_cave` hangs off the cave's sprite with its origin on the hole (`CAVE_GLOW_AT`, which must match `caves.HOLE`): a pool on the hole's floor and a plume over it, dithered in `STEPS` one step a world pixel, breathing (`breath`, `depth`) and flickering (`flicker`), all three set to 0 with animations off

#### edge_fog.gd (EdgeFog)
The backdrop's fog lapping `DEPTH` px onto every shown cell's edge that faces an unshown one (and `OVERHANG` px past it, over the sprites' rim pixels): bands in the same shader, vertex alpha 1 at the edge to 0 inside, which the shader dithers.
`MapBuilder` adds each shown cell (`_show`, `_draw_saved`) and puts it under `chests` after the ice.
A cell charting or a reveal shows (`_show(..., lift)`) clears as a front sweeping out from the player token (`LIFT_SPEED`, `LIFT_SOFT`), its neighbours' bands facing it going with it; a load, `create` and `reveal_all` show at once

#### fog_overlay.gd (FogOverlay)
The grey hex over seen-but-uncharted tiles. A removed cell fades over `LIFT_TIME`; `has_cell` is false at once

#### ambient.gd (Ambient)
Weather particles (`set_env`, from `WEATHER`) and a `CanvasModulate` day cycle. A child of `HexMap`, so it hides with it

#### map_pointer.gd (MapPointer)
A badge pinned to the window's edge toward the cell `target` -- a picture (`cut` of a sheet) clipped to an ink disc ringed with gold, a gold arrow beating towards the cell, drawn at `ui_scale` --; hidden only when the cell is inside `room` (the part of the window the map is seen through;
empty is the whole window) and seen, or the map itself is hidden, at `z_index` -1 so every panel on the interface layer draws over it.
A `pressed` Callable makes the disc a flat `Button`, which stands still at the foot of `room` and only turns its arrow (pinned to the edge it went under the panels, out of a press's reach).
The main scene has two: the chest a fortuneteller was paid to find, and the hero.
It was a pale four-point glimmer while it was free, and that was too quiet for something bought: cream on sand or ice disappears, and a sparkle does not say "chest" or "that way". The disc is what makes it read on any ground, the picture says what it is, and the arrow says where

#### cave_sense.gd (CaveSense) / cave_sense.gdshader
The Gollux cave as the hero feels it: a `ColorRect` over `room` (the main scene's `_map_room()`) on the interface layer at `z_index` -1, its shader a dithered red band hugging the room's edge, thickest where the line from the hero toward `view.cave` leaves the room (`leaving`) and thinning away along the edge either side, reaching further in and along and brighter by `FortuneTeller.warmth` band (`REACH`, `SPAN`,
`STRENGTH`), breathing at `BREATH` (still at `Anim.NONE`).
`felt()`: a cave down, the wall in front of it broken (`is_land`), not yet seen; `shown()` is that with the map up.
Which way and roughly how far, never which tile

#### ice_overlay.gd (IceOverlay)
The ice from the four sheets in `Assets/Ice/` (`AI-sprites-generator/build_ice.py`): every wall cell (`Kind.WALL`) and seen wasteland cell (`Kind.WASTE`) is snow, the tile at its column and row mod `WASTE_COLS` x `WASTE_ROWS`; a wall cell carries the band over it along the edge mask `set_cell` is given (`MapBuilder._ring_edges`); a wasteland cell has an accent where `accent_at` rolls one;
every drawn land tile beside the ice gets the snow spill for `spill_mask`.
`MapBuilder` adds it under `HexMap.chests` after `clear_map`, and redraws it when land is shown

#### hex_highlight.gd
Hover and selection outlines

#### environment_generator.gd (EnvironmentGenerator)
Random-frontier growth under `allowed()` (the sheet's `env_adjacency`), region size boosts and damping, small-region merge, and `SHARE_PULL` towards whichever environments the new land has least of, so each covers about a sixth. `extend()` grows into new cells and freezes the old. Tunables at the top.
`MAX_REGION_SIZE` and `LARGE_DAMPING` were tuned on the 20x11 maps from before the ice wall: about 3.7 environments and 4.5 regions per map, largest region about 43%. Since every border but desert-ice is allowed and `SHARE_PULL` evens the shares: 5.7 environments and 6.6 regions

#### town_world.gd (TownWorld)
256x256 world of towns laid out **ring by ring round the map's origin** (`generate(seed, origin)`): each ring of land gets `round(spots * TIER_CHANCES)` of each tier (small 1%, medium 0.5%, fortress 0.1%), **the fortress floored at one**, none within `KEEP_OUT` of the origin, never adjacent; each linked to its 1/2/4 nearest within 20 steps.
`ring_of(steps)`.
`to_dict` / `from_dict` for the save (null for a value of the wrong shape or no `tiers` legend); `is_numbers(data, per)` is the shape check `MapSave` reads its lists through too

#### road_network.gd (RoadNetwork)
A* roads along town links, only in shapes the sprites have; roads stop at town edges. `extend()` adds links a bigger window reaches and never moves a laid road

#### map_builder.gd (MapBuilder)
Generates and draws the map.
The land is the hexagon within `land_radius` (`START_LAND_RADIUS` 11, so the first wall is ring 12; saved) of cell (0, 0); ring `land_radius + 1` is the ice wall (`is_wall`), everything past it wasteland (`is_wasteland`), `is_land` the rest.
`rect` covers `WASTE_DEPTH` rings past the wall (`_cover`).
Charting a wall tile (`_break_wall`) moves `land_radius` out by `WALL_STEP` and thaws seen wasteland inside it.
`migrated_radius(states)` places the wall for a pre-wall save.
`_draw_cell` is the one list of what stands on a cell's ground (road, rubble, chest, settlement, cave), asked wherever a cell is drawn or changes (`_draw_saved`, `_show`, `_break_wall`, `place_cave`) -- kept three times over, a fallen wall's ring went without its chests and the cave's tile kept one; `_draw_band` puts the wall's band of ice over a wall cell at the same three drawings; `_draw_rubble` lays a fallen wall's rubble on every land tile of a ring a wall stood on (`on_wall_ring`) but a settlement's; `_ring_edges` is any cell's two neighbours on its own ring.
`walls_fallen()` is how many have come down in this world (heirloom picks, and the fortuneteller's way out); `charted_level()` the level of the deepest charted tile (what the heirlooms climb to).
Cell `State`: `HIDDEN`, `UNCHARTED`, `CHARTED`.
`create` / `restore` / `to_save`; `chart(cell, sight := 1)` (the fog comes off every hidden tile within `sight` steps of the charted one, through the shared `_reveal_around`, which `scour` also uses), `can_chart`, `chart_from`, `walk_onto` (to `chart_from`, then the step onto the uncharted tile, where `player_cell` stands until the fight is decided;
`chart` of the tile underfoot arrives in place), `move_to`, `can_move_to`, `route_to`, `can_farm`, `town_tier`, `can_visit` (charted, standing on it, not walking), `homes()` / `is_home(cell)` / `jump_to(cell)` (the fortuneteller's homecoming: every charted settlement and the charted Gollux cave but the one underfoot, and the player put down on one with no walk at all -- `_on_player_arrived` runs,
so an arrival's every consequence follows), `walking`, signal `arrived`;
`name_of`, `level_of`, `circle_of` (1 inside the first wall, +1 a `WALL_STEP` of distance, the wall ring counting with the land it opens; what a drop may be made of), `circle_level` (the level of a circle's outer ring;
the smith's cap), `area_variant`, `seen`, `has_chest`, `nearest_chest`, `scour(center)` (the fortuneteller's: hidden tiles round `center` come out UNCHARTED, seen ones are left alone, returns how many), `envs_within(cell, steps)` (what a bounty board may post from), `reveal_all`.
`origin` is the world spot at cell (0, 0); `_spot(cell)` crosses from cells to world spots.
`create` and `restore` both hand the map over through `_take_map`: cleared, the ice and the edge fog made after `clear_map` (which frees what stands under `chests`), `hidden_env` and `can_pick` set before a cell is drawn, the token's `arrived` heard by this builder and no earlier one.
Every fact derived per cell is rolled off `_seeded([env_seed, tag, cell])` (`has_chest` under "chest", `_tile_name` under "variant_kind", `_accent_roll` under "variant"; the cave's pick off `[env_seed, "cave"]`), so none is saved.
`_rings_out(steps, step)` is the one count of rings of land: in `wall_step`s for `ring_of`, in plain `WALL_STEP`s for `circle_of` and `migrated_radius`.
`_is_open` is generated land with neither a settlement nor the cave on it, where `has_chest` and `mods_of` both start.
`to_save` touches none of `map`'s children, `walking` included: the main scene calls it from `_exit_tree`, where they may already be gone, and a game closed mid-walk resumes on the tile the walk set off from, which costs the walk and nothing else

#### tile_names.gd (TileNames)
`generate`: a made-up word plus a feature word from the environment or the settlement tier. A pure function of map seed and cell; names neither `MapBuilder` nor `TownWorld`

#### map_save.gd (MapSave)
`user://map.json`: seeds, origin, window, the whole town world, land, roads, tile names, states, player cell.
Env and state rows are one string per map row against a legend.
`fingerprint(tileset)` hashes the three sheet tables a map is read through; `WIDENED_SHEETS` lets a save from a sheet with fewer borders load under the one sheet that widened them.
The chart `load_from` builds to check the save is kept as `lattice` and taken by `MapBuilder.restore` (2026-12-17): `Chart.from_dict` makes every saved chunk from its seed, and checking then restoring made a deep save's whole chart twice at every start. Taken, not shared, since a chart grows with the land.
`save` goes through `SafeFile`; `load_from(path, problem, expect_sheet)`

### Rules in full
One paragraph per bullet of the old "Rules and gotchas", under the title of its short rule in `CLAUDE.md`; the other short rules cut from the same bullet point at the same heading.

#### Widen `env_adjacency` only with `WIDENED_SHEETS`
**Widening `env_adjacency` (`terrain.ADJACENT`) changes `MapSave.fingerprint`, and every saved map would be refused:** add the old fingerprint to `WIDENED_SHEETS` against the new one. Narrowing it may not be done that way -- an old map could hold a border the new table forbids.

#### Take generation rules from the sheet's meta
**Generation rules come from the sheet's JSON meta** (`blend_rule`, `blend_priority`, `env_adjacency`) through `SheetMeta`: `HexTileset.can_border` and `EnvironmentGenerator.allowed()` are one table, so the generator cannot make a border the sprites cannot draw.

#### Mirror `MapBuilder`'s rings in `TownWorld`
**`TownWorld.RING`, `FIRST_RING` and `KEEP_OUT` are `MapBuilder.WALL_STEP`, `START_LAND_RADIUS` and `START_TOWN_DISTANCE`, held together by `test_generation`:** TownWorld may not name MapBuilder, which names it. Rings are counted in `WALL_STEP`s whatever the Ring of Walls says, like `Encounter.walls_inside`, so under that curse two of its six-wide rings share one fortress.

#### Put map origins on even rows
**Map origins must be on even rows** (`MapBuilder` asserts it), or world neighbours stop matching on-screen ones.

#### Never regenerate
**Nothing generated is ever regenerated.** Both generators are order-dependent, not seed-dependent, so the same seed and rect do *not* give the same land. Land, roads, the town world and tile names are all written into the save; growing the map only ever adds.

#### Never move a `GOLDEN` digest
**What a seed generates is pinned** (`test_generation`'s `GOLDEN`: SHA-256 digests of two seeds' environments, town world and created map, beside the engine's `hash([...])`, `%s` of a `Vector2i` and a seeded stream, which derived facts and saved keys lean on).
Existing saves hold that land and derive the rest from the same seeds, so a digest that moves means the order or number of rolls, an iteration order, a sort or a `hash` seed moved: put the generator back, never the digest.

#### Name a tile once
**A tile is named once, when it first comes out of the fog (`_show`), and the name is saved.** Do not recompute names on load.

#### Stop on a refused save
**`MapSave.load_from` has two nulls:** empty `problem` is a first run; a reason in `problem` is a refusal, and the caller must stop and never write over the file. **Every value is checked for its shape before it is read** (`TownWorld.is_numbers`, `typeof`): a typed read of the wrong thing stops the function short of its reason, which leaves by the first null.

#### Never name `MapBuilder` in `MapSave`
**`MapSave` never names `MapBuilder`** (Godot's cycle checker): states are raw ints there, with `STATE_NAMES` as the legend.

#### Draw a whole map through `_draw_saved`
**Drawing a whole map goes through `_draw_saved`, not `_show`:** `set_ground` refreshes seven cells per call.

#### Plant the start town in `create` only
**`MapBuilder.create` clears towns within `START_TOWN_DISTANCE` (5) of the centre and guarantees a small one exactly that far out,** linked by road to cell (0, 0). `restore` does none of that: the saved world already has it.

#### Draw a settlement as two pictures
**A settlement is two pictures:** its ground (clearing, plate, shadows) is the `town_<env>_<tier>` tile on GroundLayer, and its buildings are an 84x96 sprite on `HexMap.towns`, bigger than the hex and over the fog, so a town reads across the map and before the land round it is charted.
`MapBuilder._draw_town` puts it down wherever a cell is drawn (`_show`, `_draw_saved`, a wall falling) and only on seen land -- none on the wall or past it.
`TOWN_ANCHOR` is the generator's `towns.ANCHOR`.

#### Derive chests
**Chests are derived, not saved:** `has_chest` is a per-cell roll (open land, `CHEST_MIN_DISTANCE` out) that holds until the tile is charted. Since 2026-12-11 (the user's) the roll is 3% and no chest stands within `CHEST_SPACING` (3) node steps along the paths of another chest or of any town: `_find_chests` keeps the rolled stops shallowest first (then the lower roll), charted or not, so charting one never lets a neighbour appear, and runs before `_find_lairs`, whose `boss_at` asks `has_chest`. A shovel's `dug_chest` is a fight turned chest and keeps no spacing. A chest is drawn once seen, or anywhere under the dev's `Settings.show_all_chests()` (`redraw_chests` re-asks every cell). `nearest_chest()` scans every cell, so call it on arrival only, never per frame.

#### Never scan per frame
**`envs_within` scans like `nearest_chest`:** ask it when a town is walked into, never per frame.

#### Let fog give way to gold in two places only
**The fog gives way to gold in two places and nowhere else:** `scour` and the chest star, both the fortuneteller's.

#### Keep the generator's constants in step
**`IceOverlay`'s sheet constants are the generator's** (`ice_wall.WASTE_COLS` / `WASTE_ROWS`, `VARIANTS`, `ACCENT_KINDS`, `ACCENT_CHANCE`): change one, change both and rerun `build_ice.py`.

#### Give nothing past the wall until it falls
**Nothing past the wall is the player's until it falls.**
Wasteland is seen as snow (no ground, no road, no fog veil, `name_of` is `WASTE_NAME`), never charted or walked to.
A wall tile draws its real ground under the ice but reads as `WALL_NAME`, `area_variant` "plain" and `town_tier` -1.
`has_chest`, `envs_within` and `town_tier` only answer for `is_land`.
Wall and wasteland names are never saved, so the land under them is named once it thaws.

#### Use `wall_step` for walls only
**`wall_step` is where the next wall stands and where the fallen ones lie, and nothing else** (`WALL_STEP`, or `RING_OF_WALLS_STEP` under the curse, said by the main scene as the world is built and never saved -- to `restore` itself, which draws the rubble as it loads): `_break_wall` and `walls_fallen` read it.
**`Encounter.walls_inside` goes on counting in `WALL_STEP`s**, so the land is as hard as it ever was, tile modifiers begin where they always did, and the extra walls are extra gates at the health their own ring gives them.

#### Grow the map only when the wall falls
**The map only grows when the wall falls** (`_break_wall` -> `_cover`).
Arrival grows nothing.
**Its environments are generated ahead, on a `WorkerThreadPool` task** (`_generate_ahead`, set off by `walk_onto` a wall tile), into a copy of `_envs` that `_generate` adopts when the area matches -- they are most of the fall's time (0.3 s for the first wall, 1.5 s for the sixth; the rest, on the main thread, under 0.2 s).
**`_merge_small_regions` finds the regions once and joins them as they merge (`_join`)**: finding them all again after every merge was quadratic in the whole map, 17 s of the third wall's and 80 s of the sixth's.
The task touches nothing but its copy and `EnvironmentGenerator`'s statics -- the adjacency table among them, built the first time it is asked for (`allowed()`), which after a load may be on the task's own thread; a lost fight leaves it for the next try, which is sound because `_envs` changes nowhere but `_generate`.
The dev's skip and the tests' `chart` of a wall without a walk generate in place, as before.

#### Chart the first tile blind
**The first tile into the fog can be charted blind.**
`can_chart` wants generated land or wall beside a charted tile, **seen or not**, and `chart` floors its sight at 0: none at all (the Thick Fog's, no torch held) uncovers the tile taken and nothing round it.
With a ring of sight every such tile is already seen, so this is the old rule for everyone else.
**Under the Nightwalkers the reach is further** (`dark_reach`, a Callable the main scene points at `Inventory.dark_reach`; `reach()` is 1 without it): any generated land or wall up to that many steps out, across land (the wall only ever ends a way).
**Auto-chart's next fight is `delve_step(steps)`** (the main scene's Nightwalkers button, 2026-12-09): the same walk out (`_reachable`, which also gives each node's steps), the deepest node of it with the fewest steps, and the first node of `_way_in` to it -- always one beside the charted land, so it is charted as any click's.
`can_chart` reads `_chartable`, one walk out from all charted land at once, cleared by `_show`, `_break_wall`, `place_cave` and a changed reach, because the hover asks on every mouse move.
**Distant charting** (`distant`, the fourth wall's unlock, which the main scene's `_credit_walls` sets off `WallUnlocks.DISTANT`; its setter clears `_chartable`) adds every **seen** tile that seen land leads to from the charted, however far -- never a hidden one, never across the dark.
`dark_path(cell)` is the way in (fewest tiles, then the start nearest the player;
`_way_in` within `reach()` over any land first, then under `distant` over seen land with no count), **every tile of which is fought for in turn** -- the main scene's `_dark_way` -- so charting still only ever takes a tile beside the charted land: `walk_onto` refuses a tile further out, and `chart` takes the whole way at once only for the dev's skip.
**A lost fight retreats to `chart_from(cell)`.**
`HexMap.can_pick` (the builder sets it to `can_chart`) is what lets the hover and a click land on an undrawn cell; its `get_tile_info` is `{}`, so whoever handles the click asks the builder (`env_at`, `level_of`) and **must not ask `name_of`, which would name it**.

#### Derive `mods_of`
**`mods_of(cell)` is derived, like `has_chest`:** `TileMods.for_cell` off `env_seed` and `ring_of` (not `Encounter.walls_inside`: the count follows the walls that actually stand, Ring of Walls and all), and `[]` for anything but open land -- a settlement, a chest, the wall, the wasteland, and any ring a wall stood on (`on_wall_ring`), fallen or not. Wild Tiles changes no tile's draw since 2026-12-09, only how hard each bites (`Encounter.wild`).

#### Keep one Gollux cave a world, saved
**The Gollux cave (`cave`, `place_cave(near)`, `can_enter_cave`, `_draw_cave`) is one a world and saved** (`MapSave` version 4, `cave` absent for none): **placed beside the wall tile just broken** (the user's, 2026-10-09): `chart` keeps that tile as `breach` (not saved), and `place_cave(breach)` -- the main scene's, asked only once Gollux is unlocked: `WallUnlocks.GOLLUX`,
the third wall ever -- takes a cell within `CAVE_NEAR` steps of it and further out, never on `on_wall_ring` or a settlement, by `hash([env_seed, "cave"])`.
So the first world's goes down past its third wall, every later world's past its first; none while `breach` is `NO_CELL`.
It is a set piece: `road_at`, `has_chest`, `mods_of`, `can_farm` / `can_farm_ground` (and so `best_farm`) all refuse it, and `name_of` names it from `TileNames.CAVE_FEATURES` (`place_cave` drops the land's name a tile already seen had been given).
Drawn by `HexMap.set_cave` (`CAVE_ART`, one `CAVE_NODE` on the settlements' layer and anchor) once seen and on land; a missing picture draws nothing.
`can_enter_cave` is `can_visit`'s rule (charted, stood on, no walk under way): going down is being there.

#### Read a torch once, as a tile is charted
**A torch is read at the moment a tile is charted and never again.**
`main_scene._sight()` (`BASE_SIGHT` (2) + `inventory.stats().sight`, the base gone under the Thick Fog) is passed to `chart` there only, so putting a torch on uncovers nothing, taking one off hides nothing, and a torch that dropped in that same fight is in the bag and does not count.
`_reveal_around` cannot reach past generated land either: `rect` reaches `WASTE_DEPTH` rings past the wall, and no chart is further out than the wall.

#### Keep the walls on level edges
**`level_of(cell)` comes in even bands of `LEVEL_TILES` (4) rings** (level `n` starts at `first_step(n)`), and `START_LAND_RADIUS + 1` and `WALL_STEP` are multiples of it (`test_generation` holds that), so the land past a wall is a level above the land inside it -- but for every other wall of the Ring of Walls, whose `RING_OF_WALLS_STEP` is no multiple; it is the tile panel's number and the ceiling on drops.
Enemy health uses the smooth distance instead.

#### Keep `can_farm` blind to where the player stands
**`can_farm` asks nothing about where the player stands, and refuses every settlement** (Farm hangs off it); `best_farm()` is the farmable tile farthest out, where the camp stands; `can_move_to` refuses everything while `walking`.
