extends "res://tests/short.gd"
## Short: I died a knight (`shorts-scenarios.md` #14). The intro comic a first run opens on, a panel a beat: the
## knight, the cave, Gollux, the kobold waking at the ice wall, the waking told nothing (the reveal); then Gollux
## in his cave, the cursor over him, his health under his name for the payoff (`Encounter.gollux_hp`).

const BEAT := 0.65


func _run() -> void:
	var inventory: Inventory = await _open_main("knight")
	inventory.level = 1
	main._sync_character()
	_no_banners()
	var comic := Comic.new(main.ui_scale)
	main._ui_layer.add_child(comic)
	# The comic alone: the corner's panel and the comic's own Skip put away.
	main._character.hide()
	comic._skip.hide()
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	_away()
	await create_timer(0.6).timeout
	var presses := comic.presses()
	caption_middle = 0.5

	_start()
	_say("i used to be\na tall knight", "")
	for press in presses - 1:
		await create_timer(BEAT).timeout
		comic.advance()
		if press == presses / 3:
			_say("then i went\ninto that cave", "")
		elif press == presses * 2 / 3:
			_say("", "")
	await create_timer(1.2).timeout
	comic.queue_free()
	main._character.show()

	_fights_only()
	var fight := Encounter.for_dungeon(0)
	fight.lineup[0] = "Gollux"
	fight.health[0] = Encounter.gollux_hp()
	fight.hp = fight.health[0]
	fight.arm({"damage": 1.0, "attack_speed": 0.1})
	_fight(fight, Encounter.DUNGEON_ENV, "plain", 1, "night", Characters.FIRST, Vector2i.ZERO, "The Descent")
	while fight.phase != Encounter.Phase.WAITING:
		fight.advance(0.05)
	await process_frame
	_pointer = _enemy_spot() + Vector2(40, 60)
	caption_middle = 0.26
	_say("gollux, %s hp.\nhe owes me my height" % BigNumber.format(fight.hp), "")
	await _glide(_enemy_spot(), 0.6)
	await create_timer(2.4).timeout
	await _end_card(whole)
	await _end()
