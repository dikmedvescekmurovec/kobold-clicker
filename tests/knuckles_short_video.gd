extends "res://tests/short.gd"
## Short: no weapon, ice wall (`shorts-scenarios.md` #21), the Bare Knuckles achievement. The doll's empty weapon
## socket close up; then the first ice wall punched with paws alone, the clock run low on purpose, the wall
## falling with a second or so left and Bare Knuckles' banner over the payoff.

const WALL := 0
const ACHIEVEMENT := "berserkers_band"
## The clock the punching starts on, and the clicks the wall takes: at about eight clicks a second it falls with
## a second or two left.
const CLOCK := 9.0
const PUNCHES := 60


func _run() -> void:
	var inventory: Inventory = await _open_main("knuckles")
	inventory.first_sword_taken = true
	inventory.level = 30
	inventory.equipment.worn.erase(Equipment.Socket.WEAPON)
	main._sync_character()
	_earn_quietly()
	_no_banners()
	await _open_bag()
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	var doll: Rect2 = main.bag_page._worn_panel.get_global_rect()
	var view := Rect2(Vector2(doll.get_center().x - CLOSEUP.x / 2.0, doll.position.y - 90.0).round(), CLOSEUP)
	view.position = view.position.clamp(Vector2.ZERO, Vector2(root.size) - view.size)
	_close_up(view)
	_away()
	caption_middle = 0.14
	await create_timer(0.3).timeout

	_start()
	_say("no sword.\njust paws", "")
	await create_timer(1.6).timeout
	_shut_pages()
	_fights_only()
	var cell := Vector2i((MapBuilder.START_LAND_RADIUS + 1 + WALL * MapBuilder.WALL_STEP) * Chart.CELL_TILES, 0)
	var fight := Encounter.for_wall(cell)
	fight.arm({"damage": fight.hp / PUNCHES * 1.01, "attack_speed": 0.0, "crit_chance": 0.0})
	_fight(fight, "ice", "plain", 1, "alpine", Characters.FIRST, cell)
	_close_up(whole, false)
	caption_middle = 0.26
	_say("ice is just\nhard water", "")
	await _standing(fight)
	fight.time_left = CLOCK
	await _glide(_enemy_spot(), 0.25)
	await _click_until(fight, func() -> bool: return fight.kills() > 0, PUNCHES + 20)
	var left := fight.time_left
	print("Left on the clock: %.2f" % left)
	_say("", "")
	_away()
	inventory.achievements[ACHIEVEMENT] = 1
	main.banner.achievements([ACHIEVEMENT] as Array[String], inventory)
	await create_timer(1.0).timeout
	caption_middle = 0.74
	_say("wall down. %.1fs left.\npaws numb" % left, "")
	await create_timer(2.8).timeout
	await _end_card(whole)
	await _end()
