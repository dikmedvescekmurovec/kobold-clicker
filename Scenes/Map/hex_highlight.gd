class_name HexHighlight
extends Node2D
## Rings the hovered and selected stops of the chart. Each ring is a bright band edged with dark ink, so
## it stands out on light ground (sand, ice) and dark (forest) alike.

const INK := Palette.INK
const HOVER_COLOR := Palette.BONE
const SELECTED_COLOR := Palette.GOLD
## The ring's middle radius round a stop's dot (`Assets/Chart/stop_*.png`, 11 px across), in world pixels.
const RADIUS := 9.0

var _map: HexMap


func setup(map: HexMap) -> void:
	_map = map


func _draw() -> void:
	if _map == null:
		return
	# Land being chosen: the whole patch a click would take, and no selection to draw beside it.
	if _map.aim_radius >= 0:
		if _map.hovered_cell != HexMap.NO_CELL:
			var chart := _map.view.chart
			for cell in HexMap.near(_map.hovered_cell, _map.aim_radius * MapBuilder.SPELL_TILES):
				if chart != null and chart.is_node(cell):
					_ring(cell, Color(INK, 0.6), HOVER_COLOR, 1.0)
		return
	if _map.hovered_cell != HexMap.NO_CELL and _map.hovered_cell != _map.selected_cell:
		_ring(_map.hovered_cell, Color(INK, 0.6), HOVER_COLOR, 1.0)
	if _map.selected_cell != HexMap.NO_CELL:
		_ring(_map.selected_cell, INK, SELECTED_COLOR, 2.0)


func _ring(cell: Vector2i, edge: Color, band: Color, width: float) -> void:
	var at := _map.cell_position(cell)
	draw_arc(at, RADIUS, 0.0, TAU, 32, edge, width + 2.0)
	draw_arc(at, RADIUS, 0.0, TAU, 32, band, width)
