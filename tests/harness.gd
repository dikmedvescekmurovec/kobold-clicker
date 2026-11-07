extends SceneTree
## Base for everything in tests/: the deferred start every script needs, plus the failure count and
## the pass/fail tail the assertion suites need. A script extends this and overrides _run; a suite
## also checks with _check and finishes with _report("its name"). The screenshot scripts use only the
## start and the shared seed.
##
## Each _test_* function returns true, and _run checks that it did, because a script error aborts the
## function and makes it return null instead — which would otherwise pass silently. (`run_all.py`
## refuses a suite that calls one without checking it.) `-- --only=_test_name` after the script's path
## runs that one test instead of _run.

## A chart cell's tiles each way (`Chart.CELL_TILES`): what turns a depth into a tile column in the suites.
const TILES := Chart.CELL_TILES
## Seed the suites and the screenshot scripts generate their town world from.
const WORLD_SEED := 12345
## The player's own files. Nothing under tests/ may write them: a suite that did fails as it reports.
const PLAYERS_FILES := ["user://inventory.json", "user://map.json", "user://settings.cfg", "user://cloud.cfg"]

var _failures := 0
var _reported := false
var _players_files := {}


func _initialize() -> void:
	for path: String in PLAYERS_FILES:
		_players_files[path] = _written_at(path)
	# The root only enters the tree after _initialize, so nodes added here would not get _ready yet.
	_begin.call_deferred()


func _begin() -> void:
	var only := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--only="):
			only = argument.trim_prefix("--only=")
	if only.is_empty():
		@warning_ignore("redundant_await")
		await _run()
	else:
		var takes := -1
		for method: Dictionary in (get_script() as Script).get_script_method_list():
			if method.name == only:
				takes = (method.args as Array).size()
		if takes != 0:
			_check(false, "%s %s" % [only, "is not a test of this suite" if takes < 0
					else "takes arguments, which only its suite's _run knows"])
		else:
			_check(await call(only) == true, "%s ran to the end" % only)
		_report(only)
	# A script error in a suite's _run itself stops it short of its _report, and it would never quit.
	# (The screenshot and video scripts report nothing and quit themselves.)
	var suite: bool = (get_script() as Script).resource_path.get_file().begins_with("test_")
	if suite and not _reported:
		printerr("FAIL: the script ended before its report")
		quit(1)


## Overridden by each suite.
func _run() -> void:
	pass


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)


## Prints the verdict and quits non-zero if anything failed. `label` names the suite, e.g. "hex map".
func _report(label: String) -> void:
	_reported = true
	for path: String in PLAYERS_FILES:
		_check(_written_at(path) == _players_files[path], "%s, the player's own, is left alone" % path)
	if _failures == 0:
		print("All %s tests passed" % label)
	else:
		printerr("%d %s check(s) failed" % [_failures, label])
	quit(1 if _failures else 0)


func _written_at(path: String) -> int:
	return FileAccess.get_modified_time(path) if FileAccess.file_exists(path) else 0


## The chart's stand-ins for the hex map's "the tile east of the start" (2026-11-06): the nodes a path leads
## to from `from`, nearest the start's line first, so a seed always gives the same one.
func _doors(view: MapBuilder, from := MapBuilder.CENTER) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	out.assign(view.next_nodes(from).keys())
	# Plain land first: a chest, a lair or a town is fought (or not) in a way of its own.
	var plain := func(cell: Vector2i) -> int:
		return 1 if view.has_chest(cell) or not view.boss_at(cell).is_empty() or view.town_tier(cell) != -1 else 0
	out.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		if plain.call(a) != plain.call(b):
			return plain.call(a) < plain.call(b)
		return absi(a.y) < absi(b.y) or (absi(a.y) == absi(b.y) and a < b))
	return out


## The `index`th node a path leads to from the start; HexMap.NO_CELL past the last.
func _next_door(view: MapBuilder, index := 0) -> Vector2i:
	var doors := _doors(view)
	return doors[index] if index < doors.size() else HexMap.NO_CELL


## A node that can be charted now and is not `not_this`: the start's second door -- one not beside `not_this`
## first, so a walk to it from there crosses the start -- else any.
func _other_door(view: MapBuilder, not_this: Vector2i) -> Vector2i:
	var beside := view.next_nodes(not_this) if view.lattice.paths.has(not_this) else {}
	for door in _doors(view):
		if door != not_this and view.can_chart(door) and not beside.has(door):
			return door
	for door in _doors(view):
		if door != not_this and view.can_chart(door):
			return door
	for cell: Vector2i in view.lattice.paths:
		if cell != not_this and view.can_chart(cell):
			return cell
	return HexMap.NO_CELL


## A node of the first standing wall, its land made and charted first, that can be charted from it: the one
## nearest the start's line. (A forced crossing can stand a junction on the wall's column, which is a piece
## of the wall too, and the border node behind it is reached only once the wall falls.)
func _wall_node(view: MapBuilder, chartable := true) -> Vector2i:
	var depth := view.land_radius + 1
	view.lattice.grow_around(Vector2i(depth * Chart.CELL_TILES, 0))
	view._land_grew()
	if chartable:
		view.reveal_all()
	var best := HexMap.NO_CELL
	for cell: Vector2i in view.lattice.nodes:
		var nearer := best == HexMap.NO_CELL or absi(cell.y) < absi(best.y)
		if Chart.depth_of(cell) == depth and (view.can_chart(cell) or not chartable) and nearer:
			best = cell
	return best


## `count` nodes out from the start along the paths, the start first: the hex map's "a line east". A chain
## of plain nodes (no chest, lair or town) where the chart has one, the deeper way tried first.
func _steps_out(view: MapBuilder, count: int) -> Array[Vector2i]:
	var plain := func(cell: Vector2i) -> bool:
		return not view.has_chest(cell) and view.boss_at(cell).is_empty() and view.town_tier(cell) == -1
	var found := _chain(view, [MapBuilder.CENTER] as Array[Vector2i], count, plain)
	if found.is_empty():
		found = _chain(view, [MapBuilder.CENTER] as Array[Vector2i], count, func(_c: Vector2i) -> bool: return true)
	return found


func _chain(view: MapBuilder, line: Array[Vector2i], count: int, ok: Callable) -> Array[Vector2i]:
	if line.size() > count:
		return line
	var options := _doors(view, line[-1]).filter(func(cell: Vector2i) -> bool:
		return not line.has(cell) and bool(ok.call(cell)))
	options.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x > b.x)
	for option: Vector2i in options:
		var longer := line.duplicate()
		longer.append(option)
		var done := _chain(view, longer, count, ok)
		if not done.is_empty():
			return done
	return []
