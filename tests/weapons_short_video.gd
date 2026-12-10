extends "res://tests/short.gd"
## Short: pick your weapon (`shorts-scenarios.md` #100). The four weapon kinds, each a common of its first tier at
## the same item level, put on the kobold in turn (`Inventory.stats` reads them, nothing else worn), each swinging
## alone at the same body of the same health; each kill timed. The payoff names the fastest and its time.

const ENV := "forest"
const WEAPONS := {"sword": "Wooden Sword", "dagger": "Bone Knife", "mace": "Wooden Club",
		"greatsword": "Wooden Greatsword"}
const SAID := ["four weapons. i want\nall of them", "crits.", "crits. bleed.", "crits. bleed. big hits.\nand... nice"]
const LEVEL := 5
## Seconds the sword alone would take, which sets the body's health.
const SWORD_SECONDS := 3.5
const FAST := 1.5


func _run() -> void:
	var inventory: Inventory = await _open_main("weapons")
	_earn_quietly()
	_no_banners()
	_fights_only()
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	_away()
	caption_middle = 0.26
	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED
	var body: String = _commons(ENV, 1)[0]
	var health := 0.0
	var times := {}
	for kind: String in WEAPONS:
		inventory.equipment.equip(Equipment.Socket.WEAPON, Item.rolled(WEAPONS[kind], ItemRarity.Rarity.COMMON, rng,
				LEVEL))
		var fight := _lineup(Encounter.for_tile(CELL, ENV), [body, body])
		var stats := inventory.stats()
		stats["spawn_speed"] = 100.0
		if health == 0.0:
			var probe := Encounter.new()
			probe.arm(stats)
			health = probe.average_blow(true) * probe.attack_speed * SWORD_SECONDS
		fight = _showcase(ENV, [], stats, 0.0, 2, "morning", fight)
		fight.crit_rng.seed = WORLD_SEED
		for i in fight.health.size():
			fight.health[i] = health
		fight.hp = health
		await _standing(fight)
		if times.is_empty():
			_start()
		_say(SAID[times.size()], "")
		_play_at(FAST)
		var began := fight.time_left
		while fight.kills() == 0:
			await process_frame
		_play_at(1.0)
		_full_speed()
		times[kind] = began - fight.time_left
		print("%s: %.2f s" % [kind, times[kind]])
		await create_timer(0.4).timeout
	var best: String = times.keys()[0]
	for kind: String in times:
		if times[kind] < times[best]:
			best = kind
	_say("fastest: %s, %.1fs.\nsorry, others" % [best, times[best]], "")
	await create_timer(2.8).timeout
	await _end_card(whole)
	await _end()
