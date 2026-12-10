extends "res://tests/short.gd"
## Short: left or right? (`shorts-scenarios.md` #15). The hero at a fork in the fog, the cursor weighing one way
## and the other; the fog lifts (the reveal, told nothing) on a chest down one way, which is a mimic, and a town
## down the other; the payoff says which side had which, and how many counters the town has.

## How far down each way the chest and the town may stand, in stops past the fork.
const FAR := Vector2i(2, 4)
const CLOSE := 2.4


func _run() -> void:
	var inventory: Inventory = await _open_main("fork")
	inventory.level = 30
	main._sync_character()
	_earn_quietly()
	_no_banners()
	var view: MapBuilder = main.view
	var pick := _fork(view)
	if pick.is_empty():
		push_error("No fork with a chest one way and a town the other")
		await _end()
		return
	var fork: Vector2i = pick[0]
	var chest: Vector2i = pick[1]
	var town: Vector2i = pick[2]
	_stand_at(fork)
	_bare_map()
	var camera: Camera2D = main.camera
	camera.position = _world_of(fork)
	camera.zoom = Vector2.ONE * CLOSE
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	await create_timer(0.6).timeout
	# Which side each stands on, as the window shows them.
	var chest_left := _screen_of(chest).x < _screen_of(town).x
	var here := _screen_of(fork)
	_pointer = here + Vector2(0, 60)
	caption_middle = 0.2

	_start()
	_say("left or right?\nquick", "")
	for side in [-1.0, 1.0, -1.0, 1.0]:
		await _glide(here + Vector2(side * 46.0, -40.0), 0.35)
		await create_timer(0.25).timeout
	_say("", "")
	_away()
	# The fog lifts down both ways.
	view.dark_reach = func() -> int: return 99
	var ways: Array[Vector2i] = []
	for end: Vector2i in [chest, town]:
		var way := view.dark_path(end)
		ways.append_array(way.slice(way.find(fork)))
	for cell in view.lattice.paths:
		for stop in ways:
			if Chart.gap(stop, cell) <= 1 and not view.seen(cell):
				view._show(cell, MapBuilder.State.UNCHARTED)
	view._redraw()
	# Down one way, then the other, close; then both ends and the fork in the frame, under the caption.
	for end: Vector2i in [chest, town]:
		create_tween().tween_property(camera, "position", _world_of(end), 0.5).set_trans(Tween.TRANS_SINE)
		await create_timer(1.3).timeout
	var box := Rect2(_world_of(fork), Vector2.ZERO).expand(_world_of(chest)).expand(_world_of(town)).grow(24)
	var fit := minf(root.size.x / box.size.x, root.size.y * 0.6 / box.size.y)
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(camera, "position", box.get_center() - Vector2(0, root.size.y * 0.08 / fit), 0.6)
	tween.tween_property(camera, "zoom", Vector2.ONE * minf(fit, CLOSE), 0.6)
	await create_timer(0.6).timeout
	var shops := TownServices.services_for(view.town_tier(town), town, main.world_seed).size()
	var teeth := "left" if chest_left else "right"
	var shop_side := "right" if chest_left else "left"
	_say("%s had teeth.\n%s had %d shops" % [teeth, shop_side, shops], "")
	await create_timer(2.8).timeout
	await _end_card(whole)
	await _end()


## [fork, chest, town]: a charted-able stop where the way in to a chest and the way in to a town part, each
## `FAR` stops on, the chest at a dead end; the nearest such to the start.
func _fork(view: MapBuilder) -> Array:
	var reach := view.dark_reach
	view.dark_reach = func() -> int: return 99
	var chests: Array[Vector2i] = []
	var towns: Array[Vector2i] = []
	for stop: Vector2i in view.lattice.stops:
		if MapBuilder.steps_of(stop) > 40 or not view.is_land(stop):
			continue
		if view.has_chest(stop) and view.next_nodes(stop).size() == 1:
			chests.append(stop)
		elif view.town_tier(stop) != -1 and not view.charted(stop):
			towns.append(stop)
	var best := []
	var least := 999
	for chest in chests:
		var to_chest := view.dark_path(chest)
		for town in towns:
			var to_town := view.dark_path(town)
			var shared := 0
			while shared < mini(to_chest.size(), to_town.size()) and to_chest[shared] == to_town[shared]:
				shared += 1
			if shared == 0:
				continue
			var a := to_chest.size() - shared
			var b := to_town.size() - shared
			if a >= FAR.x and a <= FAR.y and b >= FAR.x and b <= FAR.y and to_chest.size() + to_town.size() < least:
				least = to_chest.size() + to_town.size()
				best = [to_chest[shared - 1], chest, town]
	view.dark_reach = reach
	print("Fork: ", best)
	return best
