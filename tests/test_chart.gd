extends "res://tests/harness.gd"
## The Delve chart (Scenes/Map/chart.gd), held to its spec's acceptance criteria ("Delve-Style Maze Generation",
## 2026-11-06) -- deterministic, connected, seams matching, orthogonal, no merging, loops, dead ends, a degree
## cap -- and to the game's own: walls crossed only at their nodes, the strip, towns, the land, sight, the
## save, and the view's turn.

## sha256 of a chart's nodes, corridors and towns, spelt out, for two seeds, as the generator stood on 2026-12-11
## (cells of 5 tiles, 20 across, every node beside a wall running to it, junctions and stub ends MIN_GAP off every
## node, the first band a funnel behind an intro line of five nodes, the start village its last: the user's, moved on
## purpose). A chart is made again from its seed on every load, so a digest that moves is a world that moved under
## its player: put the generator back, never the digest.
const GOLDEN := {
	7: "c16bd871ce29b0706538b3663b30785e1dbd833937fcfff2b7f921a6fb16cab5",
	12345: "8a342abf7e32cf3088f9f9a66662397c417471656b5065c7dd1e15dfae6faa68",
}
## The same, before the intro line (2026-12-10, the village three node steps out): what an `old_funnel` chart must
## still make.
const FUNNEL_GOLDEN := {
	7: "465101b13c339d39e8389707b8551122dc03aa8b0842ce49996ecdd45e5c5107",
	12345: "3e4cae29ef2cff9fdb15b86f9ec67c343f6e367876b636840511f907dc594774",
}
## The same, before the start village moved from column 2 to three node steps out (the user's, 2026-12-10): what an
## `old_start` chart must still make.
const OLD_GOLDEN := {
	7: "d225249d851c3050e3d1f264115b8bd709fad9c282c8692ffa2af1f87c616707",
	12345: "8b5a5d4ab119c6b5c1fcede4691141e261d0c0615ed31a65e612f7e42f9b3d8a",
}
const SEEDS: Array[int] = [7, 12345, 3]


func _run() -> void:
	_check(_test_golden_seeds() == true, "golden seeds ran")
	_check(_test_connected_and_capped() == true, "connected ran")
	_check(_test_orthogonal_and_unmerged() == true, "corridors ran")
	_check(_test_loops_and_dead_ends() == true, "loops ran")
	_check(_test_seams_match() == true, "seams ran")
	_check(_test_walls_and_strip() == true, "walls ran")
	_check(_test_funnel() == true, "funnel ran")
	_check(_test_intro_line() == true, "intro line ran")
	_check(_test_towns() == true, "towns ran")
	_check(_test_land() == true, "land ran")
	_check(_test_sight_counts_nodes() == true, "sight ran")
	_check(_test_save_round_trip() == true, "round trip ran")
	_check(_test_a_bad_save_is_refused() == true, "refusals ran")
	_check(_test_the_view_turns() == true, "the view ran")
	_report("chart")


func _grown(seed_value: int) -> Chart:
	var chart := Chart.create(seed_value)
	chart.grow_around(Vector2i(14 * TILES, 0))
	return chart


static func _spell(chart: Chart) -> String:
	var parts := PackedStringArray()
	var points := chart.paths.keys()
	points.sort()
	for point: Vector2i in points:
		var nexts: Array = (chart.paths[point] as Array).duplicate()
		nexts.sort()
		parts.append("%s%s>%s" % [point, "*" if chart.is_node(point) else "", nexts])
	var towns := chart.towns.keys()
	towns.sort()
	for town: Vector2i in towns:
		parts.append("T%s%d" % [town, chart.towns[town]])
	return "\n".join(parts)


## The first band is a funnel (the user's sketch, 2026-12-04): the start alone in its column, and rows that only
## widen, to the whole strip at the first wall.
func _test_funnel() -> bool:
	for seed_value in SEEDS:
		var chart := _grown(seed_value)
		var mouth := chart.nodes.keys().filter(func(at: Vector2i) -> bool: return Chart.depth_of(at) == 0)
		_check(mouth == [Chart.START], "seed %d: the start stands alone in its column (%s)" % [seed_value, mouth])
		var last := 0
		for column in chart.wall_step + 1:
			var rows := chart._rows(column)
			var count := rows.y - rows.x + 1
			_check(count >= last and rows.x <= 0 and rows.y >= 0, "column %d's rows widen round the start's" % column)
			last = count
		_check(chart._rows(0).x == chart._rows(0).y, "one row at the mouth")
		_check(last == Chart.MAP_H_CELLS, "and the whole strip at the first wall")
	return true


## The first nodes are one straight line (the user's, 2026-12-11): a node a column on the start's row, each running
## only to the one before and the one after, nothing else on the ground beside them, and the village the last.
func _test_intro_line() -> bool:
	for seed_value in SEEDS:
		var chart := _grown(seed_value)
		var line: Array[Vector2i] = [Chart.START]
		for column in range(1, Chart.INTRO_NODES + 1):
			line.append(Vector2i(column * TILES, 0))
		for at in chart.paths:
			if at.x < Chart.INTRO_NODES * TILES:
				_check(at.y == 0, "seed %d: nothing beside the line (%s)" % [seed_value, at])
		for i in range(1, line.size()):
			_check(chart.stops.has(line[i]), "seed %d: column %d's node stands on the line" % [seed_value, i])
			var near := chart.along(line[i - 1], 1)
			var nexts := near.keys().filter(func(at: Vector2i) -> bool: return near[at] == 1 and chart.is_node(at))
			var want: Array = [line[i]] if i == 1 else [line[i - 2], line[i]]
			nexts.sort()
			_check(nexts == want, "seed %d: node %d runs only along the line (%s)" % [seed_value, i - 1, nexts])
		_check(chart.start_town == line.back(), "seed %d: the village is the line's last" % seed_value)
	return true


func _test_golden_seeds() -> bool:
	for seed_value: int in GOLDEN:
		var digest := _spell(Chart.create(seed_value)).sha256_text()
		_check(digest == GOLDEN[seed_value], "seed %d makes the chart it always did (%s)" % [seed_value, digest])
		_check(_spell(Chart.create(seed_value)) == _spell(Chart.create(seed_value)), "and makes it the same twice")
	# A chart saved before the intro line (no `old_funnel` key) is the chart it was.
	for seed_value: int in FUNNEL_GOLDEN:
		var saved := Chart.create(seed_value).to_dict()
		saved.erase("old_funnel")
		var digest := _spell(Chart.from_dict(saved)).sha256_text()
		_check(digest == FUNNEL_GOLDEN[seed_value], "a funnel save of seed %d keeps its chart (%s)" % [seed_value, digest])
	# A chart saved before the village moved (no `old_start` key) is the chart it was.
	for seed_value: int in OLD_GOLDEN:
		var saved := Chart.create(seed_value).to_dict()
		saved.erase("old_start")
		var digest := _spell(Chart.from_dict(saved)).sha256_text()
		_check(digest == OLD_GOLDEN[seed_value], "an old save of seed %d keeps its village (%s)" % [seed_value, digest])
	return true


## Every tile is reached from the start, nothing behind it, and no node has more than four ways out.
func _test_connected_and_capped() -> bool:
	for seed_value in SEEDS:
		var chart := _grown(seed_value)
		var reached: Dictionary[Vector2i, bool] = {Chart.START: true}
		var queue: Array[Vector2i] = [Chart.START]
		var i := 0
		while i < queue.size():
			for next: Vector2i in chart.paths[queue[i]]:
				if not reached.has(next):
					reached[next] = true
					queue.append(next)
			i += 1
		_check(reached.size() == chart.paths.size(), "seed %d: one network, every corridor joined" % seed_value)
		_check(chart.is_node(Chart.START), "the start is a node")
		for point in chart.paths:
			_check(point.x >= 0, "nothing behind the start (%s)" % point)
			_check((chart.paths[point] as Array).size() <= 4, "no more than four ways out of %s" % point)
	return true


## Every step changes one coordinate by one; a corridor's tiles between nodes run on in two ways only, and lie
## beside another corridor's only by a node -- or in the odd place a tree edge had to force its way through
## (the spec's crossing fallback): a handful a chunk, against thousands of tiles.
func _test_orthogonal_and_unmerged() -> bool:
	for seed_value in SEEDS:
		var chart := _grown(seed_value)
		var near_node := func(tile: Vector2i) -> bool:
			return Chart.DIRS.any(func(step: Vector2i) -> bool: return chart.is_node(tile + step)) or chart.is_node(tile)
		var bad := 0
		for point in chart.paths:
			for next: Vector2i in chart.paths[point]:
				_check(Chart.gap(point, next) == 1, "a corridor steps a tile at a time (%s-%s)" % [point, next])
			if chart.is_node(point):
				continue
			_check((chart.paths[point] as Array).size() == 2, "a corridor tile runs on two ways (%s)" % point)
			for step in Chart.DIRS:
				var side := point + step
				if chart.paths.has(side) and not (chart.paths[point] as Array).has(side) \
						and not near_node.call(point) and not near_node.call(side):
					bad += 1
		@warning_ignore("integer_division")
		var pairs := bad / 2   # each place is seen from both its tiles
		_check(pairs <= 6 * chart.blocks.size(), "seed %d: corridors keep apart (%d places beside)" % [seed_value, pairs])
		# Only `_join_up`'s last resort may crowd a node, where nothing else joins a part of the chart.
		var crowded := 0
		for a: Vector2i in chart.nodes:
			for b: Vector2i in chart.nodes:
				if a < b and Chart.gap(a, b) < Chart.MIN_GAP:
					crowded += 1
		_check(crowded <= 2 * chart.blocks.size(), "seed %d: nodes keep apart (%d pairs crowd)" % [seed_value, crowded])
	return true


## At least two loops a chunk and a tenth of the nodes dead ends.
func _test_loops_and_dead_ends() -> bool:
	for seed_value in SEEDS:
		var chart := Chart.create(seed_value)
		var edges := 0
		var leaves := 0
		for point in chart.paths:
			edges += (chart.paths[point] as Array).size()
		for node in chart.nodes:
			leaves += 1 if (chart.paths[node] as Array).size() == 1 else 0
		@warning_ignore("integer_division")
		var loops := edges / 2 - chart.paths.size() + 1
		_check(loops >= 2 * chart.blocks.size(), "seed %d has loops (%d)" % [seed_value, loops])
		_check(leaves * 10 >= chart.nodes.size(), "and dead ends (%d of %d nodes)" % [leaves, chart.nodes.size()])
	return true


## A chunk is made from the seed alone: made later, or alone, it is the same, and two chunks share exactly
## the border nodes on the column between them.
func _test_seams_match() -> bool:
	var whole := _grown(7)
	var alone := Chart.new()
	alone.seed_value = 7
	alone.make_block(Vector2i(1, 0))
	var line := Chart.BAND * TILES
	for point in alone.nodes:
		if point.x == line:
			_check(whole.is_node(point), "chunk 1 made alone has chunk 0's border node %s" % point)
	for point in whole.nodes:
		if point.x == line:
			_check(alone.is_node(point), "and chunk 0's border node %s is chunk 1's" % point)
	for point in alone.paths:
		if point.x > line:
			_check(whole.paths.has(point) and (whole.paths[point] as Array).size() == (alone.paths[point] as Array).size(),
					"chunk 1's corridor at %s is the same made alone" % point)
	return true


## A wall's column is crossed only at its border nodes, which are no stops; everything stays in the strip.
@warning_ignore("integer_division")
func _test_walls_and_strip() -> bool:
	var chart := _grown(12345)
	var line := Chart.BAND * TILES
	var crossings := 0
	var top := -Chart.MAP_H_CELLS / 2 * TILES - Chart.CELL_TILES / 2
	for point in chart.paths:
		_check(point.y >= top and point.y < top + Chart.MAP_H_CELLS * TILES, "%s is in the strip" % point)
		if point.x == line:
			crossings += 1
			_check(chart.is_node(point) and not chart.stops.has(point), "the wall is crossed at a wall node (%s)" % point)
	for node in chart.nodes:
		_check(chart.stops.has(node) != chart.is_wall(Chart.depth_of(node)),
				"a node is a stop or a piece of a wall (%s)" % node)
	_check(crossings >= 2, "at least two ways through the first wall (%d)" % crossings)
	# Every node in a column beside a wall reaches the wall's line, on either side (the user's, 2026-11-09),
	# without leaving the columns between them: its own corridor, or one through a junction beside it.
	for seed_value in SEEDS:
		var grown := _grown(seed_value)
		var beside := 0
		for node in grown.nodes:
			var depth := Chart.depth_of(node)
			var wall_depth := depth + 1 if grown.is_wall(depth + 1) else depth - 1 if grown.is_wall(depth - 1) else -1
			# A node stands only in a chunk made, which lays the wall's nodes on both its borders.
			if wall_depth < 0:
				continue
			beside += 1
			_check(_reaches_wall(grown, node, wall_depth),
					"seed %d: %s beside the wall at %d runs to it" % [seed_value, node, wall_depth])
			_check(not grown.is_wall(Chart.depth_of(node)) or node.x == Chart.depth_of(node) * TILES,
					"a node in a wall's column stands on its line (%s)" % node)
		_check(beside > 0, "seed %d: nodes stand beside a wall" % seed_value)
	return true


## Whether a corridor from `node` reaches the line of the wall at `wall_depth`, never leaving the columns from
## the node's to the wall's.
static func _reaches_wall(chart: Chart, node: Vector2i, wall_depth: int) -> bool:
	var low := mini(Chart.depth_of(node), wall_depth)
	var high := maxi(Chart.depth_of(node), wall_depth)
	var seen: Dictionary[Vector2i, bool] = {node: true}
	var queue: Array[Vector2i] = [node]
	while not queue.is_empty():
		var at: Vector2i = queue.pop_back()
		for next: Vector2i in chart.paths.get(at, []):
			var depth := Chart.depth_of(next)
			if seen.has(next) or depth < low or depth > high:
				continue
			if next.x == wall_depth * TILES:
				return true
			seen[next] = true
			queue.append(next)
	return false


## Towns stand on stops, none near the start but the start village, and every chunk has a fortress.
func _test_towns() -> bool:
	for seed_value in SEEDS:
		var chart := _grown(seed_value)
		_check(chart.along(Chart.START, Chart.START_TOWN_STEPS).get(chart.start_town) == Chart.START_TOWN_STEPS
				and chart.towns.get(chart.start_town) == TownWorld.Tier.SMALL, "seed %d: the start village" % seed_value)
		var fortresses: Dictionary[Vector2i, bool] = {}
		for town in chart.towns:
			_check(chart.stops.has(town), "a town stands on a stop (%s)" % town)
			_check(town == chart.start_town or Chart.depth_of(town) > Chart.START_TOWN_STEPS, "no town by the start (%s)" % town)
			if chart.towns[town] == TownWorld.Tier.FORTRESS:
				fortresses[chart.block_of(town)] = true
		for block in chart.blocks:
			_check(fortresses.has(block), "seed %d: chunk %d has a fortress" % [seed_value, block.x])
	return true


## Every tile of a made chunk has land, and desert and ice never touch.
func _test_land() -> bool:
	var chart := _grown(12345)
	var touching := 0
	for block in chart.blocks:
		var rect := chart.block_rect(block)
		for x in range(rect.position.x, rect.end.x):
			for y in range(rect.position.y, rect.end.y):
				var here: String = chart.envs.get(Vector2i(x, y), "")
				_check(here != "", "land at %s" % Vector2i(x, y))
				for step: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, -1)]:
					var there: String = chart.envs.get(Vector2i(x, y) + step, here)
					touching += 0 if EnvironmentGenerator.can_border(here, there) else 1
	_check(touching == 0, "no two lands that may not meet touch (%d)" % touching)
	return true


## A corridor tile costs no sight; a node costs one; nothing past `deepest` columns.
func _test_sight_counts_nodes() -> bool:
	var chart := Chart.new()
	for x in 13:
		chart._link(Vector2i(x, 0), Vector2i(x + 1, 0))
	for x: int in [0, 6, 13]:
		chart.nodes[Vector2i(x, 0)] = true
	var seen := chart.along(Vector2i(0, 0), 1)
	_check(seen.get(Vector2i(5, 0)) == 0, "the corridor before a node is free")
	_check(seen.get(Vector2i(6, 0)) == 1, "the next node is one step")
	_check(seen.get(Vector2i(12, 0)) == 1, "the corridor past it costs nothing more")
	_check(not seen.has(Vector2i(13, 0)), "the node after is past the reach")
	_check(not chart.along(Vector2i(0, 0), 9, 0).has(Vector2i(6, 0)), "nothing deeper than asked")
	return true


func _test_save_round_trip() -> bool:
	var chart := _grown(12345)
	var data := chart.to_dict()
	var problem := []
	var back := Chart.from_dict(JSON.parse_string(JSON.stringify(data)), problem)
	_check(back != null and problem.is_empty(), "a saved chart reads back (%s)" % [problem])
	_check(back != null and _spell(back) == _spell(chart), "and is the same chart, made again")
	return true


func _test_a_bad_save_is_refused() -> bool:
	var good := Chart.create(7).to_dict()
	var bad := {
		"not a dictionary": [],
		"no seed": _without(good, "seed"),
		"chunks not numbers": _with(good, "chunks", ["a"]),
		"a chunk behind the start": _with(good, "chunks", [-1]),
		"walls no distance apart": _with(good, "wall_step", 0),
	}
	for reason: String in bad:
		var problem := []
		_check(Chart.from_dict(bad[reason], problem) == null and not problem.is_empty(), "refused: %s" % reason)
	return true


func _without(data: Dictionary, key: String) -> Dictionary:
	var copy := data.duplicate(true)
	copy.erase(key)
	return copy


func _with(data: Dictionary, key: String, value: Variant) -> Dictionary:
	var copy := data.duplicate(true)
	copy[key] = value
	return copy


## ChartView swaps its axes upright and finds the same point back either way, and draws a chart: a town
## where one is seen, a dot on every other seen node, paths cut short of a town.
func _test_the_view_turns() -> bool:
	var view := ChartView.new()
	root.add_child(view)
	for tall: bool in [false, true]:
		view.tall = tall
		for point: Vector2i in [Vector2i(0, 0), Vector2i(3, -2), Vector2i(17, 40)]:
			_check(view.point_at(view.place(point)) == point, "%s comes back from where it is drawn" % point)
	view.tall = false
	_check(view.place(Vector2i(2, 0)).x > view.place(Vector2i(1, 0)).x, "deeper is further right, wide")
	view.tall = true
	_check(view.place(Vector2i(2, 0)).y < view.place(Vector2i(1, 0)).y, "and further up, upright")
	var chart := Chart.create(7)
	var everything: Dictionary[Vector2i, bool] = {}
	for point in chart.paths:
		everything[point] = true
	view.show_chart(chart, everything, everything)
	var dots := 0
	for point in chart.nodes:
		dots += 0 if chart.towns.has(point) else 1
	_check(view.get_node("Stops").get_child_count() == dots, "a dot on every seen node but a town")
	_check(view.get_node("Towns").get_child_count() == chart.towns.size(), "every seen town drawn")
	var circles := view._town_circles()
	var drawn := 0
	for dotted: Node in view._paths_root.get_children():
		for at: Vector2 in dotted.get("dots"):
			drawn += 1
			for circle: Array in circles:
				_check(at.distance_to(circle[0]) >= circle[1] - 0.01, "no path inside a town's circle")
	_check(drawn > 0, "the charted paths are drawn as dots")
	view.queue_free()
	return true
