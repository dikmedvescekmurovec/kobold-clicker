extends "res://tests/short.gd"
## Short: endless exploration, "HOW FAR CAN YOU GO?" (the user's pick of my caption sets, 2026-12-04), on
## v0.12.0's map, charted four bands deep: the camera rising from the start, where it is one path, drawing back
## as it climbs until the band stands the strip's whole width at the first wall (drawn fallen), then rising on
## past it, band after band, into the end.

## The camera's zoom over the start, and how much of the strip's width it shows at the wall.
const CLOSE := 2.0
const WIDE := 0.9
const CLIMB := 4.0
## Bands past the first the chart is seen to, and the seconds the camera rises on past the wall.
const BEYOND := 3
const ON := 7.0


func _run() -> void:
	await _open_main("explore")
	main.tile_panel.panel.hide()
	main._show_corner(false)
	# Its badge pointing back at the hero, once the camera leaves them, would sit on the funnel.
	main._hero_pointer.process_mode = Node.PROCESS_MODE_DISABLED
	main._hero_pointer.hide()
	var chart: Chart = main.view.lattice
	var wall := chart.wall_step * Chart.CELL_TILES
	chart.grow_around(Vector2i(wall * (BEYOND + 1) + Chart.CELL_TILES, 0))
	# Charted, every band the camera rises over: land only seen is a flat grey fog.
	var charted: Dictionary[Vector2i, bool] = {}
	for point in chart.along(Chart.START, 100000, chart.wall_step * (BEYOND + 1)):
		charted[point] = true
	var seen: Dictionary[Vector2i, bool] = charted.duplicate()
	var view: ChartView = main.map.view
	# Every wall down: past one still standing, the view draws the land frozen.
	view.show_chart(chart, charted, seen, BEYOND + 1)
	var camera: Camera2D = main.camera
	var strip := float(Chart.MAP_H_CELLS * Chart.CELL_TILES * ChartView.TILE)
	var wide := float(root.size.x) / strip / WIDE
	var low := view.global_position + view.place(Chart.START) + Vector2(0, -40)
	# The wall a little under the middle, the band under it filling the view.
	var high := view.global_position + view.place(Vector2i(wall, 0)) + Vector2(0, root.size.y * 0.1 / wide)
	# On at the speed the climb arrives with (a sine eased in ends at pi/2 its mean speed), so it never stops.
	var speed := (low.y - high.y) / CLIMB * PI / 2.0
	camera.position = low
	camera.zoom = Vector2.ONE * CLOSE
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	_pointer = Vector2(root.size) + Vector2(40, 40)
	await create_timer(0.5).timeout

	_start()
	_say("HOW FAR\nCAN YOU GO?", "")
	await create_timer(1.8).timeout
	_say("ONE PATH IN.", "")
	var drift := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	drift.tween_property(camera, "position:y", low.y - 60, 1.8)
	await create_timer(1.8).timeout
	var zoom := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	zoom.tween_property(camera, "zoom", Vector2.ONE * wide, CLIMB)
	var rise := create_tween()
	rise.tween_property(camera, "position:y", high.y, CLIMB).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	rise.tween_property(camera, "position:y", high.y - speed * ON, ON)
	# The way out told once the one path has split.
	await create_timer(CLIMB * 0.25).timeout
	_say("A HUNDRED\nWAYS OUT.", "")
	await create_timer(CLIMB * 0.75).timeout
	_say("NO EDGE.", "")
	await create_timer(1.6).timeout
	_say("NO END.", "")
	await create_timer(2.0).timeout
	await _end_card(whole)
	await _end()
