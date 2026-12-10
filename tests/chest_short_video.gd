extends "res://tests/short.gd"
## Short: never trust a chest (`shorts-scenarios.md` #1, its cards in the kobold's voice of `shorts-guidelines.md`).
## The map close on a chest, the cursor picking it; a hard cut to the fight a chest is, the mimic alone (the
## reveal, told nothing), clicked down; the coin toss a chest makes (`Encounter.MIMIC_UNIQUE`) coming up a
## unique, its beam and the collection log's banner, the payoff card naming it. The
## toss and the unique are the game's own rolls, on seeds picked up front (`_toss_seed`, `_unique_seed`).

## How many clicks the mimic takes: a few seconds of frantic clicking.
const CLICKS := 32
## The uniques the Short would rather show, best first, by name; any other the seeds give if none of these.
const WANTED := ["Gambler's Die", "Berserker's Band", "Metronome", "Glass Edge", "Last Gasp", "Snowball"]
const SEEDS := 200000
const CLOSE := 3.0


func _run() -> void:
	var inventory: Inventory = await _open_main("chest")
	inventory.first_sword_taken = true
	inventory.first_orb_taken = true
	inventory.kills = 5000
	# Deep enough that the mimic's experience raises no "Level up" over the captions.
	inventory.level = 60
	main._sync_character()
	# The scratch save stands two walls deep: its achievements raised quietly, or one lands on the payoff.
	_earn_quietly()
	var view: MapBuilder = main.view
	var chest := view.nearest_chest()
	if chest == HexMap.NO_CELL:
		push_error("No chest on the scratch map")
		await _end()
		return
	var env := view.env_at(chest)
	# Charted up to the stop before it, the hero put down there, so the tile panel offers Chart on the chest.
	var reach := view.dark_reach
	view.dark_reach = func() -> int: return 99
	var way := view.dark_path(chest)
	if way.size() > 2:
		# Stood there first, as `jump_to` stands a scour's: `chart` then arrives in place, with no walk.
		main.map.player.set_cell(way[-2])
		view.player_cell = way[-2]
		view.chart(way[-2], 1)
	view.dark_reach = reach
	print("Charted %d stops toward the chest; Chart offered: %s" % [way.size() - 2, view.can_chart(chest)])
	# The chest and the paths round it seen, so it stands in the open and not in the fog.
	for cell in view.lattice.paths:
		if Chart.gap(chest, cell) <= 3 and not view.seen(cell):
			view._show(cell, MapBuilder.State.UNCHARTED)
	view._redraw()
	main.tile_panel.panel.hide()
	main._show_corner(false)
	main._hero_pointer.process_mode = Node.PROCESS_MODE_DISABLED
	main._hero_pointer.hide()
	var camera: Camera2D = main.camera
	var spot: Vector2 = main.map.chests.get_global_transform() * main.map.cell_position(chest)
	camera.position = spot
	camera.zoom = Vector2.ONE * CLOSE
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	await create_timer(0.5).timeout
	var on_screen: Vector2 = (main.get_viewport().canvas_transform * spot).round()
	_pointer = on_screen + Vector2(60, 90)
	# In the sky over the fighters' heads, and over the chest on the map: the default stands on the mimic.
	caption_middle = 0.26

	_start()
	_say("a chest!!\nunguarded!!", "")
	await _glide(on_screen, 0.8)
	await create_timer(0.5).timeout
	await _click(0.06, 0.05)
	# The tile panel's Chart pressed as a player would, its own answer let go: it would walk the hero there and
	# open the game's fight, not the Short's.
	var chart_button: Button = main.tile_panel.chart_button
	for wait in 30:
		if chart_button.is_visible_in_tree():
			break
		await process_frame
	if not chart_button.is_visible_in_tree():
		push_error("No Chart on the chest's tile")
	for link: Dictionary in chart_button.pressed.get_connections():
		chart_button.pressed.disconnect(link["callable"])
	await create_timer(0.3).timeout
	await _glide(chart_button.get_global_rect().get_center(), 0.45)
	await create_timer(0.15).timeout
	await _click(0.08, 0.1)
	main.tile_panel.panel.hide()
	await create_timer(0.2).timeout

	_fights_only()
	var fight := Encounter.for_tile(chest, env, "", true)
	fight.stone_drops = false
	fight.unlocked = UniqueTable.UNIQUES.keys()
	# A hand-built fight drops none until told how many kills to wait (`main._open_fight` tells it).
	fight.uniques_after = 0
	var stats := inventory.stats()
	stats.merge({"attack_speed": 0.3, "crit_chance": 15.0, "crit_damage": 150.0}, true)
	stats["damage"] = fight.health[0] / CLICKS * 1.02
	fight.arm(stats)
	fight.loot_rng.seed = _toss_seed()
	fight.unique_rng.seed = _unique_seed(fight)
	fight.crit_rng.seed = WORLD_SEED
	# The main scene's own answer to a drop, for the collection log's banner.
	fight.loot_dropped.connect(main._on_loot_dropped)
	var won := [false]
	fight.loot_dropped.connect(func(_index: int, item: Item) -> void:
		if item.rarity == ItemRarity.Rarity.UNIQUE:
			won[0] = true
			# Over the collection log's banner, which stands just under the other captions.
			_tell(0.17, "caption", "%s. mine now.\nteeth and all" % item.display_name().to_lower()))
	_fight(fight, env, "plain", 2, "golden")
	_pointer = Vector2(root.size) + Vector2(40, 40)
	_say("", "")
	await _standing(fight)
	# A huge body at `CombatScene.ENEMY_X` runs off a narrow window's right edge: drawn far enough left to
	# stand whole, its loot moved the same way, and the verdict's panel kept off the payoff.
	var width := root.size.x as float
	var shift := maxf(0.0, _right_edge(combat._enemy) + 6.0 - width)
	print("Mimic drawn %d px to the left" % shift)
	RenderingServer.frame_pre_draw.connect(func() -> void:
		if is_instance_valid(combat):
			combat._enemy.position.x = width * CombatScene.ENEMY_X - shift
			combat.hud._result.hide())
	fight.loot_dropped.connect(func(_index: int, _item: Item) -> void: combat._ground_drops.position.x -= shift)
	await process_frame
	var home := _enemy_spot()
	_pointer = home + Vector2(24, 30)
	await _glide(home, 0.2)
	var jitter := RandomNumberGenerator.new()
	jitter.seed = WORLD_SEED
	var clicks := 0
	while fight.kills() == 0:
		if clicks > CLICKS * 3:
			push_error("The mimic never fell")
			break
		_pointer = home + Vector2(jitter.randf_range(-5, 5), jitter.randf_range(-5, 5)).round()
		await _click(0.04, 0.07)
		clicks += 1
		if clicks == 12:
			_say("bonk it anyway", "")
	# Seconds of the Short, not of the unique's slowed-down game.
	await create_timer(3.0, true, false, true).timeout
	if not won[0]:
		push_error("The chest paid gear, not a unique: the seeds no longer tell the story")
	_pointer = Vector2(root.size) + Vector2(40, 40)
	await _end_card(whole)
	await _end()


## The rightmost pixel any frame of any of the actor's animations draws, in the window: `drawn_size` is its
## idle's standing box, and a mimic stands a closed chest only until it is hit.
func _right_edge(actor: CombatActor) -> float:
	var most := -INF
	for animation in actor.sprite_frames.get_animation_names():
		for i in actor.sprite_frames.get_frame_count(animation):
			var image := actor.sprite_frames.get_frame_texture(animation, i).get_image()
			var used := image.get_used_rect()
			var right := used.position.x if actor.flip_h else used.end.x
			var half := image.get_width() / 2.0
			var local := half - right if actor.flip_h else right - half
			most = maxf(most, (local + actor.offset.x) * actor.scale.x)
	return actor.global_position.x + most


## A loot seed whose first draw, the chest's toss (`Encounter._pay`), comes up the unique.
func _toss_seed() -> int:
	for candidate in SEEDS:
		var rng := RandomNumberGenerator.new()
		rng.seed = candidate
		if rng.randf() < Encounter.MIMIC_UNIQUE:
			return candidate
	return 0


## The unique seed whose certain roll off the mimic is the first of `WANTED` any seed gives.
func _unique_seed(fight: Encounter) -> int:
	var best := -1
	var best_rank := WANTED.size()
	for candidate in 5000:
		var rng := RandomNumberGenerator.new()
		rng.seed = candidate
		var found := UniqueTable.roll(Encounter.MIMIC, fight.unlocked, rng, fight._level(), 0.0, true,
				fight.item_rarity)
		if found == null:
			continue
		var rank := WANTED.find(UniqueTable.UNIQUES[found.unique]["name"])
		if rank == -1:
			rank = WANTED.size()
		if best == -1 or rank < best_rank:
			best = candidate
			best_rank = rank
			if rank == 0:
				break
	print("Chest unique seed %d (rank %d)" % [best, best_rank])
	return maxi(best, 0)
