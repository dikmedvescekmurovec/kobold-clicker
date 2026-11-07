class_name ChartView
extends Node2D
## Draws a `Chart` (Scenes/Map/DESIGN.md: "The chart (2026-11-06)"): the backdrop's fog, the ground
## (`chart_ground.gdshader`), the paths as a Super Mario World map's, the stops' dots and the towns. Depth runs
## right, or up when `tall` (an upright window): the axes are swapped, never the pictures turned. What is
## charted and seen is handed in (`show_chart`); the view keeps no state of its own but what it draws.

## A chart tile's side in pixels (`Chart`'s points), and the tiles a cell of the light holds each way: the
## light is a grid of 48 px, which the shader's metaballs and the blob are tuned to.
const TILE := 16
const LIGHT_TILES := 3
const GROUND_SHADER := preload("res://Scenes/Map/chart_ground.gdshader")
const BACKDROP_SHADER := preload("res://Scenes/Map/backdrop.gdshader")
const ATLAS := "res://AI-sprites/spritesheet/hex_tileset.png"
const ATLAS_JSON := "res://AI-sprites/spritesheet/hex_tileset.json"
const VARIANTS: Array[String] = ["v1", "v2", "v3", "accent", "accent2", "accent3"]
## As far as the fog and the ground reach each way, in pixels: past anywhere the camera can go.
const REACH := 50000.0
const TOWN_ANCHOR := Vector2(42, 56)   # towns.ANCHOR, as HexMap.TOWN_ANCHOR
const TOWN_ART := "res://Assets/Towns/town_%s_%s.png"
const TOWN_UNCHARTED := Color(0.78, 0.76, 0.84)
## Pixels the paths stop short of a settlement, round the circle its buildings fill (the user's, 2026-11-06).
const TOWN_CLEAR := 2.0
const STOP_ART := "res://Assets/Chart/stop_%s.png"
## A Super Mario World map's path: cream, a dark outline, a shade along its foot (chart.py's PATH colours).
const PATH := Color8(248, 224, 160)
const PATH_SHADE := Color8(214, 176, 112)
const PATH_INK := Color8(58, 37, 33)
const PATH_HALF := 4.0
## Between the dots of a path seen but not charted.
const DOT_STEP := 7.0
## Seconds a newly seen or charted point's patch of land takes to open out of the fog (none at `Anim.NONE`).
const LIFT_TIME := 0.6
## The land uncovered is a blob round what is seen, not the paths alone (the user's, 2026-11-06: "too much like a
## maze"): every lattice point within FILL steps of a seen one is lit, then the edge is drawn back a step, so the
## pockets between branches fill and the outside reaches only a step past the paths.
const FILL := 2
## How bright a point the fill added glows, against 1 for a point seen: together they still sum solid, but
## alone at the blob's edge one reaches about 16 px rather than 30 ("a bit less", the user's, 2026-11-06).
const FILL_GLOW := 0.6

var chart: Chart
var tall := false
var charted: Dictionary[Vector2i, bool] = {}
var seen: Dictionary[Vector2i, bool] = {}
## How many of the chart's walls are down: the first standing one draws its band and the wasteland past it.
var walls_fallen := 0

var _ground: Polygon2D
var _paths_port: SubViewport
var _paths_camera: Camera2D
var _paths_root: Node2D
var _paths_picture: Sprite2D
var _marks: Node2D
var _towns: Node2D
## `FILL_GLOW` unless a screenshot is comparing settings.
var fill_glow := FILL_GLOW
var _legend: Array[String] = []
## When each point was first seen and first charted (msec), so its patch opens; -1 for one shown at once (a
## load, a new chart). Cleared with a new chart.
var _seen_at: Dictionary[Vector2i, int] = {}
var _charted_at: Dictionary[Vector2i, int] = {}
var _lit_chart: Chart
var _light_low := Vector2i.ZERO
var _light_size := Vector2i.ZERO
var _lifting := false
## The lit blobs (`_blob`): each lattice point lit, against the seen or charted point it is lit for.
var _seen_blob: Dictionary[Vector2i, Vector2i] = {}
var _seen_cells: Dictionary[Vector2i, bool] = {}
var _charted_blob: Dictionary[Vector2i, Vector2i] = {}
var _town_boxes: Dictionary[String, Rect2] = {}


func _ready() -> void:
	var backdrop := Polygon2D.new()
	backdrop.name = "Backdrop"
	backdrop.polygon = _everywhere()
	backdrop.material = ShaderMaterial.new()
	(backdrop.material as ShaderMaterial).shader = BACKDROP_SHADER
	add_child(backdrop)
	_ground = Polygon2D.new()
	_ground.name = "Ground"
	_ground.polygon = _everywhere()
	_ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var material := ShaderMaterial.new()
	material.shader = GROUND_SHADER
	material.set_shader_parameter("atlas", load(ATLAS))
	material.set_shader_parameter("waste", load("res://Assets/Chart/waste.png"))
	material.set_shader_parameter("band_down", load("res://Assets/Chart/band_down.png"))
	material.set_shader_parameter("band_across", load("res://Assets/Chart/band_across.png"))
	_ground.material = material
	add_child(_ground)
	# The paths are drawn a world pixel to a pixel, in a picture of what the camera sees that is then scaled
	# like every sprite: at the camera's zoom a line drawn straight into the world would be finer than the art.
	_paths_port = SubViewport.new()
	_paths_port.transparent_bg = true
	_paths_port.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_paths_camera = Camera2D.new()
	_paths_camera.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	_paths_port.add_child(_paths_camera)
	_paths_root = Node2D.new()
	_paths_port.add_child(_paths_root)
	add_child(_paths_port)
	_paths_picture = Sprite2D.new()
	_paths_picture.name = "Paths"
	_paths_picture.centered = false
	_paths_picture.texture = _paths_port.get_texture()
	_paths_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_paths_picture)
	_marks = Node2D.new()
	_marks.name = "Stops"
	add_child(_marks)
	_towns = Node2D.new()
	_towns.name = "Towns"
	add_child(_towns)


func _process(_delta: float) -> void:
	_follow_camera()
	if _lifting:
		_upload_light()


## Where a lattice point's middle is drawn.
func place(point: Vector2i) -> Vector2:
	var depth := point.x * TILE + TILE / 2.0
	var lateral := point.y * TILE + TILE / 2.0
	return Vector2(lateral, -depth) if tall else Vector2(depth, lateral)


## The lattice point whose square holds `at` (a position in this node).
func point_at(at: Vector2) -> Vector2i:
	var chart_px := Vector2(-at.y, at.x) if tall else at
	return Vector2i(floori(chart_px.x / TILE), floori(chart_px.y / TILE))


func show_chart(shown: Chart, now_charted: Dictionary[Vector2i, bool], now_seen: Dictionary[Vector2i, bool],
		fallen := 0) -> void:
	chart = shown
	charted = now_charted
	seen = now_seen
	walls_fallen = fallen
	redraw()


## Everything again from `chart`, `charted`, `seen`, `walls_fallen` and `tall`: after any of them changes.
func redraw() -> void:
	if chart == null or _ground == null:
		return
	_draw_ground()
	_draw_paths()
	_draw_marks()
	_follow_camera()


func _everywhere() -> PackedVector2Array:
	return PackedVector2Array([Vector2(-REACH, -REACH), Vector2(REACH, -REACH), Vector2(REACH, REACH),
			Vector2(-REACH, REACH)])


## The made land's lattice rect, the maps the shader reads, and where the standing wall is.
func _draw_ground() -> void:
	if _legend.is_empty():
		for env: String in EnvironmentGenerator.allowed():
			_legend.append(env)
		_legend.sort()
	var low := Vector2i(1 << 30, 1 << 30)
	var high := -low
	for block in chart.blocks:
		var rect := chart.block_rect(block)
		low = low.min(rect.position)
		high = high.max(rect.end)
	var size := high - low
	var envs := Image.create(size.x, size.y, false, Image.FORMAT_R8)
	for point in chart.envs:
		envs.set_pixelv(point - low, Color((_legend.find(chart.envs[point]) + 1) / 255.0, 0, 0))
	_light_low = _light_cell(low)
	_light_size = _light_cell(high) - _light_low + Vector2i.ONE
	_note_shown()
	var material := _ground.material as ShaderMaterial
	material.set_shader_parameter("tiles", _tile_spots())
	material.set_shader_parameter("env_map", ImageTexture.create_from_image(envs))
	_upload_light()
	material.set_shader_parameter("origin", low)
	material.set_shader_parameter("map_size", size)
	material.set_shader_parameter("light_origin", _light_low)
	material.set_shader_parameter("light_size", _light_size)
	material.set_shader_parameter("tall", tall)
	# The standing wall's line: its border nodes' tile column.
	var line := (walls_fallen + 1) * chart.wall_step * Chart.CELL_TILES
	var made := false
	for block in chart.blocks:
		var rect := chart.block_rect(block)
		made = made or (line >= rect.position.x and line < rect.end.x)
	material.set_shader_parameter("wall_at", line * TILE + TILE / 2.0 if made else -1.0)


## Stamps when each point was first seen and charted: a new chart's are all shown at once.
func _note_shown() -> void:
	var at_once := _lit_chart != chart
	if at_once:
		_seen_at.clear()
		_charted_at.clear()
		_lit_chart = chart
	var now := -1 if at_once or Settings.animations == Settings.Anim.NONE else Time.get_ticks_msec()
	_seen_cells = _cells(seen)
	var charted_cells := _cells(charted)
	for cell in _seen_cells:
		if not _seen_at.has(cell):
			_seen_at[cell] = now
	for cell in charted_cells:
		if not _charted_at.has(cell):
			_charted_at[cell] = now
	_seen_blob = _blob(_seen_cells)
	# Charted land is the walked paths' own glow inside the seen blob: filled, a few points made a box.
	_charted_blob.clear()
	for cell in charted_cells:
		_charted_blob[cell] = cell


## The light's cells (LIGHT_TILES tiles each way) the tiles of `points` fall in.
func _cells(points: Dictionary[Vector2i, bool]) -> Dictionary[Vector2i, bool]:
	var out: Dictionary[Vector2i, bool] = {}
	for point in points:
		out[_light_cell(point)] = true
	return out


static func _light_cell(tile: Vector2i) -> Vector2i:
	return Vector2i(floori(tile.x / float(LIGHT_TILES)), floori(tile.y / float(LIGHT_TILES)))


## `points` grown FILL lattice steps every way (a round reach) and then shrunk back one: holes and the pockets
## between branches closed, the outside a step wider. Each point against the one of `points` it grew from,
## whose time says how far it has opened.
static func _blob(points: Dictionary[Vector2i, bool]) -> Dictionary[Vector2i, Vector2i]:
	var grown: Dictionary[Vector2i, Vector2i] = {}
	for point in points:
		for dx in range(-FILL, FILL + 1):
			for dy in range(-FILL, FILL + 1):
				if dx * dx + dy * dy <= FILL * FILL + 1:
					var at := point + Vector2i(dx, dy)
					if not grown.has(at) or Chart.gap(at, point) < Chart.gap(at, grown[at]):
						grown[at] = point
	var out: Dictionary[Vector2i, Vector2i] = {}
	for at in grown:
		if Chart.DIRS.all(func(step: Vector2i) -> bool: return grown.has(at + step)):
			out[at] = grown[at]
	for point in points:
		out[point] = point
	return out


## The light the shader reads: how far each point's patch has opened, charted in r and seen in g, 0 to 1.
func _upload_light() -> void:
	var light := Image.create(_light_size.x, _light_size.y, false, Image.FORMAT_RG8)
	var now := Time.get_ticks_msec()
	_lifting = false
	for point in _seen_blob:
		var seen_open := _opened(_seen_at.get(_seen_blob[point], -1), now)
		var glow := 1.0 if _seen_cells.has(point) else fill_glow
		var lit := _charted_blob.has(point)
		var charted_open := _opened(_charted_at.get(_charted_blob[point], -1), now) if lit else 0.0
		_lifting = _lifting or seen_open < 1.0 or (lit and charted_open < 1.0)
		var at := point - _light_low
		if at.x >= 0 and at.y >= 0 and at.x < _light_size.x and at.y < _light_size.y:
			light.set_pixelv(at, Color(charted_open, seen_open * glow, 0))
	(_ground.material as ShaderMaterial).set_shader_parameter("light_map", ImageTexture.create_from_image(light))


## 0 to 1 over LIFT_TIME from `since`, eased out so the fog gives way fast and settles.
static func _opened(since: int, now: int) -> float:
	if since < 0:
		return 1.0
	var t := clampf((now - since) / 1000.0 / LIFT_TIME, 0.0, 1.0)
	return 1.0 - (1.0 - t) * (1.0 - t)


## Each environment tile's top-left in the atlas, in the shader's order: legend index * 6 + variant.
func _tile_spots() -> PackedVector2Array:
	var spots := {}
	var sheet: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ATLAS_JSON))
	for tile: Dictionary in sheet.tiles:
		spots[tile.name] = Vector2(tile.x, tile.y)
	var out := PackedVector2Array()
	for env in _legend:
		for variant in VARIANTS:
			out.append(spots["env_%s_%s" % [env, variant]])
	return out


## The paths, run by run from stop to stop (a node, or where paths meet or end): solid where both ends are
## charted, dotted where both are seen, cut round every settlement shown.
func _draw_paths() -> void:
	for child in _paths_root.get_children():
		child.free()
	var circles := _town_circles()
	var dots := PackedVector2Array()
	var solid: Array[PackedVector2Array] = []
	for run in _runs():
		var first: Vector2i = run[0]
		var last: Vector2i = run[-1]
		if not (seen.has(first) and seen.has(last)):
			continue
		for curve in _trim(_curve(run), circles):
			if charted.has(first) and charted.has(last):
				solid.append(curve)
			else:
				dots.append_array(_dots(curve))
	for layer: Array in [[PATH_INK, PATH_HALF * 2 + 3, Vector2.ZERO], [PATH_SHADE, PATH_HALF * 2, Vector2(0, 1)],
			[PATH, PATH_HALF * 2 - 2, Vector2.ZERO]]:
		for curve in solid:
			var line := Line2D.new()
			line.default_color = layer[0]
			line.width = layer[1]
			line.position = layer[2]
			line.joint_mode = Line2D.LINE_JOINT_ROUND
			line.begin_cap_mode = Line2D.LINE_CAP_ROUND
			line.end_cap_mode = Line2D.LINE_CAP_ROUND
			line.points = curve
			_paths_root.add_child(line)
	var dotted := _Dots.new()
	dotted.dots = dots
	_paths_root.add_child(dotted)


## Runs of lattice points from stop to stop: a node, or where paths meet or end.
func _runs() -> Array[Array]:
	var ends: Dictionary[Vector2i, bool] = {}
	for point in chart.paths:
		if chart.is_node(point) or (chart.paths[point] as Array).size() != 2:
			ends[point] = true
	var out: Array[Array] = []
	var done: Dictionary[String, bool] = {}
	for start: Vector2i in ends:
		for next: Vector2i in chart.paths[start]:
			if done.has(_step_key(start, next)):
				continue
			var run: Array[Vector2i] = [start]
			var prev := start
			var here := next
			while true:
				done[_step_key(prev, here)] = true
				run.append(here)
				if ends.has(here):
					break
				var onward: Vector2i = (chart.paths[here] as Array)[0]
				if onward == prev:
					onward = (chart.paths[here] as Array)[1]
				prev = here
				here = onward
			out.append(run)
	return out


static func _step_key(a: Vector2i, b: Vector2i) -> String:
	return "%s>%s" % [a, b] if a < b else "%s>%s" % [b, a]


## A run's corners (the tiles where it turns, and its ends), cut round three times (Chaikin), so a corridor
## routed at right angles is drawn as a Mario path that bends; the ends stay where every run meeting there
## begins.
func _curve(run: Array[Vector2i]) -> PackedVector2Array:
	var points := PackedVector2Array([place(run[0])])
	for k in range(1, run.size() - 1):
		if run[k] - run[k - 1] != run[k + 1] - run[k]:
			points.append(place(run[k]))
	points.append(place(run[-1]))
	for _pass in 3:
		var cut := PackedVector2Array([points[0]])
		for i in points.size() - 1:
			cut.append(points[i].lerp(points[i + 1], 0.25))
			cut.append(points[i].lerp(points[i + 1], 0.75))
		cut[1] = points[0]
		cut[cut.size() - 1] = points[points.size() - 1]
		cut.remove_at(0)
		points = cut
	return points


## The circle each shown settlement's buildings fill, TOWN_CLEAR wider: [centre, radius].
func _town_circles() -> Array[Array]:
	var out: Array[Array] = []
	for town in chart.towns:
		if not seen.has(town):
			continue
		var box := _town_box(town)
		var centre := place(town) - TOWN_ANCHOR + box.get_center()
		out.append([centre, maxf(box.size.x, box.size.y) / 2.0 + TOWN_CLEAR])
	return out


func _town_box(town: Vector2i) -> Rect2:
	var path := TOWN_ART % [chart.envs.get(town, "grass"), TownWorld.TIER_NAMES[chart.towns[town]]]
	if not _town_boxes.has(path):
		_town_boxes[path] = Rect2((load(path) as Texture2D).get_image().get_used_rect())
	return _town_boxes[path]


## The curve with whatever lies inside a settlement's circle taken out, in the pieces left: a corridor ending
## at a town stops at its edge, and one passing by is cut where it runs under the buildings.
func _trim(curve: PackedVector2Array, circles: Array[Array]) -> Array[PackedVector2Array]:
	var pieces: Array[PackedVector2Array] = []
	var piece := PackedVector2Array()
	for i in curve.size():
		var a := curve[i]
		var steps := 1 if i == 0 else maxi(1, ceili(curve[i - 1].distance_to(a) / 3.0))
		for k in range(1 if i > 0 else 0, steps + 1):
			var at := a if i == 0 else curve[i - 1].lerp(a, k / float(steps))
			var inside := circles.any(func(c: Array) -> bool: return at.distance_to(c[0]) < c[1])
			if inside:
				if piece.size() >= 2:
					pieces.append(piece)
				piece = PackedVector2Array()
			else:
				piece.append(at)
	if piece.size() >= 2:
		pieces.append(piece)
	return pieces


## How far along a..b (a inside the circle, b outside) the segment leaves it.
static func _exit(a: Vector2, b: Vector2, centre: Vector2, radius: float) -> float:
	var d := b - a
	var f := a - centre
	var qa := d.dot(d)
	var qb := 2.0 * f.dot(d)
	var qc := f.dot(f) - radius * radius
	return clampf((-qb + sqrt(maxf(qb * qb - 4.0 * qa * qc, 0.0))) / (2.0 * qa), 0.0, 1.0)


static func _dots(curve: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	var carry := 0.0
	for i in curve.size() - 1:
		var seg := curve[i].distance_to(curve[i + 1])
		var t := carry
		while t < seg:
			out.append(curve[i].lerp(curve[i + 1], t / seg))
			t += DOT_STEP
		carry = t - seg
	return out


## The stops' dots and the towns, on seen points only.
func _draw_marks() -> void:
	for child in _marks.get_children() + _towns.get_children():
		child.free()
	for point in seen:
		if not chart.is_node(point):
			continue
		if chart.towns.has(point):
			var town := Sprite2D.new()
			town.centered = false
			town.texture = load(TOWN_ART % [chart.envs.get(point, "grass"), TownWorld.TIER_NAMES[chart.towns[point]]])
			town.position = place(point) - TOWN_ANCHOR
			if not charted.has(point):
				town.modulate = TOWN_UNCHARTED
			_towns.add_child(town)
			continue
		var kind := "wall" if not chart.stops.has(point) else ("charted" if charted.has(point) else "seen")
		var dot := Sprite2D.new()
		dot.centered = false
		dot.texture = load(STOP_ART % kind)
		dot.position = place(point) - Vector2(7, 7)
		_marks.add_child(dot)


## The paths' picture covers what the camera sees, a whole world pixel at its corner.
func _follow_camera() -> void:
	var camera := get_viewport().get_camera_2d() if is_inside_tree() else null
	if camera == null or _paths_port == null:
		return
	var seen_size := get_viewport_rect().size / camera.zoom
	var corner := (to_local(camera.get_screen_center_position()) - seen_size / 2.0).floor() - Vector2.ONE
	var size := Vector2i(seen_size.ceil()) + Vector2i(3, 3)
	if _paths_port.size != size:
		_paths_port.size = size
	_paths_camera.position = corner
	_paths_picture.position = corner


## Every dot of a seen path, ink round a cream middle, drawn a world pixel to a pixel.
class _Dots:
	extends Node2D
	var dots := PackedVector2Array()

	func _draw() -> void:
		for at in dots:
			var p := at.floor()
			draw_rect(Rect2(p - Vector2(2, 1), Vector2(4, 2)), PATH_INK)
			draw_rect(Rect2(p - Vector2(1, 2), Vector2(2, 4)), PATH_INK)
			draw_rect(Rect2(p - Vector2(1, 1), Vector2(2, 2)), PATH)
