extends "res://tests/short.gd"
## Short: later... (`shorts-scenarios.md` #29). A weak hero's clicks barely scratch the ice wall; later, a geared
## one's crack it in a dozen and it falls, and the payoff names what the third wall opens (`WallUnlocks`).

## Which wall: 0 the first. The third, so its health is a number worth a hook.
const WALL := 2
const WEAK := 12.0
const WEAK_CLICKS := 5
## How many clicks the geared hero's take to bring it down.
const STRONG_CLICKS := 12


func _run() -> void:
	await _open_main("wall")
	main.inventory.level = 60
	main._sync_character()
	_earn_quietly()
	_fights_only()
	var depth := MapBuilder.START_LAND_RADIUS + 1 + WALL * MapBuilder.WALL_STEP
	var cell := Vector2i(depth * Chart.CELL_TILES, 0)
	var fight := Encounter.for_wall(cell)
	var health := BigNumber.format(fight.hp)
	print("Wall %d: %s HP" % [WALL + 1, health])
	fight.arm({"damage": WEAK, "attack_speed": 0.1})
	_fight(fight, "ice", "plain", 1, "alpine", Characters.FIRST, cell)
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	await _standing(fight)
	var spot := _enemy_spot()
	_pointer = spot + Vector2(30, 40)

	_start()
	caption_middle = 0.26
	_say("my sword vs\na wall of ice", "")
	await _glide(spot, 0.3)
	await create_timer(0.5).timeout
	for click in WEAK_CLICKS:
		await _click(0.05, 0.25)
		if click == 2:
			_say("a scratch\nis a start", "")
	await create_timer(1.2).timeout
	# Later: the same wall, whole again, to a hero who has geared up for it.
	var again := Encounter.for_wall(cell)
	var blow := again.hp / STRONG_CLICKS * 1.05
	again.arm({"damage": blow, "attack_speed": 0.1})
	_fight(again, "ice", "plain", 1, "alpine", Characters.FIRST, cell)
	_say("", "")
	await _standing(again)
	spot = _enemy_spot()
	_pointer = spot
	var clicks := 0
	while again.kills() == 0 and clicks < STRONG_CLICKS * 2:
		await _click(0.04, 0.1)
		clicks += 1
	var opened: Array = WallUnlocks.of_wall(WALL + 1)
	_say("wall %d down.\n%s is mine" % [WALL + 1, str(opened[0]["name"]).to_lower()], "")
	await create_timer(2.6).timeout
	_pointer = Vector2(root.size) + Vector2(40, 40)
	await _end_card(whole)
	await _end()
