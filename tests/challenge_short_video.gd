extends "res://tests/short.gd"
## Short: every monster an elite (`shorts-scenarios.md` #79), the Banner of Challenge: commons come on as elites.
## A few commons first, then the same ground under the banner, all elites; the sword takes most of them played
## fast, rests while the clock runs low, and the last few are clicked down paced to the last second.

const ENV := "dirt"
const BLOWS := 5.0
const FAST := 6.0
const STANDING := 3
const CLOCK := 4.0
const SPARE := 0.6


func _run() -> void:
	await _open_main("challenge")
	_earn_quietly()
	_no_banners()
	_fights_only()
	var stats := {"damage": 99.0, "attack_speed": 0.0, "crit_chance": 0.0, "spawn_speed": 100.0}
	var plain := _showcase(ENV, [], stats, 2.0, 2, "noon")
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	caption_middle = 0.26
	await _standing(plain)
	_pointer = _enemy_spot()

	_start()
	_say("this banner makes\neverything angry", "")
	await _click_out(plain, 0.2, func() -> bool: return plain.kills() >= 2)
	_away()
	stats["attack_speed"] = 3.0
	var fight := _showcase(ENV, ["challenge"], stats, BLOWS, 2, "noon")
	_say("all elites. my idea.\nbad idea", "")
	await _standing(fight)
	_play_at(FAST)
	while fight.remaining() > STANDING:
		await process_frame
	stats["attack_speed"] = 0.0
	fight.arm(stats)
	_say("", "")
	while fight.time_left > CLOCK:
		await process_frame
	_play_at(1.0)
	_full_speed()
	var left := await _pace_out(fight, BLOWS, SPARE)
	print("Won: %s with %.2f left" % [fight.victory, left])
	_say("%d elites, %.1fs to spare.\ngood idea after all" % [fight.kills(), left], "")
	await create_timer(2.8).timeout
	await _end_card(whole)
	await _end()
