extends "res://tests/short.gd"
## Short: dies at 25% (`shorts-scenarios.md` #80), the Headsman: a blow that leaves a body under its share of
## health kills it. Each body takes a third of its health a click, so the third click finds it under the share
## and it falls with a quarter left; the payoff says the share from the piece's own dial.

const ENV := "desert"
const STATS := {"damage": 99.0, "attack_speed": 0.0, "crit_chance": 0.0, "spawn_speed": 80.0}


func _run() -> void:
	await _open_main("headsman")
	_earn_quietly()
	_no_banners()
	_fights_only()
	var fight := _showcase(ENV, ["headsman"], STATS, 100.0 / 30.0, 1, "golden")
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	caption_middle = 0.26
	await _standing(fight)
	_pointer = _enemy_spot()

	_start()
	_say("i don't finish them.\nthey give up", "")
	await _click_out(fight, 0.3, func() -> bool: return fight.kills() >= 3)
	_say("", "")
	await _click_out(fight, 0.22)
	_away()
	_say("under %d%%? dead.\nclose enough" % roundi(UniqueTable.dial("headsman", "share", 1)), "")
	await create_timer(2.6).timeout
	await _end_card(whole)
	await _end()
