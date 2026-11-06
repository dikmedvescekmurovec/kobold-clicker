class_name Chart
extends RefCounted
## The Delve chart (the user's, 2026-11-06): stops on a square lattice, joined by paths that wind from lattice
## point to lattice point, over land of six environments, one a lattice point. A point is (depth, lateral):
## depth 0 is the start's column and never goes below it; lateral runs both ways without end. Land is made a
## block at a time and saved whole: a block's stops join the paths of the blocks made before it, so what it
## holds depends on the order blocks were made in, and is never made again (Scenes/Map/DESIGN.md: "The chart").

const START := Vector2i.ZERO
## Columns a block is deep: `WALL_STEP`, so under the plain walls one stands on each block's first column.
const BAND := 12
const BLOCK_WIDTH := 12
## Of a block's lattice points, the share that roll to be a stop (never beside another, never on a wall).
const STOP_CHANCE := 0.24
## A shortcut joins two stops at most this many lattice steps apart, and only where the laid paths make the
## walk between them more than DETOUR times that (the user's ask, 2026-11-06: reuse a path before laying one).
const SHORTCUT_REACH := 4
const DETOUR := 3.0
## What a step on a laid path costs a shortcut's route, against 1 for a new one.
const SHORTCUT_COST := 0.3
## What a new step costs outside the block being made: land made before may be seen, so a path is laid
## there only where the new block has no other way to the paths.
const OLD_LAND_COST := 5.0
## A stop's chance of each tier, the fortress rolled first. Four times the hex map's per-spot chances: a stop
## stands for about four lattice points, and a lattice point is about a hex of land.
const TIER_CHANCES := {TownWorld.Tier.FORTRESS: 0.004, TownWorld.Tier.MEDIUM: 0.02, TownWorld.Tier.SMALL: 0.04}
## No town but the start village within this many lattice steps of the start.
const KEEP_OUT := 3
## The start village's depth.
const START_TOWN_DEPTH := 2
## Blocks this many lattice steps round a point are made before anything there is shown.
const REACH := 6
const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const NO_POINT := Vector2i(-99999, -99999)
## Indexes the land's legend, one letter a point. Its own: MapSave reads a chart through `from_dict`.
const ALPHABET := "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ"

var seed_value: int
## Columns from one ice wall to the next: `BAND`, or 6 under the Ring of Walls. Paths cross a wall's column,
## never run along it, so it is fixed when the chart is made.
var wall_step := BAND
var envs: Dictionary[Vector2i, String] = {}
## Every lattice point a path runs through, and the points it runs on to.
var paths: Dictionary[Vector2i, Array] = {}
var stops: Dictionary[Vector2i, bool] = {}
## Stops holding a town: TownWorld.Tier.
var towns: Dictionary[Vector2i, int] = {}
var blocks: Dictionary[Vector2i, bool] = {}
var start_town := NO_POINT


static func create(seed_value: int, wall_step := BAND) -> Chart:
	var chart := Chart.new()
	chart.seed_value = seed_value
	chart.wall_step = wall_step
	chart.paths[START] = []
	chart.stops[START] = true
	chart.grow_around(START)
	chart._plant_start_town()
	return chart


static func block_of(point: Vector2i) -> Vector2i:
	return Vector2i(floori(point.x / float(BAND)), floori(point.y / float(BLOCK_WIDTH)))


static func block_rect(block: Vector2i) -> Rect2i:
	return Rect2i(block.x * BAND, block.y * BLOCK_WIDTH, BAND, BLOCK_WIDTH)


static func gap(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)


func is_wall(depth: int) -> bool:
	return depth > 0 and depth % wall_step == 0


## A stop, or a wall's point a path crosses: what the player fights on. Every other point of a path is a
## bend or a meeting of paths, walked through.
func is_node(point: Vector2i) -> bool:
	return stops.has(point) or (is_wall(point.x) and paths.has(point))


## Makes every block within REACH lattice steps of `point` that is not made yet, nearest first.
func grow_around(point: Vector2i) -> void:
	var wanted: Array[Vector2i] = []
	var low := block_of(point - Vector2i(REACH, REACH))
	var high := block_of(point + Vector2i(REACH, REACH))
	for bx in range(maxi(low.x, 0), high.x + 1):
		for by in range(low.y, high.y + 1):
			if not blocks.has(Vector2i(bx, by)):
				wanted.append(Vector2i(bx, by))
	var middle := block_of(point)
	wanted.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return gap(a, middle) < gap(b, middle) or (gap(a, middle) == gap(b, middle) and a < b))
	for block in wanted:
		make_block(block)


## Lays out one block: its land, its stops, the paths joining them to what is there, its towns.
func make_block(block: Vector2i) -> void:
	if blocks.has(block) or block.x < 0:
		return
	blocks[block] = true
	var rect := block_rect(block)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, "block", block])
	EnvironmentGenerator.square = true
	EnvironmentGenerator.extend(envs, rect, hash([seed_value, "envs", block]))
	EnvironmentGenerator.square = false

	var points: Array[Vector2i] = []
	for x in range(rect.position.x, rect.end.x):
		for y in range(rect.position.y, rect.end.y):
			points.append(Vector2i(x, y))
	for i in range(points.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap := points[i]
		points[i] = points[j]
		points[j] = swap
	var fresh: Array[Vector2i] = []
	for point in points:
		if rng.randf() < STOP_CHANCE and not is_wall(point.x) and not stops.has(point) \
				and DIRS.all(func(step: Vector2i) -> bool: return not stops.has(point + step)):
			stops[point] = true
			fresh.append(point)

	# Nearest first, each new stop joins the paths round it by the route that lays the least new path.
	var near := _paths_near(block)
	var todo := fresh.duplicate()
	while not todo.is_empty():
		var best := 0
		var best_gap := 1 << 30
		for i in todo.size():
			var g := _gap_to(todo[i], near)
			if g < best_gap:
				best = i
				best_gap = g
		var stop: Vector2i = todo[best]
		todo.remove_at(best)
		for point in _lay(_route(stop, near, 1.0, 0.0, block)):
			near[point] = true
	# Then a shortcut only where the paths make two close stops walk far round.
	var pairs: Array[Array] = []
	for a in fresh:
		for b in stops:
			if b != a and gap(a, b) <= SHORTCUT_REACH and not (fresh.has(b) and b < a):
				pairs.append([a, b])
	pairs.sort_custom(func(p: Array, q: Array) -> bool:
		var gp := gap(p[0], p[1])
		var gq := gap(q[0], q[1])
		return gp < gq or (gp == gq and (p[0] < q[0] or (p[0] == q[0] and p[1] < q[1]))))
	for pair in pairs:
		var a: Vector2i = pair[0]
		var b: Vector2i = pair[1]
		if blocks.has(block_of(b)) and steps_between(a, b, ceili(DETOUR * gap(a, b))) > DETOUR * gap(a, b):
			_lay(_route(a, {b: true}, 1.0, SHORTCUT_COST, block))
	_settle_towns(fresh, rect, rng)


## Lattice steps from `a` to `b` along laid paths, or `limit` + 1 when it is further than `limit`.
func steps_between(a: Vector2i, b: Vector2i, limit: int) -> int:
	var dist: Dictionary[Vector2i, int] = {a: 0}
	var queue: Array[Vector2i] = [a]
	var i := 0
	while i < queue.size():
		var point := queue[i]
		i += 1
		if point == b:
			return dist[point]
		if dist[point] >= limit:
			continue
		for next: Vector2i in paths.get(point, []):
			if not dist.has(next):
				dist[next] = dist[point] + 1
				queue.append(next)
	return limit + 1


## Node steps from `from` along the paths, as far as `limit`: a node (`is_node`) costs a step to enter, a
## bend or a meeting of paths nothing. Nothing deeper than `deepest` (-1: no bound). Sight is this.
func along(from: Vector2i, limit: int, deepest := -1) -> Dictionary[Vector2i, int]:
	var dist: Dictionary[Vector2i, int] = {from: 0}
	var queue: Array[Vector2i] = [from]   # 0-1 BFS: a free step goes to the front
	while not queue.is_empty():
		var point: Vector2i = queue.pop_front()
		for next: Vector2i in paths.get(point, []):
			if deepest >= 0 and next.x > deepest:
				continue
			var cost := dist[point] + (1 if is_node(next) else 0)
			if cost <= limit and cost < dist.get(next, 1 << 30):
				dist[next] = cost
				if is_node(next):
					queue.push_back(next)
				else:
					queue.push_front(next)
	return dist


func to_dict() -> Dictionary:
	var legend: Array[String] = []
	for env: String in EnvironmentGenerator.allowed():
		legend.append(env)
	legend.sort()
	# Every list sorted, so the same chart always writes the same file whatever order it was made or read in.
	var block_list: Array[int] = []
	var land := {}
	for block in _sorted(blocks):
		block_list.append_array([block.x, block.y])
		var rect := block_rect(block)
		var row := ""
		for x in range(rect.position.x, rect.end.x):
			for y in range(rect.position.y, rect.end.y):
				row += ALPHABET[legend.find(envs[Vector2i(x, y)])]
		land["%d,%d" % [block.x, block.y]] = row
	var edges: Array[int] = []
	for point in _sorted(paths):
		var nexts: Array = (paths[point] as Array).duplicate()
		nexts.sort()
		for next: Vector2i in nexts:
			if point < next:
				edges.append_array([point.x, point.y, next.x, next.y])
	var stop_list: Array[int] = []
	for point in _sorted(stops):
		stop_list.append_array([point.x, point.y])
	var town_list: Array[int] = []
	for point in _sorted(towns):
		town_list.append_array([point.x, point.y, towns[point]])
	return {"seed": seed_value, "wall_step": wall_step, "legend": legend, "blocks": block_list, "land": land,
			"paths": edges, "stops": stop_list, "towns": town_list, "start_town": [start_town.x, start_town.y]}


## A chart from `to_dict`'s shape, or null with the reason in `problem` when anything in it is not that.
static func from_dict(data: Variant, problem: Array = []) -> Chart:
	if typeof(data) != TYPE_DICTIONARY:
		return _refuse(problem, "the chart is not a dictionary")
	var d: Dictionary = data
	for key: String in ["seed", "wall_step"]:
		if typeof(d.get(key)) not in [TYPE_INT, TYPE_FLOAT]:
			return _refuse(problem, "the chart's %s is not a number" % key)
	if typeof(d.get("legend")) != TYPE_ARRAY or typeof(d.get("land")) != TYPE_DICTIONARY:
		return _refuse(problem, "the chart's land is not readable")
	for key: String in ["blocks", "paths", "stops", "towns", "start_town"]:
		if not TownWorld.is_numbers(d.get(key), {"paths": 4, "towns": 3}.get(key, 2)):
			return _refuse(problem, "the chart's %s are not numbers" % key)
	var chart := Chart.new()
	chart.seed_value = int(d.seed)
	chart.wall_step = int(d.wall_step)
	if chart.wall_step <= 0:
		return _refuse(problem, "the chart's walls stand no distance apart")
	var legend: Array = d.legend
	for env: Variant in legend:
		if typeof(env) != TYPE_STRING or not EnvironmentGenerator.allowed().has(env):
			return _refuse(problem, "the chart names an environment there is none of")
	var blocks: Array = d.blocks
	for i in range(0, blocks.size(), 2):
		var block := Vector2i(int(blocks[i]), int(blocks[i + 1]))
		var row: Variant = d.land.get("%d,%d" % [block.x, block.y])
		if typeof(row) != TYPE_STRING or (row as String).length() != BAND * BLOCK_WIDTH:
			return _refuse(problem, "the chart's land for a block is missing")
		chart.blocks[block] = true
		var rect := block_rect(block)
		var k := 0
		for x in range(rect.position.x, rect.end.x):
			for y in range(rect.position.y, rect.end.y):
				var index := ALPHABET.find((row as String)[k])
				if index < 0 or index >= legend.size():
					return _refuse(problem, "the chart's land has a letter no environment has")
				chart.envs[Vector2i(x, y)] = legend[index]
				k += 1
	var edges: Array = d.paths
	for i in range(0, edges.size(), 4):
		var a := Vector2i(int(edges[i]), int(edges[i + 1]))
		var b := Vector2i(int(edges[i + 2]), int(edges[i + 3]))
		if gap(a, b) != 1:
			return _refuse(problem, "a path of the chart jumps")
		chart._link(a, b)
	var stop_list: Array = d.stops
	for i in range(0, stop_list.size(), 2):
		chart.stops[Vector2i(int(stop_list[i]), int(stop_list[i + 1]))] = true
	var town_list: Array = d.towns
	for i in range(0, town_list.size(), 3):
		chart.towns[Vector2i(int(town_list[i]), int(town_list[i + 1]))] = int(town_list[i + 2])
	chart.start_town = Vector2i(int(d.start_town[0]), int(d.start_town[1]))
	if not chart.paths.has(START):
		return _refuse(problem, "the chart has no start")
	return chart


static func _sorted(points: Dictionary) -> Array:
	var keys := points.keys()
	keys.sort()
	return keys


static func _refuse(problem: Array, reason: String) -> Chart:
	problem.append(reason)
	return null


## The path points of `block` and the blocks round it: where a new stop of it looks for a path to join.
func _paths_near(block: Vector2i) -> Dictionary[Vector2i, bool]:
	var near: Dictionary[Vector2i, bool] = {}
	for point in paths:
		var b := block_of(point)
		if absi(b.x - block.x) <= 1 and absi(b.y - block.y) <= 1:
			near[point] = true
	if near.is_empty():   # a block made before any path came near: join wherever the paths are
		for point in paths:
			near[point] = true
	return near


func _gap_to(point: Vector2i, targets: Dictionary[Vector2i, bool]) -> int:
	var best := 1 << 30
	for target in targets:
		best = mini(best, gap(point, target))
	return best


## The cheapest lattice route from `from` to any of `goals` through made blocks, a step along a laid path
## costing `old` and a new one `new` (OLD_LAND_COST outside `making`): along a wall's column never, behind the
## start never.
func _route(from: Vector2i, goals: Dictionary, new: float, old: float, making := NO_POINT) -> Array[Vector2i]:
	var cost: Dictionary[Vector2i, float] = {from: 0.0}
	var came: Dictionary[Vector2i, Vector2i] = {from: from}
	var heap := _Heap.new()
	heap.push(0.0, from)
	while not heap.is_empty():
		var c := heap.top_cost()
		var point := heap.pop()
		if goals.has(point):
			var route: Array[Vector2i] = [point]
			while route.back() != from:
				route.append(came[route.back()])
			return route
		if c > cost[point]:
			continue
		for step in DIRS:
			var next := point + step
			if next.x < 0 or not blocks.has(block_of(next)) or (is_wall(point.x) and step.x == 0):
				continue
			var laid: bool = paths.has(point) and (paths[point] as Array).has(next)
			var fresh_step := making == NO_POINT or block_of(next) == making
			var nc := c + (old if laid else (new if fresh_step else OLD_LAND_COST)) + _jitter(point, next)
			if nc < cost.get(next, INF):
				cost[next] = nc
				came[next] = point
				heap.push(nc, next)
	return [from]


## A seeded hair's breadth on each step, the same both ways, so equal routes are chosen by the seed.
func _jitter(a: Vector2i, b: Vector2i) -> float:
	var lo := a if a < b else b
	var hi := b if a < b else a
	return (hash([seed_value, lo, hi]) % 1000) * 0.00001


## Lays a route's steps as paths; returns its points.
func _lay(route: Array[Vector2i]) -> Array[Vector2i]:
	for i in range(route.size() - 1):
		_link(route[i], route[i + 1])
	if not paths.has(route[0]):
		paths[route[0]] = []
	return route


func _link(a: Vector2i, b: Vector2i) -> void:
	for pair: Array in [[a, b], [b, a]]:
		if not paths.has(pair[0]):
			paths[pair[0]] = []
		if not (paths[pair[0]] as Array).has(pair[1]):
			(paths[pair[0]] as Array).append(pair[1])


## The new stops' towns, and a fortress (the smith) in every block: the user's, 2026-11-06.
func _settle_towns(fresh: Array[Vector2i], rect: Rect2i, rng: RandomNumberGenerator) -> void:
	var open: Array[Vector2i] = []
	for stop in fresh:
		if gap(stop, START) > KEEP_OUT:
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


## A small town on a stop START_TOWN_DEPTH deep, the nearest to the start's line; made a stop if none is.
func _plant_start_town() -> void:
	var best := NO_POINT
	for stop in stops:
		if stop.x == START_TOWN_DEPTH and (best == NO_POINT or absi(stop.y) < absi(best.y)
				or (absi(stop.y) == absi(best.y) and stop.y < best.y)):
			best = stop
	if best == NO_POINT:
		best = Vector2i(START_TOWN_DEPTH, 0)
		for step in DIRS:
			stops.erase(best + step)
		stops[best] = true
		_lay(_route(best, paths.duplicate() as Dictionary, 1.0, 0.0))
	start_town = best
	towns[best] = TownWorld.Tier.SMALL


## A binary min-heap of points by cost: the routes' frontier.
class _Heap:
	var _costs: Array[float] = []
	var _points: Array[Vector2i] = []

	func is_empty() -> bool:
		return _costs.is_empty()

	func top_cost() -> float:
		return _costs[0]

	func push(cost: float, point: Vector2i) -> void:
		_costs.append(cost)
		_points.append(point)
		var i := _costs.size() - 1
		while i > 0 and _costs[(i - 1) / 2] > _costs[i]:
			_swap(i, (i - 1) / 2)
			i = (i - 1) / 2

	func pop() -> Vector2i:
		var top := _points[0]
		_costs[0] = _costs.back()
		_points[0] = _points.back()
		_costs.pop_back()
		_points.pop_back()
		var i := 0
		while true:
			var low := i
			for child in [2 * i + 1, 2 * i + 2]:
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
		var p := _points[a]
		_points[a] = _points[b]
		_points[b] = p
