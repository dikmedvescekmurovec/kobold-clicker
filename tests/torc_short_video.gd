extends "res://tests/short.gd"
## Short: three heads, three hits (`shorts-scenarios.md` #78), the Three-Headed Torc: each hit's on-hit effects land
## three times. Cerberus's last life clicked down in his lair, and the Torc is what he leaves. Then a tough body
## bleeding under the sword alone, the Labrys stacking each wound; the Torc put on and the bar drains three times
## as fast (without the Labrys the deepest wound wins, so three of it would show nothing).

const ENV := "forest"
const STATS := {"damage": 99.0, "attack_speed": 2.0, "crit_chance": 0.0, "bleed": 30.0}


func _run() -> void:
	await _open_main("torc")
	_earn_quietly()
	_no_banners()
	_fights_only()
	var clicks := {"damage": 99.0, "attack_speed": 0.0, "crit_chance": 0.0}
	var lair := _showcase(ENV, [], clicks, 8.0, 2, "golden",
			Encounter.for_lair(CELL, ENV, EnemyRoster.LAIRS[ENV], 2))
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	caption_middle = 0.26
	await _standing(lair)
	_pointer = _enemy_spot()

	_start()
	_say("the three-headed dog\ndropped this", "")
	await _click_out(lair, 0.1)
	_away()
	await create_timer(2.4).timeout
	_say("", "")
	var fight := _showcase(ENV, ["labrys"], STATS, 60.0, 2, "golden")
	await _standing(fight)
	_close_up(_near_enemy(), false)
	await create_timer(3.5).timeout
	fight.effects = fight.effects + ["torc"]
	while fight.kills() == 0:
		await process_frame
	_close_up(whole, false)
	_say("every hit lands\nthree times. good dog", "")
	await create_timer(2.8).timeout
	await _end_card(whole)
	await _end()
