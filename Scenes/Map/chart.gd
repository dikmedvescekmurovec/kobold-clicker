class_name Chart
extends RefCounted
## The Delve chart, made to the user's spec ("Delve-Style Maze Generation: Node Placement & Connection Spec",
## 2026-11-06; Scenes/Map/DESIGN.md: "The chart's maze (2026-11-06)"). Nodes sit on a jittered grid of cells,
## one at most a cell; corridors are orthogonal runs of tiles between them, at most two bends, never merging;
## a spanning tree keeps every node reachable and some edges come back as loops; short stubs end in dead
## ends. A point is a tile (depth, lateral), 16 px; cell (cx, cy) is centred on tile (5 cx, 5 cy), so the
## start is tile (0, 0). Depth is the cell column (`depth_of`). The map is MAP_H_CELLS cells across and
## endless in depth, made in chunks `wall_step` columns wide that meet only at the border nodes on the
## column between them -- the wall's line -- so a chunk is made from the seed alone, in any order.

const START := Vector2i.ZERO
const NO_POINT := Vector2i(-99999, -99999)
const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
## Columns a chunk is wide under the plain walls (`WALL_STEP`): one wall band.
const BAND := 12
## The spec's numbers (its "starting values; tune them by eye"). Cells of 5 tiles, 20 across (about the 96 tiles
## the user's 16 cells of 6 were), and fewer left empty: about 30% more nodes a column (the user's, 2026-11-09).
const CELL_TILES := 5
const MAP_H_CELLS := 20
const JITTER := 0.35
const EMPTY_RATE := 0.10
const EDGE_EMPTY := 0.1     # added on the first and last rows, so the map's edge is ragged
const DIAG_RATE := 0.25
const H_BIAS := 0.6
const DIAG_BIAS := 1.3
const LOOP_RATE := 0.2
const LOOP_MIN_HOPS := 3
const STUB_RATE := 0.12
const STUB_MIN := 2
const STUB_MAX := 4
const STUB_BEND := 0.3
const TURN_COST := 3.0
## Every row of a wall's line holds a node, so every node in a column beside a wall has one in its own row to run
## to (`_wall_links`; the user's, 2026-11-09).
const BORDER_RATE := 1.0
## The first band is a funnel (the user's sketch, 2026-12-04): the start alone in its column, then a column's rows
## held to MAP_H_CELLS * (column / wall_step) ^ FUNNEL_POWER round the start's, so one line splits and widens to
## the whole strip at the first wall and the player is drawn deeper. A column of FUNNEL_FULL rows or fewer leaves
## no cell empty, so the line never breaks. The power is mine, unplayed.
const FUNNEL_POWER := 2.0
const FUNNEL_FULL := 2
## The first nodes are one straight line (the user's, 2026-12-11): columns 1 to INTRO_NODES hold a node each on the
## start's row, unjittered, nothing branches or runs beside them, and the last is the start village. A chart saved
## before then keeps the funnel it had and its village FUNNEL_TOWN_STEPS out (`old_funnel`).
const INTRO_NODES := 5
## What a tree edge that cannot route clear pays to cross a laid corridor (each crossing becomes a junction),
## and more for a tile beside one: so it crosses square-on rather than running alongside.
const CROSS_COST := 25.0
const BESIDE_COST := 40.0
## Tiles a junction made at a crossing, or a stub's end, keeps from every other node: the least two neighbouring
## cells' nodes keep (a cell less a tile of jitter each), so no two stops crowd (the user's, 2026-11-11).
const MIN_GAP := 3
## A stop's chance of each tier, the fortress rolled first: the hex map's per-spot chances times the hexes of
## land a node stands for (a 96 px cell is about 3.4 hexes). Mine, unplayed.
const TIER_CHANCES := {TownWorld.Tier.FORTRESS: 0.0035, TownWorld.Tier.MEDIUM: 0.017, TownWorld.Tier.SMALL: 0.034}
## The start village stands this many node steps along the paths from the start, the intro line's last (the user's,
## 2026-12-11), and no other town is within as many columns. An `old_funnel` chart's stands FUNNEL_TOWN_STEPS out
## (2026-12-10), and an `old_start` chart's on column OLD_START_DEPTH.
const START_TOWN_STEPS := INTRO_NODES
const FUNNEL_TOWN_STEPS := 3
const OLD_START_DEPTH := 2
## The strip's first and last rows of tiles.
const STRIP_TOP := -(MAP_H_CELLS / 2) * CELL_TILES - CELL_TILES / 2
const STRIP_BOTTOM := (MAP_H_CELLS / 2) * CELL_TILES - CELL_TILES / 2 - 1
## Columns round a point whose chunks are made before anything there is shown.
const REACH := 6
## The environments' noise: cells a wave spans, and where temperature, moisture and roughness split the land,
## set off the noises' measured quantiles so each environment covers about a sixth: ice the coldest sixth,
## desert the hot third's dry half, mountains a quarter of the rest and dirt, grass and forest its thirds by
## wetness. Desert wants heat and ice cold, with the middle band between, so the two never touch.
const BIOME_CELLS := 7.0
const COLD := 0.332
const HOT := 0.576
const DESERT_DRY := 0.5
const ROUGH := 0.621
const WET := 0.61
const DRY := 0.47

var seed_value: int
## Columns from one ice wall to the next: `BAND`, or 6 under the Ring of Walls. Chunks are this wide, so a
## wall stands on every border column.
var wall_step := BAND
## Every tile of a made chunk's land: its environment.
var envs: Dictionary[Vector2i, String] = {}
## Every tile a corridor runs through, and the tiles it runs on to.
var paths: Dictionary[Vector2i, Array] = {}
## Every node: a junction, a dead end, a border node (on a wall's column), the start.
var nodes: Dictionary[Vector2i, bool] = {}
## The nodes off the walls' columns: what is fought for and what a town, a chest or a lair may stand on.
var stops: Dictionary[Vector2i, bool] = {}
## Stops holding a town: TownWorld.Tier.
var towns: Dictionary[Vector2i, int] = {}
## The chunks made, as Vector2i(k, 0).
var blocks: Dictionary[Vector2i, bool] = {}
var start_town := NO_POINT
## Whether the start village and the towns kept out round it stand as before 2026-12-10: a save without the key.
var old_start := false
## Whether the first band is the funnel of 2026-12-04 with no intro line: a save without the key, or an `old_start` one.
var old_funnel := false


static func create(seed_value: int, wall_step := BAND) -> Chart:
	var chart := Chart.new()
	chart.seed_value = seed_value
	chart.wall_step = wall_step
	chart.grow_around(START)
	return chart


## A tile's cell column: its depth, what every growth, level and wall reads.
static func depth_of(point: Vector2i) -> int:
	return floori((point.x + CELL_TILES / 2.0) / CELL_TILES)


static func cell_of(point: Vector2i) -> Vector2i:
	return Vector2i(depth_of(point), floori((point.y + CELL_TILES / 2.0) / CELL_TILES))


static func gap(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)


func is_wall(depth: int) -> bool:
	return depth > 0 and depth % wall_step == 0


func is_node(point: Vector2i) -> bool:
	return nodes.has(point)


## The chunk a tile's land is made with (its border column belongs to the chunk it opens).
func block_of(point: Vector2i) -> Vector2i:
	return Vector2i(floori(depth_of(point) / float(wall_step)), 0)


## A chunk's land in tiles: its columns, the whole strip across.
@warning_ignore("integer_division")
func block_rect(block: Vector2i) -> Rect2i:
	var half := CELL_TILES / 2
	return Rect2i(block.x * wall_step * CELL_TILES - half, -MAP_H_CELLS / 2 * CELL_TILES - half,
			wall_step * CELL_TILES, MAP_H_CELLS * CELL_TILES)


## Makes every chunk from the start's out to REACH columns past `point`. A chunk is made from the seed alone,
## so the order never matters; the start village goes down with the chunk that holds it.
func grow_around(point: Vector2i) -> void:
	var last := floori((depth_of(point) + REACH) / float(wall_step))
	for k in range(0, last + 1):
		if not blocks.has(Vector2i(k, 0)):
			make_block(Vector2i(k, 0))


## Node steps from `from` along the paths, as far as `limit`: a node costs a step to enter, a tile of corridor
## nothing. Nothing deeper than `deepest` columns (-1: no bound). Sight is this.
func along(from: Vector2i, limit: int, deepest := -1) -> Dictionary[Vector2i, int]:
	var dist: Dictionary[Vector2i, int] = {from: 0}
	var queue: Array[Vector2i] = [from]   # 0-1 BFS: a free step goes to the front
	while not queue.is_empty():
		var point: Vector2i = queue.pop_front()
		for next: Vector2i in paths.get(point, []):
			if deepest >= 0 and depth_of(next) > deepest:
				continue
			var cost := dist[point] + (1 if is_node(next) else 0)
			if cost <= limit and cost < dist.get(next, 1 << 30):
				dist[next] = cost
				if is_node(next):
					queue.push_back(next)
				else:
					queue.push_front(next)
	return dist


## The seed and the chunks made: everything else is made again from them, the same.
func to_dict() -> Dictionary:
	var made: Array[int] = []
	for block in blocks:
		made.append(block.x)
	made.sort()
	return {"seed": seed_value, "wall_step": wall_step, "chunks": made, "old_start": old_start,
			"old_funnel": old_funnel}


## A chart from `to_dict`'s shape, or null with the reason in `problem` when anything in it is not that.
static func from_dict(data: Variant, problem: Array = []) -> Chart:
	if typeof(data) != TYPE_DICTIONARY:
		return _refuse(problem, "the chart is not a dictionary")
	var d: Dictionary = data
	for key: String in ["seed", "wall_step"]:
		if typeof(d.get(key)) not in [TYPE_INT, TYPE_FLOAT]:
			return _refuse(problem, "the chart's %s is not a number" % key)
	if not TownWorld.is_numbers(d.get("chunks")):
		return _refuse(problem, "the chart's chunks are not numbers")
	var chart := Chart.new()
	chart.seed_value = int(d.seed)
	chart.wall_step = int(d.wall_step)
	if chart.wall_step <= 0:
		return _refuse(problem, "the chart's walls stand no distance apart")
	chart.old_start = typeof(d.get("old_start")) != TYPE_BOOL or d.old_start
	chart.old_funnel = chart.old_start or typeof(d.get("old_funnel")) != TYPE_BOOL or d.old_funnel
	for k: Variant in d.chunks:
		if int(k) < 0:
			return _refuse(problem, "the chart has a chunk behind the start")
		chart.make_block(Vector2i(int(k), 0))
	return chart


static func _refuse(problem: Array, reason: String) -> Chart:
	problem.append(reason)
	return null


# --------------------------------------------------------------------------- one chunk, made to the spec

## Lays out chunk `block.x`: its land, its nodes, the corridors between them, its stubs and its towns.
func make_block(block: Vector2i) -> void:
	if blocks.has(block) or block.x < 0:
		return
	blocks[block] = true
	var k := block.x
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, "chunk", k])
	_make_land(block)
	var made := _Made.new()
	if k == 0:
		made.shut_before = _intro() * CELL_TILES
	# Step 1: the border columns either side, shared with the neighbours, and the cells between.
	for node in _border_nodes(k) + _border_nodes(k + 1):
		made.add_node(node)
	_place_nodes(k, made, rng)
	# Steps 2 and 3: candidate edges, a spanning tree of them, some loops back.
	# Every node beside a wall runs to it, those links in the tree before any other edge and laid first, so
	# they run straight and the rest go round them.
	var chosen := _choose_edges(made, _candidates(k, made, rng), rng, _wall_links(k, made))
	# Step 4: corridors, tree edges first.
	var low := k * wall_step * CELL_TILES
	var high := (k + 1) * wall_step * CELL_TILES
	for edge: Array in chosen:
		var route := _route(edge[0], edge[1], made, low, high, rng, edge[2], false)
		if not route.is_empty():
			made.lay(route)
	_join_up(made, low, high, rng)
	# Step 5: stubs that lead nowhere.
	_add_stubs(made, low, high, rng)
	# Into the chart: corridors join the neighbours' only at the shared border nodes.
	for point in made.adjacency:
		for next: Vector2i in made.adjacency[point]:
			_link(point, next)
	var fresh: Array[Vector2i] = []
	for node in made.nodes:
		if not paths.has(node):
			paths[node] = []
		nodes[node] = true
		if not is_wall(depth_of(node)):
			if not stops.has(node):
				fresh.append(node)
			stops[node] = true
	fresh.sort()
	_settle_towns(fresh, rng)
	if k == 0:
		_plant_start_town()


## The border column between chunk `k - 1` and chunk `k` (column `k * wall_step`): BORDER_RATE of its rows
## hold a node, at least two, made from its own seed so both chunks find the same. Column 0, the funnel's mouth,
## holds the start alone at tile (0, 0).
@warning_ignore("integer_division")
func _border_nodes(k: int) -> Array[Vector2i]:
	if k == 0:
		return [START]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, "border", k])
	var x := k * wall_step * CELL_TILES
	var out: Array[Vector2i] = []
	var reach := _max_offset()
	for cy in range(-MAP_H_CELLS / 2, MAP_H_CELLS / 2):
		var roll := rng.randf()
		var oy := rng.randi_range(-reach, reach)
		if roll < BORDER_RATE:
			out.append(Vector2i(x, cy * CELL_TILES + oy))
	while out.size() < 2:   # always two crossings at least
		var cy := rng.randi_range(-MAP_H_CELLS / 2, MAP_H_CELLS / 2 - 1)
		var at := Vector2i(x, cy * CELL_TILES)
		if not out.has(at):
			out.append(at)
	return out


@warning_ignore("integer_division")
func _max_offset() -> int:
	return mini(floori(JITTER * CELL_TILES), CELL_TILES / 2 - 1)


## The first and last cell rows a column's nodes may stand in: the whole strip but in the first band's funnel.
@warning_ignore("integer_division")
func _rows(cx: int) -> Vector2i:
	var count := MAP_H_CELLS
	if cx <= _intro():
		count = 1
	elif cx < wall_step:
		count = clampi(roundi(MAP_H_CELLS * pow(cx / float(wall_step), FUNNEL_POWER)), 1, MAP_H_CELLS)
	return Vector2i(-count / 2, -count / 2 + count - 1)


## One node at most a cell of the chunk's inner columns (inside the funnel), jittered off the cell's middle; some
## cells empty (more on the first and last rows), and no 2x2 block of cells left empty.
@warning_ignore("integer_division")
func _place_nodes(k: int, made: _Made, rng: RandomNumberGenerator) -> void:
	var reach := _max_offset()
	var first := k * wall_step + 1
	var last := (k + 1) * wall_step - 1
	var top := -MAP_H_CELLS / 2
	var bottom := MAP_H_CELLS / 2 - 1
	var filled: Dictionary[Vector2i, bool] = {}
	for cx in range(first, last + 1):
		var rows := _rows(cx)
		for cy in range(rows.x, rows.y + 1):
			var empty := EMPTY_RATE + (EDGE_EMPTY if cy == top or cy == bottom else 0.0)
			if rows.y - rows.x + 1 <= FUNNEL_FULL:
				empty = 0.0
			var skip := rng.randf() < empty
			var offset := Vector2i(rng.randi_range(-reach, reach), rng.randi_range(-reach, reach))
			if cx <= _intro():
				offset = Vector2i.ZERO
			if not skip:
				made.add_node(Vector2i(cx, cy) * CELL_TILES + offset)
				filled[Vector2i(cx, cy)] = true
	for cx in range(first, last):
		for cy in range(top, bottom):
			var square: Array[Vector2i] = [Vector2i(cx, cy), Vector2i(cx + 1, cy), Vector2i(cx, cy + 1),
					Vector2i(cx + 1, cy + 1)]
			var open := func(cell: Vector2i) -> bool:
				return not filled.has(cell) and cell.y >= _rows(cell.x).x and cell.y <= _rows(cell.x).y
			if square.all(open):
				var cell: Vector2i = square[rng.randi_range(0, 3)]
				made.add_node(cell * CELL_TILES)
				filled[cell] = true


## Each node to the nearest node right and down within two cells, and now and then a diagonal neighbour:
## [a, b, weight]. Horizontal weighs H_BIAS, so the main routes run deeper.
func _candidates(k: int, made: _Made, rng: RandomNumberGenerator) -> Array[Array]:
	var by_cell: Dictionary[Vector2i, Vector2i] = {}
	for node in made.nodes:
		by_cell[cell_of(node)] = node
	var out: Array[Array] = []
	var order := made.nodes.keys()
	order.sort()
	for node: Vector2i in order:
		var cell := cell_of(node)
		for dir: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
			for step: int in [1, 2]:
				var other_cell: Vector2i = cell + dir * step
				if by_cell.has(other_cell):
					# Never two nodes of one border column: no corridor runs along a wall's line.
					if _inside(k, other_cell) and not (dir.x == 0 and cell.x % wall_step == 0):
						out.append([node, by_cell[other_cell], rng.randf() * (H_BIAS if dir.x != 0 else 1.0)])
					break
		for dir: Vector2i in [Vector2i(1, 1), Vector2i(1, -1)]:
			if rng.randf() < DIAG_RATE and by_cell.has(cell + dir) and _inside(k, cell + dir):
				out.append([node, by_cell[cell + dir], rng.randf() * DIAG_BIAS])
	return out


## Every node in a column beside a wall reaches it (the user's, 2026-11-09): [node, the border node in its own
## row] for each node of the chunk's first and last inner columns. The start's column is no wall, so chunk 0's
## first column is left alone.
func _wall_links(k: int, made: _Made) -> Array[Array]:
	var rows: Dictionary[Vector2i, Vector2i] = {}
	for border in _border_nodes(k) + _border_nodes(k + 1):
		rows[cell_of(border)] = border
	var out: Array[Array] = []
	var order := made.nodes.keys()
	order.sort()
	for node: Vector2i in order:
		var cell := cell_of(node)
		var side := 0
		if cell.x == k * wall_step + 1 and k > 0:
			side = -1
		elif cell.x == (k + 1) * wall_step - 1:
			side = 1
		var wall: Variant = rows.get(cell + Vector2i(side, 0)) if side != 0 else null
		if wall != null:
			out.append([node, wall])
	return out


## Whatever the corridors left apart -- a tree edge no corridor could be laid for, now that a wall's every row
## holds a node -- joined to the largest group: for each smaller group, the nearest pair of nodes within two cells,
## one in it and one out, that a corridor can be laid between, crossing what it must. A group with none stays
## apart (a wall's node may be joined from the chunk past it).
func _join_up(made: _Made, low: int, high: int, rng: RandomNumberGenerator) -> void:
	var given_up: Dictionary[int, bool] = {}
	for attempt in made.nodes.size():
		var group := made.groups()
		var sizes: Dictionary[int, int] = {}
		for node in group:
			sizes[group[node]] = sizes.get(group[node], 0) + 1
		var largest := -1
		for id: int in sizes:
			if largest < 0 or sizes[id] > sizes[largest] or (sizes[id] == sizes[largest] and id < largest):
				largest = id
		var apart := sizes.keys().filter(func(id: int) -> bool: return id != largest and not given_up.has(id))
		if apart.is_empty():
			return
		apart.sort()
		var lone: int = apart[0]
		var pairs: Array[Array] = []
		for a: Vector2i in group:
			if group[a] != lone:
				continue
			for b: Vector2i in group:
				var cells := cell_of(b) - cell_of(a)
				var across := absi(cells.x) + absi(cells.y)
				# Never two nodes of one border column: no corridor runs along a wall's line.
				if group[b] != lone and across <= 2 and not (cells.x == 0 and cell_of(a).x % wall_step == 0):
					pairs.append([gap(a, b), a, b])
		pairs.sort()
		var joined := false
		for crowd: bool in [false, true]:   # a junction crowding a node only where nothing else joins
			for pair: Array in pairs:
				var route := _route(pair[1], pair[2], made, low, high, rng, true, crowd)
				if not route.is_empty():
					made.lay(route)
					joined = true
					break
			if joined:
				break
		if not joined:
			given_up[lone] = true


## Whether a cell is the chunk's: its columns, both border columns included.
func _inside(k: int, cell: Vector2i) -> bool:
	return cell.x >= k * wall_step and cell.x <= (k + 1) * wall_step


## Kruskal's tree over the candidates, lowest weight first, then LOOP_RATE of the rest back as loops -- none
## to a node already with four ways out, none that only closes a short square. Tree edges first: [a, b, tree].
## `forced` ([a, b]) go in the tree before any candidate, whatever they join.
func _choose_edges(made: _Made, candidates: Array[Array], rng: RandomNumberGenerator,
		forced: Array[Array] = []) -> Array[Array]:
	candidates.sort_custom(func(p: Array, q: Array) -> bool: return p[2] < q[2])
	var parent: Dictionary[Vector2i, Vector2i] = {}
	for node in made.nodes:
		parent[node] = node
	var tree: Array[Array] = []
	var extras: Array[Array] = []
	var tree_adjacency: Dictionary[Vector2i, Array] = {}
	for edge in forced:
		var ra := _root(parent, edge[0])
		var rb := _root(parent, edge[1])
		if ra != rb:
			parent[ra] = rb
		tree.append([edge[0], edge[1], true])
		tree_adjacency.get_or_add(edge[0], []).append(edge[1])
		tree_adjacency.get_or_add(edge[1], []).append(edge[0])
	for edge in candidates:
		var ra := _root(parent, edge[0])
		var rb := _root(parent, edge[1])
		if ra != rb:
			parent[ra] = rb
			tree.append([edge[0], edge[1], true])
			tree_adjacency.get_or_add(edge[0], []).append(edge[1])
			tree_adjacency.get_or_add(edge[1], []).append(edge[0])
		else:
			extras.append(edge)
	for i in range(extras.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap := extras[i]
		extras[i] = extras[j]
		extras[j] = swap
	var keep := roundi(extras.size() * LOOP_RATE)
	var degree: Dictionary[Vector2i, int] = {}
	for edge in tree:
		degree[edge[0]] = degree.get(edge[0], 0) + 1
		degree[edge[1]] = degree.get(edge[1], 0) + 1
	var loops: Array[Array] = []
	for edge in extras:
		if loops.size() >= keep:
			break
		if degree.get(edge[0], 0) >= 4 or degree.get(edge[1], 0) >= 4:
			continue
		if _hops(tree_adjacency, edge[0], edge[1], LOOP_MIN_HOPS) <= LOOP_MIN_HOPS:
			continue
		degree[edge[0]] = degree.get(edge[0], 0) + 1
		degree[edge[1]] = degree.get(edge[1], 0) + 1
		loops.append([edge[0], edge[1], false])
	return tree + loops


static func _root(parent: Dictionary[Vector2i, Vector2i], node: Vector2i) -> Vector2i:
	var root := node
	while parent[root] != root:
		root = parent[root]
	return root


static func _hops(adjacency: Dictionary[Vector2i, Array], a: Vector2i, b: Vector2i, limit: int) -> int:
	var dist: Dictionary[Vector2i, int] = {a: 0}
	var queue: Array[Vector2i] = [a]
	var i := 0
	while i < queue.size():
		var at := queue[i]
		i += 1
		if at == b:
			return dist[at]
		if dist[at] > limit:
			continue
		for next: Vector2i in adjacency.get(at, []):
			if not dist.has(next):
				dist[next] = dist[at] + 1
				queue.append(next)
	return limit + 1


## A corridor from a to b: the simple shapes first (straight, the two L's, the two Z's) in a random order, then
## A* with a price on every turn, both kept clear of the other corridors; a tree edge that still cannot route
## crosses what it must, and every crossing becomes a junction, MIN_GAP off every node unless `crowd`. Inside
## the chunk's tiles [low, high] only.
func _route(a: Vector2i, b: Vector2i, made: _Made, low: int, high: int, rng: RandomNumberGenerator,
		tree: bool, crowd := true) -> Array[Vector2i]:
	var shapes := _shapes(a, b, rng)
	for i in range(shapes.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap: Variant = shapes[i]
		shapes[i] = shapes[j]
		shapes[j] = swap
	for shape: Array[Vector2i] in shapes:
		if made.clear(shape, a, b, low, high):
			return shape
	var found := _astar(a, b, made, low, high, false)
	if found.is_empty() and tree:
		found = _astar(a, b, made, low, high, true, true)
		if found.is_empty() or not _spaced(_crossings(found, a, b, made)):
			found = _astar(a, b, made, low, high, true) if crowd else ([] as Array[Vector2i])
		for point in found:
			if point != a and point != b and made.taken.has(point):
				made.add_node(point)
	return found


## The tiles of `route` that cross a laid corridor: each becomes a junction.
static func _crossings(route: Array[Vector2i], a: Vector2i, b: Vector2i, made: _Made) -> Array[Vector2i]:
	return route.filter(func(at: Vector2i) -> bool: return at != a and at != b and made.taken.has(at))


static func _spaced(points: Array[Vector2i]) -> bool:
	for i in points.size():
		for j in range(i + 1, points.size()):
			if gap(points[i], points[j]) < MIN_GAP:
				return false
	return true


## Whether a node made at `at` would stand closer than MIN_GAP to one already made.
static func _crowds(at: Vector2i, made: _Made) -> bool:
	for dx in range(-MIN_GAP + 1, MIN_GAP):
		for dy in range(-MIN_GAP + 1 + absi(dx), MIN_GAP - absi(dx)):
			if made.nodes.has(at + Vector2i(dx, dy)):
				return true
	return false


## The straight, L and Z corridors from a to b that apply, each a list of tiles.
static func _shapes(a: Vector2i, b: Vector2i, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	if a.x == b.x or a.y == b.y:
		out.append(_polyline([a, b]))
		return out
	out.append(_polyline([a, Vector2i(b.x, a.y), b]))
	out.append(_polyline([a, Vector2i(a.x, b.y), b]))
	if absi(b.x - a.x) > 2:
		var mid := rng.randi_range(mini(a.x, b.x) + 1, maxi(a.x, b.x) - 1)
		out.append(_polyline([a, Vector2i(mid, a.y), Vector2i(mid, b.y), b]))
	if absi(b.y - a.y) > 2:
		var mid := rng.randi_range(mini(a.y, b.y) + 1, maxi(a.y, b.y) - 1)
		out.append(_polyline([a, Vector2i(a.x, mid), Vector2i(b.x, mid), b]))
	return out


static func _polyline(corners: Array[Vector2i]) -> Array[Vector2i]:
	var out: Array[Vector2i] = [corners[0]]
	for i in range(1, corners.size()):
		var step := (corners[i] - corners[i - 1]).sign()
		while out.back() != corners[i]:
			out.append(out.back() + step)
	return out


## A* on the tiles, four ways, a step costing 1 and a turn TURN_COST more; `cross` lets it over another
## corridor at CROSS_COST a tile. Bounded by the box of a and b grown by two cells (the spec's, which keeps a
## failing search short), the chunk's tiles and the strip; empty when there is no way. A state is a tile of the
## box, an index into flat arrays, and a turn is priced against the way the tile was reached: the exact search
## (tile and heading, in dictionaries) made a chunk take seconds. `spaced` crosses nowhere within MIN_GAP of a node.
@warning_ignore("integer_division")
func _astar(a: Vector2i, b: Vector2i, made: _Made, low: int, high: int, cross: bool,
		spaced := false) -> Array[Vector2i]:
	var grow := 2 * CELL_TILES
	var x0 := maxi(low, mini(a.x, b.x) - grow)
	var x1 := mini(high, maxi(a.x, b.x) + grow)
	var y0 := maxi(-MAP_H_CELLS / 2 * CELL_TILES - CELL_TILES / 2, mini(a.y, b.y) - grow)
	var y1 := mini(MAP_H_CELLS / 2 * CELL_TILES - CELL_TILES / 2 - 1, maxi(a.y, b.y) + grow)
	var width := x1 - x0 + 1
	var tiles := width * (y1 - y0 + 1)
	var cost := PackedFloat32Array()
	cost.resize(tiles)
	cost.fill(INF)
	var came := PackedInt32Array()
	came.resize(tiles)
	came.fill(-1)
	var passable := PackedByteArray()   # 0 not asked, 1 open, 2 a corridor to cross, 3 shut, 4 beside one
	passable.resize(tiles)
	var start := (a.y - y0) * width + (a.x - x0)
	cost[start] = 0.0
	var heap := _Heap.new()
	heap.push(Chart.gap(a, b), start)
	while not heap.is_empty():
		var tile: int = heap.pop()
		var at := Vector2i(x0 + tile % width, y0 + tile / width)
		if at == b:
			var route: Array[Vector2i] = [at]
			while came[tile] != -1:
				tile = came[tile]
				route.push_front(Vector2i(x0 + tile % width, y0 + tile / width))
			return route
		var here := cost[tile]
		var heading := Vector2i.ZERO
		if came[tile] != -1:
			heading = at - Vector2i(x0 + came[tile] % width, y0 + came[tile] / width)
		for d in 4:
			var next := at + DIRS[d]
			if next.x < x0 or next.x > x1 or next.y < y0 or next.y > y1:
				continue
			var next_tile := (next.y - y0) * width + (next.x - x0)
			if passable[next_tile] == 0:
				if made.open(next, a, b, low, high):
					passable[next_tile] = 1
				# Never a crossing in a wall's column, where its junction would stand as a piece of the wall.
				elif cross and not (made.nodes.has(next) and next != b) and next.x > low and next.x < high \
						and not (next.x < made.shut_before and next.y != 0) \
						and not (made.taken.has(next) and is_wall(depth_of(next))) \
						and next.y >= STRIP_TOP and next.y <= STRIP_BOTTOM:
					passable[next_tile] = 2 if made.taken.has(next) else 4
					if passable[next_tile] == 2 and spaced and _crowds(next, made):
						passable[next_tile] = 3
				else:
					passable[next_tile] = 3
			if passable[next_tile] == 3:
				continue
			# Spaced, a corridor is only crossed square-on: up to it, over it and away all one straight line, never
			# alongside it -- with crossings kept off the nodes, routes otherwise slid along corridors to cross.
			if spaced and heading != Vector2i.ZERO and heading != DIRS[d] and (passable[tile] == 2
					or (passable[tile] == 4 and passable[came[tile]] != 2)):
				continue
			if spaced and passable[next_tile] == 4 and (passable[tile] == 4
					or (passable[tile] != 2 and not made.taken.has(next + DIRS[d]))):
				continue
			var turn := TURN_COST if heading != Vector2i.ZERO and heading != DIRS[d] else 0.0
			var over := CROSS_COST if passable[next_tile] == 2 else BESIDE_COST if passable[next_tile] == 4 else 0.0
			var nc := here + 1.0 + turn + over
			if nc < cost[next_tile]:
				cost[next_tile] = nc
				came[next_tile] = tile
				heap.push(nc + Chart.gap(next, b), next_tile)
	return []


## Now and then a short corridor out of a node that leads nowhere, STUB_MIN to STUB_MAX tiles, a third of
## them with one bend: its end a dead end. Never out of a node with four ways out, never off the chunk.
func _add_stubs(made: _Made, low: int, high: int, rng: RandomNumberGenerator) -> void:
	var order := made.nodes.keys()
	order.sort()
	for node: Vector2i in order:
		if (made.adjacency.get(node, []) as Array).size() >= 4 or rng.randf() >= STUB_RATE:
			continue
		var dirs := DIRS.duplicate()
		for i in range(dirs.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var swap: Vector2i = dirs[i]
			dirs[i] = dirs[j]
			dirs[j] = swap
		var length := rng.randi_range(STUB_MIN, STUB_MAX)
		var bend := rng.randf() < STUB_BEND
		var turn := rng.randi_range(1, length - 1)
		for dir: Vector2i in dirs:
			if (made.adjacency.get(node, []) as Array).has(node + dir):
				continue
			var stub: Array[Vector2i] = [node]
			var heading := dir
			for i in length:
				if bend and i == turn:
					heading = Vector2i(heading.y, heading.x)
				stub.append(stub.back() + heading)
			var end: Vector2i = stub.back()
			# Nor beside a wall, where every node runs to it (`_wall_links`) and a dead end could not.
			var near_wall := is_wall(depth_of(end) - 1) or is_wall(depth_of(end) + 1)
			if made.clear(stub, node, end, low, high) and not is_wall(depth_of(end)) and not near_wall \
					and not _crowds(end, made):
				made.lay(stub)
				made.add_node(end)
				break


## Each tile of the chunk's land given its environment by the noise (`env_of_tile`).
func _make_land(block: Vector2i) -> void:
	var rect := block_rect(block)
	for x in range(rect.position.x, rect.end.x):
		for y in range(rect.position.y, rect.end.y):
			envs[Vector2i(x, y)] = env_of_tile(Vector2i(x, y))


## A tile's environment, off three low noises of the seed (the spec's biomes, the user's pick, 2026-11-06):
## cold is ice and hot and dry desert, with the middle band between them so the two never meet; in the
## middle, rough land is mountains, wet forest, dry barrens and the rest grass.
func env_of_tile(tile: Vector2i) -> String:
	var at := Vector2(tile) / (BIOME_CELLS * CELL_TILES)
	var heat := _fbm(seed_value + 11, at)
	if heat < COLD:
		return "ice"
	var wet := _fbm(seed_value + 23, at + Vector2(41.7, 13.1))
	if heat > HOT and wet < DESERT_DRY:
		return "desert"
	if _fbm(seed_value + 37, at * 1.4 + Vector2(7.3, 91.2)) > ROUGH:
		return "mountains"
	if wet > WET:
		return "forest"
	if wet < DRY:
		return "dirt"
	return "grass"


## Two octaves of smooth value noise, 0..1, the same for a seed and a place whatever is made first.
static func _fbm(seed_value: int, at: Vector2) -> float:
	return _value(seed_value, at) * 0.7 + _value(seed_value + 1, at * 2.3 + Vector2(5.2, 1.3)) * 0.3


static func _value(seed_value: int, at: Vector2) -> float:
	var i := at.floor()
	var f := at - i
	var u := f * f * (Vector2(3, 3) - 2.0 * f)
	var c00 := _corner(seed_value, int(i.x), int(i.y))
	var c10 := _corner(seed_value, int(i.x) + 1, int(i.y))
	var c01 := _corner(seed_value, int(i.x), int(i.y) + 1)
	var c11 := _corner(seed_value, int(i.x) + 1, int(i.y) + 1)
	return lerpf(lerpf(c00, c10, u.x), lerpf(c01, c11, u.x), u.y)


static func _corner(seed_value: int, x: int, y: int) -> float:
	return (hash([seed_value, x, y]) % 100003) / 100002.0


func _link(a: Vector2i, b: Vector2i) -> void:
	for pair: Array in [[a, b], [b, a]]:
		if not paths.has(pair[0]):
			paths[pair[0]] = []
		if not (paths[pair[0]] as Array).has(pair[1]):
			(paths[pair[0]] as Array).append(pair[1])


## The new stops' towns, and a fortress (the smith) in every chunk: the user's, 2026-11-06.
func _settle_towns(fresh: Array[Vector2i], rng: RandomNumberGenerator) -> void:
	var open: Array[Vector2i] = []
	var keep_out := OLD_START_DEPTH if old_start else _town_steps()
	for stop in fresh:
		if depth_of(stop) > keep_out:
			open.append(stop)
	var fortress := false
	for stop in open:
		for tier: int in [TownWorld.Tier.FORTRESS, TownWorld.Tier.MEDIUM, TownWorld.Tier.SMALL]:
			if rng.randf() < TIER_CHANCES[tier]:
				towns[stop] = tier
				fortress = fortress or tier == TownWorld.Tier.FORTRESS
				break
	if not fortress and not open.is_empty():
		towns[open[rng.randi_range(0, open.size() - 1)]] = TownWorld.Tier.FORTRESS


## The columns of the intro line: none on an `old_funnel` chart.
func _intro() -> int:
	return 0 if old_funnel else INTRO_NODES


## How many node steps out the start village stands.
func _town_steps() -> int:
	return FUNNEL_TOWN_STEPS if old_funnel else START_TOWN_STEPS


## A small town on the stop `_town_steps()` node steps from the start, in that column if one is, nearest the
## start's line; an `old_start` chart's on column OLD_START_DEPTH nearest the line.
func _plant_start_town() -> void:
	var town_steps := _town_steps()
	var steps := along(START, town_steps)
	var best := NO_POINT
	var rank := func(stop: Vector2i) -> Vector3i:
		return Vector3i(0 if old_start or depth_of(stop) == town_steps else 1, absi(stop.y), stop.y)
	for stop in stops:
		var fits: bool = depth_of(stop) == OLD_START_DEPTH if old_start else steps.get(stop, -1) == town_steps
		if fits and (best == NO_POINT or rank.call(stop) < rank.call(best)):
			best = stop
	if best == NO_POINT:
		return
	start_town = best
	towns[best] = TownWorld.Tier.SMALL


## One chunk's nodes and corridors while they are being made: which tiles are taken and by which corridor,
## so a corridor keeps a tile of wall between itself and every other (the spec's clearance rule).
class _Made:
	var nodes: Dictionary[Vector2i, bool] = {}
	var adjacency: Dictionary[Vector2i, Array] = {}
	## Tile -> the corridor it belongs to (0 for a node).
	var taken: Dictionary[Vector2i, int] = {}
	## Tiles left of this column are shut but on the start's row (`Chart.INTRO_NODES`): nothing runs beside the line.
	var shut_before := 0
	var _corridors := 0

	func add_node(at: Vector2i) -> void:
		nodes[at] = true
		taken[at] = 0

	func lay(route: Array[Vector2i]) -> void:
		_corridors += 1
		for i in route.size():
			if not taken.has(route[i]):
				taken[route[i]] = _corridors
			if i > 0:
				for pair: Array in [[route[i - 1], route[i]], [route[i], route[i - 1]]]:
					var list: Array = adjacency.get_or_add(pair[0], [])
					if not list.has(pair[1]):
						list.append(pair[1])

	## A tile a new corridor from a to b may take: free, inside the chunk, and not beside another corridor,
	## but by its own ends, which it has to reach.
	func open(at: Vector2i, a: Vector2i, b: Vector2i, low: int, high: int) -> bool:
		# The strip before the ends: a stub's end is one of them, and could stand past its edge.
		if at.y < Chart.STRIP_TOP or at.y > Chart.STRIP_BOTTOM:
			return false
		if at.x < shut_before and at.y != 0:
			return false
		if at == a or at == b:
			return true
		# A border column (low, high) is the wall's line: only its border nodes stand there, never a corridor.
		if taken.has(at) or at.x <= low or at.x >= high or at.y < Chart.STRIP_TOP or at.y > Chart.STRIP_BOTTOM:
			return false
		if Chart.gap(at, a) <= 1 or Chart.gap(at, b) <= 1:
			return true
		for step in Chart.DIRS:
			if taken.has(at + step) and at + step != a and at + step != b:
				return false
		return true

	## Each node -> the group of nodes its corridors join it to, numbered from 0 in the nodes' sorted order.
	func groups() -> Dictionary[Vector2i, int]:
		var out: Dictionary[Vector2i, int] = {}
		var order := nodes.keys()
		order.sort()
		var id := 0
		for start: Vector2i in order:
			if out.has(start):
				continue
			var seen: Dictionary[Vector2i, bool] = {start: true}
			var queue: Array[Vector2i] = [start]
			while not queue.is_empty():
				var at: Vector2i = queue.pop_back()
				if nodes.has(at):
					out[at] = id
				for next: Vector2i in adjacency.get(at, []):
					if not seen.has(next):
						seen[next] = true
						queue.append(next)
			id += 1
		return out

	## The nodes a corridor laid from `node` reaches with no node between.
	func next_nodes(node: Vector2i) -> Array[Vector2i]:
		var out: Array[Vector2i] = []
		var seen: Dictionary[Vector2i, bool] = {node: true}
		var queue: Array[Vector2i] = [node]
		while not queue.is_empty():
			var at: Vector2i = queue.pop_back()
			for next: Vector2i in adjacency.get(at, []):
				if seen.has(next):
					continue
				seen[next] = true
				if nodes.has(next):
					out.append(next)
				else:
					queue.append(next)
		return out

	func clear(route: Array[Vector2i], a: Vector2i, b: Vector2i, low: int, high: int) -> bool:
		return route.all(func(at: Vector2i) -> bool: return open(at, a, b, low, high))


## A binary min-heap of A* states by cost.
class _Heap:
	var _costs: Array[float] = []
	var _items: Array = []

	func is_empty() -> bool:
		return _costs.is_empty()

	func push(cost: float, item: Variant) -> void:
		_costs.append(cost)
		_items.append(item)
		var i := _costs.size() - 1
		while i > 0 and _costs[(i - 1) / 2] > _costs[i]:
			_swap(i, (i - 1) / 2)
			i = (i - 1) / 2

	func pop() -> Variant:
		var top: Variant = _items[0]
		_costs[0] = _costs.back()
		_items[0] = _items.back()
		_costs.pop_back()
		_items.pop_back()
		var i := 0
		while true:
			var low := i
			for child: int in [2 * i + 1, 2 * i + 2]:
				if child < _costs.size() and _costs[child] < _costs[low]:
					low = child
			if low == i:
				return top
			_swap(i, low)
			i = low
		return top

	func _swap(a: int, b: int) -> void:
		var c := _costs[a]
		_costs[a] = _costs[b]
		_costs[b] = c
		var p: Variant = _items[a]
		_items[a] = _items[b]
		_items[b] = p
