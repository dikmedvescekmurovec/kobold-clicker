extends "res://tests/harness.gd"
## Draws a chart in `ChartView` and saves what a wide window and an upright phone see, to user://chart_*.png.
## Charted as far as the first wall, seen two node steps past that, the way the previews are.
## Needs a window (no --headless):
##   Godot_v4.7.2-stable_win64_console.exe --path . -s res://tests/screenshot_chart.gd

const SEED := 7
## [file, window size, zoom, tall, where the camera looks (0 the hero, 1 toward the wall, 2 the strip's top edge)].
const SHOTS := [
	["chart_wide", Vector2i(1152, 648), 3, false, 0],
	["chart_wide_far", Vector2i(1152, 648), 1, false, 1],
	["chart_tall", Vector2i(360, 780), 2, true, 0],
	["chart_tall_far", Vector2i(360, 780), 1, true, 1],
	["chart_edge", Vector2i(1152, 648), 1, false, 2],
]


func _run() -> void:
	var chart := Chart.create(SEED)
	chart.grow_around(Vector2i(14, 0))
	var charted: Dictionary[Vector2i, bool] = {}
	for point in chart.along(Chart.START, 40, chart.wall_step - 1):
		charted[point] = true
	var seen: Dictionary[Vector2i, bool] = charted.duplicate()
	var hero := Chart.START
	for point in charted:
		if chart.is_node(point):
			for near in chart.along(point, 2, chart.wall_step):
				seen[near] = true
			if point.x - absi(point.y) * 0.6 > hero.x - absi(hero.y) * 0.6:
				hero = point
	var view := ChartView.new()
	root.add_child(view)
	var camera := Camera2D.new()
	root.add_child(camera)
	camera.make_current()
	for shot: Array in SHOTS:
		DisplayServer.window_set_size(shot[1])
		camera.zoom = Vector2.ONE * shot[2]
		view.tall = shot[3]
		view.show_chart(chart, charted, seen)
		var aim: Vector2i = [hero - Vector2i(2, 0), Vector2i(10, 0), Vector2i(36, Chart.STRIP_TOP + 8)][shot[4]]
		camera.position = view.place(aim)
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var path := "user://%s.png" % shot[0]
		root.get_texture().get_image().save_png(path)
		print("Saved ", ProjectSettings.globalize_path(path))
	quit()
