class_name MapBuilder
extends RefCounted
## The game's side of the Delve chart (DESIGN.md: "The chart (2026-11-06)", "map_builder.gd"): what the player
## has charted and seen of a `Chart`, what each point is and holds, the walks across it, the walls' fall, and
## drawing it through `HexMap`. A cell is a lattice point (depth, lateral); depth is what the hex map's rings
## were (`steps_of`), so the walls, the level bands and every growth in `Encounter` read as they always did.
## `_states` and `_names` are keyed by cell; the inventory's towns, runes and chest by world spot (`_spot`).

## The player is on `cell` now: a walk's end, a chart of the point underfoot, a homecoming.
signal arrived(cell: Vector2i)

## HIDDEN: in the fog. UNCHARTED: seen, not walkable. CHARTED: walkable.
enum State { HIDDEN, UNCHARTED, CHARTED }

## The land's first depth, so the first wall stands on column 12 (the user's, 2026-09-28).
const START_LAND_RADIUS := 11
## Columns a fallen wall opens. A multiple of `LEVEL_TILES`, as `START_LAND_RADIUS + 1` is, so the land past
## a wall is a level above the land inside it (the user's, 2026-09-28). `Chart.BAND` is the same.
const WALL_STEP := 12
## `WALL_STEP` under the Ring of Walls curse (`wall_step`). No multiple of `LEVEL_TILES`: every other wall
## of the curse's stands in the middle of a level.
const RING_OF_WALLS_STEP := 6
## Columns one level spans: level 1 is depth 0-3.
const LEVEL_TILES := 4
const WALL_NAME := "The Ice Wall"
const WASTE_NAME := "Frozen Wasteland"
const WALL_FALL_SOUND := preload("res://Sounds/Sfx/ice_wall_fall.ogg")
const CENTER := Chart.START
## The hex era's town clearing round the start (`TownWorld.KEEP_OUT`'s partner): the old village's depth.
const START_TOWN_DISTANCE := Chart.OLD_START_DEPTH
## The share of open stops that hold a chest, and how shallow the shallowest may be: the hex map's share of
## tiles times the hexes of land a node stands for (a 96 px cell, about 3.4). 3% the user's, 2026-12-11.
const CHEST_CHANCE := 0.03
## No chest within this many node steps (`Chart.along`) of another or of a town (the user's, 2026-12-11).
const CHEST_SPACING := 3
## Past the intro line, whose nodes drop only what the script deals (the user's, 2026-12-11).
const CHEST_MIN_DISTANCE := Chart.INTRO_NODES + 1
## The most a shovel's `chest_chance` digs at, whatever the gear totals (the user's, 2026-12-10).
const DUG_MOST := 10.0
## The cave goes down at most this many node steps past the wall point whose breaking put it there.
const CAVE_NEAR := 3
const CHEST_TEXTURE := "res://Assets/Chests/Chests.png"
const CHEST_REGION := Rect2(2, 12, 28, 20)  # the closed brown chest
## The share of open stops that hold a boss's lair (`boss_at`), scaled from the hex map's as the chests' is,
## and how shallow the shallowest may be.
const LAIR_CHANCE := 0.034
const LAIR_MIN_DISTANCE := 5
## The fewest tiles between two lairs (the user's "never near each other", 2026-10-29): the hex map's ten hexes.
const LAIR_SPACING := 30
## Tiles of footprints leading in to a lair (`trail_of`): the user's eight hexes (2026-10-29), as tiles.
const TRAIL_LENGTH := 24
## A lair's boss falls this many times before he is won, running `FLEE_STEPS` nodes on after every fall but
## the last (the user's, 2026-11-08); the furthest a run looks for an open stop, in node steps.
const LAIR_LIVES := 3
const FLEE_STEPS := 2
const FLEE_MOST := 12
## A lair's boss stands this many map pixels tall on its stop, a head over the hero (`PlayerToken.TALL`),
## its feet this far under the stop's middle.
const LAIR_TALL := 40.0
const LAIR_FEET := Vector2(0, 8)
## How many times the hero's walking pace a beaten boss runs off at (`_run`).
const FLEE_PACE := 2.0
## The meta on a running boss, whom `_redraw` leaves standing.
const RUNNER := "lair_runner"
## The footprint sheets (`tools/boss_tracks.py`): `TRACK_CELL` a print, twelve across, six directions on
## screen (`k * 60` degrees, 0 east, y down) each as a left foot then a right. ponytail: a chart's paths run
## in four directions, so an up or down step takes the nearest of the six; redraw the sheets in four.
const TRACKS_ROOT := "res://Assets/Map/Tracks/"
const TRACK_CELL := 16
## Prints a step (a tile) holds, and how far either side of the way a left and a right fall, in map pixels.
const TRACK_PRINTS := 1
const TRACK_SPREAD := 3.0
## Tiles to the hex map's hex in what the fortuneteller's spells and a bounty board reach (a hex about 56 px).
const SPELL_TILES := 3
## A settlement's `area_variant`, by `TownWorld.Tier`.
const TIER_AREAS: Array[String] = ["village", "town", "fortress"]

var map: HexMap
## The town world of the hex map, kept for its seed (which services a town has, `TownServices`).
## ponytail: where the towns stand is the chart's now; fold the seed into the chart (plan phase 5).
var towns: TownWorld
## The chart itself: its land, paths, stops and towns. (`chart()` is charting a node.)
var lattice: Chart
## The made land, in cells: the camera keeps over it.
var rect := Rect2i()
## How deep the land reaches; column `land_radius + 1` is the standing ice wall.
var land_radius := START_LAND_RADIUS
## Columns a fallen wall opens in this world: `WALL_STEP`, or `RING_OF_WALLS_STEP` under the curse. The
## chart's paths were laid for it (`Chart.wall_step`), so it is the chart's.
var wall_step := WALL_STEP
## Seeds the chart and every fact derived per cell.
var env_seed: int
## The world spot at `CENTER`: what the inventory keys a town, a rune and the chest by.
var origin: Vector2i
## The world spot of the start village.
var start_town: Vector2i
## The Gollux cave's cell, `HexMap.NO_CELL` until `place_cave`. Saved.
var cave := HexMap.NO_CELL
## The wall point charted last, `HexMap.NO_CELL` while none has been this session: what the cave is put
## down beside. Not saved.
var breach := HexMap.NO_CELL
## Changes only once the player has walked there (`_on_player_arrived`).
var player_cell := CENTER
var walking: bool:
	get: return map.player.is_walking()
## How many node steps from the charted land a stop can be charted (the Nightwalkers), as a Callable
## returning an int; 1 without one. Asked, not told, so boots taken off are felt at the next hover.
var dark_reach := Callable()
## Every node that can be charted now (`can_chart`), worked out once for the chart as it stands and the
## reach it was worked out at: the hover asks on every move of the mouse.
var _chartable: Dictionary[Vector2i, int] = {}
var _chartable_reach := 0
## Distant charting (`WallUnlocks.DISTANT`, the user's 2026-10-09): any node the player has seen can be
## charted, however far, so long as seen paths lead to it from the charted. Never an unseen one. The
## main scene says so as the world is built and as a wall falls.
var distant := false:
	set(value):
		if value != distant:
			distant = value
			_chartable.clear()

var _names: Dictionary[Vector2i, String] = {}  # what each seen node is called: saved, never worked out again
var _states: Dictionary[Vector2i, State] = {}
## Every lair's trail by the points it crosses: point -> [[lair, the point it steps toward, its step from the
## far end], ...]. Derived (`_find_lairs`), and drawn only while its lair still stands (`boss_at`).
var _tracks: Dictionary[Vector2i, Array] = {}
## Every lair standing or won on the made land (`_find_lairs`); `boss_at` says whether it still stands.
var _lairs: Dictionary[Vector2i, bool] = {}
## Every stop a chest was rolled on and kept, charted or not (`_find_chests`); `has_chest` says whether it stands.
var _chests: Dictionary[Vector2i, bool] = {}
## Every lair whose boss has fallen at least once: the stop it was rolled on -> [the stop he stands on now, the
## lives taken, the points he ran along to it]. Saved (`MapSave.lairs`); everything else of a lair is derived.
var fled: Dictionary[Vector2i, Array] = {}
## Where each lair's boss stands now -> the stop his lair was rolled on (`_find_lairs`).
var _standing: Dictionary[Vector2i, Vector2i] = {}
## The stops a beaten boss is still running to (`_run`): his runner is drawn there, not `_draw_lair`.
var _running: Dictionary[Vector2i, bool] = {}


static func create(map: HexMap, towns: TownWorld, origin: Vector2i, env_seed: int, step := WALL_STEP) -> MapBuilder:
	var builder := MapBuilder.new()
	builder.map = map
	builder.towns = towns
	builder.origin = origin
	builder.env_seed = env_seed
	builder.wall_step = step
	builder.lattice = Chart.create(env_seed, step)
	builder.start_town = origin + builder.lattice.start_town
	builder._take_map()
	builder._show(CENTER, State.CHARTED)
	builder._reveal_around(CENTER, 1)
	builder._land_grew()
	map.set_player_cell(CENTER)
	return builder


## Touches none of `map`'s children, so never `walking`: the main scene calls this from `_exit_tree`, where
## they may already be gone. A game closed mid-walk so resumes on the point the walk set off from.
func to_save() -> MapSave:
	var save := MapSave.new()
	save.sheet = MapSave.fingerprint()
	save.world_seed = towns.seed_value
	save.map_seed = env_seed
	save.origin = origin
	save.land_radius = land_radius
	save.cave = cave
	save.player_cell = player_cell
	save.towns = towns.to_dict()
	save.chart = lattice.to_dict()
	save.names = _names
	save.lairs = fled.duplicate(true)
	for cell in _states:
		save.states[cell] = _states[cell]
	return save


## `towns` is the world out of the same save (`TownWorld.from_dict`). `step` is the world's, and the chart
## was laid for it: a save says its own.
static func restore(map: HexMap, towns: TownWorld, save: MapSave, _step := WALL_STEP) -> MapBuilder:
	var builder := MapBuilder.new()
	builder.map = map
	builder.towns = towns
	builder.origin = save.origin
	builder.env_seed = save.map_seed
	# Taken, never shared: a chart grows with the land, so a second restore of this save builds its own.
	builder.lattice = save.lattice if save.lattice != null else Chart.from_dict(save.chart)
	save.lattice = null
	builder.wall_step = builder.lattice.wall_step
	builder.start_town = save.origin + builder.lattice.start_town
	builder.cave = save.cave
	builder._names = save.names
	builder.fled = save.lairs
	for cell in save.states:
		builder._states[cell] = save.states[cell]
	builder.land_radius = maxi(save.land_radius, START_LAND_RADIUS)
	builder.player_cell = save.player_cell
	builder._take_map()
	builder._land_grew()
	map.set_player_cell(save.player_cell)
	return builder


## Takes `map` over, cleared, and the token's arrivals are heard here and by no earlier builder.
func _take_map() -> void:
	map.clear_map()
	map.shown = shown
	map.can_pick = can_chart
	map.env_of = env_at
	map.player.stops_on = lattice.is_node
	for connection in map.player.arrived.get_connections():
		map.player.arrived.disconnect(connection["callable"])
	map.player.arrived.connect(_on_player_arrived)
	for connection in map.turned.get_connections():
		map.turned.disconnect(connection["callable"])
	map.turned.connect(_redraw)


## What a new map shows: the start and the paths a step from it.
static func start_cells() -> Array[Vector2i]:
	return [CENTER]


## How far out a cell is, which the hex map called its rings: its depth. Every growth, level and wall
## reads this.
static func steps_of(cell: Vector2i) -> int:
	return Chart.depth_of(cell)


func is_land(cell: Vector2i) -> bool:
	return steps_of(cell) <= land_radius


func is_wall(cell: Vector2i) -> bool:
	return steps_of(cell) == land_radius + 1


func is_wasteland(cell: Vector2i) -> bool:
	return steps_of(cell) > land_radius + 1


## How many bands of land, each `step` deep, end short of depth `steps`: 0 inside the first wall, and a
## wall's own column counts with the land its fall opens.
static func _rings_out(steps: int, step: int) -> int:
	return maxi(0, ceili(float(steps - START_LAND_RADIUS) / step))


## Which band of land `cell` stands in: 0 inside where the first wall stood, n between the nth wall and
## the next. Counted in `wall_step`s, so under the Ring of Walls a band is the land between its walls.
func ring_of(cell: Vector2i) -> int:
	return _rings_out(steps_of(cell), wall_step)


## Whether `cell` is on a column where a wall stands or stood, counted in `wall_step`s.
func on_wall_ring(cell: Vector2i) -> bool:
	var past := steps_of(cell) - START_LAND_RADIUS - 1
	return past >= 0 and past % wall_step == 0


## In this world, not ever (`Inventory.walls_ever`).
@warning_ignore("integer_division")
func walls_fallen() -> int:
	return maxi(0, (land_radius - START_LAND_RADIUS) / wall_step)


## The item level of the deepest charted land, what the heirlooms climb to. A scan: ask once a node is
## charted.
func charted_level() -> int:
	return _level_at(charted_depth())


## The deepest charted column: its node level, never under 1, the Deepest leaderboard's score. A scan.
func charted_depth() -> int:
	var deepest := 1
	for cell: Vector2i in _states:
		if _states[cell] == State.CHARTED:
			deepest = maxi(deepest, steps_of(cell))
	return deepest


## The hex map's charted tiles off its roads, for the tip that said paths lead to roads. The chart has no
## roads (the user's, 2026-11-06): its paths lead to the towns, so the tip is never due.
func charted_off_road() -> int:
	return 0


## A node's level: its column (the user's, 2026-11-08). What the tile panel, the fight and a bounty show.
## Nothing paces off it: drops, prices, experience and the smith read `item_level_of`.
static func level_of(cell: Vector2i) -> int:
	return maxi(1, steps_of(cell))


## The item level a node deals: banded, `LEVEL_TILES` columns a level, the scale every item curve, price
## and experience figure was tuned on. Not the node's level (the user's, 2026-11-08).
static func item_level_of(cell: Vector2i) -> int:
	return _level_at(steps_of(cell))


@warning_ignore("integer_division")
static func _level_at(steps: int) -> int:
	return 1 + steps / LEVEL_TILES


## The first column of `level`'s band.
static func first_step(level: int) -> int:
	return (maxi(level, 1) - 1) * LEVEL_TILES


## The level of the deepest column of `cell`'s circle, the one just inside the next wall.
static func circle_level(cell: Vector2i) -> int:
	return _level_at(START_LAND_RADIUS + (circle_of(cell) - 1) * WALL_STEP)


## Which circle of land `cell` is in: 1 inside the first ice wall, 2 out to the second, and so on.
## Counted in plain `WALL_STEP`s, so the Ring of Walls moves no circle.
static func circle_of(cell: Vector2i) -> int:
	return 1 + _rings_out(steps_of(cell), WALL_STEP)


## The world spot a cell is.
func _spot(cell: Vector2i) -> Vector2i:
	return origin + cell


## Made or not seen; "" off the made land.
func env_at(cell: Vector2i) -> String:
	return lattice.envs.get(cell, "")


## Whether a point is drawn and answers the mouse: a seen node.
func shown(cell: Vector2i) -> bool:
	return seen(cell) and lattice.is_node(cell)


## Names the node the first time it is asked, which `_show` makes the first time the player sees it, and
## keeps the name from then on (`_names`, saved). The wall's and the wasteland's are never kept.
func name_of(cell: Vector2i) -> String:
	if is_wall(cell):
		return WALL_NAME
	if is_wasteland(cell):
		return WASTE_NAME
	if _names.has(cell):
		return _names[cell]
	if not lattice.envs.has(cell):
		return ""
	var tier: int = lattice.towns.get(cell, -1)
	_names[cell] = TileNames.generate(cell, lattice.envs[cell], env_seed,
			TownWorld.TIER_NAMES[tier] if tier != -1 else TileNames.CAVE if cell == cave else "")
	return _names[cell]


## The chart has no roads (the user's, 2026-11-06): its paths lead to the towns.
func road_at(_cell: Vector2i) -> int:
	return 0


## Which battle backdrop a cell fights on. Whatever stands under the ice, the wall is fought in the open.
func area_variant(cell: Vector2i) -> String:
	if is_wall(cell):
		return "plain"
	var tier := town_tier(cell)
	return TIER_AREAS[tier] if tier != -1 else "plain"


## A stream of rolls fixed by `key`: what is derived per cell, and so never saved, is rolled off one.
static func _seeded(key: Array) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	return rng


## A stop of the land with nothing set on it: not the start, a town or the cave.
func _is_open(cell: Vector2i) -> bool:
	return lattice.stops.has(cell) and cell != CENTER and is_land(cell) and not lattice.towns.has(cell) and cell != cave


## A per-stop roll on open land that holds until the stop is charted. Derived from the seed, never saved.
func has_chest(cell: Vector2i) -> bool:
	return _chests.has(cell) and _is_open(cell) and not charted(cell)


## Every chest on made land, into `_chests`, before the lairs (`boss_at` asks `has_chest`). Of two rolled within
## CHEST_SPACING only the shallower (then the lower roll) stands, charted or not, so a charting moves none.
## ponytail: scans every stop, like `_find_lairs`; only start-up and new land ask.
func _find_chests() -> void:
	var rolled: Array[Array] = []
	for stop in lattice.stops:
		var roll := _seeded([env_seed, "chest", stop]).randf()
		if roll < CHEST_CHANCE and stop != CENTER and not lattice.towns.has(stop) \
				and steps_of(stop) >= CHEST_MIN_DISTANCE:
			rolled.append([steps_of(stop), roll, stop])
	rolled.sort()
	_chests.clear()
	for entry in rolled:
		var near := lattice.along(entry[2], CHEST_SPACING)
		if near.keys().all(func(p: Vector2i) -> bool: return not _chests.has(p) and not lattice.towns.has(p)):
			_chests[entry[2]] = true


## Whether a shovel of `chance` percent (`chest_chance`) turns `cell`'s Chart fight into a chest (the user's,
## 2026-11-05): a per-stop roll that holds until the stop is charted, so a Retry cannot draw again, where a
## chest could stand. The caller asks `is_wall` and `boss_at` first, as it does before `has_chest`.
func dug_chest(cell: Vector2i, chance: float) -> bool:
	if chance <= 0.0 or not _is_open(cell) or charted(cell) or on_wall_ring(cell) \
			or steps_of(cell) < CHEST_MIN_DISTANCE:
		return false
	return _seeded([env_seed, "dug", cell]).randf() * 100.0 < minf(chance, DUG_MOST)


## The boss whose lair is on `cell` (`EnemyRoster.LAIRS`, its land's), or "": one of `_lairs`, which holds
## until the stop is charted, and never on a chest or the cave.
func boss_at(cell: Vector2i) -> String:
	if not _standing.has(cell) or charted(cell) or has_chest(cell) or cell == cave \
			or lives_taken(cell) >= LAIR_LIVES:
		return ""
	# His own land's boss wherever he has run to.
	return EnemyRoster.lair_boss(lattice.envs[_standing[cell]])


## How many times the boss standing on `cell` has fallen (0 to `LAIR_LIVES`).
func lives_taken(cell: Vector2i) -> int:
	return int(fled.get(_standing.get(cell, cell), [cell, 0])[1])


## Where in [0, 1) the boss on `cell` falls in his whole health's span (`Encounter.for_lair`): seeded by his
## lair alone, so it is set as he spawns and holds for every life and a Retry (the user's, 2026-12-08).
func lair_roll(cell: Vector2i) -> float:
	return _seeded([env_seed, "lair life", _standing.get(cell, cell)]).randf()


## A life of the boss on `cell` won, the stop already charted: he runs `FLEE_STEPS` nodes on (`_flight`), the
## stop he stops on and the way there uncovered, or at his last life is won for good. Where he stands now.
func lair_won(cell: Vector2i) -> Vector2i:
	var first: Vector2i = _standing.get(cell, cell)
	var lives := lives_taken(cell) + 1
	var way: Array[Vector2i] = []
	if lives < LAIR_LIVES:
		way = _flight(cell, first, lives)
	var to: Vector2i = cell if way.is_empty() else way[-1]
	fled[first] = [to, lives, way]
	print("%s fell (%d of %d) and %s" % [EnemyRoster.lair_boss(lattice.envs[first]), lives, LAIR_LIVES,
			"ran to %s" % to if to != cell else "stays down"])
	for point: Vector2i in way:
		if not seen(point):
			_show(point, State.UNCHARTED)
	_find_lairs()
	if not way.is_empty() and Settings.animations != Settings.Anim.NONE:
		_run(EnemyRoster.lair_boss(lattice.envs[first]), cell, way)
	_redraw()
	return to


## A beaten `boss` running from `from` along `way` to the stop he will stand on (the user's, 2026-12-08). Its
## tween is bound to him under the map, which the fight disables, so he sets off once the map is back.
func _run(boss: String, from: Vector2i, way: Array[Vector2i]) -> void:
	var to := way[-1]
	_running[to] = true
	var actor := CombatActor.new()
	actor.setup_enemy(boss, LAIR_TALL)
	actor.set_meta(RUNNER, true)
	actor.position = map.cell_position(from) + LAIR_FEET
	map.chests.add_child(actor)
	actor.play("walk")
	var pace := PlayerToken.STEP_PX / PlayerToken.SECONDS_PER_TILE * FLEE_PACE
	var run := actor.create_tween()
	var at := actor.position
	for point: Vector2i in way:
		var next := map.cell_position(point) + LAIR_FEET
		# Every boss is drawn facing left (`CombatActor`), so a step right is mirrored; up or down keeps his way.
		if next.x != at.x:
			var facing := -1.0 if next.x > at.x else 1.0
			run.tween_callback(func() -> void: actor.scale.x = absf(actor.scale.x) * facing)
		run.tween_property(actor, "position", next, at.distance_to(next) / pace)
		at = next
	run.tween_callback(func() -> void:
		_running.erase(to)
		actor.queue_free()
		_redraw())


## The points a boss on `cell` runs along, the stop he lands on last, or none for nowhere to go: the nearest
## open stops `FLEE_STEPS` node steps on or further, in his own band of land, the deepest of them, one picked
## off the seed.
func _flight(cell: Vector2i, first: Vector2i, lives: int) -> Array[Vector2i]:
	var rng := _seeded([env_seed, "flee", first, lives])
	var band := ring_of(cell)
	var came: Dictionary[Vector2i, Array] = {cell: [cell, []]}
	var ring: Array[Vector2i] = [cell]
	for steps in range(1, FLEE_MOST + 1):
		var next_ring: Array[Vector2i] = []
		for at: Vector2i in ring:
			var nexts := next_nodes(at)
			for near: Vector2i in nexts:
				if came.has(near) or not is_land(near) or ring_of(near) != band:
					continue
				came[near] = [at, nexts[near]]
				next_ring.append(near)
		ring = next_ring
		var open := ring.filter(_may_flee_to) if steps >= FLEE_STEPS else []
		if open.is_empty():
			continue
		var deepest: int = open.map(steps_of).max()
		open = open.filter(func(stop: Vector2i) -> bool: return steps_of(stop) == deepest)
		var to: Vector2i = open[rng.randi() % open.size()]
		var way: Array[Vector2i] = [to]
		var at := to
		while at != cell:
			var back: Array = came[at]
			var between: Array = back[1]
			for i in range(between.size() - 1, -1, -1):
				way.push_front(between[i])
			at = back[0]
			if at != cell:
				way.push_front(at)
		return way
	return []


## Whether a fleeing boss may stand on `stop`: an uncharted stop of the land with nothing on it.
func _may_flee_to(stop: Vector2i) -> bool:
	return lattice.is_node(stop) and not charted(stop) and not lattice.towns.has(stop) and not has_chest(stop) \
			and stop != cave and stop != CENTER and not on_wall_ring(stop) and not _standing.has(stop)


## `cell`'s lair roll, or 1.0 where none may stand: only what never changes once the land is made (the cave,
## placed later, is `boss_at`'s, so placing it never brings back a lair it had kept away).
func _lair_roll(cell: Vector2i) -> float:
	if not lattice.stops.has(cell) or cell == CENTER or not is_land(cell) or lattice.towns.has(cell) \
			or on_wall_ring(cell) or steps_of(cell) < LAIR_MIN_DISTANCE:
		return 1.0
	return _seeded([env_seed, "lair", cell]).randf()


## The footprints leading in to the lair on `lair`, farthest first: TRAIL_LENGTH path points out from it,
## each a step further along the paths than the last, picked off the seed. Shorter where the paths end.
func trail_of(lair: Vector2i) -> Array[Vector2i]:
	var rng := _seeded([env_seed, "trail", lair])
	var dist := {lair: 0}
	var queue: Array[Vector2i] = [lair]
	var i := 0
	while i < queue.size():
		var at := queue[i]
		i += 1
		if int(dist[at]) >= TRAIL_LENGTH:
			continue
		for near: Vector2i in lattice.paths.get(at, []):
			if not dist.has(near):
				dist[near] = int(dist[at]) + 1
				queue.append(near)
	var way: Array[Vector2i] = []
	var at := lair
	for step in TRAIL_LENGTH:
		var next: Array[Vector2i] = []
		for near: Vector2i in lattice.paths.get(at, []):
			if dist.get(near) == step + 1 and is_land(near) and near != cave:
				next.append(near)
		if next.is_empty():
			break
		at = next[rng.randi() % next.size()]
		way.push_front(at)
	return way


## Every lair on made land and its trail, into `_tracks`. As the land grows and as a save loads.
## ponytail: scans every stop, like `nearest_chest`; only start-up and new land ask.
func _find_lairs() -> void:
	# A per-stop roll on open land; of two within LAIR_SPACING only the shallower (then the lower roll) stands,
	# won or not, so neither a charting nor land made deeper moves a lair. Asked once a growth: a check per
	# draw went through every stop for every stop.
	var rolled: Array[Array] = []
	for stop in lattice.stops:
		var roll := _lair_roll(stop)
		if roll < LAIR_CHANCE:
			rolled.append([steps_of(stop), roll, stop])
	rolled.sort()
	_lairs.clear()
	for entry in rolled:
		var stop: Vector2i = entry[2]
		if _lairs.keys().all(func(other: Vector2i) -> bool: return Chart.gap(stop, other) > LAIR_SPACING):
			_lairs[stop] = true
	_standing.clear()
	for lair in _lairs:
		_standing[fled[lair][0] if fled.has(lair) else lair] = lair
	_tracks.clear()
	for at in _standing:
		if boss_at(at).is_empty():
			continue
		# One that has run leaves his prints along the way he ran, from the stop he fell on.
		var first := _standing[at]
		var way: Array[Vector2i] = trail_of(first)
		if fled.has(first):
			way.assign(fled[first][2].slice(0, -1))
		for step in way.size():
			var toward := way[step + 1] if step + 1 < way.size() else at
			_tracks.get_or_add(way[step], []).append([at, toward, step])


## The footprint sheet of `boss` (`tools/boss_tracks.py`'s `path_of`).
static func tracks_path(boss: String) -> String:
	return TRACKS_ROOT + boss.to_lower().replace(" ", "_") + ".png"


## What the land on `cell` does to its own fight (`TileMods`), derived like `has_chest`: nothing where the
## fight is a set piece.
func mods_of(cell: Vector2i) -> Array[String]:
	if not _is_open(cell) or has_chest(cell) or on_wall_ring(cell) or not boss_at(cell).is_empty():
		return []
	return TileMods.for_cell(env_seed, cell, ring_of(cell))


## The chest nearest the player, fog or not; NO_CELL for none. `unseen_only` leaves out one already drawn:
## a fortuneteller pointing at it would be selling what is in plain sight.
## ponytail: scans every stop, so call it on arrival rather than per frame.
func nearest_chest(unseen_only := false) -> Vector2i:
	var best := HexMap.NO_CELL
	var best_steps := -1
	for cell in lattice.stops:
		if not has_chest(cell) or (unseen_only and seen(cell)):
			continue
		var steps := Chart.gap(player_cell, cell)
		if best_steps == -1 or steps < best_steps:
			best = cell
			best_steps = steps
	return best


## The lair whose standing boss is nearest the player, by the stop it was rolled on (as `fled` keys it), fog or
## not; NO_CELL for none. `unseen_only` leaves out one whose boss is already drawn (`_draw_lair`).
func nearest_lair(unseen_only := false) -> Vector2i:
	var best := HexMap.NO_CELL
	var best_steps := -1
	for at in _standing:
		if boss_at(at).is_empty() or (unseen_only and seen(at)):
			continue
		var steps := Chart.gap(player_cell, at)
		if best_steps == -1 or steps < best_steps:
			best = _standing[at]
			best_steps = steps
	return best


## Where the boss of the lair rolled on `lair` stands now, NO_CELL once he is won for good or for no lair.
func lair_stand(lair: Vector2i) -> Vector2i:
	var at: Vector2i = fled[lair][0] if fled.has(lair) else lair
	return at if _standing.get(at, HexMap.NO_CELL) == lair and not boss_at(at).is_empty() else HexMap.NO_CELL


## Every environment made on land within `steps` hexes (`SPELL_TILES` tiles each) of `cell`, seen or not, and
## no shallower than `least` (a node level): what a bounty board posts. Land is only what stands inside the
## next wall. ponytail: scans the made land, so ask it on walking into a town.
func envs_within(cell: Vector2i, steps: int, least := 1) -> PackedStringArray:
	var found := PackedStringArray()
	for near in lattice.envs:
		if is_land(near) and level_of(near) >= least and Chart.gap(cell, near) <= steps * SPELL_TILES \
				and not (lattice.envs[near] in found):
			found.append(lattice.envs[near])
	return found


## Every chest again, for when the dev's `Settings.show_all_chests` changes.
func redraw_chests() -> void:
	_redraw()


## Every lair's boss and trail again, for when the dev's `Settings.show_all_bosses` changes.
func redraw_lairs() -> void:
	_redraw()


## Whether a standing lair is out of the fog (the guide's Bosses).
## ponytail: walks every trail point; asked only until the first lair is seen.
func lair_in_sight() -> bool:
	for steps: Array in _tracks.values():
		for step: Array in steps:
			if seen(step[0]) and not boss_at(step[0]).is_empty():
				return true
	return false


func state(cell: Vector2i) -> State:
	return _states.get(cell, State.HIDDEN)


func charted(cell: Vector2i) -> bool:
	return state(cell) == State.CHARTED


func seen(cell: Vector2i) -> bool:
	return state(cell) != State.HIDDEN


## A node of the land or the standing wall within `reach()` node steps of a charted node along the paths,
## seen or not (the first stop into the fog is taken blind), or what `distant` adds; never while walking.
func can_chart(cell: Vector2i) -> bool:
	if walking:
		return false
	var steps := reach()
	if steps != _chartable_reach:
		_chartable.clear()
		_chartable_reach = steps
	if _chartable.is_empty():
		_chartable = _reachable(steps, false)
		if distant:
			_chartable.merge(_reachable(-1, true))
	return _chartable.has(cell)


func reach() -> int:
	return maxi(1, int(dark_reach.call())) if dark_reach.is_valid() else 1


## The nodes a path leads to from `cell` without crossing another, each with the points between (bends and
## meetings of paths, which are walked through and never fought), the fewest of them where two ways lead
## to one node. A search through every branch, so it is the same asked from either end.
func next_nodes(cell: Vector2i) -> Dictionary[Vector2i, Array]:
	var out: Dictionary[Vector2i, Array] = {}
	var came: Dictionary[Vector2i, Vector2i] = {cell: cell}
	var queue: Array[Vector2i] = [cell]
	var i := 0
	while i < queue.size():
		var at := queue[i]
		i += 1
		for next: Vector2i in lattice.paths.get(at, []):
			if came.has(next):
				continue
			came[next] = at
			if not lattice.is_node(next):
				queue.append(next)
				continue
			var between: Array[Vector2i] = []
			var back := at
			while back != cell:
				between.push_front(back)
				back = came[back]
			out[next] = between
	return out


## Auto-chart's next fight (the Nightwalkers' button, the user's 2026-12-09): the first node of the way to the
## deepest node `steps` or fewer node steps from the charted land, of those the fewest fights away; the standing
## wall included, which ends a way. NO_CELL when there is none or the player is walking.
func delve_step(steps: int) -> Vector2i:
	if walking or steps < 1:
		return HexMap.NO_CELL
	var found := _reachable(steps, false)
	var best := HexMap.NO_CELL
	for cell in found:
		if best == HexMap.NO_CELL or steps_of(cell) > steps_of(best) \
				or (steps_of(cell) == steps_of(best) and found[cell] < found[best]):
			best = cell
	if best == HexMap.NO_CELL:
		return best
	return _way_in(best, steps, false)[1]


## Every node `steps` or fewer node steps from the charted land, out across the land between -- or, `seen_only`,
## every seen node the charted land reaches across seen nodes, however far -- with the steps it takes.
func _reachable(steps: int, seen_only: bool) -> Dictionary[Vector2i, int]:
	var ring: Array[Vector2i] = []
	for cell: Vector2i in _states:
		if charted(cell) and lattice.is_node(cell):
			ring.append(cell)
	var found: Dictionary[Vector2i, int] = {}
	var step := 0
	while not ring.is_empty() and (steps < 0 or step < steps):
		var next_ring: Array[Vector2i] = []
		for at in ring:
			for next in next_nodes(at):
				if found.has(next) or charted(next) or is_wasteland(next) or (seen_only and not seen(next)):
					continue
				found[next] = step + 1
				# Land only goes on: the wall is where a way ends, never what it crosses.
				if is_land(next):
					next_ring.append(next)
		ring = next_ring
		step += 1
	return found


## The way onto `cell`: the charted node it starts on, the uncharted nodes between, `cell` last, each fought
## for in turn (the main scene's `_dark_way`). The fewest nodes, and of those the start the player is
## fewest steps from. Empty when there is no way.
func dark_path(cell: Vector2i) -> Array[Vector2i]:
	var path := _way_in(cell, reach(), false)
	if path.is_empty() and distant and seen(cell):
		path = _way_in(cell, -1, true)
	return path


func _way_in(cell: Vector2i, steps: int, seen_only: bool) -> Array[Vector2i]:
	var came_from: Dictionary[Vector2i, Vector2i] = {cell: cell}
	var ring: Array[Vector2i] = [cell]
	var step := 0
	while not ring.is_empty() and (steps < 0 or step < steps):
		var starts: Array[Vector2i] = []
		var next_ring: Array[Vector2i] = []
		for at in ring:
			for next in next_nodes(at):
				if came_from.has(next):
					continue
				if charted(next):
					came_from[next] = at
					starts.append(next)
				elif is_land(next) and (seen(next) if seen_only else step + 1 < steps):
					came_from[next] = at
					next_ring.append(next)
		if not starts.is_empty():
			var best := starts[0]
			var best_steps := -1
			for start in starts:
				var walk := 0 if start == player_cell else route_to(start).size()
				if best_steps == -1 or walk < best_steps:
					best = start
					best_steps = walk
			var path: Array[Vector2i] = [best]
			while path[-1] != cell:
				path.append(came_from[path[-1]])
			return path
		ring = next_ring
		step += 1
	return []


## The charted node `dark_path(cell)` starts from, NO_CELL when there is no way.
func chart_from(cell: Vector2i) -> Vector2i:
	var path := dark_path(cell)
	return HexMap.NO_CELL if path.is_empty() else path[0]


func can_farm(cell: Vector2i) -> bool:
	return not walking and can_farm_ground(cell)


func can_farm_ground(cell: Vector2i) -> bool:
	return charted(cell) and lattice.is_node(cell) and town_tier(cell) == -1 and cell != cave


## The farmable node deepest in, where the hero camps while the game is shut; NO_CELL before any.
func best_farm() -> Vector2i:
	var best := HexMap.NO_CELL
	for cell in _states:
		if can_farm_ground(cell) and (best == HexMap.NO_CELL or steps_of(cell) > steps_of(best)):
			best = cell
	return best


## -1 for no town, and for one under the ice: it is not there yet as far as anyone can tell.
func town_tier(cell: Vector2i) -> int:
	return lattice.towns.get(cell, -1) if is_land(cell) else -1


func can_enter_cave(cell: Vector2i) -> bool:
	return not walking and cave != HexMap.NO_CELL and cell == cave and charted(cell) and cell == player_cell


## Puts this world's cave down, once: on a stop within `CAVE_NEAR` node steps of `near`, the wall point just
## broken (`breach`), on the land beyond it -- never on a wall's column, a settlement or the start (the
## user's, 2026-10-09). Chosen off the map seed. Returns whether it was put down now.
func place_cave(near: Vector2i) -> bool:
	if cave != HexMap.NO_CELL or near == HexMap.NO_CELL:
		return false
	var cells: Array[Vector2i] = []
	for cell in lattice.along(near, CAVE_NEAR):
		if lattice.stops.has(cell) and steps_of(cell) > steps_of(near) and not on_wall_ring(cell) \
				and not lattice.towns.has(cell):
			cells.append(cell)
	if cells.is_empty():
		return false
	cells.sort()
	cave = cells[_seeded([env_seed, "cave"]).randi() % cells.size()]
	_chartable.clear()
	# A node already seen was named for its land (`name_of`): it is named again, for the cave.
	_names.erase(cave)
	if seen(cave):
		name_of(cave)
	_redraw()
	return true


func can_visit(cell: Vector2i) -> bool:
	return not walking and charted(cell) and cell == player_cell and town_tier(cell) != -1


func can_move_to(cell: Vector2i) -> bool:
	return not walking and charted(cell) and lattice.is_node(cell) and cell != player_cell \
			and not route_to(cell).is_empty()


## The charted points the player would cross to `cell`, bends and all, `cell` last and the point they stand
## on left out. Empty when no way leads there.
func route_to(cell: Vector2i) -> Array[Vector2i]:
	if not charted(cell) or cell == player_cell:
		return []
	# Stood on a node not yet charted (a fight's, `walk_onto`), the bends back to a charted node beside it
	# are the way off it.
	var off: Dictionary[Vector2i, bool] = {}
	if not charted(player_cell):
		var near := next_nodes(player_cell)
		for node in near:
			if charted(node):
				for bend: Vector2i in near[node]:
					off[bend] = true
	var came_from: Dictionary[Vector2i, Vector2i] = {player_cell: player_cell}
	var queue: Array[Vector2i] = [player_cell]
	var i := 0
	while i < queue.size():
		var at := queue[i]
		i += 1
		for next: Vector2i in lattice.paths.get(at, []):
			if not (charted(next) or off.has(next)) or came_from.has(next):
				continue
			came_from[next] = at
			if next == cell:
				var route: Array[Vector2i] = []
				var back := cell
				while back != player_cell:
					route.push_front(back)
					back = came_from[back]
				return route
			queue.append(next)
	return []


## Returns the points the walk will cross, empty if it didn't start.
func move_to(cell: Vector2i) -> Array[Vector2i]:
	if walking or not charted(cell) or cell == player_cell:
		return []
	var route := route_to(cell)
	map.player.walk(route)
	return route


## Walks to the charted node a path leads from to `cell`, then along it onto `cell`, where `player_cell`
## stands on uncharted land until the fight is decided. Returns the points crossed, empty if the walk
## didn't start: it never does for a node further into the dark, whose way is fought for a node at a time.
func walk_onto(cell: Vector2i) -> Array[Vector2i]:
	if not can_chart(cell):
		return []
	var path := dark_path(cell)
	if path.size() != 2:
		return []
	var route := route_to(path[0])
	route.append_array(next_nodes(path[0])[cell])
	route.append(cell)
	map.player.walk(route)
	return route


## Every `is_home` but the one underfoot. A scan: ask on a press, never per frame.
func homes() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for cell: Vector2i in _states:
		if cell != player_cell and is_home(cell):
			cells.append(cell)
	return cells


## Whether the fortuneteller's homecoming can land on `cell`.
func is_home(cell: Vector2i) -> bool:
	return charted(cell) and (town_tier(cell) != -1 or cell == cave)


## Puts the player down on `cell` with no walk. Returns whether it happened, so the spell is never
## charged for a cell it could not take.
func jump_to(cell: Vector2i) -> bool:
	if walking or cell == player_cell or not is_home(cell):
		return false
	map.player.set_cell(cell)
	_on_player_arrived(cell)
	return true


func _on_player_arrived(cell: Vector2i) -> void:
	player_cell = cell
	arrived.emit(cell)


## The whole wall falls: the land reaches `wall_step` columns deeper, and what lies past is no longer
## wasteland but land, uncharted under the fog until seen.
func _break_wall() -> void:
	Juice.sound(WALL_FALL_SOUND)
	land_radius += wall_step
	_chartable.clear()


## After the chart has made land: what lies on it is found, and the camera's bounds.
func _land_grew() -> void:
	var low := Vector2i(1 << 30, 1 << 30)
	var high := -low
	for block in lattice.blocks:
		var r := lattice.block_rect(block)
		low = low.min(r.position)
		high = high.max(r.end)
	rect = Rect2i(low, high - low)
	_find_chests()
	_find_lairs()
	_redraw()


## Charts `cell`, shows the paths within `sight` node steps of it as uncharted (at none or less, the runs
## leading on but no node), and the player arrives or sets off for it. The caller reads the torch as it
## charts and never again. Returns how many nodes newly showed, or -1 if it can't be charted.
func chart(cell: Vector2i, sight := 1) -> int:
	if not can_chart(cell):
		return -1
	# Beside the charted land, the node alone. Further into the dark only the dev's skip comes here,
	# and it takes the whole way at once, so charted land still never stands apart.
	var way := dark_path(cell)
	if is_wall(cell):
		breach = cell
		_break_wall()
	for k in range(1, way.size()):
		for between: Vector2i in next_nodes(way[k - 1])[way[k]]:
			_show(between, State.CHARTED)
		_show(way[k], State.CHARTED)
	var shown_now := 0
	for step in way.slice(1):
		shown_now += _reveal_around(step, maxi(sight, 0))
	var blocks := lattice.blocks.size()
	for step in way.slice(1):
		lattice.grow_around(step)
	if lattice.blocks.size() != blocks:
		_land_grew()
	else:
		_redraw()
	# The fight was fought standing on it (`walk_onto`), so that is an arrival. Otherwise -- the dev's
	# skip -- the walk follows.
	if cell == player_cell:
		_on_player_arrived(cell)
	else:
		move_to(cell)
	return shown_now


## The fortuneteller's scour: every path point within `FortuneTeller.SCOUR_RADIUS` lattice steps of
## `center`. Returns how many nodes showed, 0 when the spell would do nothing.
func scour(center: Vector2i) -> int:
	var shown_now := 0
	for cell in HexMap.near(center, FortuneTeller.SCOUR_RADIUS * SPELL_TILES):
		if lattice.paths.has(cell) and not seen(cell) and not is_wasteland(cell):
			_show(cell, State.UNCHARTED)
			shown_now += 1 if lattice.is_node(cell) else 0
	if shown_now > 0:
		_redraw()
	return shown_now


## Shows every unseen path point within `radius` node steps of `center` along the paths as uncharted, as far
## as the standing wall and never past it, and returns how many nodes. Sight ends on the farthest nodes: the
## corridor running on past them into the dark (`along`'s tiles a full `radius` off that are no node) stays
## unseen, or the light it gives would uncover land round a path that is not drawn (the user's, 2026-11-07).
## Seen points are left alone: `_show` would put a charted one back under the veil.
func _reveal_around(center: Vector2i, radius: int) -> int:
	var shown_now := 0
	var reached := lattice.along(center, radius, land_radius + 1)
	for cell in reached:
		if not seen(cell) and (reached[cell] < radius or lattice.is_node(cell)):
			_show(cell, State.UNCHARTED)
			shown_now += 1 if lattice.is_node(cell) else 0
	return shown_now


## The fortuneteller's roads: every settlement in `cell`'s band of land, and the paths
## `FortuneTeller.ROADS_RADIUS` round it, come out uncharted. Returns how many nodes did.
func reveal_ring_towns(cell: Vector2i) -> int:
	var ring := ring_of(cell)
	var shown_now := 0
	for town in lattice.towns:
		if is_land(town) and ring_of(town) == ring:
			if not seen(town):
				_show(town, State.UNCHARTED)
				shown_now += 1
			shown_now += _reveal_around(town, FortuneTeller.ROADS_RADIUS)
	_redraw()
	return shown_now


## For tests and screenshots: the whole land charted, the wall and what lies past it seen.
func reveal_all() -> void:
	for cell in lattice.paths:
		_show(cell, State.CHARTED if is_land(cell) else State.UNCHARTED)
	_redraw()


## What the player knows of a point. A node is named the moment it is first seen.
func _show(cell: Vector2i, to: State) -> void:
	if state(cell) == to:
		return
	if lattice.is_node(cell):
		name_of(cell)
	_states[cell] = to
	_chartable.clear()


## The chart again as it now stands, and every chest, lair, trail and the cave on it.
func _redraw() -> void:
	var now_charted: Dictionary[Vector2i, bool] = {}
	var now_seen: Dictionary[Vector2i, bool] = {}
	for cell in _states:
		now_seen[cell] = true
		if _states[cell] == State.CHARTED:
			now_charted[cell] = true
	map.view.show_chart(lattice, now_charted, now_seen, walls_fallen())
	for child in map.chests.get_children():
		if child.name != HexMap.CAVE_NODE and not child.has_meta(RUNNER):
			child.free()
	for cell in lattice.stops:
		_draw_chest(cell)
		_draw_lair(cell)
	for cell in _tracks:
		_draw_tracks(cell)
	if cave != HexMap.NO_CELL and is_land(cave) and seen(cave):
		map.set_cave(cave, env_at(cave), charted(cave))


func _draw_chest(cell: Vector2i) -> void:
	if not ((seen(cell) or Settings.show_all_chests()) and has_chest(cell)):
		return
	var sprite := Sprite2D.new()
	var texture := AtlasTexture.new()
	texture.atlas = load(CHEST_TEXTURE)
	texture.region = CHEST_REGION
	sprite.texture = texture
	sprite.position = map.cell_position(cell)
	map.chests.add_child(sprite)


## A lair's boss standing on its stop once seen (anywhere under the dev's `Settings.show_all_bosses()`), in
## its idle; gone as the lair is won.
func _draw_lair(cell: Vector2i) -> void:
	var boss := boss_at(cell) if seen(cell) or Settings.show_all_bosses() else ""
	if boss.is_empty() or _running.has(cell):
		return
	var actor := CombatActor.new()
	actor.setup_enemy(boss, LAIR_TALL)
	actor.position = map.cell_position(cell) + LAIR_FEET
	map.chests.add_child(actor)


## The footprints on a seen point, of every lair still standing whose trail crosses it: TRACK_PRINTS a
## step, from its middle toward the next, the feet in turn all the way along.
func _draw_tracks(cell: Vector2i) -> void:
	if not (seen(cell) or Settings.show_all_bosses()) or not _tracks.has(cell):
		return
	var prints := Node2D.new()
	var from := map.cell_position(cell)
	for step: Array in _tracks[cell]:
		var boss := boss_at(step[0])
		if boss.is_empty():
			continue
		var sheet: Texture2D = load(tracks_path(boss))
		var way := map.cell_position(step[1]) - from
		var heading := posmod(roundi(rad_to_deg(way.angle()) / 60.0), 6)
		var right := Vector2(-way.y, way.x).normalized()
		for at in TRACK_PRINTS:
			var foot := (int(step[2]) * TRACK_PRINTS + at) % 2
			var texture := AtlasTexture.new()
			texture.atlas = sheet
			texture.region = Rect2((heading * 2 + foot) * TRACK_CELL, 0, TRACK_CELL, TRACK_CELL)
			var sprite := Sprite2D.new()
			sprite.texture = texture
			sprite.position = from + way * at / TRACK_PRINTS + right * (TRACK_SPREAD if foot else -TRACK_SPREAD)
			prints.add_child(sprite)
	if prints.get_child_count() == 0:
		prints.free()
		return
	map.chests.add_child(prints)
