extends "res://tests/harness.gd"
## The Delve chart's model (Scenes/Map/chart.gd): what a seed makes, the rules its paths, stops, towns and
## land keep, sight along the paths, growing, and the save.

## sha256 of `Chart.create(seed).to_dict()` as JSON, as the generator stood on 2026-11-06. A save holds the
## chart it was given and grows it from there, so a digest that moves is a world that moved under its player:
## put the generator back, never the digest.
const GOLDEN := {
	7: "817eab9c5349ae1678975b562cd13ed9e24bc41515f797ecce79409dc800c775",
	12345: "0999cf1d1e547dcef671e4ec2c2e388c8ac29d00436a653119cf85ce63d81a68",
}


func _run() -> void:
	_check(_test_golden_seeds() == true, "golden seeds ran")
	_check(_test_paths_reach_every_stop() == true, "paths ran")
	_check(_test_stops_stand_apart() == true, "stops ran")
	_check(_test_towns() == true, "towns ran")
	_check(_test_land() == true, "land ran")
	_check(_test_growing_keeps_what_was_made() == true, "growing ran")
	_check(_test_walls_stand_where_paths_cross() == true, "walls ran")
	_check(_test_sight_counts_nodes() == true, "sight ran")
	_check(_test_save_round_trip() == true, "round trip ran")
	_check(_test_a_bad_save_is_refused() == true, "refusals ran")
	_check(_test_the_view_turns() == true, "the view ran")
	_report("chart")


func _grown(seed_value: int) -> Chart:
	var chart := Chart.create(seed_value)
	chart.grow_around(Vector2i(18, 0))
	return chart


func _test_golden_seeds() -> bool:
	for seed_value: int in GOLDEN:
		var digest := JSON.stringify(Chart.create(seed_value).to_dict()).sha256_text()
		_check(digest == GOLDEN[seed_value], "seed %d makes the chart it always did (%s)" % [seed_value, digest])
	return true


## Every stop is reached from the start; a path steps to a lattice neighbour, never behind the start and never
## along a wall's column.
func _test_paths_reach_every_stop() -> bool:
	for seed_value: int in GOLDEN:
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
		_check(reached.size() == chart.paths.size(), "seed %d: one network, every path joined" % seed_value)
		for stop in chart.stops:
			_check(reached.has(stop), "seed %d: stop %s is on a path" % [seed_value, stop])
		for point in chart.paths:
			_check(point.x >= 0, "nothing behind the start (%s)" % point)
			for next: Vector2i in chart.paths[point]:
				_check(Chart.gap(point, next) == 1, "a path steps to a neighbour (%s-%s)" % [point, next])
				_check(not (chart.is_wall(point.x) and next.x == point.x),
						"a path crosses a wall's column, never runs along it (%s-%s)" % [point, next])
	return true


func _test_stops_stand_apart() -> bool:
	var chart := _grown(7)
	for stop in chart.stops:
		_check(not chart.is_wall(stop.x), "no stop on a wall's column (%s)" % stop)
		for step in Chart.DIRS:
			_check(not chart.stops.has(stop + step), "stops never side by side (%s)" % stop)
	return true


## Towns stand on stops, none near the start but the start village, and every block with room has a fortress.
func _test_towns() -> bool:
	for seed_value: int in GOLDEN:
		var chart := _grown(seed_value)
		_check(chart.start_town.x == Chart.START_TOWN_DEPTH, "the start village is %d deep" % Chart.START_TOWN_DEPTH)
		_check(chart.towns.get(chart.start_town) == TownWorld.Tier.SMALL, "the start village is small")
		var fortresses: Dictionary[Vector2i, bool] = {}
		for town in chart.towns:
			_check(chart.stops.has(town), "a town stands on a stop (%s)" % town)
			_check(town == chart.start_town or Chart.gap(town, Chart.START) > Chart.KEEP_OUT,
					"no town but the village near the start (%s)" % town)
			if chart.towns[town] == TownWorld.Tier.FORTRESS:
				fortresses[Chart.block_of(town)] = true
		for block in chart.blocks:
			var room := false
			for stop in chart.stops:
				room = room or (Chart.block_of(stop) == block and Chart.gap(stop, Chart.START) > Chart.KEEP_OUT)
			_check(not room or fortresses.has(block), "seed %d: block %s has a fortress" % [seed_value, block])
	return true


## Every lattice point of a made block has land, and no two environments that may not meet touch, diagonals too.
func _test_land() -> bool:
	var chart := _grown(12345)
	for block in chart.blocks:
		var rect := Chart.block_rect(block)
		for x in range(rect.position.x, rect.end.x):
			for y in range(rect.position.y, rect.end.y):
				var point := Vector2i(x, y)
				_check(chart.envs.has(point), "land at %s" % point)
				for step: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, -1)]:
					if chart.envs.has(point + step):
						_check(EnvironmentGenerator.can_border(chart.envs[point], chart.envs[point + step]),
								"%s may border %s" % [chart.envs[point], chart.envs[point + step]])
	_check(not EnvironmentGenerator.square, "the generator is back on hexes after the chart is made")
	return true


## A block made later adds to the chart and changes nothing made before: land, stops, towns and paths.
func _test_growing_keeps_what_was_made() -> bool:
	var chart := Chart.create(7)
	var before := chart.to_dict()
	var old_paths := chart.paths.duplicate(true)
	chart.grow_around(Vector2i(10, 10))
	var after := chart.to_dict()
	_check(chart.blocks.size() > (before.blocks as Array).size() / 2, "growing made blocks")
	for key: String in before.land:
		_check(after.land.get(key) == before.land[key], "block %s's land is as it was" % key)
	for point: Vector2i in old_paths:
		for next: Vector2i in old_paths[point]:
			_check((chart.paths[point] as Array).has(next), "the path %s-%s is still laid" % [point, next])
	var stops: Array = before.stops
	for i in range(0, stops.size(), 2):
		_check(chart.stops.has(Vector2i(stops[i], stops[i + 1])), "a stop stays")
	var towns: Array = before.towns
	for i in range(0, towns.size(), 3):
		_check(chart.towns.get(Vector2i(towns[i], towns[i + 1])) == towns[i + 2], "a town stays as it was")
	return true


func _test_walls_stand_where_paths_cross() -> bool:
	var chart := _grown(7)
	var crossings := 0
	for point in chart.paths:
		if point.x == Chart.BAND:
			crossings += 1
			_check(chart.is_node(point), "a path crossing the wall is fought there (%s)" % point)
	_check(crossings > 0, "paths cross the first wall")
	_check(not chart.is_node(Vector2i(Chart.BAND, 999)), "no wall node off the paths")
	return true


## A bend or a meeting of paths costs no sight; a node costs one; nothing past `deepest`.
func _test_sight_counts_nodes() -> bool:
	var chart := Chart.new()
	for x in 5:
		chart._link(Vector2i(x, 0), Vector2i(x + 1, 0))
	chart.stops[Vector2i(0, 0)] = true
	chart.stops[Vector2i(3, 0)] = true
	chart.stops[Vector2i(5, 0)] = true
	var seen := chart.along(Vector2i(0, 0), 1)
	_check(seen.get(Vector2i(2, 0)) == 0, "the bends before a node are free")
	_check(seen.get(Vector2i(3, 0)) == 1, "the next node is one step")
	_check(seen.get(Vector2i(4, 0)) == 1, "the bend past it costs nothing more")
	_check(not seen.has(Vector2i(5, 0)), "the node after is past the reach")
	_check(not chart.along(Vector2i(0, 0), 9, 2).has(Vector2i(3, 0)), "nothing deeper than asked")
	return true


func _test_save_round_trip() -> bool:
	var chart := _grown(12345)
	var data := chart.to_dict()
	var problem := []
	var back := Chart.from_dict(JSON.parse_string(JSON.stringify(data)), problem)
	_check(back != null and problem.is_empty(), "a saved chart reads back (%s)" % [problem])
	_check(back != null and JSON.stringify(back.to_dict()) == JSON.stringify(data), "and is the same chart")
	return true


func _test_a_bad_save_is_refused() -> bool:
	var good := Chart.create(7).to_dict()
	var bad := {
		"not a dictionary": [],
		"no seed": _without(good, "seed"),
		"a jumping path": _with(good, "paths", [0, 0, 2, 0]),
		"paths not numbers": _with(good, "paths", ["a", 0, 1, 0]),
		"an unknown environment": _with(good, "legend", ["lava"]),
		"land missing": _with(good, "land", {}),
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
	var nodes := 0
	for point in chart.paths:
		nodes += 1 if chart.is_node(point) and not chart.towns.has(point) else 0
	_check(view.get_node("Stops").get_child_count() == nodes, "a dot on every seen node but a town")
	_check(view.get_node("Towns").get_child_count() == chart.towns.size(), "every seen town drawn")
	var town := chart.start_town
	var circles := view._town_circles()
	for line in view._paths_root.get_children():
		if line is Line2D:
			for at: Vector2 in (line as Line2D).points:
				for circle: Array in circles:
					_check(at.distance_to(circle[0]) >= circle[1] - 0.01, "no path inside a town's circle")
	_check(view.point_at(view.place(town)) == town, "the start village is where it is drawn")
	view.queue_free()
	return true
