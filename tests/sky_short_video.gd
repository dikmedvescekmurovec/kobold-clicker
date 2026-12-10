extends "res://tests/short.gd"
## Short: the sky follows your clock (`shorts-scenarios.md` #54). A fight's sky is the hour's (`CombatScene.SKY_HOURS`,
## read off the system clock); the Short hands each fight the sky of an hour in turn, the same ground and the same
## sword, from morning round to night. The payoff counts the skies the clock picks from.

const ENV := "mountains"
const STATS := {"damage": 99.0, "attack_speed": 2.0, "crit_chance": 0.0, "spawn_speed": 60.0}
const SAID := {0: "it's 3am.\nthe sky knows", 3: "it matches\nmy window"}


func _run() -> void:
	await _open_main("sky")
	_earn_quietly()
	_no_banners()
	_fights_only()
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	_away()
	caption_middle = 0.26
	var hours: Array = CombatScene.SKY_HOURS
	for at in hours.size() + 1:
		var sky: String = hours[(at + hours.size() - 1) % hours.size()][1]
		var fight := _showcase(ENV, [], STATS, 2.0, 1, sky)
		await _standing(fight)
		if at == 0:
			_start()
		if SAID.has(at):
			_say(SAID[at], "")
		await create_timer(2.2 if at == 0 or at == hours.size() else 1.3).timeout
	_say("%d skies, all on the real\nclock. go to bed" % hours.size(), "")
	await create_timer(2.8).timeout
	await _end_card(whole)
	await _end()
