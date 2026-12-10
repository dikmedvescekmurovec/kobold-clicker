extends "res://tests/short.gd"
## Short: I lost, now I farm (`shorts-scenarios.md` #84). A fight lost on the clock (played fast, the hand too weak);
## then back on the map the tile panel's Farm pressed as a player would, and the game's own farm run opens on the
## hero's tile with the save's gear: bodies coming for ever, the loot into the bag. Played fast, then the payoff
## counts the pieces the run put in the bag and the levels it gave.

const ENV := "forest"
const FAST := 10.0
const FARM_FAST := 4.0
const FARM_SECONDS := 14.0


func _run() -> void:
	var inventory: Inventory = await _open_main("farm")
	inventory.first_sword_taken = true
	inventory.first_orb_taken = true
	inventory.level = 1
	inventory.xp = 0
	inventory.items.clear()
	_earn_quietly()
	_no_banners()
	main._sync_character()
	var view: MapBuilder = main.view
	var cell: Vector2i = view.player_cell
	main.map.hide()
	main.tile_panel.panel.hide()
	main._show_corner(false)
	var lost := _showcase(ENV, [], {"damage": 9.0, "attack_speed": 1.0, "crit_chance": 0.0}, 40.0, 1, "noon")
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	_away()
	caption_middle = 0.26
	await _standing(lost)

	_start()
	_play_at(FAST)
	while not lost.finished:
		await process_frame
	_play_at(1.0)
	_full_speed()
	await create_timer(1.0).timeout
	_say("i lost. then i\ngot a present", "")
	_leave_fight()
	_bare_map()
	main._show_corner(true)
	main.map.select_cell(cell)
	main._on_tile_clicked(cell, main.map.get_tile_info(cell))
	var farm: Button = main.tile_panel.farm_button
	for wait in 30:
		if farm.is_visible_in_tree():
			break
		await process_frame
	if not farm.is_visible_in_tree():
		push_error("No Farm on the hero's tile")
	await create_timer(0.6).timeout
	await _glide(farm.get_global_rect().get_center(), 0.5)
	await _click(0.08, 0.2)
	var level := inventory.level
	var held := inventory.items.size()
	for wait in 60:
		if main._combat != null:
			break
		await process_frame
	combat = main._combat
	_say("they never stop\ncoming. perfect", "")
	_play_at(FARM_FAST)
	await create_timer(FARM_SECONDS * FARM_FAST).timeout
	_play_at(1.0)
	_full_speed()
	_say("", "")
	print("Farm: %d pieces, level %d -> %d" % [inventory.items.size() - held, level, inventory.level])
	_say("%d items, level %d to %d.\nlosing rules" % [inventory.items.size() - held, level, inventory.level], "")
	await create_timer(2.8).timeout
	await _end_card(whole)
	await _end()
