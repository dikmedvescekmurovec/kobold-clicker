extends "res://tests/short.gd"
## Short: one life (`shorts-scenarios.md` #18), the No Second Chances curse: a loss ends the world, and the loot
## is doubled. Three tile fights in a row, each run down fast to its last seconds with a few bodies standing,
## then clicked out paced to the last of the clock. The payoff counts the fights won, or says the world ended.

const ENVS := ["forest", "grass", "desert"]
const BLOWS := 5.0
## How fast the run-down plays, the bodies left standing for the clicks, and the clock they get.
const FAST := 14.0
const STANDING := 3
const CLOCK := 3.5
const SPARE := 0.4


func _run() -> void:
	var inventory: Inventory = await _open_main("onelife")
	inventory.level = 20
	inventory.curses = [Curses.NO_SECOND_CHANCES]
	main._sync_character()
	_earn_quietly()
	_no_banners()
	_fights_only()
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	_away()
	caption_middle = 0.26
	var won := 0
	for round in ENVS.size():
		var fight := _staged(round)
		await _standing(fight)
		if round == 0:
			_start()
			_say("lose once and\nmy world is gone", "")
		await _run_down(fight)
		if round == 0:
			_say("", "")
		if round == 1:
			_say("%d seconds left.\ndon't look at me" % roundi(fight.time_left), "")
		if not await _clutch(fight):
			_say("world over.\ni'd do it again", "")
			break
		won += 1
		if round == 1:
			_say("", "")
		await create_timer(0.5).timeout
	if won == ENVS.size():
		_say("still alive after %d\nfights. double loot" % won, "")
	await create_timer(2.6).timeout
	await _end_card(whole)
	await _end()


func _staged(round: int) -> Encounter:
	var fight := Encounter.for_tile(CELL, ENVS[round])
	fight.roster_rng.seed = WORLD_SEED + round
	fight.stone_drops = false
	for i in fight.health.size():
		fight.health[i] = 100.0 * BLOWS
	fight.hp = 100.0 * BLOWS
	_armed(fight, {"damage": 100.0, "attack_speed": 3.0, "crit_chance": 0.0, "spawn_speed": 100.0})
	_fight(fight, ENVS[round], "plain", 1 + round, ["noon", "golden", "noon"][round])
	return fight


## Played fast: the sword takes all but `STANDING` bodies, then rests while the clock runs to `CLOCK`.
func _run_down(fight: Encounter) -> void:
	_play_at(FAST)
	while fight.remaining() > STANDING:
		await process_frame
	var stats := {"damage": 100.0, "attack_speed": 0.0, "crit_chance": 0.0, "spawn_speed": 100.0}
	fight.arm(stats)
	while fight.time_left > CLOCK:
		await process_frame
	_play_at(1.0)
	_full_speed()


## The rest clicked down, paced on what the clock has left; whether the fight was won.
func _clutch(fight: Encounter) -> bool:
	await _standing(fight)
	await _glide(_enemy_spot(), 0.15)
	var gap := 0.5
	var fell := -1.0
	while not fight.finished:
		if fight.phase != Encounter.Phase.WAITING:
			if fell < 0.0:
				fell = fight.time_left
			await process_frame
			continue
		if fell >= 0.0:
			gap = fell - fight.time_left
			fell = -1.0
		var share := (fight.time_left - SPARE - gap * (fight.remaining() - 1)) / float(fight.remaining())
		var rate := maxf(BLOWS / maxf(share, 0.05), 2.0)
		_pointer = _enemy_spot()
		await _click(0.03, maxf(1.0 / rate - 0.03, 0.02))
	print("Fight: %s, %.2f left" % [fight.victory, fight.time_left])
	_away()
	return fight.victory
