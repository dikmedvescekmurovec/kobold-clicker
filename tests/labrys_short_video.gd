extends "res://tests/short.gd"
## Short: bleed that stacks (`shorts-scenarios.md` #52), the Labrys: each hit adds its bleed instead of keeping the
## deepest. The Minotaur in his lair and the sword swinging alone, the cursor gone; a few seconds of bleed held at
## one wound's worth, then the Labrys on and the bar draining faster with every swing. The film sits close on the
## boss and his bar, as bleed has no numbers of its own. The payoff counts the stacks and the bleed a second.

const ENV := "dirt"
const STATS := {"damage": 99.0, "attack_speed": 2.0, "crit_chance": 0.0, "bleed": 40.0}
const BLOWS := 50.0


func _run() -> void:
	await _open_main("labrys")
	_earn_quietly()
	_no_banners()
	_fights_only()
	var lair := Encounter.for_lair(CELL, ENV, EnemyRoster.LAIRS[ENV], 2)
	var fight := _showcase(ENV, [], STATS, BLOWS, 3, "golden", lair)
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	_away()
	caption_middle = 0.2
	await _standing(fight)
	var near := _near_enemy()

	_start()
	_close_up(near, false)
	_say("hands off.\nlet it bleed", "")
	await create_timer(2.6).timeout
	_say("", "")
	fight.effects = fight.effects + ["labrys"]
	var stacks := [0]
	fight.hit_landed.connect(func(_amount: float, _crit: bool, automatic: bool) -> void:
		if automatic:
			stacks[0] += 1)
	var bleed := 0.0
	while not fight.finished and fight.kills() == 0:
		bleed = maxf(bleed, fight._bleed)
		await process_frame
	_close_up(whole, false)
	caption_middle = 0.26
	_say("labrys. %d stacks, %s a second.\ni'm just watching" % [stacks[0], BigNumber.format(bleed)], "")
	await create_timer(2.8).timeout
	await _end_card(whole)
	await _end()
