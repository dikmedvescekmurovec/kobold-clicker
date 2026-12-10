extends "res://tests/short.gd"
## Short: collecting is damage (`shorts-scenarios.md` #56): every unique ever found adds
## `UniqueTable.COLLECTION_DAMAGE`% to the damage (`Inventory.collection_bonus`). The collection log open and empty,
## then uniques logged one a beat (as they would be found), the page drawn again and the corner's damage moving with
## each. The payoff counts them and the bonus.

const LOGGED := 24
const LEVEL := 30


func _run() -> void:
	var inventory: Inventory = await _open_main("collection")
	inventory.first_sword_taken = true
	inventory.first_orb_taken = true
	inventory.level = LEVEL
	inventory.uniques_found.clear()
	inventory.uniques_doubled.clear()
	inventory.curses = []
	_earn_quietly()
	_no_banners()
	main._sync_character()
	_bare_map()
	main._show_corner(true)
	for button: Button in main._corner_buttons():
		button.modulate.a = 0.0
	main._on_collection_pressed()
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	_keep_panel(Vector2(root.size.x / 2.0, 6.0))
	_away()
	caption_middle = 0.2
	await create_timer(0.4).timeout
	var ids: Array = UniqueTable.UNIQUES.keys()

	_start()
	_say("every new find\nmakes me stronger", "")
	await create_timer(1.2).timeout
	for at in mini(LOGGED, ids.size()):
		inventory.uniques_found.append(ids[at])
		main.collection_page.open()
		main._show_damage()
		await create_timer(0.35).timeout
		if at == 3:
			_say("the log keeps score", "")
		if at == 12:
			_say("", "")
	await create_timer(0.6).timeout
	_say("%d uniques logged: +%d%%\ndamage. hobbies pay" % [inventory.uniques_found.size(),
			inventory.collection_bonus()], "")
	await create_timer(2.8).timeout
	await _end_card(whole)
	await _end()
