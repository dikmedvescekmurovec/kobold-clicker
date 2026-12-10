extends "res://tests/short.gd"
## Short: eight hours, nobody clicking (`shorts-scenarios.md` #32). The eight hours: the hero fighting on alone, a
## cut an hour under a sky moving from morning to night, then the camp screen as the game works it out for a hero
## gone that long, its gold and finds, and the level its experience brings the hero to.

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
	_earn_quietly()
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
	var level: int = PlayerLevel.add(main.inventory.level, main.inventory.xp, int(earned[Camp.XP]))["level"]
	caption_middle = 0.26

	_start()
	for hour in HOURS:
		var fight := _run_on(SKIES[hour])
		_fight(fight, ENV, "plain", 2, SKIES[hour])
		# Cut in on the fighting, past the body's walk-in.
		while fight.phase != Encounter.Phase.WAITING:
			fight.advance(0.05)
		if hour == 0:
			_say("game closed.\nkobold still working", "")
		elif hour == 3:
			_say("good kobold.\ndon't wait up", "")
		elif hour == 6:
			_say("", "")
		await create_timer(HOUR_CUT).timeout
	_camp_screen(camp, earned, found)
	combat.hide()
	_tell(OVER_PANEL, "caption", "%d hours: %s gold, level %d.\ni was asleep" % [HOURS,
			BigNumber.format(earned[Camp.GOLD]), level])
	await create_timer(2.8).timeout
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
