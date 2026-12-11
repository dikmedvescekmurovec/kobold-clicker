<!-- Loaded automatically when a file in this folder is read. Rules only: the reasoning behind them is in Scenes/Map/DESIGN.md, which is read on demand. The project overview is in the root CLAUDE.md. -->

## Map code (`Scenes/Map/`)
The game's map is the **Delve chart** (since 2026-11-06): stops on a square lattice joined by paths drawn like a Super Mario World map, over land of six environments, made a block at a time and uncovered node by node. Depth runs right on a wide window and up on an upright one, and a wall is a line across the chart every 12 columns. `MapBuilder` and `HexMap` keep their hex-era names. **Read `DESIGN.md` here before changing generation, saving or drawing** -- "The chart (2026-11-06)" holds the why; its older sections are the hex map's.

## Files
| File | What it is for |
|---|---|
| `chart.gd` (`Chart`) | The chart, to the user's maze spec: chunks of a jittered cell grid, a spanning tree plus loops, routed corridors, stubs, towns, noise land; sight along the corridors (`along`); its save (the seed and the chunks) |
| `chart_view.gd` (`ChartView`) / `chart_ground.gdshader` | Draws a `Chart`: the fog, the ground shader (the atlas's environment tiles on a hidden hex lattice, barren land past the strip), Mario paths in a camera-sized SubViewport, stop dots, towns; `tall` swaps the axes |
| `map_builder.gd` (`MapBuilder`) | The game's side of the chart: what is charted and seen, charting and walks along the paths (`next_nodes`), the wall's fall, chests, lairs and trails, the cave |
| `hex_map.tscn` / `hex_map.gd` (`HexMap`) | The chart on screen: its `ChartView`, the chests layer, the token, hover, selection, clicks and drags; `set_tall` turns it; `near` is an aimed spell's patch |
| `map_save.gd` (`MapSave`) | `user://map.json`, version 10: the chart, what is charted and seen, names; a hex save (1-4) reads as `old_hex` and is dropped once |
| `environment_generator.gd` (`EnvironmentGenerator`) | Random-frontier growth of the environments under the sheet's `env_adjacency`; `square` puts it on the chart's lattice |
| `sheet_meta.gd` (`SheetMeta`) | Reads `AI-sprites/spritesheet/hex_tileset.json` once and hands out its `meta` block |
| `hex_tileset.gd` (`HexTileset`) | The sheet's environment tiles as the interface's terrain swatches (`env_icon`, `env_name`) |
| `player_token.gd` (`PlayerToken`) | The player's sprite walking a path, with dust, footsteps, footprints and a shadow |
| `hex_highlight.gd` | Hover and selection rings round a stop |
| `tile_names.gd` (`TileNames`) | `generate`: a made-up word plus a feature word from the environment or the settlement tier |
| `town_world.gd` (`TownWorld`) | The hex map's town world, kept for its seed (which services a town has) and the `Tier` enum |
| `hex_grid.gd` (`HexGrid`) | Hex geometry, left to `TownWorld` and the environment generator's hex mode |
| `backdrop.gdshader` | The thick fog behind the map |
| `cave_glow.gdshader` | The dark red light out of the Gollux cave's pit |
| `ambient.gd` (`Ambient`) | Weather particles and a `CanvasModulate` day cycle |
| `map_pointer.gd` (`MapPointer`) | A badge pinned to the window's edge toward a cell (a found chest, a marked boss, the hero) |
| `cave_sense.gd` / `cave_sense.gdshader` (`CaveSense`) | The Gollux cave as the hero feels it: a red band on the map room's edge toward it |

## Rules
`(DESIGN.md: "X")` is the heading under which `DESIGN.md` holds the full text.

### Generation and saves: nothing a seed or a save already holds may change
- **Make a chunk from the seed alone:** it may read only its own seed and its two border columns' seeds, so any chunk comes out the same in any order and a save keeps only the seed and the chunks; `test_chart`'s `GOLDEN` pins two seeds -- put the generator back, never the digest. (DESIGN.md: "The chart's maze (2026-11-06)")
- **Hold the first band to a funnel** (`Chart._rows`; the user's sketch, 2026-12-04): the start alone in column 0, one line, then rows widening to the whole strip at the first wall. (DESIGN.md: "The first band a funnel (2026-12-04)")
- **Keep the intro line straight and alone** (`Chart.INTRO_NODES`; the user's, 2026-12-11): columns 1-5 a node each on the start's row, unjittered, no corridor on any other row left of column 5 (`_Made.shut_before`), the village the fifth; an `old_funnel` chart has none. (DESIGN.md: "The intro line (2026-12-11)")
- **Keep a crossing's junction and a stub's end `Chart.MIN_GAP` off every node,** crowding one only in `_join_up`'s last resort. (DESIGN.md: "Nodes kept apart, presses that reach (2026-11-11)")
- **Keep corridors off a wall's border column but at its border nodes** (`_Made.open`, and the forced route): the column is the wall's line. (DESIGN.md: "The chart's maze (2026-11-06)")
- **Stop on a refused save** and never write over it: `MapSave.load_from` has two nulls -- empty `problem` is a first run, a reason in it a refusal -- and a hex save is neither (`old_hex`). (DESIGN.md: "Stop on a refused save")
- **Check every saved value's shape before reading it** (`TownWorld.is_numbers`, `typeof`, `Chart.from_dict`): a typed read of the wrong thing stops the function short of its reason. (DESIGN.md: "Stop on a refused save")
- **Never name `MapBuilder` in `MapSave`, nor `MapSave` in `Chart`** (Godot's cycle checker): states are raw ints there against `STATE_NAMES`, and the chart has its own `ALPHABET`. (DESIGN.md: "Never name `MapBuilder` in `MapSave`")
- **Name a node once,** as it first comes out of the fog (`_show`), and save the name. (DESIGN.md: "Name a tile once")
- **Pass the Ring of Walls' step to `MapBuilder.create`:** the chart's paths are laid for its walls before any land is made. (DESIGN.md: "The chart (2026-11-06)")

### The chart in play
- **A cell is a 16 px tile; its depth (`MapBuilder.steps_of`, the cell column) is what the hex map's rings were:** every growth, level band and wall reads it. A node's level is its column (`level_of`), its item level the old band (`item_level_of`), which everything paced reads. (DESIGN.md: "Node level and item level (2026-11-08)")
- **Charting, sight and walking go along the paths:** `next_nodes` (a full search, the same from either end) is what neighbours are; bends are walked through and charted with the node past them, never fought. (DESIGN.md: "The chart (2026-11-06)")
- **Paths cross a wall's column, never run along it,** so a wall node stands wherever one crosses; breaking any brings the whole line down (`_break_wall`). (DESIGN.md: "The chart (2026-11-06)")
- **Sight stops at the standing wall** (`Chart.along`'s `deepest`): nothing past it is seen until it falls. (DESIGN.md: "The chart (2026-11-06)")
- **A walk cut short ends on a node** (`PlayerToken.stops_on`), never a bend. (DESIGN.md: "The chart (2026-11-06)")
- **Fight for every node of `dark_path(cell)` in turn** (the main scene's `_dark_way`): `walk_onto` refuses a node further out, and a lost fight retreats across the bends to `chart_from(cell)`. (DESIGN.md: "Chart the first tile blind")
- **Hand Auto-chart only a node beside the charted land** (`delve_step`: the first of the way to the deepest in reach), so its fight is charted as a click's. (DESIGN.md: "Chart the first tile blind")
- **Let distant charting (`distant`) add seen nodes only,** never a hidden one. (DESIGN.md: "Chart the first tile blind")
- **Clear `_chartable` whenever what may be charted changes** (`_show`, `_break_wall`, `place_cave`, a changed reach, `distant`): the hover asks `can_chart` on every mouse move. (DESIGN.md: "Chart the first tile blind")
- **Read a torch once, as a node is charted:** `main_scene._sight()` is passed to `chart` there only. (DESIGN.md: "Read a torch once, as a tile is charted")

### Drawing
- **Swap the chart's axes, never turn a picture:** `ChartView.place` and the ground shader's `to_chart` are one mapping both ways. (DESIGN.md: "The chart (2026-11-06)")
- **Turn the chart with the window only through `HexMap.set_tall`** (the main scene's `_turn_chart`), which places everything on it again. (DESIGN.md: "The chart (2026-11-06)")
- **Draw the paths a world pixel to a pixel** (the SubViewport `_follow_camera` keeps over the camera's view), and cut a run ending at a shown town at the circle its buildings fill plus `TOWN_CLEAR` (the user's, 2026-11-06). (DESIGN.md: "The chart (2026-11-06)")
- **Draw through `MapBuilder._redraw` after anything shown changes:** the view keeps no state but what it draws. (DESIGN.md: "The chart (2026-11-06)")
- **Still the cave's light and `CaveSense` with animations off** (`breath`, `depth`, `flicker` at 0; `Anim.NONE`). (DESIGN.md: "cave_glow.gdshader")
- **Hide `MapPointer` only when its cell is inside `room` and seen, or the map is hidden;** it and `CaveSense` sit at `z_index` -1, under every panel. (DESIGN.md: "map_pointer.gd")
- **Let `CaveSense` tell which way and roughly how far, never which node.** (DESIGN.md: "cave_sense.gd")
- **Keep `Ambient` a child of `HexMap`,** so it hides with it. (DESIGN.md: "ambient.gd")

### Pointer, finger and walk
- **A press means the nearest answering node within `PICK_REACH`** (`cell_at`), but an aimed one its bare square. (DESIGN.md: "Nodes kept apart, presses that reach (2026-11-11)")
- **Under a finger the hover is the node last tapped, never where a drag went.** `DRAG_THRESHOLD` is in panel pixels, times `ui_scale` (`Cursors.TOUCH_SLOP` under a finger). (DESIGN.md: "hex_map.tscn / hex_map.gd")
- **While land is being chosen (`aim_radius` not -1) a click emits `cell_aimed`** instead of selecting. (DESIGN.md: "hex_map.tscn / hex_map.gd")
- **Stop a walk with `PlayerToken.stop_walk()`, never `stop`,** the sprite's own. (DESIGN.md: "player_token.gd")
- **Stand the token by its hero's marked feet** (`PlayerToken.dress`, `Characters.feet`; the user's, 2026-10-11). (DESIGN.md: "player_token.gd (PlayerToken)")
- **Run `_on_player_arrived` from `jump_to(cell)`,** so an arrival's every consequence follows. (DESIGN.md: "map_builder.gd")

### Derived, never saved
- **Derive chests and lairs** (`has_chest`, `boss_at`, `trail_of`): per-stop rolls on open land that hold until the stop is charted; chests never within `CHEST_SPACING` node steps of another or a town, lairs never within `LAIR_SPACING` of a shallower one, trails along the paths.
  A boss who falls runs two nodes on (`lair_won`), saved in `fled`, the one lair state a map keeps; he is seen running there (`_run`, a `RUNNER` `_redraw` spares).
- **Run every node beside a wall to it, on both sides** (`Chart._wall_links`, in the tree first; a node in every row of the line). Keep no two nodes of one border column a candidate edge, and join what the tree leaves apart (`_join_up`). (DESIGN.md: "The chart's denser cells (2026-11-09)") (DESIGN.md: "Derive chests", "Boss lairs on the map (2026-10-29)", "A lair's boss runs (2026-11-08)")
- **Derive `mods_of`** off `env_seed` and `ring_of`, and `[]` for anything but open land, any wall's column included. (DESIGN.md: "Derive `mods_of`")
- **Never scan per frame:** `nearest_chest()` and `envs_within` go through every stop or point, so ask on arrival and when a town is walked into. (DESIGN.md: "Never scan per frame")
- **Keep `can_farm` blind to where the player stands,** and refusing every settlement; `best_farm()` is the farmable node deepest in. (DESIGN.md: "Keep `can_farm` blind to where the player stands")

### The Gollux cave
- **Keep one Gollux cave a world, saved** (`MapSave`'s `cave`, absent for none). (DESIGN.md: "Keep one Gollux cave a world, saved")
- **Place it beside the wall node just broken** (`breach`, not saved): `place_cave(breach)`, asked by the main scene only once `WallUnlocks.GOLLUX` is unlocked, picks a stop within `CAVE_NEAR` node steps past the wall, never on a wall's column or a settlement. (DESIGN.md: "Keep one Gollux cave a world, saved")
- **Treat the cave and a lair as set pieces:** `has_chest`, `mods_of`, `can_farm` refuse them; the cave is named from `TileNames.CAVE_FEATURES`, a lair is fought through `Encounter.for_lair`. (DESIGN.md: "Keep one Gollux cave a world, saved", "Boss lairs on the map (2026-10-29)")

## Gotchas
- **`player_cell` stands on the uncharted node after `walk_onto` until the fight is decided;** `chart` of the node underfoot arrives in place, and `route_to` leaves it across the bends. (DESIGN.md: "The chart (2026-11-06)")
- **The paths' viewport draws only what the camera sees:** a screenshot taken before `_process` has run once shows none. (DESIGN.md: "The chart (2026-11-06)")
- **The boss prints are the hex map's six directions:** an up or down step takes the nearest (a `ponytail:` note in `map_builder.gd`). (DESIGN.md: "The chart (2026-11-06)")
- **Tests make no dust:** `PlayerToken`'s dust, footsteps and footprints come from `_process`, and tests drive `advance(delta)`. (DESIGN.md: "player_token.gd")
- **A `MapPointer` pinned to the edge went under the panels, out of a press's reach:** with a `pressed` Callable its disc is a `Button` that stands still at the foot of `room`. (DESIGN.md: "map_pointer.gd")
