extends "res://tests/short.gd"
## Short: the clock that never runs out (`shorts-scenarios.md` #60), the Hourglass Amulet: each kill puts a second
## back on the clock, never past its start. The clock is set low before the film; a long row of commons is clicked
## down about one a second, so the clock hovers where it began while the kills climb. The payoff says both.

const ENV := "grass"
const STATS := {"damage": 99.0, "attack_speed": 0.0, "crit_chance": 0.0, "spawn_speed": 60.0}
const BODIES := 16
const BLOWS := 3.0
const CLOCK := 12.0


func _run() -> void:
	await _open_main("hourglass")
	_earn_quietly()
	_no_banners()
	_fights_only()
	var fight := _lineup(Encounter.for_tile(CELL, ENV), _commons(ENV, BODIES))
	fight = _showcase(ENV, ["hourglass"], STATS, BLOWS, 1, "golden", fight)
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	caption_middle = 0.26
	await _standing(fight)
	fight.time_left = CLOCK
	_pointer = _enemy_spot()
	# About a body a second, walk-in and death counted in.
	var after := maxf((1.0 - fight.walk_in - Encounter.DEATH) / BLOWS, 0.08)

	_start()
	_say("the clock can't\nend this fight", "")
	await _click_out(fight, after, func() -> bool: return fight.kills() >= 4)
	_say("each kill\nbuys a second", "")
	await _click_out(fight, after, func() -> bool: return fight.kills() >= 10)
	_say("", "")
	await _click_out(fight, after)
	_away()
	var left := ceili(fight.time_left)
	_say("%d kills, clock still at %d:%02d.\nwho's in charge now" % [fight.kills(), left / 60, left % 60], "")
	await create_timer(2.8).timeout
	await _end_card(whole)
	await _end()
