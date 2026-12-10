extends "res://tests/short.gd"
## Short: six lands, six bosses (`shorts-scenarios.md` #62), the lair bosses. Each boss's last life in his own lair,
## one cut a land, clicked down fast so his unique drops (the boss's name is the fight's own label under him); the
## Dragon last, whose Hoardheart is the payoff.

const LANDS := ["grass", "forest", "dirt", "desert", "ice", "mountains"]
const SKIES := ["noon", "morning", "golden", "golden", "alpine", "noon"]
const STATS := {"damage": 99.0, "attack_speed": 0.0, "crit_chance": 0.0, "spawn_speed": 60.0}


func _run() -> void:
	await _open_main("lairs")
	_earn_quietly()
	_no_banners()
	_fights_only()
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	caption_middle = 0.26
	for at in LANDS.size():
		var env: String = LANDS[at]
		var fight := _showcase(env, [], STATS, 6.0, 1 + at % 3, SKIES[at],
				Encounter.for_lair(CELL, env, EnemyRoster.LAIRS[env], MapBuilder.LAIR_LIVES - 1))
		await _standing(fight)
		_pointer = _enemy_spot()
		if at == 0:
			_start()
			_say("six bosses. six things\nthey owe me", "")
		if at == 1:
			_say("", "")
		await _click_out(fight, 0.05)
		_away()
		await create_timer(0.8 if at < LANDS.size() - 1 else 1.2).timeout
	_say("the dragon's hoardheart.\nmine. so is his gold", "")
	await create_timer(2.8).timeout
	await _end_card(whole)
	await _end()
