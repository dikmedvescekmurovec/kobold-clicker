extends "res://tests/short.gd"
## Short: every hit a gamble (`shorts-scenarios.md` #41), the Gambler's Die: each blow from almost nothing to its
## top times its worth. A tile fight clicked through, the numbers all over; the payoff is the biggest roll the
## fight threw, as a multiple of the blow.

const ENV := "dirt"
const STATS := {"damage": 99.0, "attack_speed": 0.0, "crit_chance": 0.0, "spawn_speed": 80.0}
const BLOWS := 4.0


func _run() -> void:
	await _open_main("dice")
	_earn_quietly()
	_no_banners()
	_fights_only()
	var fight := _showcase(ENV, ["gamble"], STATS, BLOWS, 2, "golden")
	var top := [0.0]
	fight.hit_landed.connect(func(amount: float, _crit: bool, _auto: bool) -> void:
		top[0] = maxf(top[0], amount / fight.damage))
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	caption_middle = 0.26
	await _standing(fight)
	_pointer = _enemy_spot()

	_start()
	_say("every hit is\na dice roll", "")
	await _click_out(fight, 0.12, func() -> bool: return fight.kills() >= 4)
	_say("come on,\nluck", "")
	await _click_out(fight, 0.12, func() -> bool: return fight.kills() >= 7)
	_say("", "")
	await _click_out(fight, 0.12)
	_away()
	print("Top roll %.2fx of %s" % [top[0], fight.damage])
	_say("%.1fx. boss gone\nin one roll" % top[0], "")
	await create_timer(2.6).timeout
	await _end_card(whole)
	await _end()
