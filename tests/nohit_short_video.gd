extends "res://tests/short.gd"
## Short: monsters don't hit back (`shorts-scenarios.md` #49): no enemy strikes since v0.9.5, the clock the only
## danger. A tough body standing over the kobold, nothing happening to him; then the clock played fast to nothing on
## the fight unfinished.

const ENV := "mountains"
const STATS := {"damage": 99.0, "attack_speed": 0.0, "crit_chance": 0.0}
const FAST := 12.0


func _run() -> void:
	await _open_main("nohit")
	_earn_quietly()
	_no_banners()
	_fights_only()
	var fight := _showcase(ENV, [], STATS, 1000.0, 2, "noon")
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	_away()
	caption_middle = 0.26
	await _standing(fight)

	_start()
	_say("monsters here\nnever hit back", "")
	await create_timer(2.6).timeout
	_say("the only thing i fear\nis the clock", "")
	_play_at(FAST)
	while not fight.finished:
		await process_frame
	_play_at(1.0)
	_full_speed()
	_say("", "")
	await create_timer(0.8).timeout
	_say("armour, dodge, block, thorns:\ndeleted. nobody misses them", "")
	await create_timer(2.8).timeout
	await _end_card(whole)
	await _end()
