class_name ChartView
extends Node2D
## Draws a `Chart` (Scenes/Map/DESIGN.md: "The chart (2026-11-06)"): the backdrop's fog, the ground
## (`chart_ground.gdshader`), the paths as a Super Mario World map's, the stops' dots and the towns. Depth runs
## right, or up when `tall` (an upright window): the axes are swapped, never the pictures turned. What is
## charted and seen is handed in (`show_chart`); the view keeps no state of its own but what it draws.

## A chart tile's side in pixels (`Chart`'s points).
const TILE := 16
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
## A path's dots: a cream middle in a dark outline (chart.py's PATH colours); a charted path's touch, one line.
const PATH := Color8(248, 224, 160)
const PATH_INK := Color8(58, 37, 33)
## Between the dots of a seen path.
const DOT_STEP := 7.0
## Seconds newly seen or charted land takes to open out of the fog (none at `Anim.NONE`): the shader's too.
const LIFT_TIME := 0.6
## How far, in tiles, land shows round what is seen and what is charted: the light falls off to nothing over
## this and the land shows where it is past a half, so seen land reaches about SEEN_REACH / 2 tiles off the
## paths and fills the pockets between them, as Delve's chart shows the ground round its tunnels (the user's,
## 2026-11-07); charted land is a narrower band in colour inside it.
const SEEN_REACH := 10
## Rows of barren land drawn past each edge of the strip (the user's, 2026-11-08: a dead land telling the player
## the map ends there), as far as light from the edge row can reach.
const BARREN_ROWS := SEEN_REACH
const CHARTED_REACH := 4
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
var _legend: Array[String] = []
## The light, kept as the chart is uncovered rather than worked out again: per tile how near the nearest seen
## (charted) tile is, 1 on it falling to 0 at SEEN_REACH (CHARTED_REACH), and when that tile was uncovered
## (seconds since `_epoch`, -1000 for at once). Only new tiles are spread out from (`_spread`).
var _seen_light: Dictionary[Vector2i, float] = {}
var _seen_when: Dictionary[Vector2i, float] = {}
var _charted_light: Dictionary[Vector2i, float] = {}
var _charted_when: Dictionary[Vector2i, float] = {}
var _fed_seen: Dictionary[Vector2i, bool] = {}
var _fed_charted: Dictionary[Vector2i, bool] = {}
var _dirty: Dictionary[Vector2i, bool] = {}
var _lit_chart: Chart
var _light_low := Vector2i.ZERO
var _light_size := Vector2i.ZERO
var _light_image: Image
var _light_texture: ImageTexture
## The clock reading the light map's times are written from: half floats keep 1/32 s only below 64, so it moves
## up to the clock (every texel written again) once a minute has passed.
var _light_base := 0.0
var _epoch := Time.get_ticks_msec()
var _town_boxes: Dictionary[String, Rect2] = {}
## `_runs()` as this redraw found them: worked out once a redraw, for the light and the paths alike.
var _runs_now: Array[Array] = []
## `_tile_spots()`, read off the atlas's JSON once a run: the file never changes while the game plays.
static var _spots := PackedVector2Array()
## What `_draw_marks` drew last, by point.
var _town_sprites: Dictionary[Vector2i, Sprite2D] = {}
var _dot_sprites: Dictionary[Vector2i, Sprite2D] = {}
## `_draw_paths`' dots by [run, charted], and what they were drawn against ([town circles, tall, chart]).
var _run_dots := {}
var _dots_on := []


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
	material.set_shader_parameter("barren", load("res://Assets/Chart/barren.png"))
	material.set_shader_parameter("strip", Vector2i(Chart.STRIP_TOP, Chart.STRIP_BOTTOM))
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
	if _ground != null:
		(_ground.material as ShaderMaterial).set_shader_parameter("now", _clock() - _light_base)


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
	_runs_now = _runs()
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
	low.y -= BARREN_ROWS
	high.y += BARREN_ROWS
	var size := high - low
	var envs := Image.create(size.x, size.y, false, Image.FORMAT_R8)
	for point in chart.envs:
		envs.set_pixelv(point - low, Color((_legend.find(chart.envs[point]) + 1) / 255.0, 0, 0))
	_light_low = low
	_light_size = size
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


## Spreads the light out from what is newly seen and charted: a new chart's all at once.
func _note_shown() -> void:
	if _lit_chart != chart:
		for book: Dictionary in [_seen_light, _seen_when, _charted_light, _charted_when, _fed_seen, _fed_charted]:
			book.clear()
		_light_image = null
	var when := -1000.0 if _lit_chart != chart or Settings.animations == Settings.Anim.NONE else _clock()
	_lit_chart = chart
	_spread(_drawn(seen), _fed_seen, _seen_light, _seen_when, SEEN_REACH, when)
	_spread(_drawn(charted), _fed_charted, _charted_light, _charted_when, CHARTED_REACH, when)


## What of `known` (seen or charted tiles) is drawn, and so what lights land: its nodes, and every tile of a
## run whose two ends are both in it. A corridor running on into the dark past the last node in sight is not
## drawn, and the land round it stays under the fog (the user's, 2026-11-07: land uncovered round nothing).
func _drawn(known: Dictionary[Vector2i, bool]) -> Dictionary[Vector2i, bool]:
	var out: Dictionary[Vector2i, bool] = {}
	for point in known:
		if chart.is_node(point):
			out[point] = true
	for run in _runs_now:
		if known.has(run[0]) and known.has(run[-1]):
			for point: Vector2i in run:
				out[point] = true
	return out


func _clock() -> float:
	return (Time.get_ticks_msec() - _epoch) / 1000.0


## From every tile of `points` not yet `fed`, the light outward over `reach` tiles (eight ways, a diagonal
## step 1.41), kept where it is brighter than what is there, with `when` beside it: a search that stops where
## nothing brightens, so the cost is the new land's, never the whole chart's.
func _spread(points: Dictionary[Vector2i, bool], fed: Dictionary[Vector2i, bool],
		light: Dictionary[Vector2i, float], when_of: Dictionary[Vector2i, float], reach: int, when: float) -> void:
	var heap := Chart._Heap.new()
	for point in points:
		if fed.has(point):
			continue
		fed[point] = true
		if light.get(point, 0.0) < 1.0:
			light[point] = 1.0
			when_of[point] = when
			_dirty[point] = true
		heap.push(-1.0, point)
	var step := 1.0 / reach
	while not heap.is_empty():
		var at: Vector2i = heap.pop()
		var here: float = light[at]
		for dx: int in [-1, 0, 1]:
			for dy: int in [-1, 0, 1]:
				if dx == 0 and dy == 0:
					continue
				var next := at + Vector2i(dx, dy)
				var value := here - step * (1.41 if dx != 0 and dy != 0 else 1.0)
				if value > light.get(next, 0.0):
					light[next] = value
					when_of[next] = when_of[at]
					_dirty[next] = true
					heap.push(-value, next)


## The light the shader reads, a texel a tile, read smoothly between them: charted light in r, seen in g, and
## when each was uncovered in a and b, so the shader opens new land out of the fog as the clock runs. Only the
## tiles that changed are written, but for a chart grown past the picture, which is made again.
func _upload_light() -> void:
	# Half floats, not RGBAF: WebGL 2 cannot filter 32-bit float textures, so the web build turned them to half
	# behind ImageTexture's back and every update() after that was refused for its format (2026-11-08).
	var fresh := _light_image == null or _light_image.get_size() != _light_size
	if fresh:
		_light_image = Image.create(_light_size.x, _light_size.y, false, Image.FORMAT_RGBAH)
		_light_image.fill(Color(0, 0, -1000, -1000))
	if fresh or _clock() - _light_base > 60.0:
		_light_base = _clock()
		_dirty.clear()
		for point in _seen_light:
			_dirty[point] = true
	for point in _dirty:
		var at := point - _light_low
		if at.x >= 0 and at.y >= 0 and at.x < _light_size.x and at.y < _light_size.y:
			_light_image.set_pixelv(at, Color(_charted_light.get(point, 0.0), _seen_light.get(point, 0.0),
					maxf(_seen_when.get(point, -1000.0) - _light_base, -1000.0),
					maxf(_charted_when.get(point, -1000.0) - _light_base, -1000.0)))
	_dirty.clear()
	if fresh or _light_texture == null:
		_light_texture = ImageTexture.create_from_image(_light_image)
		(_ground.material as ShaderMaterial).set_shader_parameter("light_map", _light_texture)
	else:
		_light_texture.update(_light_image)
	(_ground.material as ShaderMaterial).set_shader_parameter("now", _clock() - _light_base)


## Each environment tile's top-left in the atlas, in the shader's order: legend index * 6 + variant.
func _tile_spots() -> PackedVector2Array:
	if not _spots.is_empty():
		return _spots
	var spots := {}
	var sheet: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ATLAS_JSON))
	for tile: Dictionary in sheet.tiles:
		spots[tile.name] = Vector2(tile.x, tile.y)
	var out := PackedVector2Array()
	for env in _legend:
		for variant in VARIANTS:
			out.append(spots["env_%s_%s" % [env, variant]])
	_spots = out
	return out


## The paths, run by run from stop to stop (a node, or where paths meet or end): dots where both ends are
## seen, the dots run into one thin line where both are charted (the user's, 2026-11-29: not the old wide road),
## cut round every settlement shown.
func _draw_paths() -> void:
	for child in _paths_root.get_children():
		child.free()
	var circles := _town_circles()
	# A run's dots are its points', its charting's, the shown towns' and `tall`'s alone: kept while those stand.
	var drawn_on := [circles, tall, chart]
	if drawn_on != _dots_on:
		_dots_on = drawn_on
		_run_dots.clear()
	var dots := PackedVector2Array()
	for run in _runs_now:
		var first: Vector2i = run[0]
		var last: Vector2i = run[-1]
		if not (seen.has(first) and seen.has(last)):
			continue
		var solid := charted.has(first) and charted.has(last)
		var key := [run, solid]
		if not _run_dots.has(key):
			var made := PackedVector2Array()
			for curve in _trim(_curve(run), circles):
				made.append_array(_dots(curve, 1.0 if solid else DOT_STEP))
			_run_dots[key] = made
		dots.append_array(_run_dots[key])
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
	var done: Dictionary[Vector4i, bool] = {}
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


## A step's key either way round. A Vector4i, never a formatted string: three runs a redraw spent most of their time
## writing "(x, y)>(x, y)" (2026-12-16).
static func _step_key(a: Vector2i, b: Vector2i) -> Vector4i:
	return Vector4i(a.x, a.y, b.x, b.y) if a < b else Vector4i(b.x, b.y, a.x, a.y)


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
			var inside := false
			for c: Array in circles:
				if at.distance_to(c[0]) < c[1]:
					inside = true
					break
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


## Points along a curve every `step` pixels: a pixel apart they draw one unbroken line.
static func _dots(curve: PackedVector2Array, step: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var carry := 0.0
	for i in curve.size() - 1:
		var seg := curve[i].distance_to(curve[i + 1])
		var t := carry
		while t < seg:
			out.append(curve[i].lerp(curve[i + 1], t / seg))
			t += step
		carry = t - seg
	if step == 1.0:
		out.append(curve[curve.size() - 1])
	return out


## The stops' dots and the towns, on seen points only. Each point's sprite is kept from the last redraw and only
## dressed again: freeing and making every one again was a fifth of a redraw, which every charted node runs.
func _draw_marks() -> void:
	var towns: Dictionary[Vector2i, Sprite2D] = {}
	var dots: Dictionary[Vector2i, Sprite2D] = {}
	for point in seen:
		if not chart.is_node(point):
			continue
		if chart.towns.has(point):
			var town := _sprite_at(point, _town_sprites, _towns)
			town.texture = load(TOWN_ART % [chart.envs.get(point, "grass"), TownWorld.TIER_NAMES[chart.towns[point]]])
			town.position = place(point) - TOWN_ANCHOR
			town.modulate = Color.WHITE if charted.has(point) else TOWN_UNCHARTED
			towns[point] = town
			continue
		var kind := "wall" if not chart.stops.has(point) else ("charted" if charted.has(point) else "seen")
		var dot := _sprite_at(point, _dot_sprites, _marks)
		dot.texture = load(STOP_ART % kind)
		dot.position = place(point) - Vector2(7, 7)
		dots[point] = dot
	# Freed at once, not queued: `test_chart` counts what stands.
	for point in _town_sprites:
		if not towns.has(point):
			_town_sprites[point].free()
	for point in _dot_sprites:
		if not dots.has(point):
			_dot_sprites[point].free()
	_town_sprites = towns
	_dot_sprites = dots


## The sprite `kept` holds for `point`, or a new one on `layer`.
static func _sprite_at(point: Vector2i, kept: Dictionary[Vector2i, Sprite2D], layer: Node2D) -> Sprite2D:
	if kept.has(point):
		return kept[point]
	var sprite := Sprite2D.new()
	sprite.centered = false
	layer.add_child(sprite)
	return sprite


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


## Every dot of a path, ink round a cream middle, drawn a world pixel to a pixel: all the ink first, so a
## line's dots side by side never ink over each other's middles.
class _Dots:
	extends Node2D
	var dots := PackedVector2Array()

	func _draw() -> void:
		for at in dots:
			var p := at.floor()
			draw_rect(Rect2(p - Vector2(2, 1), Vector2(4, 2)), PATH_INK)
			draw_rect(Rect2(p - Vector2(1, 2), Vector2(2, 4)), PATH_INK)
		for at in dots:
			draw_rect(Rect2(at.floor() - Vector2(1, 1), Vector2(2, 2)), PATH)
