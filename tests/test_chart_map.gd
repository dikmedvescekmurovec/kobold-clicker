extends "res://tests/harness.gd"
## The game's side of the chart (Scenes/Map/map_builder.gd on a `Chart`): the start, charting and sight
## along the paths, the Nightwalkers and distant charting, walking, the wall's fall, the cave, chests and
## lairs, and the save -- a hex map's dropped once.

const SCRATCH := "user://test_chart_map.json"
const ORIGIN := Vector2i(128, 128)
const SEED := 5

var _map: HexMap


func _run() -> void:
	_map = load("res://Scenes/Map/hex_map.tscn").instantiate()
	root.add_child(_map)
	_check(_test_the_start() == true, "start ran")
	_check(_test_neighbours_both_ways() == true, "neighbours ran")
	_check(_test_charting_and_sight() == true, "charting ran")
	_check(_test_blind_and_dark() == true, "blind and dark ran")
	_check(_test_distant_charting() == true, "distant ran")
	_check(_test_walking() == true, "walking ran")
	_check(_test_the_wall_falls() == true, "wall ran")
	_check(_test_the_cave() == true, "cave ran")
	_check(_test_chests_and_lairs() == true, "chests and lairs ran")
	_check(_test_saving() == true, "saving ran")
	_check(_test_a_hex_save_is_dropped() == true, "hex save ran")
	_map.queue_free()
	_report("chart_map")


func _new() -> MapBuilder:
	return MapBuilder.create(_map, TownWorld.generate(WORLD_SEED, ORIGIN), ORIGIN, SEED)


func _test_the_start() -> bool:
	var view := _new()
	_check(view.charted(MapBuilder.CENTER) and view.player_cell == MapBuilder.CENTER,
			"the start is charted, the hero on it")
	_check(not _doors(view).is_empty(), "paths lead on from the start")
	for door in _doors(view):
		_check(view.seen(door) and not view.charted(door) and view.can_chart(door), "%s is seen and can be fought" % door)
		_check(view.shown(door) and _map.has_tile(door), "and answers the mouse")
		var middle := _map.view.to_global(_map.view.place(door))
		_check(_map.cell_at(middle + Vector2(HexMap.PICK_REACH - 1, 0)) == door, "and a press a tile off it too")
		_check(_map.cell_at(middle + Vector2(HexMap.PICK_REACH + 1, 0)) != door, "but not one past its reach")
	_check(view.town_tier(view.start_town - ORIGIN) == TownWorld.Tier.SMALL, "the start village stands")
	_check(view.walls_fallen() == 0 and view.is_wall(Vector2i((MapBuilder.START_LAND_RADIUS + 1) * TILES, 0)),
			"the first wall stands on column %d" % (MapBuilder.START_LAND_RADIUS + 1))
	return true


## A node's neighbours along the paths are the same asked from either end, with the bends between.
func _test_neighbours_both_ways() -> bool:
	var view := _new()
	for node: Vector2i in view.lattice.paths:
		if not view.lattice.is_node(node):
			continue
		var near := view.next_nodes(node)
		for other in near:
			var back := view.next_nodes(other)
			_check(back.has(node) and (back[node] as Array).size() == (near[other] as Array).size(),
					"%s and %s are each other's neighbours, as far apart either way" % [node, other])
			for bend: Vector2i in near[other]:
				_check(not view.lattice.is_node(bend), "only bends between (%s)" % bend)
	return true


func _test_charting_and_sight() -> bool:
	var view := _new()
	var door := _next_door(view)
	var shown := view.chart(door, 1)
	view.map.player.finish_walk()
	_check(view.charted(door) and view.player_cell == door, "charted, and the hero walks there")
	for bend: Vector2i in view.next_nodes(MapBuilder.CENTER)[door]:
		_check(view.charted(bend), "the bends on the way are charted with it")
	for next in view.next_nodes(door):
		_check(view.seen(next), "a node a step on is seen (%s)" % next)
	_check(shown >= 0, "and the count comes back")
	_check(view.chart(Vector2i(40, 40)) == -1, "a point nowhere near cannot be charted")
	return true


func _test_blind_and_dark() -> bool:
	var view := _new()
	var line := _steps_out(view, 3)
	view.chart(line[1], 0)
	view.map.player.finish_walk()
	_check(not view.seen(line[2]), "charted blind, the next node stays in the fog")
	_check(view.can_chart(line[2]), "and is still there to be fought for")
	_check(not view.can_chart(line[3]), "but not the one past it")
	view.dark_reach = func() -> int: return 2
	_check(view.can_chart(line[3]) and view.dark_path(line[3]) == [line[1], line[2], line[3]],
			"two steps of reach: the way in is fought a node at a time (%s)" % [view.dark_path(line[3])])
	return true


func _test_distant_charting() -> bool:
	var view := _new()
	var line := _steps_out(view, 3)
	for cell in line:
		view._show(cell, MapBuilder.State.UNCHARTED if cell != MapBuilder.CENTER else MapBuilder.State.CHARTED)
		for between: Array in view.next_nodes(cell).values():
			for bend: Vector2i in between:
				view._show(bend, MapBuilder.State.UNCHARTED)
	_check(not view.can_chart(line[3]), "a seen node three steps out is out of reach")
	view.distant = true
	_check(view.can_chart(line[3]) and view.dark_path(line[3]).size() == 4,
			"distant charting reaches it across seen nodes")
	return true


func _test_walking() -> bool:
	var view := _new()
	var line := _steps_out(view, 2)
	var route := view.walk_onto(line[1])
	_check(not route.is_empty() and route[-1] == line[1], "walked onto, the walk ends on the node")
	view.map.player.finish_walk()
	_check(view.player_cell == line[1] and not view.charted(line[1]), "stood on it, not charted until won")
	_check(view.route_to(MapBuilder.CENTER).back() == MapBuilder.CENTER, "and the way back runs over the bends")
	view.chart(line[1])
	view.map.player.finish_walk()
	view.chart(line[2])
	view.map.player.finish_walk()
	view.move_to(MapBuilder.CENTER)
	view.map.player.stop_walk()
	view.map.player.finish_walk()
	_check(view.lattice.is_node(view.player_cell), "a walk stopped ends on a node, never a bend (%s)" % view.player_cell)
	return true


func _test_the_wall_falls() -> bool:
	var view := _new()
	view.reveal_all()
	var wall := _wall_node(view)
	view.reveal_all()
	_check(wall != HexMap.NO_CELL and view.is_wall(wall) and view.lattice.is_node(wall), "a path crosses the wall: a node")
	var beyond := Vector2i(wall.x + Chart.CELL_TILES, wall.y)
	_check(view.is_wasteland(beyond), "past it, wasteland")
	view.chart(wall)
	_check(view.walls_fallen() == 1 and view.is_land(beyond) and view.breach == wall, "broken, the whole wall falls")
	_check(view.is_wall(Vector2i(wall.x + MapBuilder.WALL_STEP * TILES, 0)),
			"and the next stands %d deeper" % MapBuilder.WALL_STEP)
	return true


func _test_the_cave() -> bool:
	var view := _new()
	var wall := _wall_node(view)
	view.reveal_all()
	view.chart(wall)
	_check(view.place_cave(view.breach), "the cave goes down beside the breach")
	_check(view.lattice.stops.has(view.cave) and view.cave.x > wall.x and not view.on_wall_ring(view.cave)
			and view.lattice.along(wall, MapBuilder.CAVE_NEAR).has(view.cave) and view.town_tier(view.cave) == -1,
			"on a stop past the wall, a few steps along the paths (%s)" % view.cave)
	_check(not view.place_cave(view.breach), "once a world")
	return true


func _test_chests_and_lairs() -> bool:
	var view := _new()
	# The first band is a funnel of few stops (2026-12-04): open the second too, so lairs stand on the land.
	view.land_radius += Chart.BAND
	view.lattice.grow_around(Vector2i(view.land_radius * TILES, 0))
	view._land_grew()
	var chests := 0
	var lairs: Array[Vector2i] = []
	for stop: Vector2i in view.lattice.stops:
		if view.has_chest(stop):
			chests += 1
			_check(MapBuilder.steps_of(stop) >= MapBuilder.CHEST_MIN_DISTANCE and view.town_tier(stop) == -1
					and view.is_land(stop),
					"a chest on an open stop (%s)" % stop)
			for near: Vector2i in view.lattice.along(stop, MapBuilder.CHEST_SPACING):
				_check(near == stop or not view.has_chest(near) and view.town_tier(near) == -1,
						"no chest or town within CHEST_SPACING of a chest (%s)" % stop)
		if not view.boss_at(stop).is_empty():
			lairs.append(stop)
	_check(chests > 0, "chests stand on the chart")
	for lair in lairs:
		_check(lair.x >= MapBuilder.LAIR_MIN_DISTANCE and not view.has_chest(lair), "a lair stands apart (%s)" % lair)
		for other in lairs:
			_check(other == lair or Chart.gap(lair, other) > MapBuilder.LAIR_SPACING, "and never near another")
		var way := view.trail_of(lair)
		var at := lair
		for k in range(way.size() - 1, -1, -1):
			_check((view.lattice.paths[at] as Array).has(way[k]), "its trail follows the paths")
			at = way[k]
	# A lair's boss falls three times, running two nodes on after each fall but the last, along the paths,
	# onto open land in his own band; where he went is saved (the user's, 2026-11-08).
	_check(not lairs.is_empty(), "a lair stands on the grown land")
	if lairs.is_empty():
		return true
	var lair := lairs[0]
	var boss := view.boss_at(lair)
	var at := lair
	for life in MapBuilder.LAIR_LIVES - 1:
		view._show(at, MapBuilder.State.CHARTED)
		var to := view.lair_won(at)
		# He is seen running there, and stands on it only once he has arrived (the user's, 2026-12-08).
		var runners := _map.chests.get_children().filter(func(child: Node) -> bool:
			return child.has_meta(MapBuilder.RUNNER) and not child.is_queued_for_deletion())
		_check(runners.size() == 1 and view._running.has(to)
				and (runners[0] as CombatActor).position == _map.cell_position(at) + MapBuilder.LAIR_FEET,
				"a beaten boss sets off from his stop, a runner until he gets there")
		(runners[0] as Node).free()
		view._running.erase(to)
		_check(to != at and view.boss_at(to) == boss and view.lives_taken(to) == life + 1,
				"he falls and runs on, %s still (%s to %s)" % [boss, at, to])
		_check(not view.charted(to) and view.seen(to) and view.ring_of(to) == view.ring_of(at)
				and view.town_tier(to) == -1 and not view.has_chest(to), "to an open stop in his band, uncovered")
		var way: Array = view.fled[lair][2]
		var from := at
		for point: Vector2i in way:
			_check((view.lattice.paths[from] as Array).has(point), "along the paths")
			from = point
		at = to
	_check(view.to_save().save(SCRATCH), "where he ran is written")
	var save := MapSave.load_from(SCRATCH)
	var back := MapBuilder.restore(_map, TownWorld.from_dict(save.towns), save)
	_check(back.boss_at(at) == boss and back.lives_taken(at) == MapBuilder.LAIR_LIVES - 1
			and back.boss_at(lair).is_empty(), "and read back where he stands")
	view._show(at, MapBuilder.State.CHARTED)
	_check(view.lair_won(at) == at and view.boss_at(at).is_empty() and view.lives_taken(at) == MapBuilder.LAIR_LIVES,
			"his last fall wins the lair for good")
	return true


func _test_saving() -> bool:
	var view := _new()
	var door := _next_door(view)
	view.chart(door)
	view.map.player.finish_walk()
	_check(view.to_save().save(SCRATCH), "written")
	var problem := []
	var save := MapSave.load_from(SCRATCH, problem)
	_check(save != null and problem.is_empty() and not save.old_hex, "and read back (%s)" % [problem])
	var checked := save.lattice
	var back := MapBuilder.restore(_map, TownWorld.from_dict(save.towns), save)
	_check(checked != null and back.lattice == checked and save.lattice == null,
			"the chart checked as the save loaded is the one restored, its chunks made once")
	_check(MapBuilder.restore(_map, TownWorld.from_dict(save.towns), save).lattice.to_dict() == back.lattice.to_dict(),
			"a second restore of the same save builds the same chart again")
	back = MapBuilder.restore(_map, TownWorld.from_dict(save.towns), MapSave.load_from(SCRATCH))
	_check(back.charted(door) and back.player_cell == door and back.name_of(door) == view.name_of(door),
			"the same chart, charted and named as it was")
	_check(JSON.stringify(back.lattice.to_dict()) == JSON.stringify(view.lattice.to_dict()), "its land and paths whole")
	FileAccess.open(SCRATCH, FileAccess.WRITE).store_string(JSON.stringify({"version": MapSave.VERSION + 1}))
	problem.clear()
	_check(MapSave.load_from(SCRATCH, problem) == null and not problem.is_empty(), "a newer save is refused")
	var data: Dictionary = JSON.parse_string(JSON.stringify({"version": MapSave.VERSION, "world_seed": 1,
			"map_seed": 1, "land_radius": 11, "origin": [128, 128], "player_cell": [0, 0], "chart": {"seed": 1}}))
	FileAccess.open(SCRATCH, FileAccess.WRITE).store_string(JSON.stringify(data))
	problem.clear()
	_check(MapSave.load_from(SCRATCH, problem) == null and not problem.is_empty(),
			"a chart that cannot be read is refused")
	DirAccess.remove_absolute(SCRATCH)
	return true


## A hex map's save (version 4 or older) is no refusal: read as old_hex, for the main scene to drop once.
func _test_a_hex_save_is_dropped() -> bool:
	FileAccess.open(SCRATCH, FileAccess.WRITE).store_string(JSON.stringify({"version": 4, "world_seed": 1,
			"map_seed": 2, "land_radius": 23, "env_rows": ["0"]}))
	var problem := []
	var save := MapSave.load_from(SCRATCH, problem)
	_check(save != null and save.old_hex and problem.is_empty(), "a hex save is read as one, not refused")
	# The first chart's save (version 5, a lattice, only ever written by development builds) goes the same way.
	FileAccess.open(SCRATCH, FileAccess.WRITE).store_string(JSON.stringify({"version": 5, "world_seed": 1,
			"map_seed": 2, "land_radius": 11, "chart": {"seed": 2, "wall_step": 12, "land": {}, "paths": []}}))
	problem.clear()
	save = MapSave.load_from(SCRATCH, problem)
	_check(save != null and save.old_hex and problem.is_empty(), "and so is the first chart's")
	var hero := Inventory.new()
	hero.runed["130,128"] = {}
	hero.fortunes["chest"] = [130, 130]
	hero.homeland.assign(["grass", "ice"])
	hero.farthest_land = 35
	hero.forget_hex_map()
	_check(hero.runed.is_empty() and not hero.fortunes.has("chest") and hero.homeland.is_empty(),
			"what the old map's spots kept is forgotten")
	_check(hero.farthest_land == 35 and hero.walls_ever() == 2, "and the walls ever fallen stay")
	DirAccess.remove_absolute(SCRATCH)
	return true
