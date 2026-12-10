extends "res://tests/short.gd"
## Short: thirty seconds, ten monsters (`shorts-scenarios.md` #26). A tile's clock from 0:30 with a slow sword
## swinging alone, one body down by about 0:20 (played fast); then the cursor clicks in, each body paced so the
## tenth falls with about a second left; the payoff says what was left.

const ENV := "grass"
## Swings a second, the blows a body takes, and how fast the slow part plays.
const SWING := 1.0
const BLOWS := 10.0
const FAST := 4.0
const CLICKING := 2.5
## The second or so the pacing aims to leave on the clock.
const SPARE := 0.8


func _run() -> void:
	var inventory: Inventory = await _open_main("thirty")
	inventory.level = 20
	main._sync_character()
	_earn_quietly()
	_no_banners()
	_fights_only()
	var fight := Encounter.for_tile(CELL, ENV)
	fight.roster_rng.seed = WORLD_SEED
	fight.stone_drops = false
	var blow := 100.0
	for i in fight.health.size():
		fight.health[i] = blow * BLOWS
	fight.hp = blow * BLOWS
	fight.arm({"damage": blow, "attack_speed": SWING, "crit_chance": 0.0, "spawn_speed": 50.0})
	_fight(fight, ENV, "plain", 1, "noon")
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	_away()
	caption_middle = 0.26
	await _standing(fight)

	_start()
	_say("thirty seconds. ten\nmonsters. slow sword", "")
	await create_timer(1.4).timeout
	_play_at(FAST)
	while fight.kills() == 0:
		await process_frame
	_play_at(CLICKING)
	print("First down with %.1f left" % fight.time_left)
	_say("fine. i'll do\nit myself", "")
	await _standing(fight)
	await _glide(_enemy_spot(), 0.2)
	while not fight.finished:
		if fight.phase != Encounter.Phase.WAITING:
			await process_frame
			continue
		# This body's share of what is left, its walk-in already spent; the sword's swings count too.
		var share := (fight.time_left - SPARE) / float(fight.remaining())
		var walk := fight.walk_in
		var rate := maxf(BLOWS / maxf(share - walk, 0.1) - SWING, 1.0)
		_pointer = _enemy_spot()
		await _click(0.04, maxf(1.0 / rate - 0.04, 0.03))
	var left := fight.time_left
	print("Won: %s with %.2f left" % [fight.victory, left])
	_play_at(1.0)
	_full_speed()
	_say("ten down, %.1fs to spare.\nsword's fired" % left, "")
	await create_timer(2.8).timeout
	await _end_card(whole)
	await _end()
