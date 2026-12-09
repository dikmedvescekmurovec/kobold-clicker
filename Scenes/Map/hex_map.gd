class_name HexMap
extends Node2D
## The clickable map: since 2026-11-06 the Delve chart (`ChartView`, Scenes/Map/DESIGN.md: "The chart"), the
## class keeping the hex map's name until the hex code goes (the plan's phase 5). A cell is a lattice point
## (depth, lateral); `MapBuilder` says what is charted and seen and draws through `view`.

## Nothing listens yet; its `info` is worked out only while something does (`_set_hovered`).
signal tile_hovered(cell: Vector2i, info: Dictionary)
signal tile_clicked(cell: Vector2i, info: Dictionary)
## The tile already selected was clicked again, after `tile_clicked` (the main scene presses its main button).
signal tile_reclicked(cell: Vector2i)
## Mouse movement, in screen pixels, while dragging the map. Whoever owns the camera moves it.
signal dragged(relative: Vector2)
## A cell was clicked while the map was being aimed at (`aim_radius`), drawn or not.
signal cell_aimed(cell: Vector2i)
## The chart turned (`set_tall`): whatever stands on a cell is placed again.
signal turned

const NO_CELL := Vector2i(-99999, -99999)
## A press that travels further than this many panel pixels (`ui_scale` screen pixels each) drags the
## map instead of selecting a tile -- a finger's, further (`Cursors.TOUCH_SLOP`).
const DRAG_THRESHOLD := 3.0
## How far from a node's middle a press still lands on it, in world pixels: a tile and a half, half the least gap
## two nodes keep (`Chart.MIN_GAP`); the nearest node wins where two reaches meet.
const PICK_REACH := 1.5 * ChartView.TILE
## The sprite pixel that sits on a town's point (`towns.ANCHOR` in the generator).
const TOWN_ANCHOR := ChartView.TOWN_ANCHOR
const TOWN_UNCHARTED := ChartView.TOWN_UNCHARTED
## The Gollux cave's mouth, one picture a ground (`AI-sprites-generator/caves.py`), and the one node
## it is drawn as: there is one cave a world.
const CAVE_ART := "res://Assets/Caves/cave_%s.png"
const CAVE_NODE := "Cave"
## The dark red light out of the pit, its origin on the middle of the hole (`caves.HOLE`, in the sprite's
## pixels); the rect is the most of the map it may light, round that point.
const CAVE_GLOW := preload("res://Scenes/Map/cave_glow.gdshader")
const CAVE_GLOW_AT := Vector2(42, 58)
const CAVE_GLOW_REACH := Rect2(-32, -34, 64, 54)

## Still loaded: the environments' icons (`env_icon`) and the sheet a save is read through come from it.
var tileset: HexTileset
var hovered_cell := NO_CELL
var selected_cell := NO_CELL
## -1 but while somebody is choosing land rather than a tile (the fortuneteller's aimed spells): then the
## hover follows the cursor over the dark as well, every point within this many steps of it is
## outlined, and a click says `cell_aimed` instead of selecting. Dragging still moves the map.
var aim_radius := -1:
	set(value):
		aim_radius = value
		if highlight:
			highlight.queue_redraw()

## Whether a point is drawn and answers the mouse, as a Callable taking a cell (`MapBuilder.shown`).
var shown := Callable()
## Whether a point nothing is drawn on can still be hovered and clicked, as a Callable taking a cell
## (`MapBuilder.can_chart`). Unset, only a drawn point answers the mouse.
var can_pick := Callable()
## Asked before a click selects, taking nothing: true when the click only put something away (a page
## standing over the map) and so selects nothing. Unset, every click selects.
var click_out := Callable()
## The environment a point is drawn in, as a Callable taking a cell ("" for none): `MapBuilder.env_at`.
var env_of := Callable()

## The interface's scale, which a press's travel is measured in. The main scene's.
var ui_scale := 2.0
var _press_at := Vector2.ZERO
## Where the press was at its last motion, which a drag moves the map from.
var _drag_at := Vector2.ZERO
var _pressing := false
var _dragging := false

## These are made in code, so the scene file stays untouched while the editor has it open.
var view: ChartView
var highlight: HexHighlight
var player: PlayerToken
## `MapBuilder`'s chest sprites, lairs, trails and the cave: over the chart, so they read on uncharted land.
var chests: Node2D


func _ready() -> void:
	tileset = HexTileset.new()
	view = ChartView.new()
	view.name = "Chart"
	add_child(view)
	chests = Node2D.new()
	chests.name = "Chests"
	add_child(chests)
	highlight = HexHighlight.new()
	highlight.name = "Highlight"
	add_child(highlight)
	highlight.setup(self)
	player = PlayerToken.new()
	player.name = "Player"
	add_child(player)  # Last, so the token draws over the highlight.
	player.setup(self)
	player.set_cell(NO_CELL)


## Where a cell's middle is drawn, in this node.
func cell_position(cell: Vector2i) -> Vector2:
	return view.place(cell)


## Depth up the screen (an upright window) or across it: everything on the chart is placed again.
func set_tall(tall: bool) -> void:
	if view.tall == tall:
		return
	view.tall = tall
	view.redraw()
	player.set_cell(player.cell)
	highlight.queue_redraw()
	turned.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		# A finger has no hover, and its motion is only ever the map pulled about: its outline stands
		# where it last tapped (below).
		if not Cursors.touched:
			_set_hovered(cell_at(world_position(event.position)))
		if _pressing:
			var slop := Cursors.TOUCH_SLOP if Cursors.touched else DRAG_THRESHOLD
			if _press_at.distance_to(event.position) > slop * ui_scale:
				_dragging = true
			# From positions, never `relative`: a finger's motion on the web build moved the map far further
			# than the finger went (the user's, 2026-10-30), while its positions are what a tap lands on.
			if _dragging:
				dragged.emit(event.position - _drag_at)
				get_viewport().set_input_as_handled()
			_drag_at = event.position
		_point()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_pressing = true
			_dragging = false
			_press_at = event.position
			_drag_at = event.position
		else:
			# A click selects a point; a press that travelled was a drag, and only moved the map.
			var cell := cell_at(world_position(event.position))
			if _pressing and not _dragging:
				_set_hovered(cell)  # a tap makes no motion, so it is what moves a finger's outline
				if aim_radius >= 0:
					cell_aimed.emit(cell)
					get_viewport().set_input_as_handled()
				elif click_out.is_valid() and bool(click_out.call()):
					get_viewport().set_input_as_handled()
				elif _answers(cell):
					var again := cell == selected_cell
					select_cell(cell)
					if again:
						tile_reclicked.emit(cell)
					get_viewport().set_input_as_handled()
			_pressing = false
			_dragging = false
			_point()


## The cursor over bare map, which no Control answers for: the closed hand while the map is pulled
## about, the pointing one over a point a press would select -- but the arrow, which wears it, while
## something is in the hand (an orb, `Cursors.hold`).
func _point() -> void:
	Input.set_default_cursor_shape(Cursors.GRAB if _dragging
			else Cursors.HAND if hovered_cell != NO_CELL and not Cursors.holding() else Cursors.ARROW)


## Draws the Gollux cave's mouth on `cell`, in `env`'s picture, at the settlements' anchor (`caves.py`
## draws it to their size), dimmed until charted as a settlement is. Nothing where the picture has not
## been built: the art is exported only once it has been approved.
func set_cave(cell: Vector2i, env: String, charted: bool) -> void:
	var sprite := chests.get_node_or_null(CAVE_NODE) as Sprite2D
	if sprite == null:
		var path := CAVE_ART % env
		if not ResourceLoader.exists(path):
			return
		sprite = Sprite2D.new()
		sprite.name = CAVE_NODE
		sprite.texture = load(path)
		sprite.centered = false
		chests.add_child(sprite)
		sprite.add_child(_cave_glow())
	sprite.position = cell_position(cell) - TOWN_ANCHOR
	sprite.modulate = Color.WHITE if charted else TOWN_UNCHARTED


## The light out of the pit, added onto what is under it (`cave_glow.gdshader`). A child of the picture,
## so the dimming of an uncharted cave dims it too; with animations off it holds still.
func _cave_glow() -> Polygon2D:
	var glow := Polygon2D.new()
	glow.name = "Glow"
	var r := CAVE_GLOW_REACH
	glow.polygon = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end,
			Vector2(r.position.x, r.end.y)])
	glow.position = CAVE_GLOW_AT
	var material := ShaderMaterial.new()
	material.shader = CAVE_GLOW
	if Settings.animations == Settings.Anim.NONE:
		for still: String in ["breath", "depth", "flicker"]:
			material.set_shader_parameter(still, 0.0)
	glow.material = material
	return glow


## Puts the player token on a cell, or on NO_CELL to take it off the map.
func set_player_cell(cell: Vector2i) -> void:
	player.set_cell(cell)


func clear_map() -> void:
	hovered_cell = NO_CELL
	selected_cell = NO_CELL
	player.set_cell(NO_CELL)
	for child in chests.get_children():
		child.free()
	highlight.queue_redraw()


## A point drawn on the chart that answers the mouse: a seen node.
func has_tile(cell: Vector2i) -> bool:
	return shown.is_valid() and bool(shown.call(cell))


## Where a viewport point, such as a mouse event's position, lands in world coordinates.
func world_position(viewport_point: Vector2) -> Vector2:
	return get_canvas_transform().affine_inverse() * viewport_point


## The lattice point a press at a global point (e.g. the mouse) means: the square under it, or else the nearest
## node that answers within PICK_REACH of it, so a finger need not land on a node's own 16 px (the user's,
## 2026-11-11). An aimed press takes the bare square: a spell may aim anywhere.
func cell_at(global_point: Vector2) -> Vector2i:
	var local := view.to_local(global_point)
	var cell := view.point_at(local)
	if aim_radius >= 0 or _answers(cell):
		return cell
	var best := cell
	var best_gap := PICK_REACH
	for dx in range(-2, 3):
		for dy in range(-2, 3):
			var at := cell + Vector2i(dx, dy)
			var gap := view.place(at).distance_to(local)
			if gap <= best_gap and _answers(at):
				best = at
				best_gap = gap
	return best


## Lattice points within `radius` steps of `center`, `center` among them: what an aimed spell takes. Row by
## row, each from the west, as the hex map's were (a test holds the order).
static func near(center: Vector2i, radius: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for dy in range(-radius, radius + 1):
		for dx in range(-radius + absi(dy), radius - absi(dy) + 1):
			out.append(center + Vector2i(dx, dy))
	return out


## Empty for a point that is not drawn. One environment a point: `environments` is it, whole.
func get_tile_info(cell: Vector2i) -> Dictionary:
	if not has_tile(cell):
		return {}
	var env: String = env_of.call(cell) if env_of.is_valid() else ""
	return {"cell": cell, "env": env, "road": "", "blends": [], "environments": {env: 1.0}}


func select_cell(cell: Vector2i) -> void:
	selected_cell = cell
	highlight.queue_redraw()
	tile_clicked.emit(cell, get_tile_info(cell))


func deselect() -> void:
	selected_cell = NO_CELL
	highlight.queue_redraw()


## Whether a press or the hover means anything on `cell`: a drawn point, or one `can_pick` vouches for.
func _answers(cell: Vector2i) -> bool:
	return has_tile(cell) or (can_pick.is_valid() and bool(can_pick.call(cell)))


func _set_hovered(cell: Vector2i) -> void:
	if not _answers(cell) and aim_radius < 0:
		cell = NO_CELL
	if cell == hovered_cell:
		return
	hovered_cell = cell
	highlight.queue_redraw()
	if cell != NO_CELL and tile_hovered.has_connections():
		tile_hovered.emit(cell, get_tile_info(cell))
