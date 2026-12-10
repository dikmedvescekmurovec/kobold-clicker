extends "res://tests/short.gd"
## Short: three hits every blow (`shorts-scenarios.md` #82), Double Strike past 100%. The sword swinging alone on
## one tough body: one blow a swing, then armed again at 100% (two a swing), then 200% (three), which fells it.

const ENV := "forest"
const STATS := {"damage": 99.0, "attack_speed": 1.2, "crit_chance": 0.0, "spawn_speed": 90.0}
const STEPS := [0.0, 100.0, 200.0]


func _run() -> void:
	await _open_main("doublestrike")
	_earn_quietly()
	_no_banners()
	_fights_only()
	var fight := _showcase(ENV, [], STATS, 18.0, 3, "morning", Encounter.for_tile(CELL, ENV, "", true))
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	_away()
	caption_middle = 0.26
	await _standing(fight)

	_start()
	_say("200% double strike.\nwhat happens?", "")
	for step: float in STEPS:
		var stats := STATS.duplicate()
		stats["double_strike"] = step
		fight.arm(stats)
		await create_timer(2.2).timeout
		if step == 0.0:
			_say("", "")
	while not fight.finished:
		await process_frame
	_say("three hits every\nswing. math is great", "")
	await create_timer(2.8).timeout
	await _end_card(whole)
	await _end()
