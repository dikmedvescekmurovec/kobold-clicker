extends "res://tests/short.gd"
## Short: five curses at once (`shorts-scenarios.md` #17). The black screen's curse table, five ticked one at a
## time by the cursor until the skulls are spent; then a fight in the world under all five, the Iron Foes'
## purse among them. The payoff is that purse's multiplier, the rule the fight was paid by.

## Five curses and what they cost: the skulls three depths of Gollux pay.
const TAKEN := [Curses.IRON_FOES, Curses.SHORT_DAYS, Curses.NO_REST, Curses.HUNGRY_MIMICS, Curses.GLASS_WORLD]
const DEPTH := 3
const ENV := "desert"


func _run() -> void:
	var inventory: Inventory = await _open_main("curses")
	inventory.level = 40
	inventory.dungeon_depth = DEPTH
	main._sync_character()
	_earn_quietly()
	_no_banners()
	main.map.hide()
	main.tile_panel.panel.hide()
	main._show_corner(false)
	var black := TranscendPage.new(inventory, main.ui_scale)
	main._ui_layer.add_child(black)
	await create_timer(TranscendPage.FADE + 0.3).timeout
	black._show_curses()
	await create_timer(0.3).timeout
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	_pointer = Vector2(root.size.x * 0.5, root.size.y * 0.8)
	# Under the table's title, over its rows.
	caption_middle = 0.86

	_start()
	_say("more curses, more\nloot. all of them", "")
	for id: String in TAKEN:
		var box := black.find_child(id, true, false) as Button
		black._curse_scroll.ensure_control_visible(box)
		await process_frame
		await process_frame
		box = black.find_child(id, true, false) as Button
		await _glide(box.get_global_rect().get_center(), 0.22)
		await _click(0.06, 0.35)
	print("Taken: ", inventory.pending_curses)
	await create_timer(0.6).timeout
	_away()

	# The world under them.
	inventory.curses = inventory.pending_curses.duplicate()
	black.queue_free()
	_fights_only()
	var fight := Encounter.for_tile(CELL, ENV)
	fight.roster_rng.seed = WORLD_SEED
	fight.stone_drops = false
	_armed(fight)
	var gold := [0.0]
	fight.gold_dropped.connect(func(_index: int, amount: float) -> void: gold[0] += amount)
	fight.arm(_strong(fight))
	_fight(fight, ENV, "plain", 2, "golden")
	caption_middle = 0.26
	_say("everything is faster\nand angrier. good", "")
	await _standing(fight)
	while not fight.finished:
		if fight.phase == Encounter.Phase.WAITING:
			_pointer = _enemy_spot()
			await _click(0.04, 0.08)
		else:
			await process_frame
	_away()
	print("Won %s, gold %s" % [fight.victory, gold[0]])
	_say("x%d gold off one fight.\ni regret nothing" % roundi(Encounter.IRON_GOLD), "")
	await create_timer(2.8).timeout
	await _end_card(whole)
	await _end()


## A hero for this land: a body in three clicks, the sword helping.
func _strong(fight: Encounter) -> Dictionary:
	return {"damage": fight.hp / 3.0, "attack_speed": 1.5, "crit_chance": 0.0, "spawn_speed": 60.0}
