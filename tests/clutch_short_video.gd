extends "res://tests/short.gd"
## Short: clutch (`shorts-scenarios.md` #25), Last Gasp's triple damage in the clock's last seconds. Before the
## film starts the sword takes the first bodies and the clock is run down to 0:04 (unfilmed); the film opens
## there with the rest standing, the cursor clicking each down paced to leave a few tenths; the payoff says them.

const ENV := "forest"
const BLOWS := 6.0
const CLOCK := 4.0
const SPARE := 0.5
const FIRST_KILLS := 4


func _run() -> void:
	var inventory: Inventory = await _open_main("clutch")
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
	fight.effects = ["last_gasp"]
	var stats := {"damage": blow, "attack_speed": 3.0, "crit_chance": 0.0, "spawn_speed": 100.0}
	fight.arm(stats)
	_fight(fight, ENV, "plain", 1, "golden")
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	_away()
	caption_middle = 0.26
	# Unfilmed: the sword takes the first bodies, then rests while the clock runs down.
	_play_at(8.0)
	while fight.kills() < FIRST_KILLS:
		await process_frame
	stats["attack_speed"] = 0.0
	fight.arm(stats)
	while fight.time_left > CLOCK:
		await process_frame
	_play_at(1.0)
	_full_speed()
	var standing := fight.remaining()

	_start()
	_say("%d seconds, %d monsters.\neasy" % [roundi(fight.time_left), standing], "")
	await _glide(_enemy_spot(), 0.2)
	var told := false
	# The seconds from a body falling to the next one standing, measured as it goes.
	var gap := 0.5
	var fell := -1.0
	var left := 0.0
	while not fight.finished:
		if fight.kills() == fight.enemies and left == 0.0:
			left = fight.time_left
		if fight.phase != Encounter.Phase.WAITING:
			if fell < 0.0:
				fell = fight.time_left
			await process_frame
			continue
		if fell >= 0.0:
			gap = fell - fight.time_left
			fell = -1.0
		if not told and fight.kills() >= FIRST_KILLS + 2:
			told = true
			_say("the last seconds hit\nthree times harder", "")
		var share := (fight.time_left - SPARE - gap * (fight.remaining() - 1)) / float(fight.remaining())
		var rate := maxf(BLOWS / 3.0 / maxf(share, 0.05), 2.0)
		_pointer = _enemy_spot()
		await _click(0.03, maxf(1.0 / rate - 0.03, 0.02))
	if left == 0.0:
		left = fight.time_left
	print("Won: %s with %.2f left" % [fight.victory, left])
	_away()
	_say("%.2fs left.\ni planned that" % left, "")
	await create_timer(2.8).timeout
	await _end_card(whole)
	await _end()
