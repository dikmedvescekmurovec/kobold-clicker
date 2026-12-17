class_name MapSave
extends RefCounted
## The explored chart on disk, `user://map.json`. Nothing here is regenerated on load, and a save that
## cannot be honoured exactly is refused rather than quietly replaced (`load_from`).
##
## MapSave never names MapBuilder, which names it: that is the class cycle Godot's checker bites on. So
## the states are raw ints here and STATE_NAMES is the legend they are written through; MapBuilder does
## the casting, and a test pins the two lists against each other.

const SAVE_PATH := "user://map.json"
## 10 is the chart whose first band is a funnel (2026-12-04):
## `Chart.to_dict` is its seed and chunks. A save of 1-4 is the hex map, 5 the first chart (a lattice, its land
## and paths written out), 6 the spec's chart 32 cells across, 7 its 16 cells of 6, 8 its 20 cells of 5 with
## crowded junctions and 9 those kept apart (5 to 7 and 9 only ever in development builds); the same seed makes other paths now, so each is
## read as `old_hex` and dropped once (the user's, 2026-11-06), the inventory kept.
const VERSION := 10
const FIRST_CHART := 10

## MapBuilder.State by name, lowest value first. Written into every save as the legend its states index,
## so reordering the enum can never quietly reinterpret a file already on disk.
const STATE_NAMES := ["hidden", "uncharted", "charted"]
var sheet: String
var world_seed: int
var map_seed: int
var origin: Vector2i
## How far the land reaches before the standing ice wall, in columns of depth.
var land_radius := 0
## The Gollux cave's point, `HexMap.NO_CELL` for a world that has none yet.
var cave := HexMap.NO_CELL
var player_cell: Vector2i
## The town world, as TownWorld.to_dict wrote it: only its seed is still read (the services a town has).
var towns: Dictionary = {}
## `Chart.to_dict`: read back with `Chart.from_dict`, which `load_from` has already asked.
var chart: Dictionary = {}
## The chart `load_from` built from `chart` as it checked it, handed to `MapBuilder.restore`, which takes it so the
## save's every chunk is made once (`Chart.from_dict` makes them all); null on a save `MapBuilder.to_save` wrote.
var lattice: Chart = null
## What each point the player has seen is called.
var names: Dictionary[Vector2i, String] = {}
## MapBuilder.State per point, as its raw value; HIDDEN is the absence of an entry.
var states: Dictionary[Vector2i, int] = {}
## Every lair a boss has fled (`MapBuilder.fled`): the stop it was first rolled on -> [the stop he stands on
## now, the lives taken, the points he ran along]. Added 2026-11-08: a save without it holds no boss that ever
## ran.
var lairs: Dictionary[Vector2i, Array] = {}
## A hex map's save (version 1-4): nothing but this is read, and the caller drops it.
var old_hex := false


## What a saved chart is *read through*: the sheet's `env_adjacency`, which decides which land may border
## which (`Chart` grew its land under it). A rebuilt sheet that retouches a pixel changes nothing a save
## depends on and must not cost the player their map. SHA-256 of a canonical spelling rather than hash(),
## whose value is Godot's business and could change under a player between one build and the next.
static func fingerprint() -> String:
	var parts := PackedStringArray()
	var adjacency := SheetMeta.env_adjacency()
	var envs_sorted := adjacency.keys()
	envs_sorted.sort()
	for env: String in envs_sorted:
		var allowed := Array(adjacency[env])
		allowed.sort()
		parts.append("%s>%s" % [env, ",".join(allowed)])
	return "|".join(parts).sha256_text()


## Writes the map to `path`, whole or not at all (`SafeFile`). Returns whether it got there; a failed
## write is worth a warning but never worth stopping play for.
func save(path := SAVE_PATH) -> bool:
	var state_list: Array[int] = []
	var points := states.keys()
	points.sort()
	for point: Vector2i in points:
		state_list.append_array([point.x, point.y, states[point]])
	return SafeFile.write(path, JSON.stringify({
		"version": VERSION,
		"sheet": sheet,
		"world_seed": world_seed,
		"map_seed": map_seed,
		"origin": [origin.x, origin.y],
		"land_radius": land_radius,
		"cave": [cave.x, cave.y] if cave != HexMap.NO_CELL else [],
		"player_cell": [player_cell.x, player_cell.y],
		"towns": towns,
		"chart": chart,
		"names": _name_dict(),
		"state_names": STATE_NAMES,
		"states": state_list,
		"lairs": _lair_list(),
	}))


## `lairs` as numbers: per lair [first x, y, now x, y, lives, the points run along as x, y, ...].
func _lair_list() -> Array:
	var out := []
	for first: Vector2i in lairs:
		var at: Vector2i = lairs[first][0]
		var way := []
		for point: Vector2i in lairs[first][2]:
			way.append_array([point.x, point.y])
		out.append([first.x, first.y, at.x, at.y, int(lairs[first][1]), way])
	return out


## The map in `path`, or null. Two different nulls, which the caller has to tell apart:
##
## * `problem` left empty -- there is no file. A first run: generate a new world, say nothing.
## * a reason appended to `problem` -- there is a file and it cannot be honoured. The caller must
##   **stop** rather than generate: a fresh world would be written over this one on the player's
##   first step.
##
## A hex map's save is neither: a MapSave with `old_hex` set and nothing else read.
##
## **Every value is looked at before it is read** (`TownWorld.is_numbers`, `typeof`): a typed read of
## the wrong thing stops the function where it stands, and the null that leaves has no reason in
## `problem`, which the caller takes for a first run.
static func load_from(path := SAVE_PATH, problem: Array = [], expect_sheet := "") -> MapSave:
	SafeFile.recover(path)
	if not FileAccess.file_exists(path):
		return null
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		return _refuse(problem, "it cannot be read")
	# A JSON instance rather than JSON.parse_string, which pushes an engine error of its own on bad
	# input: a refused save is reported once, in the player's words, not twice in the engine's.
	var reader := JSON.new()
	if reader.parse(text) != OK or typeof(reader.data) != TYPE_DICTIONARY:
		return _refuse(problem, "it is not a save file")
	var data: Dictionary = reader.data
	for key: String in ["version", "world_seed", "map_seed", "land_radius"]:
		if not TownWorld.is_numbers([data.get(key, 0)]):
			return _refuse(problem, "its %s is not a number" % key.replace("_", " "))
	var version := int(data.get("version", 0))
	if version > VERSION:
		return _refuse(problem, "it was written by a newer version of the game (%d)" % version)
	if version < 1:
		return _refuse(problem, "it does not say which version wrote it")
	var read := MapSave.new()
	if version < FIRST_CHART:
		read.old_hex = true
		return read
	for key: String in ["origin", "player_cell"]:
		if not _is_cell(data.get(key)):
			return _refuse(problem, "its %s is not a place" % key.replace("_", " "))
	read.sheet = str(data.get("sheet", ""))
	if expect_sheet != "" and read.sheet != expect_sheet:
		return _refuse(problem, "it was drawn with a different set of tiles")
	read.world_seed = int(data.get("world_seed", 0))
	read.map_seed = int(data.get("map_seed", 0))
	read.origin = _to_vector(data.origin)
	read.player_cell = _to_vector(data.player_cell)
	read.land_radius = int(data.get("land_radius", 0))
	# `[]` is a world with no cave yet; anything else that is not a point is a cave this would lose.
	var saved_cave: Variant = data.get("cave", [])
	if _is_cell(saved_cave):
		read.cave = _to_vector(saved_cave)
	elif typeof(saved_cave) != TYPE_ARRAY or not (saved_cave as Array).is_empty():
		return _refuse(problem, "its cave is not a place")

	var saved_towns: Variant = data.get("towns", {})
	if typeof(saved_towns) != TYPE_DICTIONARY or TownWorld.from_dict(saved_towns) == null:
		return _refuse(problem, "its settlements cannot be read")
	read.towns = saved_towns
	var chart_problem := []
	read.lattice = Chart.from_dict(data.get("chart"), chart_problem)
	if read.lattice == null:
		return _refuse(problem, "its chart cannot be read (%s)" % ", ".join(chart_problem))
	read.chart = data.chart

	var legend: Variant = data.get("state_names", [])
	var state_list: Variant = data.get("states", [])
	if typeof(legend) != TYPE_ARRAY or not TownWorld.is_numbers(state_list, 3):
		return _refuse(problem, "it does not say what it has explored")
	var state_of: Array[int] = []
	for name: Variant in legend:
		state_of.append(STATE_NAMES.find(str(name)))
	for i in range(0, (state_list as Array).size(), 3):
		var index := int(state_list[i + 2])
		if index < 0 or index >= state_of.size() or state_of[index] < 0:
			return _refuse(problem, "it records a state this build has no name for")
		if state_of[index] != 0:
			read.states[Vector2i(int(state_list[i]), int(state_list[i + 1]))] = state_of[index]

	var saved_lairs: Variant = data.get("lairs", [])
	if typeof(saved_lairs) != TYPE_ARRAY:
		return _refuse(problem, "where its bosses fled cannot be read")
	for entry: Variant in saved_lairs:
		if typeof(entry) != TYPE_ARRAY or (entry as Array).size() != 6:
			return _refuse(problem, "where its bosses fled cannot be read")
		if not TownWorld.is_numbers((entry as Array).slice(0, 5)) or not TownWorld.is_numbers(entry[5], 2):
			return _refuse(problem, "where its bosses fled cannot be read")
		var way: Array[Vector2i] = []
		for i in range(0, (entry[5] as Array).size(), 2):
			way.append(Vector2i(int(entry[5][i]), int(entry[5][i + 1])))
		read.lairs[Vector2i(int(entry[0]), int(entry[1]))] = [Vector2i(int(entry[2]), int(entry[3])), int(entry[4]), way]

	var saved_names: Variant = data.get("names", {})
	if typeof(saved_names) != TYPE_DICTIONARY:
		return _refuse(problem, "what it has named cannot be read")
	for key: Variant in saved_names:
		var at := str(key).split(",")
		if at.size() == 2:
			read.names[Vector2i(int(at[0]), int(at[1]))] = str(saved_names[key])
	return read


## Says why the file is refused, and hands back the null `load_from` leaves by.
static func _refuse(problem: Array, reason: String) -> MapSave:
	problem.append(reason)
	return null


func _name_dict() -> Dictionary:
	var out := {}
	for cell in names:
		out["%d,%d" % [cell.x, cell.y]] = names[cell]
	return out


static func _is_cell(data: Variant) -> bool:
	return TownWorld.is_numbers(data) and (data as Array).size() == 2


static func _to_vector(data: Variant) -> Vector2i:
	return Vector2i(int(data[0]), int(data[1])) if _is_cell(data) else Vector2i.ZERO
