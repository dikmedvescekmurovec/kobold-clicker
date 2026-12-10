extends "res://tests/short.gd"
## Short: only works on grass (`shorts-scenarios.md` #39), Meadowstriders: their rank's times the damage in
## grassland, nothing anywhere else. The same hand on every other land in turn, ordinary numbers; then grassland,
## where the numbers double and the bodies fall twice as fast.

const LANDS := ["desert", "ice", "forest", "mountains", "dirt"]
const SKIES := ["golden", "alpine", "morning", "noon", "golden"]
const STATS := {"damage": 99.0, "attack_speed": 0.0, "crit_chance": 0.0, "spawn_speed": 80.0}
const BLOWS := 4.0


func _run() -> void:
	await _open_main("meadow")
	_earn_quietly()
	_no_banners()
	_fights_only()
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	caption_middle = 0.26
	var worn := ["home:grass"]
	for at in LANDS.size():
		var fight := _showcase(LANDS[at], worn, STATS, BLOWS, 1 + at % 3, SKIES[at])
		await _standing(fight)
		_pointer = _enemy_spot()
		if at == 0:
			_start()
			_say("best boots ever.\nsomewhere", "")
		if at == 2:
			_say("i'll try every land\nif i have to", "")
		for click in 3:
			await _click(0.03, 0.2)
	_say("", "")
	var grass := _showcase("grass", worn, STATS, BLOWS, 1, "noon")
	await _standing(grass)
	await _click_out(grass, 0.2, func() -> bool: return grass.kills() >= 4)
	_say("grass. x%s damage.\nnever leaving" % BigNumber.format(UniqueTable.dial("meadowstriders", "times", 1)), "")
	await _click_out(grass, 0.2, func() -> bool: return grass.kills() >= 7)
	_away()
	await _end_card(whole)
	await _end()
