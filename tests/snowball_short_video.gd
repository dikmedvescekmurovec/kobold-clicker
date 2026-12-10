extends "res://tests/short.gd"
## Short: stronger every kill (`shorts-scenarios.md` #81), the Snowball: 2% more damage a kill, up to double. A
## farm run the sword fights alone, played fast (a time-lapse), each body the same health, the corner's damage
## climbing; once the bonus is whole the payoff counts the kills it took.

const ENV := "grass"
const STATS := {"damage": 99.0, "attack_speed": 3.0, "crit_chance": 0.0, "spawn_speed": 90.0}
const BLOWS := 6.0
const FAST := 6.0


func _run() -> void:
	await _open_main("snowball")
	_earn_quietly()
	_no_banners()
	_fights_only()
	var fight := _showcase(ENV, ["momentum"], STATS, 0.0, 1, "noon", Encounter.farm(CELL, ENV))
	for i in fight.health.size():
		fight.health[i] = fight.damage * BLOWS
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	_away()
	caption_middle = 0.26
	await _standing(fight)

	_start()
	_say("every kill makes\nme hit harder", "")
	await create_timer(1.2).timeout
	_play_at(FAST)
	var most := roundi(Encounter.MOMENTUM_MOST / Encounter.MOMENTUM_MORE)
	while fight.kills() < most:
		if fight.kills() == 12:
			_say("this could\nget silly", "")
		elif fight.kills() == 30:
			_say("", "")
		# A farm run's lineup grows as it goes: every new body the same health.
		for i in range(fight.index, fight.health.size()):
			fight.health[i] = fight.damage * BLOWS
		await process_frame
	_play_at(1.0)
	_full_speed()
	_say("x2 damage after %d kills.\nthe last one never stood a chance" % fight.kills(), "")
	await create_timer(2.8).timeout
	await _end_card(whole)
	await _end()
