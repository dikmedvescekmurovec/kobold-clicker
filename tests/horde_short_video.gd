extends "res://tests/short.gd"
## Short: horde (`shorts-scenarios.md` #90), the Horde tile modifier: more enemies on the same clock, more drops.
## The map close on the nearest uncharted stop that is a Horde (charted up to the one before it), the cursor
## picking it so the tile panel says the modifier, then Chart pressed (its own answer let go, as in the chest
## Short). The fight is that tile's own lineup: the sword takes most of it played fast, the last few clicked
## down paced to the clock; the payoff says the extra bodies and the drop rate from `TileMods`.

const CLOSE := 3.0
const BLOWS := 4.0
const FAST := 5.0
const STANDING := 3
const CLOCK := 4.0
const SPARE := 0.7


func _run() -> void:
	var inventory: Inventory = await _open_main("horde")
	inventory.first_sword_taken = true
	inventory.first_orb_taken = true
	inventory.level = 60
	main._sync_character()
	_earn_quietly()
	_no_banners()
	var view: MapBuilder = main.view
	# Tile modifiers start `TileMods.FROM_WALLS` rings out, past what the scratch save has grown.
	view.lattice.grow_around(Vector2i((MapBuilder.START_LAND_RADIUS + TileMods.FROM_WALLS * view.wall_step + 3)
			* Chart.CELL_TILES, 0))
	var horde := _nearest_horde(view)
	if horde == HexMap.NO_CELL:
		push_error("No Horde stop on the scratch map")
		await _end()
		return
	var way := view.dark_path(horde)
	_stand_at(way[-2])
	for cell in view.lattice.paths:
		if Chart.gap(horde, cell) <= 3 and not view.seen(cell):
			view._show(cell, MapBuilder.State.UNCHARTED)
	view._redraw()
	_bare_map()
	var camera: Camera2D = main.camera
	camera.position = _world_of(horde)
	camera.zoom = Vector2.ONE * CLOSE
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	await create_timer(0.5).timeout
	var on_screen := _screen_of(horde).round()
	_pointer = on_screen + Vector2(60, 90)
	caption_middle = 0.26

	_start()
	_say("more monsters, same\nclock. more loot", "")
	await _glide(on_screen, 0.7)
	await _click(0.06, 0.05)
	var chart_button: Button = main.tile_panel.chart_button
	for wait in 30:
		if chart_button.is_visible_in_tree():
			break
		await process_frame
	for link: Dictionary in chart_button.pressed.get_connections():
		chart_button.pressed.disconnect(link["callable"])
	await create_timer(1.8).timeout
	await _glide(chart_button.get_global_rect().get_center(), 0.45)
	await _click(0.08, 0.1)
	main.tile_panel.panel.hide()

	_fights_only()
	var env: String = view.env_at(horde)
	var mods := view.mods_of(horde)
	var fight := Encounter.for_tile(horde, env, view.area_variant(horde), false, mods)
	var stats := {"damage": 99.0, "attack_speed": 3.0, "crit_chance": 0.0, "spawn_speed": 100.0}
	fight = _showcase(env, [], stats, BLOWS, 2, "golden", fight)
	_say("that's... a lot", "")
	await _standing(fight)
	_play_at(FAST)
	while fight.remaining() > STANDING:
		await process_frame
	stats["attack_speed"] = 0.0
	fight.arm(stats)
	_say("", "")
	while fight.time_left > CLOCK:
		await process_frame
	_play_at(1.0)
	_full_speed()
	var left := await _pace_out(fight, BLOWS, SPARE)
	print("Won: %s with %.2f left, %d bodies, mods %s" % [fight.victory, left, fight.kills(), mods])
	var row: Dictionary = TileMods.MODS["horde"]
	_say("+%d monsters, +%d%% drops.\ncrowds are loot" % [int(row["enemies"]), roundi(float(row["drop_rate"]))], "")
	await create_timer(2.8).timeout
	await _end_card(whole)
	await _end()


## The uncharted stop nearest the hero whose tile is a Horde.
func _nearest_horde(view: MapBuilder) -> Vector2i:
	var best := HexMap.NO_CELL
	for cell in view.lattice.stops:
		if view.charted(cell) or not "horde" in view.mods_of(cell) or view.dark_path(cell).size() < 2:
			continue
		if best == HexMap.NO_CELL or Chart.gap(view.player_cell, cell) < Chart.gap(view.player_cell, best):
			best = cell
	return best
