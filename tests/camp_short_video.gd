extends "res://tests/short.gd"
## Short: the camp. It opens on what eight hours away came to (the camp screen, as the game works it out for a
## hero gone that long), then the eight hours themselves: the hero fighting on alone, nobody clicking, a cut an
## hour under a sky moving from morning to night, then back on the camp, its gold and finds.

const HOURS := 8
const ENV := "grass"
## Each hour's sky, morning to night.
const SKIES := ["morning", "morning", "noon", "noon", "alpine", "golden", "twilight", "night"]
## How long each hour's cut runs.
const HOUR_CUT := 0.9
## Where the captions stand over the camp's panel: in the sky above it, off its rows ("Resting 8h 0m" is
## the hook's proof).
const OVER_PANEL := 0.1


func _run() -> void:
	await _open_main("camp")
	main.inventory.level = 60
	main._sync_character()
	_fights_only()
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	_pointer = Vector2(root.size) + Vector2(40, 40)
	# The camp as `main._camp_while_away` makes one: the same run's rates over the hours, and what its bodies
	# dropped played out by the fight itself.
	var sample := _run_on(SKIES[0])
	var camp := Camp.make(CELL, TileNames.generate(CELL, ENV, main.map_seed), sample,
			Time.get_unix_time_from_system() - HOURS * 3600.0, float(HOURS))
	var earned := Camp.earned(camp, Time.get_unix_time_from_system())
	sample.loot_rng.seed = WORLD_SEED
	sample.orb_rng.seed = WORLD_SEED
	var found := Camp.finds(sample, int(earned[Camp.KILLS]))
	print("Camp: %s gold, %d kills, %d finds" % [BigNumber.format(earned[Camp.GOLD]), earned[Camp.KILLS],
			found[Camp.ITEMS].size()])
	var screen := _camp_screen(camp, earned, found)

	_start()
	_tell(OVER_PANEL, "caption", "I LEFT IT FOR\n%d HOURS." % HOURS)
	await create_timer(1.8).timeout
	screen.queue_free()
	for hour in HOURS:
		var fight := _run_on(SKIES[hour])
		_fight(fight, ENV, "plain", 2, SKIES[hour])
		# Cut in on the fighting, past the body's walk-in.
		while fight.phase != Encounter.Phase.WAITING:
			fight.advance(0.05)
		_say("HOUR %d" % (hour + 1), "NOBODY CLICKING" if hour < 2 else "")
		await create_timer(HOUR_CUT).timeout
	screen = _camp_screen(camp, earned, found)
	combat.hide()
	_tell(OVER_PANEL, "caption", "%d HOURS LATER:" % HOURS, "+%s GOLD" % BigNumber.format(earned[Camp.GOLD]))
	await create_timer(2.2).timeout
	await _end_card(whole)
	await _end()


## The camp's run under `sky`: armed to fell a body a swing, swinging on its own, bodies walking in fast.
func _run_on(sky: String) -> Encounter:
	var fight := Encounter.farm(CELL, ENV)
	fight.roster_rng.seed = WORLD_SEED + SKIES.find(sky)
	fight.arm({"damage": fight.hp * 3.0, "attack_speed": 2.5, "spawn_speed": 60.0})
	return fight


func _camp_screen(camp: Dictionary, earned: Dictionary, found: Dictionary) -> CampScene:
	var screen := CampScene.new()
	main.add_child(screen)
	screen.begin(camp, earned, ENV, "plain", main.ui_scale, found[Camp.ITEMS], found[Camp.ORBS], 0)
	return screen
