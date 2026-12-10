extends "res://tests/short.gd"
## Short: paid for bad luck (`shorts-scenarios.md` #46). Clicks at a small crit chance, the crit generator seeded so
## the first `DRY` blows all miss (`_dry_seed`); the dry streak earns Cold Streak, whose banner unlocks the Serpent's
## Eye. Then the Eye worn on the next body: each blow without a crit adds to the chance until one lands, a crit at
## a big crit damage. The opening card counts the dry blows from the fight's own streak.

const ENV := "ice"
const DRY := 30
const STATS := {"damage": 99.0, "attack_speed": 0.0, "crit_chance": 3.0, "crit_damage": 900.0, "spawn_speed": 80.0}
const SEEDS := 100000
const ACHIEVEMENT := "serpents_eye"


func _run() -> void:
	var inventory: Inventory = await _open_main("serpent")
	inventory.achievements.erase(ACHIEVEMENT)
	_earn_quietly()
	_no_banners()
	_fights_only()
	var fight := _showcase(ENV, [], STATS, 80.0, 1, "alpine")
	fight.crit_rng.seed = _dry_seed()
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	caption_middle = 0.26
	await _standing(fight)
	_pointer = _enemy_spot()

	_start()
	for click in DRY:
		await _click(0.03, 0.09)
		if click == 4:
			_say("%d hits. zero crits" % DRY, "")
	print("Dry streak: %d" % fight._dry)
	_away()
	_say("the game felt\nsorry for me", "")
	inventory.achievements[ACHIEVEMENT] = 1
	main.banner.achievements([ACHIEVEMENT] as Array[String], inventory)
	await create_timer(2.4).timeout
	_say("", "")
	var eye := _showcase(ENV, ["serpent"], STATS, 80.0, 1, "alpine")
	eye.crit_rng.seed = WORLD_SEED
	var crits := [0]
	eye.hit_landed.connect(func(_amount: float, crit: bool, _automatic: bool) -> void:
		if crit:
			crits[0] += 1)
	await _standing(eye)
	_pointer = _enemy_spot()
	while crits[0] == 0:
		await _click(0.03, 0.12)
	_away()
	await create_timer(0.8).timeout
	_say("serpent's eye. missing\nis my plan now", "")
	await create_timer(2.8).timeout
	await _end_card(whole)
	await _end()


## A seed whose first `DRY` draws all miss the crit chance.
func _dry_seed() -> int:
	for candidate in SEEDS:
		var rng := RandomNumberGenerator.new()
		rng.seed = candidate
		var dry := 0
		while dry < DRY and rng.randf() * 100.0 >= STATS["crit_chance"]:
			dry += 1
		if dry == DRY:
			return candidate
	push_error("No seed misses %d times" % DRY)
	return 0
