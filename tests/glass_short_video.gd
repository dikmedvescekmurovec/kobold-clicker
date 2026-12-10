extends "res://tests/short.gd"
## Short: everything faster (`shorts-scenarios.md` #74), the Glass World curse: the clock runs a third faster and
## every blow is tripled. The sword alone on a fight as it is, a few seconds; then the same ground under the curse,
## played fast, the clock racing and the numbers three times over, cleared with what the clock has left.

const ENV := "desert"
const STATS := {"damage": 99.0, "attack_speed": 3.0, "crit_chance": 0.0, "spawn_speed": 100.0}
const BLOWS := 14.0
const FAST := 2.0


func _run() -> void:
	await _open_main("glass")
	_earn_quietly()
	_no_banners()
	_fights_only()
	var plain := _showcase(ENV, [], STATS, BLOWS, 3, "golden")
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	_away()
	caption_middle = 0.26
	await _standing(plain)

	_start()
	_say("the clock got faster.\nso did i", "")
	await create_timer(2.6).timeout
	var fight := _showcase(ENV, [Curses.effect(Curses.GLASS_WORLD)], STATS, BLOWS, 3, "golden")
	await _standing(fight)
	_play_at(FAST)
	await create_timer(1.5 * FAST).timeout
	_say("", "")
	while not fight.finished:
		await process_frame
	_play_at(1.0)
	_full_speed()
	print("Won: %s with %.2f left" % [fight.victory, fight.time_left])
	_say("%dx damage. cleared with\n%.1fs left. barely" % [roundi(1.0 + Encounter.GLASS_MORE), fight.time_left], "")
	await create_timer(2.8).timeout
	await _end_card(whole)
	await _end()
