extends "res://tests/harness.gd"
## Headless checks for environment and town generation. Run from the project folder:
##   python tests/run_all.py generation

const ENV_SEEDS := 200
## Never MapSave.SAVE_PATH: these tests write and delete, and that is the player's own map.
const TEST_MAP_PATH := "user://test_generation_map.json"
const SCRATCH_INVENTORY := "user://test_generation_inventory.json"
## A window for the generator tests of their own, 20x11 around cell (0, 0): 220 cells.
const GEN_RECT := Rect2i(-10, -5, 20, 11)
## What two seeds generate, each part as the SHA-256 of a canonical spelling of it (`_test_golden_seeds`):
## cells row by row and spots sorted, so a digest is of what was made and never of the order a dictionary
## was filled in. SHA-256 rather than `hash()`, whose value is the engine's own business. Measured on
## the generators as they stood on 2026-10-10. Every existing save holds land these made and derives the
## rest from the same seeds, so a digest that moves is a world that moved under its player: put the
## generator back, never the digest.
const GOLDEN := {
	7: {
		"envs": "59442978a442c4a808bf322a68a925ce0496e1910c9425f4f0e6491e1ada2ec0",
		"towns": "8647058ba4d753d6b722d79553527c93975a1d494987ddec36255a0565ae836d",
		"map": "2e77f11ebdad2570833e4cc024051ba89bab8668f8b3d34e5952d4c04f13f6d9",
	},
	12345: {
		"envs": "ae60f16cb763e25db1f1bdd785d3b7b392b26375b7bb49d63b0810883ff71d2b",
		"towns": "73cf51a8034e4a6919f9494f795dfba323b1a9916e290daebc84f3c12d5188a0",
		"map": "a5d776f418d1738a7cecdaed9eb31f707907f9e7dc56827c74af8ce6c2b90a30",
	},
}
## Where the golden maps are built: the main scene's own `map_origin`.
const GOLDEN_ORIGIN := Vector2i(128, 128)


func _run() -> void:
	_check(_test_golden_seeds() == true, "golden seed tests ran to the end")
	_check(_test_engine_primitives() == true, "engine primitive tests ran to the end")
	_check(_test_orders_and_edges() == true, "order and band edge tests ran to the end")
	_check(_test_who_names_whom() == true, "naming rule tests ran to the end")
	_check(_test_hex_grid() == true, "hex grid tests ran to the end")
	_check(_test_environments() == true, "environment tests ran to the end")
	_check(_test_environment_growth() == true, "environment growth tests ran to the end")
	_check(_test_region_weights() == true, "region weight tests ran to the end")
	_check(_test_towns() == true, "town tests ran to the end")
	_check(_test_roads() == true, "road tests ran to the end")
	_check(_test_map_builder() == true, "map builder tests ran to the end")
	_check(_test_lairs() == true, "lair tests ran to the end")
	_check(_test_sight() == true, "sight tests ran to the end")
	_check(_test_dark_reach() == true, "dark reach tests ran to the end")
	_check(_test_distant_charting() == true, "distant charting tests ran to the end")
	_check(_test_ring_towns() == true, "ring town tests ran to the end")
	_check(_test_tile_levels() == true, "tile level tests ran to the end")
	_check(_test_map_saving() == true, "map save tests ran to the end")
	_check(_test_old_saves() == true, "old save tests ran to the end")
	_check(_test_the_cave() == true, "cave tests ran to the end")
	_check(_test_what_a_fall_draws() == true, "wall fall drawing tests ran to the end")
	_check(await _test_the_map_comes_back() == true, "map reload tests ran to the end")
	_report("generation")


## Seeds generate what they always generated: the environments of a window, the town world, and the map
## `MapBuilder.create` makes of both -- its tiles, its roads and the links they were routed for, its chests
## and its start town. Through `create` only: land grown after a reload is generated from another call
## and legitimately differs.
func _test_golden_seeds() -> bool:
	var map: HexMap = load("res://Scenes/Map/hex_map.tscn").instantiate()
	root.add_child(map)
	for seed_value: int in GOLDEN:
		var view := MapBuilder.create(map, TownWorld.generate(seed_value, GOLDEN_ORIGIN), GOLDEN_ORIGIN, seed_value)
		var got := {
			"envs": _spell_cells(EnvironmentGenerator.generate(GEN_RECT, seed_value), GEN_RECT),
			"towns": _spell_towns(TownWorld.generate(seed_value).to_dict()),
			"map": _spell_map(view),
		}
		for part: String in got:
			var digest: String = got[part].sha256_text()
			_check(digest == GOLDEN[seed_value][part],
					"seed %d generates the %s it always did (%s)" % [seed_value, part, digest])
	map.queue_free()
	return true


## One name a cell, row by row over `rect`, and "." where there is none.
func _spell_cells(cells: Dictionary, rect: Rect2i) -> String:
	var rows := PackedStringArray()
	for y in range(rect.position.y, rect.end.y):
		var row := PackedStringArray()
		for x in range(rect.position.x, rect.end.x):
			row.append(str(cells.get(Vector2i(x, y), ".")))
		rows.append(",".join(row))
	return "\n".join(rows)


## A town world as `TownWorld.to_dict` writes it, its towns and its links sorted and the tiers by name.
func _spell_towns(world: Dictionary) -> String:
	var spots := PackedStringArray()
	for i in range(0, world["spots"].size(), 3):
		spots.append("%d,%d=%s" % [world["spots"][i], world["spots"][i + 1], world["tiers"][world["spots"][i + 2]]])
	spots.sort()
	var links := PackedStringArray()
	for i in range(0, world["links"].size(), 4):
		links.append("%d,%d-%d,%d" % [world["links"][i], world["links"][i + 1], world["links"][i + 2],
				world["links"][i + 3]])
	links.sort()
	return "%dx%d|%d|%s|%s" % [world["size"][0], world["size"][1], world["seed"], ";".join(spots), ";".join(links)]


## A freshly created map: its window, every cell's tile, the roads by spot, the links routed (the keys the
## save writes), the cells that hold a chest and the start town.
func _spell_map(view: MapBuilder) -> String:
	var roads := PackedStringArray()
	for spot: Vector2i in view._roads:
		roads.append("%d,%d=%d" % [spot.x, spot.y, view._roads[spot]])
	roads.sort()
	var links := PackedStringArray(view._routed_links.keys())
	links.sort()
	var chests := PackedStringArray()
	for y in range(view.rect.position.y, view.rect.end.y):
		for x in range(view.rect.position.x, view.rect.end.x):
			if view.has_chest(Vector2i(x, y)):
				chests.append("%d,%d" % [x, y])
	return "\n".join(["%d,%d,%d,%d" % [view.rect.position.x, view.rect.position.y, view.rect.size.x, view.rect.size.y],
			_spell_cells(view._tiles, view.rect), ";".join(roads), ";".join(links), ";".join(chests),
			"%d,%d" % [view.start_town.x, view.start_town.y]])


## What a saved world leans on the engine for, measured on Godot 4.7.2. `hash([...])` seeds every fact that
## is derived and never saved -- a tile's variant and accent, the chests, the tile modifiers, a village's
## vendor --, every roll off those seeds is `RandomNumberGenerator`'s, and `RoadNetwork` saves keys spelt
## by `%s` of a `Vector2i`. A Godot that changed any of them would move all of that under every existing
## save without a word, and this is where it says so.
func _test_engine_primitives() -> bool:
	_check(hash([1, "chest", Vector2i(3, 4)]) == 3453935355, "hash() of a number, a word and a cell is what it was (%d)"
			% hash([1, "chest", Vector2i(3, 4)]))
	_check(hash([1, Rect2i(0, 0, 2, 2)]) == 2537321002,
			"and of a number and a window (%d)" % hash([1, Rect2i(0, 0, 2, 2)]))
	_check("%s%s" % [Vector2i(1, -2), Vector2i(30, 4)] == "(1, -2)(30, 4)",
			"two spots are spelt as a routed link's key spells them (%s)" % ("%s%s" % [Vector2i(1, -2), Vector2i(30, 4)]))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var rolls := [rng.randi(), rng.randi_range(0, 99), int(rng.randf() * 1000000.0)]
	_check(rolls == [1811587497, 68, 276594], "a seeded stream rolls what it rolled (%s)" % [rolls])
	return true


## Two things written only in prose. `FortuneTeller.scour_cells` hands its cells out row by row, and the
## start town (`MapBuilder.start_town_cells`) and the cave (`place_cave`) are picked off that list by
## index, so its order is theirs. And the walls stand on level-band edges, which is what makes the land
## past a wall a level above the land inside it.
func _test_orders_and_edges() -> bool:
	var cells := FortuneTeller.scour_cells(Vector2i(3, 5), 1)
	_check(cells == ([Vector2i(3, 4), Vector2i(4, 4), Vector2i(2, 5), Vector2i(3, 5), Vector2i(4, 5), Vector2i(3, 6),
			Vector2i(4, 6)] as Array[Vector2i]), "a scour's cells come row by row, each row from the west (%s)" % [cells])
	_check((MapBuilder.START_LAND_RADIUS + 1) % MapBuilder.LEVEL_TILES == 0
			and MapBuilder.WALL_STEP % MapBuilder.LEVEL_TILES == 0, "every wall stands on the first ring of a level")
	return true


## Who may not name whom, as the folders' notes rule it (`Scenes/Map/CLAUDE.md`, `Scenes/Town/CLAUDE.md`):
## each is a class cycle Godot's checker bites on, or a file kept ignorant of the map on purpose. Read
## off the sources themselves with the comments cut away, which may say a name the code may not. (A
## `#` inside a string cuts its line short too, which can only hide a name, never invent one.)
func _test_who_names_whom() -> bool:
	const NEVER := {
		"res://Scenes/Map/town_world.gd": ["MapBuilder", "MapSave"],
		"res://Scenes/Map/map_save.gd": ["MapBuilder"],
		"res://Scenes/Map/tile_names.gd": ["MapBuilder", "TownWorld"],
		"res://Scenes/Town/town_state.gd": ["Inventory"],
		"res://Scenes/Town/blacksmith.gd": ["MapBuilder"],
		"res://Scenes/Items/inventory.gd": ["FortuneTeller"],
	}
	for path: String in NEVER:
		var code := PackedStringArray()
		for line in FileAccess.get_file_as_string(path).split("\n"):
			code.append(line.get_slice("#", 0))
		_check(code.size() > 1, "%s is there to be read" % path)
		for name: String in NEVER[path]:
			_check(RegEx.create_from_string("\\b%s\\b" % name).search("\n".join(code)) == null,
					"%s never names %s" % [path.get_file(), name])
	return true


## A tile's level, in even bands of `LEVEL_TILES` rings. It is what the panel shows and the ceiling on
## what can drop on a tile.
func _test_tile_levels() -> bool:
	_check(MapBuilder.level_of(MapBuilder.CENTER) == 1, "the middle of the map is level 1")

	# Band n starts exactly at `first_step(n)` and is exactly LEVEL_TILES wide. This is the whole curve:
	# if it holds out to level 10 it holds everywhere, because the formula has no other moving part.
	for n in range(1, 11):
		var starts := MapBuilder.first_step(n)
		for steps in range(starts, starts + MapBuilder.LEVEL_TILES):
			_check(MapBuilder.level_of(Vector2i(steps, 0)) == n,
					"%d steps out is level %d, not %d" % [steps, n, MapBuilder.level_of(Vector2i(steps, 0))])
		_check(MapBuilder.level_of(Vector2i(starts - 1, 0)) == n - 1 if n > 1 else true,
				"the tile before band %d belongs to the one under it" % n)

	# The same answer in every direction, because it is a function of hex distance and nothing else.
	for edge: HexGrid.Edge in HexGrid.EDGES:
		var cell := MapBuilder.CENTER
		for steps in range(1, 30):
			cell = HexGrid.neighbor(cell, edge)
			_check(MapBuilder.level_of(cell) == MapBuilder.level_of(Vector2i(steps, 0)),
					"%s is level %d going edge %d, not %d" % [cell, MapBuilder.level_of(cell), edge,
							MapBuilder.level_of(Vector2i(steps, 0))])

	# Never falls as the walk gets longer, and never jumps: one step can cost at most one level, which
	# is what lets the number on the panel mean anything as the player moves.
	for steps in range(1, 60):
		var here := MapBuilder.level_of(Vector2i(steps, 0))
		var back := MapBuilder.level_of(Vector2i(steps - 1, 0))
		_check(here == back or here == back + 1, "step %d went from level %d to %d" % [steps, back, here])
	for cell: Vector2i in [Vector2i(4, 4), Vector2i(7, 0), Vector2i(-3, 6)]:
		for next in HexGrid.neighbors(cell):
			_check(absi(MapBuilder.level_of(cell) - MapBuilder.level_of(next)) <= 1,
					"%s and its neighbour %s are more than one level apart" % [cell, next])
	return true


func _test_hex_grid() -> bool:
	for cell: Vector2i in [Vector2i(4, 4), Vector2i(4, 5)]:
		for next in HexGrid.neighbors(cell):
			_check(HexGrid.distance(cell, next) == 1, "neighbor %s of %s is 1 step away" % [next, cell])
	_check(HexGrid.distance(Vector2i(0, 0), Vector2i(3, 0)) == 3, "distance along a row")
	_check(HexGrid.distance(Vector2i(0, 0), Vector2i(1, 2)) == 2, "distance two steps SE")
	_check(HexGrid.distance(Vector2i(0, 0), Vector2i(-1, 2)) == 2, "distance two steps SW")
	_check(HexGrid.distance(Vector2i(0, 0), Vector2i(0, 4)) == 4, "distance zigzag down")
	return true


func _test_environments() -> bool:
	var cells := GEN_RECT
	var forbidden := 0
	var small_regions := 0
	var pairs := 0
	var same_pairs := 0
	var total_envs := 0
	var total_regions := 0
	var shares := {}
	var start := Time.get_ticks_msec()
	for seed_value in range(1, ENV_SEEDS + 1):
		var envs := EnvironmentGenerator.generate(cells, seed_value)
		_check(envs.size() == cells.size.x * cells.size.y, "seed %d fills the map" % seed_value)
		for cell in envs:
			for next in HexGrid.neighbors(cell):
				if envs.has(next):
					pairs += 1
					if envs[next] == envs[cell]:
						same_pairs += 1
					elif not EnvironmentGenerator.can_border(envs[cell], envs[next]):
						forbidden += 1
		var regions := EnvironmentGenerator.find_regions(envs)
		small_regions += regions.filter(
				func(region: Array) -> bool: return region.size() < EnvironmentGenerator.MIN_REGION_SIZE).size()
		total_regions += regions.size()
		var distinct := {}
		for env in envs.values():
			distinct[env] = true
			shares[env] = shares.get(env, 0) + 1
		total_envs += distinct.size()

	print(("Environments over %d maps: %.1f ms/map, %.2f environments and %.2f regions per map, "
			+ "%.1f%% same-env neighbors, %d small regions") % [
		ENV_SEEDS, float(Time.get_ticks_msec() - start) / ENV_SEEDS, float(total_envs) / ENV_SEEDS,
		float(total_regions) / ENV_SEEDS, 100.0 * same_pairs / pairs, small_regions])
	_check(forbidden == 0, "no forbidden neighbors (found %d)" % forbidden)
	# Every environment covers about its even share of the land, whichever borders the table allows it.
	var cells_total := cells.get_area() * ENV_SEEDS
	var even := 1.0 / EnvironmentGenerator.allowed().size()
	for env: String in EnvironmentGenerator.allowed():
		var share := float(shares.get(env, 0)) / cells_total
		print("  %s %.1f%%" % [env, 100.0 * share])
		_check(absf(share - even) < 0.03, "%s covers about its even share of the land (%.1f%% of %.1f%%)"
				% [env, 100.0 * share, 100.0 * even])
	# Cleanup can't merge a small region wedged between environments that may not touch each other (e.g. grass
	# between desert and ice), so allow it on at most 1% of maps.
	_check(small_regions <= ENV_SEEDS / 100,
			"at most 1%% of maps keep a region under MIN_REGION_SIZE (found %d)" % small_regions)
	# About 82% under the old adjacency table; allowing every border but desert-ice made regions smaller (77%).
	_check(float(same_pairs) / pairs > 0.75, "neighbors mostly share an environment")
	_check(EnvironmentGenerator.generate(cells, 7) == EnvironmentGenerator.generate(cells, 7),
			"same seed gives the same map")
	_check(EnvironmentGenerator.generate(cells, 7) != EnvironmentGenerator.generate(cells, 8),
			"different seeds give different maps")
	return true


## Land can be added to a generated map, over and over, without the old land changing.
func _test_environment_growth() -> bool:
	var kept := 0
	var illegal := 0
	var missing := 0
	var elapsed := 0
	var seeds := 0
	for env_seed in range(1, 21):
		var envs := EnvironmentGenerator.generate(GEN_RECT, env_seed)
		var before := envs.duplicate()
		var rect := GEN_RECT
		# Two steps east, then one north: the sides grow one after another, as the player wanders.
		for growth: Rect2i in [rect.grow_individual(0, 0, 10, 0), rect.grow_individual(0, 0, 20, 0),
				rect.grow_individual(0, 5, 20, 0)]:
			var start := Time.get_ticks_msec()
			EnvironmentGenerator.extend(envs, growth, hash([env_seed, growth]))
			elapsed += Time.get_ticks_msec() - start
			rect = growth
		seeds += 1

		for cell: Vector2i in before:
			if envs[cell] == before[cell]:
				kept += 1
		for y in range(rect.position.y, rect.end.y):
			for x in range(rect.position.x, rect.end.x):
				var cell := Vector2i(x, y)
				if not envs.has(cell):
					missing += 1
					continue
				for next in HexGrid.neighbors(cell):
					if envs.has(next) and not EnvironmentGenerator.can_border(envs[cell], envs[next]):
						illegal += 1
		# The same growth, from the same map, has to come out the same.
		var again := before.duplicate()
		EnvironmentGenerator.extend(again, GEN_RECT.grow_individual(0, 0, 10, 0),
				hash([env_seed, GEN_RECT.grow_individual(0, 0, 10, 0)]))
		var repeats := true
		for cell: Vector2i in again:
			if envs[cell] != again[cell]:
				repeats = false
		_check(repeats, "seed %d grows the same way twice" % env_seed)

	print("Environment growth over %d maps: 220 -> %d cells, %d ms total" % [
			seeds, (GEN_RECT.grow_individual(0, 5, 20, 0)).get_area(), elapsed])
	_check(kept == 220 * seeds,
			"growing the map never changes the land already there (%d of %d kept)" % [kept, 220 * seeds])
	_check(missing == 0, "every cell of the grown map has an environment (%d missing)" % missing)
	_check(illegal == 0, "every neighbor pair is one the sprites allow (%d bad)" % illegal)
	return true


func _test_region_weights() -> bool:
	# Cell (10, 5) touches a 50-tile desert on its W edge and a 3-tile mountain region on its E edge.
	var cell := Vector2i(10, 5)
	var layout: Dictionary[Vector2i, String] = {}
	for y in range(3, 8):
		for x in 10:
			layout[Vector2i(x, y)] = "desert"
	for x in range(11, 14):
		layout[Vector2i(x, 5)] = "mountains"
	var weights := _weights_for(cell, layout)
	_check(weights.get("mountains", 0.0) > weights.get("desert", 0.0), "the smaller neighboring region gets more weight")
	_check(weights.get("desert", 0.0) > weights.get("grass", 0.0), "neighboring environments beat new ones")
	_check(not weights.has("ice"), "ice, which can't border desert, is excluded")

	# Touching desert and ice leaves only environments allowed next to both.
	var mixed: Dictionary[Vector2i, String] = {HexGrid.neighbor(cell, HexGrid.Edge.W): "desert",
			HexGrid.neighbor(cell, HexGrid.Edge.E): "ice"}
	var mixed_options := _weights_for(cell, mixed).keys()
	mixed_options.sort()
	_check(mixed_options == ["dirt", "forest", "grass", "mountains"],
			"desert + ice neighbors allow everything but those two (got %s)" % [mixed_options])

	# The environment the new land has least of is pulled up, the one it has most of held back.
	var counts: Dictionary[String, int] = {}
	for env: String in EnvironmentGenerator.allowed():
		counts[env] = 100
	counts["dirt"] = 10
	counts["grass"] = 300
	var nothing: Dictionary[Vector2i, String] = {}
	var open := EnvironmentGenerator.choice_weights(cell, nothing, EnvironmentGenerator.Regions.new(), counts)
	_check(open["dirt"] > open["forest"] and open["forest"] > open["grass"],
			"an even share is what the weights pull towards (got %s)" % [open])
	return true


func _test_towns() -> bool:
	var start := Time.get_ticks_msec()
	var world := TownWorld.generate(WORLD_SEED)
	var elapsed := Time.get_ticks_msec() - start
	var spots := world.size.x * world.size.y
	var counts := [0, 0, 0]
	var links := [0, 0, 0]
	var touching := 0
	var asymmetric := 0
	var too_far := 0
	for spot in world.towns():
		var tier := world.tier_at(spot)
		counts[tier] += 1
		links[tier] += world.connections(spot).size()
		touching += HexGrid.neighbors(spot).filter(world.has_town).size()
		for other in world.connections(spot):
			if not world.are_connected(other, spot):
				asymmetric += 1
			if HexGrid.distance(spot, other) > TownWorld.MAX_LINK_DISTANCE:
				too_far += 1

	var average_links := [0.0, 0.0, 0.0]
	for tier in 3:
		average_links[tier] = float(links[tier]) / maxi(counts[tier], 1)
		var rate := float(counts[tier]) / spots
		var chance: float = TownWorld.TIER_CHANCES[tier]
		_check(rate > chance * 0.7 and rate < chance * 1.1,
				"%s town rate %.4f is close to %.4f" % [TownWorld.TIER_NAMES[tier], rate, chance])
	print("Towns in %d spots: %d small, %d medium, %d fortress in %d ms; average links %.2f / %.2f / %.2f" % [
		spots, counts[0], counts[1], counts[2], elapsed, average_links[0], average_links[1], average_links[2]])
	_check(touching == 0, "no towns on neighboring spots (found %d)" % touching)
	_check(asymmetric == 0, "connections go both ways")
	_check(too_far == 0, "no connection longer than MAX_LINK_DISTANCE")
	_check(average_links[TownWorld.Tier.FORTRESS] > average_links[TownWorld.Tier.MEDIUM]
			and average_links[TownWorld.Tier.MEDIUM] > average_links[TownWorld.Tier.SMALL],
			"fortresses have the most links, small towns the fewest")
	_check(TownWorld.generate(WORLD_SEED).towns() == world.towns(), "same seed gives the same towns")

	# Laid out ring by ring round the origin. TownWorld may not name MapBuilder, so its twins are held here.
	_check(TownWorld.RING == MapBuilder.WALL_STEP and TownWorld.FIRST_RING == MapBuilder.START_LAND_RADIUS
			and TownWorld.KEEP_OUT == MapBuilder.START_TOWN_DISTANCE, "TownWorld's ring and keep-out are MapBuilder's")
	var origin := TownWorld.SIZE / 2
	var ring_spots := {}
	var ring_towns := {}
	var ring_fortresses := {}
	for y in world.size.y:
		for x in world.size.x:
			var ring := TownWorld.ring_of(HexGrid.distance(origin, Vector2i(x, y)))
			if ring != -1:
				ring_spots[ring] = ring_spots.get(ring, 0) + 1
	var too_near := 0
	for spot in world.towns():
		var ring := TownWorld.ring_of(HexGrid.distance(origin, spot))
		if ring == -1:
			too_near += 1
			continue
		ring_towns[ring] = ring_towns.get(ring, 0) + 1
		if world.tier_at(spot) == TownWorld.Tier.FORTRESS:
			ring_fortresses[ring] = ring_fortresses.get(ring, 0) + 1
	_check(too_near == 0, "no town within %d of the origin (%d)" % [TownWorld.KEEP_OUT, too_near])
	var density := 0.0
	for tier: int in TownWorld.TIER_CHANCES:
		density += TownWorld.TIER_CHANCES[tier]
	var thin_rings := []
	var fortress_less := []
	for ring: int in ring_spots:
		var share := float(ring_towns.get(ring, 0)) / int(ring_spots[ring])
		# A sliver of a ring in the world's corner holds its one fortress and little else.
		if int(ring_spots[ring]) >= 200 and (share < density * 0.8 or share > density * 1.3):
			thin_rings.append([ring, ring_towns.get(ring, 0), ring_spots[ring]])
		if ring_fortresses.get(ring, 0) < 1:
			fortress_less.append(ring)
	_check(thin_rings.is_empty(), "every ring holds its share of towns (off: %s)" % [thin_rings])
	_check(fortress_less.is_empty(), "every ring has a fortress (none in %s)" % [fortress_less])
	_check(ring_fortresses.get(0, 0) >= 1 and ring_spots.size() > 10, "the first ring has one, and there are many rings")

	# The guaranteed starting town, on the ring MapBuilder asks about.
	var candidates: Array[Vector2i] = []
	for cell in MapBuilder.start_town_cells():
		candidates.append(Vector2i(40, 40) + cell)
	var before := world.towns().size()
	var chosen := world.ensure_small_town(candidates)
	_check(chosen in candidates and world.tier_at(chosen) == TownWorld.Tier.SMALL,
			"ensure_small_town leaves a small town on a candidate spot")
	_check(world.towns().size() <= before + 1, "ensure_small_town adds at most one town")
	_check(HexGrid.neighbors(chosen).filter(world.has_town).is_empty(), "the guaranteed town doesn't touch another town")
	_check(not world.connections(chosen).is_empty(), "the guaranteed town is connected")
	for other in world.connections(chosen):
		_check(world.are_connected(other, chosen), "the guaranteed town's links go both ways")
	_check(world.ensure_small_town(candidates) == chosen, "asking again keeps the same town")
	_check(TownWorld.generate(WORLD_SEED).ensure_small_town(candidates) == chosen, "same seed picks the same spot")

	# Clearing the area around a starting point.
	var scratch := TownWorld.generate(WORLD_SEED)
	var center: Vector2i = scratch.towns()[0]
	var removed := scratch.clear_towns_near(center, MapBuilder.START_TOWN_DISTANCE)
	_check(removed > 0, "clearing removes the towns around the center")
	_check(scratch.towns().filter(func(spot: Vector2i) -> bool:
			return HexGrid.distance(spot, center) < MapBuilder.START_TOWN_DISTANCE).is_empty(),
			"no town is left within %d steps" % MapBuilder.START_TOWN_DISTANCE)
	var dangling := 0
	for spot in scratch.towns():
		for other in scratch.connections(spot):
			if not scratch.has_town(other) or not scratch.are_connected(other, spot):
				dangling += 1
	_check(dangling == 0, "no link points at a removed town (%d)" % dangling)
	return true


func _test_map_builder() -> bool:
	var map: HexMap = load("res://Scenes/Map/hex_map.tscn").instantiate()
	root.add_child(map)
	var tileset := map.tileset
	var world := TownWorld.generate(WORLD_SEED)
	# Put a town inside the window; the origin row is rounded down to even. The town has to sit far enough from
	# the world's edges that the whole window, including the starting-town ring, stays inside the world.
	var town: Vector2i = world.towns().filter(func(spot: Vector2i) -> bool:
			return spot.x > 20 and spot.y > 20 and spot.x < 230 and spot.y < 230)[0]
	var origin := Vector2i(town.x, town.y & ~1)
	var env_seed := 99
	var start := Time.get_ticks_msec()
	var view := MapBuilder.create(map, world, origin, env_seed)
	var start_town := view.start_town
	var build_ms := Time.get_ticks_msec() - start

	_check(_test_chests(map, view) == true, "chest tests ran to the end")
	_check(_test_start_state(map, view) == true, "starting state tests ran to the end")
	_check(_test_charting(map, view) == true, "charting tests ran to the end")
	_check(_test_tile_names(view, world) == true, "tile name tests ran to the end")
	_check(_test_blends_stay(map, view) == true, "blend stability tests ran to the end")
	_check(_test_drawn_window(map, view, world, origin, env_seed, start_town, build_ms) == true,
			"drawn window tests ran to the end")
	_check(_test_start_town(map, world, origin, start_town, view.rect) == true, "first town tests ran to the end")
	_check(_test_area_variants(view, world) == true, "backdrop variant tests ran to the end")
	_check(_test_wall(map, view) == true, "ice wall tests ran to the end")
	_check(view.nearest_chest() == HexMap.NO_CELL, "a map charted end to end has no chest left")

	map.queue_free()
	return true


## Lairs sit on open land away from the start, each holding its land's boss and led in to by a trail of
## footprints a step further out at every tile; boss and prints are drawn once seen, and go as it is won.
func _test_lairs() -> bool:
	var map: HexMap = load("res://Scenes/Map/hex_map.tscn").instantiate()
	root.add_child(map)
	var world := TownWorld.generate(WORLD_SEED)
	var town: Vector2i = world.towns().filter(func(spot: Vector2i) -> bool:
			return spot.x > 20 and spot.y > 20 and spot.x < 230 and spot.y < 230)[0]
	var view := MapBuilder.create(map, world, Vector2i(town.x, town.y & ~1), 99)
	var lairs: Array[Vector2i] = []
	for cell: Vector2i in view.to_save().envs:
		var boss := view.boss_at(cell)
		if boss.is_empty():
			continue
		lairs.append(cell)
		_check(boss == EnemyRoster.lair_boss(view.env_at(cell)), "the lair on %s holds its land's boss" % cell)
		_check(not view.towns.has_town(view.origin + cell) and not view.has_chest(cell) and view.mods_of(cell).is_empty(),
				"no lair on a town or a chest, and none with modifiers")
		_check(HexGrid.distance(MapBuilder.CENTER, cell) >= MapBuilder.LAIR_MIN_DISTANCE, "no lair by the start")
		var way := view.trail_of(cell)
		_check(way.size() <= MapBuilder.TRAIL_LENGTH and way == view.trail_of(cell),
				"a trail of at most %d tiles, the same every time it is asked" % MapBuilder.TRAIL_LENGTH)
		var at := cell
		for i in way.size():
			var step: Vector2i = way[way.size() - 1 - i]
			_check(HexGrid.distance(step, at) == 1 and HexGrid.distance(step, cell) == i + 1,
					"each footprint a tile further out than the last")
			at = step
	_check(not lairs.is_empty(), "the map has lairs (%d)" % lairs.size())
	for a in lairs:
		for b in lairs:
			_check(a == b or HexGrid.distance(a, b) > MapBuilder.LAIR_SPACING, "no lair near another (%s, %s)" % [a, b])
	var lair: Vector2i = lairs.filter(func(cell: Vector2i) -> bool:
			return view.trail_of(cell).size() == MapBuilder.TRAIL_LENGTH)[0]
	var way := view.trail_of(lair)
	_check(not view._lair_sprites.has(lair) or view.seen(lair), "an unseen lair is not drawn")
	for cell: Vector2i in way + [lair]:
		view._show(cell, MapBuilder.State.UNCHARTED)
	_check(view._lair_sprites.has(lair) and view._lair_sprites[lair] is CombatActor, "a seen lair's boss stands on it")
	for cell in way:
		_check(view._track_sprites.has(cell) and view._track_sprites[cell].get_child_count() >= MapBuilder.TRACK_PRINTS,
				"and its prints on its trail at %s" % cell)
	for boss: String in EnemyRoster.LAIRS.values():
		_check(load(MapBuilder.tracks_path(boss)) is Texture2D, "%s's prints load" % boss)
	# The dev tick draws every boss and every trail, fog or not, and takes the hidden ones off again.
	var seen_drawn := view._lair_sprites.size()
	Settings.all_bosses = true
	view.redraw_lairs()
	_check(view._lair_sprites.size() == lairs.size(), "show all bosses draws all %d (%d)"
			% [lairs.size(), view._lair_sprites.size()])
	_check(view._tracks.keys().all(func(cell: Vector2i) -> bool: return view._track_sprites.has(cell)), "and every trail")
	Settings.all_bosses = false
	view.redraw_lairs()
	_check(view._lair_sprites.size() == seen_drawn, "and unticked, only the seen ones stay")
	# Won, the lair is open land: its boss goes, and its prints, wherever no other lair's trail crosses.
	view._show(lair, MapBuilder.State.CHARTED)
	_check(view.boss_at(lair).is_empty() and not view._lair_sprites.has(lair), "a charted lair holds no boss")
	var own := 0
	for cell in way:
		if view._tracks[cell].all(func(step: Array) -> bool: return step[0] == lair):
			own += 1
			_check(not view._track_sprites.has(cell), "and its prints go with it from %s" % cell)
	_check(own > 0, "where no other trail crosses (%d tiles)" % own)
	map.queue_free()
	return true


## Chests sit on open land away from the start, are drawn once seen, and go once the tile is charted.
func _test_chests(map: HexMap, view: MapBuilder) -> bool:
	var chests := 0
	for cell in view.to_save().envs:
		if not view.has_chest(cell):
			continue
		chests += 1
		_check(not view.towns.has_town(view.origin + cell), "no chest on a town")
		_check(HexGrid.distance(MapBuilder.CENTER, cell) >= MapBuilder.CHEST_MIN_DISTANCE, "no chest by the start")
	_check(chests > 0, "the map has chests (%d)" % chests)
	# A shovel's chest: the same tile answers the same, more of them to a better shovel, and only where a chest
	# could stand.
	var cells: Array = view.to_save().envs.keys()
	var dug := func(chance: float) -> Array:
		return cells.filter(func(cell: Vector2i) -> bool: return view.dug_chest(cell, chance))
	var some: Array = dug.call(30.0)
	_check(not some.is_empty() and some == dug.call(30.0),
			"a shovel finds the same tiles each time it asks (%d)" % some.size())
	_check(dug.call(0.0).is_empty(), "and none without one")
	var every: Array = dug.call(100.0)
	_check(some.size() < every.size() and some.all(func(cell: Vector2i) -> bool: return cell in every),
			"a better one finds those and more")
	var can_stand := func(cell: Vector2i) -> bool:
		return view._is_open(cell) and not view.charted(cell) and not view.on_wall_ring(cell) \
				and HexGrid.distance(MapBuilder.CENTER, cell) >= MapBuilder.CHEST_MIN_DISTANCE
	_check(not every.is_empty() and every.all(can_stand), "never on charted land, a town, the wall's ring or by the start")
	var nearest := view.nearest_chest()
	_check(nearest != HexMap.NO_CELL and view.has_chest(nearest), "the nearest chest is a chest")
	for chest in map.chests.get_children():
		_check(view.seen(map.ground_layer.local_to_map(chest.position)), "only a seen chest is drawn")
	# The dev tick draws every one, fog or not, and takes the hidden ones off again.
	var seen_drawn := view._chest_sprites.size()
	Settings.all_chests = true
	view.redraw_chests()
	_check(view._chest_sprites.size() == chests, "show all chests draws all %d (%d)"
			% [chests, view._chest_sprites.size()])
	Settings.all_chests = false
	view.redraw_chests()
	_check(view._chest_sprites.size() == seen_drawn, "and unticked, only the seen ones stay")
	# A folder Godot does not import loads as nothing and only logs it: the chest drew invisible.
	_check(load(MapBuilder.CHEST_TEXTURE) is Texture2D, "the chest's picture loads")
	return true


## A tile is named when the player first lays eyes on it, and never again. The three things that
## have to hold: only seen tiles are named, a name is the same every time it is asked for, and it is
## the name the tables give for that cell.
func _test_tile_names(view: MapBuilder, world: TownWorld) -> bool:
	var named: Dictionary = view.to_save().names
	var seen := 0
	for y in range(view.rect.position.y, view.rect.end.y):
		for x in range(view.rect.position.x, view.rect.end.x):
			if view.seen(Vector2i(x, y)):
				seen += 1
	_check(seen > 0 and named.size() == seen,
			"every tile the player has seen is named, and only those (%d of %d)"
			% [named.size(), seen])

	for cell: Vector2i in named:
		var place: String = view.name_of(cell)
		_check(not place.is_empty(), "%s has a name" % cell)
		_check(place.split(" ").size() == 2, "%s is named in two words (%s)" % [cell, place])
		_check(view.name_of(cell) == place, "%s is called the same thing when asked again" % cell)
		var tier := world.tier_at(view.origin + cell)
		var tier_name: String = TownWorld.TIER_NAMES[tier] if tier != -1 else ""
		_check(place == TileNames.generate(cell, view.env_at(cell), view.env_seed, tier_name),
				"%s carries the name its cell and its seed give (%s)" % [cell, place])
		# The second word says what the place is: a settlement is named for the people on it and
		# open land for the ground.
		_check(TileNames.features_for(view.env_at(cell), tier_name).has(place.split(" ")[1]),
				"%s is called after what is on it (%s)" % [cell, place])

	# Nothing is named before it is looked at. A cell still in the fog of war has no name, and the
	# tiles a charting lifts the fog off are named as they appear -- uncharted land is land the
	# player can see, so seeing it is the encounter, not walking onto it.
	var hidden := Vector2i.ZERO
	for y in range(view.rect.position.y, view.rect.end.y):
		for x in range(view.rect.position.x, view.rect.end.x):
			var cell := Vector2i(x, y)
			if not view.seen(cell) and view.env_at(cell) != "":
				hidden = cell
				break
	_check(hidden != Vector2i.ZERO and not named.has(hidden),
			"%s is nameless while it is still in the fog" % hidden)

	for cell in HexGrid.neighbors(view.player_cell):
		if not view.can_chart(cell):
			continue
		view.chart(cell)
		view.map.player.finish_walk()
		var after: Dictionary = view.to_save().names
		var shown := 0
		for y in range(view.rect.position.y, view.rect.end.y):
			for x in range(view.rect.position.x, view.rect.end.x):
				if view.seen(Vector2i(x, y)):
					shown += 1
		_check(after.size() == shown and shown > seen,
				"charting %s names everything it brought into view (%d of %d)"
				% [cell, after.size(), shown])
		break
	return true


## Which backdrop a tile fights on. A town is what the player sees whether or not a road reaches it,
## so a town cell never reports its road; everything else is a road or open country.
func _test_area_variants(view: MapBuilder, world: TownWorld) -> bool:
	const TIER_VARIANT := {
		TownWorld.Tier.SMALL: "village",
		TownWorld.Tier.MEDIUM: "town",
		TownWorld.Tier.FORTRESS: "fortress",
	}
	var seen: Dictionary[String, int] = {}
	for y in range(view.rect.position.y, view.rect.end.y):
		for x in range(view.rect.position.x, view.rect.end.x):
			var cell := Vector2i(x, y)
			var variant := view.area_variant(cell)
			seen[variant] = seen.get(variant, 0) + 1
			var tier := world.tier_at(view.origin + cell)
			if view.is_wall(cell):
				_check(variant == "plain", "%s is ice, fought in the open" % cell)
			elif tier in TIER_VARIANT:
				_check(variant == TIER_VARIANT[tier], "%s holds a %s" % [cell, TIER_VARIANT[tier]])
			elif view.road_at(cell) != 0:
				_check(variant == "road", "%s carries a road" % cell)
			else:
				_check(variant == "plain", "%s is open country" % cell)
	# The starting window always has a town on its ring and a road running to the centre, so two of
	# the five are guaranteed; a window of nothing but plains would mean the variants never fire.
	_check(seen.get("plain", 0) > 0, "the window has open country")
	_check(seen.get("road", 0) > 0, "the window has road tiles")
	_check(seen.get("village", 0) > 0, "the window has the starting village")
	return true


## The window as the player first sees it.
func _test_start_state(map: HexMap, view: MapBuilder) -> bool:
	# The start is a hexagon of 7 tiles: the charted center, ringed by uncharted land under the fog.
	var start_tiles := MapBuilder.start_cells()
	var rows := {}
	for cell: Vector2i in start_tiles:
		rows[cell.y] = rows.get(cell.y, 0) + 1
	_check(start_tiles.size() == 7 and rows.get(-1) == 2 and rows.get(0) == 3 and rows.get(1) == 2,
			"the start is a hexagon in rows of 2, 3, 2 (got %s)" % [rows])
	_check(start_tiles.all(func(cell: Vector2i) -> bool: return HexGrid.distance(MapBuilder.CENTER, cell) <= 1),
			"every starting tile is the center or touches it")
	_check(map.ground_layer.get_used_cells().size() == start_tiles.size(), "only the 7 starting tiles are drawn")
	_check(view.state(MapBuilder.CENTER) == MapBuilder.State.CHARTED, "the center is charted")
	_check(view.state(Vector2i(4, 0)) == MapBuilder.State.HIDDEN, "the rest of the map is in the fog")
	for cell in HexGrid.neighbors(MapBuilder.CENTER):
		_check(view.state(cell) == MapBuilder.State.UNCHARTED, "%s starts uncharted" % cell)
		_check(map.fog.has_cell(cell), "%s is greyed out" % cell)
	_check(not map.fog.has_cell(MapBuilder.CENTER) and map.fog.cells().size() == 6, "only uncharted tiles are greyed")
	return true


## Reaching new land: what may be charted, what may be walked to, and what each does.
func _test_charting(map: HexMap, view: MapBuilder) -> bool:
	var start_tiles := MapBuilder.start_cells()
	# Tiles have to be charted before the player can go there, and only next to a tile already charted.
	var arrivals: Array[Vector2i] = []
	view.arrived.connect(func(at: Vector2i) -> void: arrivals.append(at))
	_check(view.player_cell == MapBuilder.CENTER and map.player.cell == MapBuilder.CENTER,
			"the player starts on the center")
	_check(not view.can_move_to(MapBuilder.CENTER) and view.route_to(MapBuilder.CENTER).is_empty(),
			"there is nowhere to walk on the tile they stand on")
	_check(not view.can_chart(MapBuilder.CENTER) and view.chart(MapBuilder.CENTER) == -1,
			"the tile they stand on is charted already")
	_check(not view.can_chart(Vector2i(4, 0)) and view.chart(Vector2i(4, 0)) == -1, "fog can't be charted")

	var rim := HexGrid.neighbor(MapBuilder.CENTER, HexGrid.Edge.E)
	var beyond := HexGrid.neighbor(rim, HexGrid.Edge.E)
	_check(not view.can_move_to(rim) and not view.move_to(rim), "an uncharted tile can't be walked to yet")
	_check(not view.can_chart(beyond), "a tile two steps out is out of reach")
	var expected_new := HexGrid.neighbors(rim).filter(func(next: Vector2i) -> bool:
			return view.rect.has_point(next) and not view.seen(next)).size()
	_check(view.can_chart(rim) and expected_new > 0, "the tile next to the player can be charted")
	_check(view.chart(rim) == expected_new, "charting it lifts the fog off the tiles behind it")
	_check(view.state(rim) == MapBuilder.State.CHARTED and not map.fog.has_cell(rim), "the tile is charted and clear")
	_check(map.ground_layer.get_used_cells().size() == start_tiles.size() + expected_new,
			"the newly shown tiles are drawn")
	for next in HexGrid.neighbors(rim):
		_check(view.state(next) != MapBuilder.State.HIDDEN, "%s is out of the fog" % next)
		_check(view.charted(next) or map.fog.has_cell(next), "%s is charted or greyed" % next)

	# Charting sends the player walking onto the tile by itself.
	_check(view.walking and view.player_cell == MapBuilder.CENTER,
			"the player sets off, and counts as standing where they were until they arrive")
	_check(arrivals.is_empty() and not view.can_chart(HexGrid.neighbor(MapBuilder.CENTER, HexGrid.Edge.W)),
			"nothing can be charted while they are on the way")
	_check(not view.can_move_to(MapBuilder.CENTER), "they can't be sent somewhere else mid-walk")
	map.player.finish_walk()
	_check(view.player_cell == rim and map.player.cell == rim, "arriving puts the player on the tile")
	_check(arrivals == ([rim] as Array[Vector2i]), "arriving is reported")
	_check(map.ground_layer.get_used_cells().size() == start_tiles.size() + expected_new,
			"arriving charts nothing by itself")

	# A tile beside any charted tile can be charted; the player starts from the nearest one.
	var far_side := HexGrid.neighbor(MapBuilder.CENTER, HexGrid.Edge.W)
	_check(view.can_chart(far_side) and view.chart_from(far_side) == MapBuilder.CENTER,
			"a tile away from the player can be charted, from the charted tile beside it")
	_check(view.chart_from(beyond) == rim, "a tile next to the player is charted from where they stand")

	# Walking back is not limited to neighbors, but every tile of the route has to be charted.
	_check(view.can_chart(beyond) and view.chart(beyond) >= 0, "the next tile out can be charted from there")
	map.player.finish_walk()
	_check(view.player_cell == beyond, "and walked to in turn")
	_check(HexGrid.distance(MapBuilder.CENTER, beyond) == 2, "%s is two steps from the center" % beyond)
	var route := view.route_to(MapBuilder.CENTER)
	_check(route.size() == 2 and route.back() == MapBuilder.CENTER,
			"the route back is as short as the distance and ends on the destination")
	_check(route.all(func(cell: Vector2i) -> bool: return view.charted(cell)), "every tile of the route is charted")
	var walked := beyond
	for step: Vector2i in route:
		_check(HexGrid.distance(walked, step) == 1, "%s is next to %s" % [step, walked])
		walked = step
	_check(not view.move_to(MapBuilder.CENTER).is_empty(), "the walk back to the center starts")
	map.player.finish_walk()
	_check(view.player_cell == MapBuilder.CENTER, "the player walks the whole route")
	return true


## How far a charted tile sees: one ring for a player carrying nothing, `sight` rings with a torch in
## hand. On its own map, because it needs land nobody has looked at yet on every side of the tile it
## takes; any origin will do, since the fog has nothing to do with what is on the ground.
func _test_sight() -> bool:
	var map: HexMap = load("res://Scenes/Map/hex_map.tscn").instantiate()
	root.add_child(map)
	var world := TownWorld.generate(WORLD_SEED)
	var view := MapBuilder.create(map, world, Vector2i(128, 128), 99)

	# Bare-handed: the six tiles behind the one being taken, and nothing a step further out.
	var rim := HexGrid.neighbor(MapBuilder.CENTER, HexGrid.Edge.E)
	var ring := _unseen_within(view, rim, 1)
	var second := _unseen_within(view, rim, 2)
	_check(second.size() > ring.size(), "there is unseen land two steps behind %s to find at all" % rim)
	_check(view.chart(rim) == ring.size(), "charting with no torch shows the first ring (%d)" % ring.size())
	map.player.finish_walk()
	for cell in ring:
		_check(view.state(cell) == MapBuilder.State.UNCHARTED, "%s came out of the fog" % cell)
	for cell in second:
		_check(cell in ring or view.state(cell) == MapBuilder.State.HIDDEN,
				"%s is two steps out and stays in the fog" % cell)

	# A torch: every generated tile the player has not seen within its sight, and still nothing beyond.
	var beyond := HexGrid.neighbor(rim, HexGrid.Edge.E)
	var near := _unseen_within(view, beyond, 1)
	var far := _unseen_within(view, beyond, 2)
	var farther := _unseen_within(view, beyond, 3)
	_check(far.size() > near.size() and farther.size() > far.size(),
			"there is unseen land at two and three steps from %s" % beyond)
	# What the player already knows must survive the torch: _show on a seen tile would put a charted
	# one back under the veil, and a second lifting must not be counted twice either.
	var known := {}
	for cell in _cells_within(beyond, 3):
		if view.seen(cell) and cell != beyond:
			known[cell] = view.state(cell)
	_check(known.values().has(MapBuilder.State.CHARTED) and known.values().has(MapBuilder.State.UNCHARTED),
			"the torch's reach covers tiles that are already charted and already seen")
	_check(view.chart(beyond, 2) == far.size(), "a sight of 2 shows every unseen tile within two steps (%d)" % far.size())
	map.player.finish_walk()
	for cell in far:
		_check(view.state(cell) == MapBuilder.State.UNCHARTED, "%s is out of the fog two steps away" % cell)
	for cell in farther:
		_check(cell in far or view.state(cell) == MapBuilder.State.HIDDEN,
				"%s is three steps out and stays in the fog" % cell)
	for cell: Vector2i in known:
		_check(view.state(cell) == known[cell], "%s kept what the player knew about it" % cell)

	# Seen is not taken: the fog is off the far ring, but charting still only ever grows outward from
	# a tile already charted, so those tiles are somewhere to head for rather than somewhere to take.
	var outer := HexMap.NO_CELL
	for cell: Vector2i in far:
		if HexGrid.distance(beyond, cell) == 2 and view.chart_from(cell) == HexMap.NO_CELL:
			outer = cell
			break
	_check(outer != HexMap.NO_CELL, "the torch showed a tile with no charted tile beside it")
	_check(view.state(outer) == MapBuilder.State.UNCHARTED and not view.can_chart(outer),
			"%s can be looked at but not charted until something beside it is" % outer)

	# A tile the torch found is a tile the player has met: it is named as it appears, and the name and
	# the fog over it both come back off the save like any other tile's.
	var save := view.to_save()
	_check(save.names.has(outer) and view.name_of(outer) == save.names[outer],
			"%s was named the moment the torch found it (%s)" % [outer, view.name_of(outer)])
	var other: HexMap = load("res://Scenes/Map/hex_map.tscn").instantiate()
	root.add_child(other)
	var restored := MapBuilder.restore(other, TownWorld.from_dict(save.towns), save)
	_check(restored.state(outer) == MapBuilder.State.UNCHARTED and other.fog.has_cell(outer),
			"%s comes back out of the save still under the veil" % outer)
	_check(restored.name_of(outer) == view.name_of(outer), "and still called what it was called")

	map.queue_free()
	other.queue_free()
	return _test_blind_charting()


## No sight at all, which is the Thick Fog's with no torch held: a chart uncovers the tile taken and
## nothing round it, so the next tile out is taken blind -- the first one into the fog, beside charted
## land, and never one further than that.
func _test_blind_charting() -> bool:
	var map: HexMap = load("res://Scenes/Map/hex_map.tscn").instantiate()
	root.add_child(map)
	var view := MapBuilder.create(map, TownWorld.generate(WORLD_SEED), Vector2i(128, 128), 99)
	var rim := HexGrid.neighbor(MapBuilder.CENTER, HexGrid.Edge.E)
	var blind := HexGrid.neighbor(rim, HexGrid.Edge.E)
	var further := HexGrid.neighbor(blind, HexGrid.Edge.E)
	_check(not view.seen(blind) and not view.can_chart(blind),
			"a tile under the fog with nothing charted beside it is out of reach")
	_check(view.chart(rim, 0) == 0, "a chart with no sight shows nothing round the tile taken")
	map.player.finish_walk()
	_check(view.charted(rim) and not view.seen(blind), "the tile is taken and the fog behind it stands")
	_check(view.can_chart(blind) and view.chart_from(blind) == rim, "the first tile into the fog can be taken blind")
	_check(not view.can_chart(further), "and the one behind it cannot")
	_check(map._answers(blind) and not map._answers(further) and not map.has_tile(blind),
			"the map answers the mouse on it though nothing is drawn there")
	_check(view.to_save().names.get(blind, "") == "", "it has no name until it is taken")
	_check(view.chart(blind, -1) == 0, "taking it shows that tile alone, however far under 1 the sight")
	map.player.finish_walk()
	_check(view.charted(blind) and map.has_tile(blind) and view.name_of(blind) != "" and not view.seen(further),
			"it is drawn and named as it is taken, and the fog past it stands")
	var lit := HexGrid.neighbor(MapBuilder.CENTER, HexGrid.Edge.W)
	var ring := _unseen_within(view, lit, 1)
	_check(not ring.is_empty() and view.chart(lit, 1) == ring.size(),
			"and a ring of sight still shows its ring (%d)" % ring.size())
	map.player.finish_walk()

	# What the land does to its own fight: nothing inside the second wall, and nothing on a set piece.
	for cell: Vector2i in _cells_within(MapBuilder.CENTER, view.land_radius):
		_check(view.mods_of(cell).is_empty() and view.mods_of(cell, true).is_empty(),
				"%s is inside the first wall and carries nothing" % cell)
	# The rings generated past the wall are past one wall, which is where Wild Tiles begins.
	view.land_radius += MapBuilder.WASTE_DEPTH + 1
	var carried := 0
	for cell: Vector2i in _cells_within(MapBuilder.CENTER, view.land_radius):
		if HexGrid.distance(MapBuilder.CENTER, cell) <= MapBuilder.START_LAND_RADIUS + 1:
			continue
		_check(view.mods_of(cell).is_empty(), "%s is short of the second wall" % cell)
		var wild := view.mods_of(cell, true)
		_check(wild == view.mods_of(cell, true), "and its modifiers are the same every time they are asked")
		if view.town_tier(cell) != -1 or view.has_chest(cell) or not view.boss_at(cell).is_empty():
			_check(wild.is_empty(), "a settlement, a chest or a lair at %s is a set piece and carries none" % cell)
		else:
			_check(wild.size() == 2, "open land at %s carries its one and Wild Tiles' one (%s)" % [cell, wild])
			carried += 1
	_check(carried > 0, "some land past the wall was looked at")
	# A ring a wall stood on carries none, even once it has fallen and even though it counts with the
	# land outside it -- the first wall's, which the Ring of Walls moves no more than it moves the level.
	view.wall_step = MapBuilder.RING_OF_WALLS_STEP
	var walled := 0
	for cell: Vector2i in _cells_within(MapBuilder.CENTER, view.land_radius):
		if view.on_wall_ring(cell) and view.ring_of(cell) == 1:
			_check(view.mods_of(cell, true).is_empty(), "the ring a wall stood on at %s carries none" % cell)
			walled += 1
	_check(walled > 0, "the Ring of Walls' first wall ring was looked at")
	view.wall_step = MapBuilder.WALL_STEP
	map.queue_free()
	return true


## The Nightwalkers: with a reach past 1, a tile that many steps from the charted land can be charted,
## over any land between but never across the wall. Its way is every tile between, each beside the last,
## fought for one at a time (the main scene), so the walk onto it is only ever the first step, and
## charting takes a tile beside the charted land alone.
func _test_dark_reach() -> bool:
	var map: HexMap = load("res://Scenes/Map/hex_map.tscn").instantiate()
	root.add_child(map)
	var view := MapBuilder.create(map, TownWorld.generate(WORLD_SEED), Vector2i(128, 128), 99)
	# A straight way east from the centre, the one tile charted at the start.
	var line: Array[Vector2i] = [MapBuilder.CENTER]
	for i in 5:
		line.append(HexGrid.neighbor(line[-1], HexGrid.Edge.E))
	var far := line[4]
	_check(view.reach() == 1 and not view.can_chart(far), "with no reach, four steps into the dark is out of it")
	var reach := [1]
	view.dark_reach = func() -> int: return reach[0]
	reach[0] = 3
	_check(not view.can_chart(far), "three steps' reach falls one short")
	reach[0] = 4
	_check(view.can_chart(far) and not view.can_chart(line[5]), "four reaches it, the hover asking again, and no further")
	var way := view.dark_path(far)
	_check(way.size() == 5 and way[0] == MapBuilder.CENTER and way[-1] == far
			and view.chart_from(far) == MapBuilder.CENTER,
			"its way starts on the charted land and ends on it (%s)" % [way])
	for i in range(1, way.size()):
		_check(HexGrid.distance(way[i - 1], way[i]) == 1 and not view.charted(way[i]),
				"%s is the next step, uncharted" % way[i])
	_check(view.walk_onto(far).is_empty() and not view.walking, "nobody walks onto it in one go")
	_check(view.walk_onto(way[1]) == ([way[1]] as Array[Vector2i]), "only onto the first tile of its way")
	map.player.finish_walk()
	_check(view.chart(way[1], 1) > 0 and view.charted(way[1]) and not view.charted(way[2]),
			"and winning that charts that tile alone")
	_check(view.dark_path(far).size() == 4 and view.dark_path(far)[0] == way[1], "the way now starts one step on")

	# Every tile within reach has a way in, of land, and the wall is only ever the end of one.
	reach[0] = 40
	view.can_chart(MapBuilder.CENTER)
	_check(view._chartable.size() > 50, "forty steps reach far into the dark (%d tiles)" % view._chartable.size())
	var walls := 0
	for cell: Vector2i in view._chartable:
		var path := view.dark_path(cell)
		_check(path.size() >= 2 and view.charted(path[0]) and path[-1] == cell, "%s has a way in" % cell)
		for step: Vector2i in path.slice(1, -1):
			_check(view.is_land(step), "the way to %s crosses land only (%s)" % [cell, step])
		walls += int(view.is_wall(cell))
	_check(walls > 0, "the wall is within reach, as the end of a way")
	map.queue_free()
	return true

## Distant charting, the fourth wall's (`MapBuilder.distant`): any tile the player has seen, however far,
## so long as seen land leads to it from the charted -- never a hidden one, and never across the dark.
## Its way is fought a tile at a time, as the Nightwalkers' is.
func _test_distant_charting() -> bool:
	var map: HexMap = load("res://Scenes/Map/hex_map.tscn").instantiate()
	root.add_child(map)
	var view := MapBuilder.create(map, TownWorld.generate(WORLD_SEED), Vector2i(128, 128), 99)
	var line: Array[Vector2i] = [MapBuilder.CENTER]
	for i in 10:
		line.append(HexGrid.neighbor(line[-1], HexGrid.Edge.E))
	var far := line[7]
	view.distant = true
	_check(not view.can_chart(far) and view.dark_path(far).is_empty(), "a hidden tile is never charted from afar")
	# A patch out of the fog round it, with the dark still between it and the charted land.
	view.scour(far)
	_check(view.seen(far) and not view.seen(line[3]), "the patch is seen and the dark lies between")
	_check(not view.can_chart(far), "no seen land leads there yet")
	view.scour(line[3])
	_check(view.can_chart(far), "with the way seen, it can be charted however far")
	view.distant = false
	_check(not view.can_chart(far) and view.dark_path(far).is_empty(), "and without the fourth wall's unlock it cannot")
	view.distant = true
	var way := view.dark_path(far)
	_check(way.size() == 8 and way[0] == MapBuilder.CENTER and way[-1] == far,
			"its way starts on the charted land and ends on it (%s)" % [way])
	for i in range(1, way.size()):
		_check(HexGrid.distance(way[i - 1], way[i]) == 1 and view.seen(way[i]) and not view.charted(way[i]),
				"%s is the next step, seen and uncharted" % way[i])
	_check(not view.seen(line[10]) and not view.can_chart(line[10]), "a hidden tile past the patch is still out of it")
	_check(view.walk_onto(far).is_empty() and view.walk_onto(way[1]) == ([way[1]] as Array[Vector2i]),
			"only the first tile of the way is walked onto")
	map.player.finish_walk()
	map.queue_free()
	return true


## Every cell within `steps` of `cell`, spelled out here rather than asked of the map, so the test
## measures the reveal against the grid itself.
func _cells_within(cell: Vector2i, steps: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in range(cell.y - steps, cell.y + steps + 1):
		for x in range(cell.x - steps, cell.x + steps + 1):
			if HexGrid.distance(cell, Vector2i(x, y)) <= steps:
				cells.append(Vector2i(x, y))
	return cells


## Of those, the ones a chart could show: land the map has generated that the player has not seen.
func _unseen_within(view: MapBuilder, cell: Vector2i, steps: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for near in _cells_within(cell, steps):
		if view.env_at(near) != "" and not view.seen(near):
			cells.append(near)
	return cells


func _test_blends_stay(map: HexMap, view: MapBuilder) -> bool:
	# A tile must be drawn with the blends of all its neighbors, charted or not, so what is on screen never
	# changes as the land around it is found.
	var blends_when_found := {}
	var blended_when_found := 0
	for cell: Vector2i in map.ground_layer.get_used_cells():
		blends_when_found[cell] = map.blends_at(cell)
		if not blends_when_found[cell].is_empty():
			blended_when_found += 1

	view.reveal_all()
	_check(map.fog.cells().all(view.is_wall), "revealing the map takes the fog off every tile but the wall's")
	_check(view.charted_level() == MapBuilder.level_of(MapBuilder.CENTER + Vector2i(view.land_radius, 0)),
			"the deepest land charted is the level of the land's last ring (%d)" % view.charted_level())
	var town := view.start_town - view.origin
	_check(view.charted(town) and not view.can_farm(town) and view.can_farm(MapBuilder.CENTER),
			"a charted town cannot be farmed, the land beside it can")
	for cell: Vector2i in blends_when_found:
		_check(map.blends_at(cell) == blends_when_found[cell],
				"%s keeps its blends once its neighbors are charted (%s, was %s)" % [
						cell, map.blends_at(cell), blends_when_found[cell]])
	print("Blends kept on %d of %d tiles drawn before their neighbors" % [
			blended_when_found, blends_when_found.size()])
	return true


## Everything the builder drew, checked against the same window worked out here from scratch.
func _test_drawn_window(map: HexMap, view: MapBuilder, world: TownWorld, origin: Vector2i, env_seed: int,
		start_town: Vector2i, build_ms: int) -> bool:
	var tileset := map.tileset
	var start := 0
	# The same land and roads, worked out here from scratch, in the order the builder lays them.
	var envs := EnvironmentGenerator.generate(view.rect, hash([env_seed, view.rect]))
	var roads := _expected_roads(tileset, world, origin, start_town, view.rect)
	var reach := MapBuilder.START_LAND_RADIUS + 1 + MapBuilder.WASTE_DEPTH
	_check(view.rect == Rect2i(-reach, -reach, 2 * reach + 1, 2 * reach + 1),
			"the map reaches the wasteland's depth past the wall (%s)" % view.rect)
	var drawn := 0
	var thawed := 0

	var towns_drawn := 0
	var wrong_ground := 0
	var wrong_blends := 0
	var bad_weights := 0
	var blended_cells := 0
	var wrong_roads := 0
	start = Time.get_ticks_msec()
	for cell in envs:
		var info := map.get_tile_info(cell)
		# Past the wall is snow and nothing under it.
		if view.is_wasteland(cell):
			if info.get("group", "") != "":
				thawed += 1
			continue
		drawn += 1
		var is_town := world.tier_at(origin + cell) != -1
		if is_town:
			towns_drawn += 1
			if info.get("name") != "town_%s_%s" % [envs[cell], TownWorld.TIER_NAMES[world.tier_at(origin + cell)]]:
				wrong_ground += 1
		elif info.get("group") != "environments" or info.get("env") != envs[cell]:
			wrong_ground += 1

		# Expected overlays, built independently from the generated environments: per higher-priority neighboring
		# environment, blend_<env>_<edge names in edge order>.
		var expected := PackedStringArray()
		if not is_town:
			var edges_by_env := {}
			for edge in HexGrid.EDGES:
				var next := HexGrid.neighbor(cell, edge)
				if envs.has(next) and tileset.env_rank(envs[next]) > tileset.env_rank(envs[cell]):
					if not edges_by_env.has(envs[next]):
						edges_by_env[envs[next]] = PackedStringArray()
					edges_by_env[envs[next]].append(HexGrid.Edge.keys()[edge])
			for env in tileset.blend_priority:
				if edges_by_env.has(env):
					expected.append("blend_%s_%s" % [env, "_".join(edges_by_env[env])])
		if ",".join(PackedStringArray(info["blends"])) != ",".join(expected):
			wrong_blends += 1
		if not expected.is_empty():
			blended_cells += 1

		# The road tile must match the network, in the material of the tile's environment.
		var mask: int = roads.get(origin + cell, 0)
		var expected_road := "" if mask == 0 or is_town else tileset.road_name(
				tileset.road_material_for(envs[cell]), HexGrid.mask_edges(mask))
		if info["road"] != expected_road:
			wrong_roads += 1

		# Weights sum to 1 and only name the cell's own environment and its overlay environments.
		var weights: Dictionary = info["environments"]
		var allowed_envs := [envs[cell]]
		for blend in expected:
			allowed_envs.append(blend.split("_")[1])
		var total := 0.0
		for env in weights:
			total += weights[env]
			if not (env in allowed_envs) or weights[env] <= 0.0:
				bad_weights += 1
		if absf(total - 1.0) > 0.000001:
			bad_weights += 1
	var info_ms := Time.get_ticks_msec() - start

	print("Map build %d ms (%d blended cells), tile info with weights for all %d cells %d ms" % [build_ms, blended_cells,
			envs.size(), info_ms])
	_check(map.ground_layer.get_used_cells().size() == drawn, "the land and the wall are drawn, and nothing past it")
	_check(thawed == 0, "no real tile shows past the wall (%d)" % thawed)
	_check(wrong_ground == 0, "every cell shows its environment, or its environment's town (%d wrong)" % wrong_ground)
	_check(towns_drawn > 0, "the window's towns are drawn")
	_check(blended_cells > 0, "the map has blended cells")
	_check(wrong_blends == 0, "every cell has exactly the overlays the blend rule asks for (%d wrong)" % wrong_blends)
	_check(bad_weights == 0, "environment weights are valid on every cell (%d problems)" % bad_weights)
	_check(wrong_roads == 0, "every cell's road matches the network and its material (%d wrong)" % wrong_roads)
	_check(not map.road_layer.get_used_cells().is_empty(), "the window's roads are drawn")
	return true


func _test_start_town(map: HexMap, world: TownWorld, origin: Vector2i, start_town: Vector2i, rect: Rect2i) -> bool:
	var roads := _expected_roads(map.tileset, world, origin, start_town, rect)
	# The first town: exactly START_TOWN_DISTANCE out, nothing nearer, and a road to the center cell.
	_check(HexGrid.distance(origin, start_town) == MapBuilder.START_TOWN_DISTANCE
			and world.tier_at(start_town) == TownWorld.Tier.SMALL,
			"the first town is a small town %d steps out (got %s at %d)" % [
				MapBuilder.START_TOWN_DISTANCE, TownWorld.TIER_NAMES[maxi(world.tier_at(start_town), 0)],
				HexGrid.distance(origin, start_town)])
	var nearer := world.towns().filter(func(spot: Vector2i) -> bool:
			return HexGrid.distance(spot, origin) < MapBuilder.START_TOWN_DISTANCE)
	_check(nearer.is_empty(), "no town closer to the center than the first one (%d)" % nearer.size())
	_check(map.get_tile_info(Vector2i.ZERO)["road"] != "", "a road reaches the center cell")
	_check(_roads_join(roads, start_town, origin), "the center cell is connected by road to the first town")

	# Every map has a small town exactly START_TOWN_DISTANCE steps from cell (0, 0).
	var start_cells := MapBuilder.start_town_cells()
	_check(start_cells.all(
			func(cell: Vector2i) -> bool: return HexGrid.distance(Vector2i.ZERO, cell) == MapBuilder.START_TOWN_DISTANCE),
			"candidate cells are all %d steps out" % MapBuilder.START_TOWN_DISTANCE)
	var start_towns := start_cells.filter(
			func(cell: Vector2i) -> bool: return world.tier_at(origin + cell) == TownWorld.Tier.SMALL)
	_check(not start_towns.is_empty(), "a small town sits %d steps from cell (0, 0)" % MapBuilder.START_TOWN_DISTANCE)
	if not start_towns.is_empty():
		var drawn: String = map.get_tile_info(start_towns[0]).get("name", "")
		_check(drawn.begins_with("town_") and drawn.ends_with("_small"),
				"the guaranteed town is drawn as a small town (got %s)" % drawn)
	return true


## The ice wall: ring 11 round a land of radius 10, snow past it, and beating one wall tile brings the
## whole ring down and pushes the wall ten rings out. Run on a map revealed end to end.
## The roads reading: every settlement in the ring and the tiles beside it come out of the dark, uncharted.
func _test_ring_towns() -> bool:
	var map: HexMap = load("res://Scenes/Map/hex_map.tscn").instantiate()
	root.add_child(map)
	var view := MapBuilder.create(map, TownWorld.generate(WORLD_SEED), Vector2i(128, 128), 99)
	_check(view.ring_of(MapBuilder.CENTER) == 0 and view.ring_of(Vector2i(MapBuilder.START_LAND_RADIUS, 0)) == 0
			and view.ring_of(Vector2i(MapBuilder.START_LAND_RADIUS + 1, 0)) == 1, "the first ring ends at the first wall")
	var ring: Array[Vector2i] = []
	for spot in view.towns.towns():
		if view.is_land(spot - view.origin):
			ring.append(spot - view.origin)
	var hidden := ring.filter(func(cell: Vector2i) -> bool: return not view.seen(cell))
	_check(not hidden.is_empty(),
			"some of the ring's settlements start in the dark (%d of %d)" % [hidden.size(), ring.size()])
	_check(not hidden.any(
			func(cell: Vector2i) -> bool: return map.has_town(cell)), "a hidden settlement has no buildings drawn")
	_check(view.reveal_ring_towns(MapBuilder.CENTER) > hidden.size(), "the roads show every one still hidden, and more")
	_check(hidden.all(func(cell: Vector2i) -> bool: return view.state(cell) == MapBuilder.State.UNCHARTED),
			"each comes out uncharted")
	var beside := ring.all(func(town: Vector2i) -> bool:
		return FortuneTeller.scour_cells(town, FortuneTeller.ROADS_RADIUS).all(func(cell: Vector2i) -> bool:
			return view.seen(cell) or not view._tiles.has(cell)))
	_check(beside, "and so does every tile beside every one of them")
	_check(hidden.all(func(cell: Vector2i) -> bool: return map.has_town(cell)), "and its buildings are drawn over the fog")
	var dimmed := hidden.all(func(cell: Vector2i) -> bool:
		return (map.towns.get_node(map._town_node(cell)) as Sprite2D).modulate == HexMap.TOWN_UNCHARTED)
	_check(dimmed, "dimmed while uncharted")
	_check(view.reveal_ring_towns(MapBuilder.CENTER) == 0, "a second telling shows nothing new")
	map.queue_free()
	return true


func _test_wall(map: HexMap, view: MapBuilder) -> bool:
	var wall := Vector2i(MapBuilder.START_LAND_RADIUS + 1, 0)
	var waste := Vector2i(MapBuilder.START_LAND_RADIUS + 3, 0)
	_check(view.land_radius == MapBuilder.START_LAND_RADIUS and view.is_wall(wall)
			and not view.is_wall(Vector2i(MapBuilder.START_LAND_RADIUS, 0)) and not view.is_wall(waste),
			"the wall is ring %d and nothing else" % (MapBuilder.START_LAND_RADIUS + 1))
	_check(view.name_of(wall) == MapBuilder.WALL_NAME and view.name_of(waste) == MapBuilder.WASTE_NAME,
			"the ice is called what it is")
	_check(view.seen(waste) and map.get_tile_info(waste).get("group", "") == "",
			"the wasteland is seen, as snow with no land drawn under it")
	_check(not view.can_chart(waste) and not view.can_farm(waste) and view.route_to(waste).is_empty(),
			"and nobody goes there")
	_check(not view.has_chest(waste) and view.town_tier(waste) == -1, "nothing is found out there")
	_check(view.envs_within(MapBuilder.CENTER, 100).size() == view.envs_within(MapBuilder.CENTER,
			MapBuilder.START_LAND_RADIUS).size(), "no bounty is posted for land past the wall")

	var before: Dictionary[Vector2i, Array] = {}
	for cell: Vector2i in map.ground_layer.get_used_cells():
		if view.is_land(cell):
			var info := map.get_tile_info(cell)
			before[cell] = [view.env_at(cell), info["name"], info["road"]]
	var was := view.rect
	_check(view.can_chart(wall), "a wall tile beside the land can be charted, which is fighting it")
	# The land past it generating on another thread, as walking onto it to fight sets off (`walk_onto`).
	var envs_before := view._envs.duplicate()
	view._generate_ahead()
	var start := Time.get_ticks_msec()
	_check(view.chart(wall) >= 0, "beating it charts it")
	var fall_ms := Time.get_ticks_msec() - start
	EnvironmentGenerator.extend(envs_before, view.rect, hash([view.env_seed, view.rect]))
	_check(view._ahead_task == -1 and view._envs == envs_before,
			"the land generated while the wall was fought for is the land its fall would have generated")
	map.player.finish_walk()
	_check(view.land_radius == MapBuilder.START_LAND_RADIUS + MapBuilder.WALL_STEP, "the land reaches ten rings further")
	_check(view.charted(wall) and view.player_cell == wall and not view.is_wall(wall),
			"the tile is land now, and the player stands on it")
	_check(view.is_wall(Vector2i(view.land_radius + 1, 0)), "the next wall stands at ring %d" % (view.land_radius + 1))
	var reach := view.land_radius + 1 + MapBuilder.WASTE_DEPTH
	_check(view.rect.encloses(Rect2i(-reach, -reach, 2 * reach + 1, 2 * reach + 1)) and view.rect.encloses(was),
			"the map has grown past the new wall")
	_check(view.name_of(wall) != MapBuilder.WALL_NAME, "the old wall has a name of its own")
	_check(map.get_tile_info(waste).get("group", "") != "" and view.state(waste) == MapBuilder.State.UNCHARTED
			and map.fog.has_cell(waste), "the wasteland already seen thaws into land under the fog")

	var changed := 0
	for cell: Vector2i in before:
		var info := map.get_tile_info(cell)
		if [view.env_at(cell), info["name"], info["road"]] != before[cell]:
			changed += 1
	_check(changed == 0, "the land inside the old wall is untouched (%d changed)" % changed)

	var illegal_border := 0
	for cell: Vector2i in view.to_save().envs:
		for next in HexGrid.neighbors(cell):
			var other := view.env_at(next)
			if other != "" and not EnvironmentGenerator.can_border(view.env_at(cell), other):
				illegal_border += 1
	_check(illegal_border == 0, "the new land borders the old legally (%d bad borders)" % illegal_border)
	view.reveal_all()
	print("The wall fell in %d ms; the map is now %s" % [fall_ms, view.rect])

	# The fallen wall's rubble lies along its ring, all of it but under a settlement, and nowhere else.
	var old_ring := MapBuilder.START_LAND_RADIUS + 1
	var rubble := map.rubble_layer.get_used_cells()
	var expected := 0
	for cell: Vector2i in view.to_save().states:
		expected += int(HexGrid.distance(MapBuilder.CENTER, cell) == old_ring and view.town_tier(cell) == -1)
	_check(rubble.size() == expected and rubble.has(wall) and rubble.all(func(cell: Vector2i) -> bool:
			return HexGrid.distance(MapBuilder.CENTER, cell) == old_ring),
			"the fallen wall's ring carries its rubble, but under a settlement (%d of %d)" % [rubble.size(), expected])
	# A saved map lays it again where it lay, and on every ring a wall stood on: under the Ring of Walls the
	# restore is told the step before it draws.
	_check(view.to_save().save(TEST_MAP_PATH), "the fallen map writes itself to disk")
	var save := MapSave.load_from(TEST_MAP_PATH, [], MapSave.fingerprint(map.tileset))
	var other: HexMap = load("res://Scenes/Map/hex_map.tscn").instantiate()
	root.add_child(other)
	MapBuilder.restore(other, TownWorld.from_dict(save.towns), save)
	_check(rubble.all(func(cell: Vector2i) -> bool:
			return other.rubble_layer.get_cell_atlas_coords(cell) == map.rubble_layer.get_cell_atlas_coords(cell))
			and other.rubble_layer.get_used_cells().size() == rubble.size(), "a saved map lays the same rubble")
	MapBuilder.restore(other, TownWorld.from_dict(save.towns), save, MapBuilder.RING_OF_WALLS_STEP)
	_check(other.rubble_layer.get_used_cells().any(func(cell: Vector2i) -> bool:
			return HexGrid.distance(MapBuilder.CENTER, cell) == old_ring + MapBuilder.RING_OF_WALLS_STEP),
			"and under the Ring of Walls, on the rings its walls stood on")
	other.queue_free()
	return true


## The roads of the starting window, routed here rather than read off the builder, in the order it lays them:
## the first town's road to the center cell, then the links the window brings into reach.
func _expected_roads(tileset: HexTileset, world: TownWorld, origin: Vector2i, start_town: Vector2i,
		rect: Rect2i) -> Dictionary[Vector2i, int]:
	var roads: Dictionary[Vector2i, int] = {}
	var routed: Dictionary[String, bool] = {}
	RoadNetwork.route_to_cell(world, start_town, origin, tileset.legal_road_masks(), roads)
	RoadNetwork.extend(world, Rect2i(origin + rect.position, rect.size),
			tileset.legal_road_masks(), roads, routed)
	return roads


func _test_roads() -> bool:
	var tileset := HexTileset.new()
	var legal := tileset.legal_road_masks()
	var world := TownWorld.generate(WORLD_SEED)
	var illegal := 0
	var on_towns := 0
	var dangling := 0
	var strays := 0
	var unrouted := 0
	var road_tiles := 0
	var routes := 0
	var skipped := 0
	var elapsed := 0
	var changed := 0
	for origin: Vector2i in [Vector2i(40, 40), Vector2i(90, 120), Vector2i(160, 60)]:
		var rect := Rect2i(origin + GEN_RECT.position, GEN_RECT.size)
		var stats := {}
		var roads: Dictionary[Vector2i, int] = {}
		var routed: Dictionary[String, bool] = {}
		var start := Time.get_ticks_msec()
		RoadNetwork.extend(world, rect, legal, roads, routed, stats)
		elapsed += Time.get_ticks_msec() - start
		road_tiles += roads.size()
		routes += stats.get("routes", 0)
		skipped += stats.get("skipped", 0)

		for spot in roads:
			if not legal.has(roads[spot]):
				illegal += 1
			if world.has_town(spot):
				on_towns += 1
			# Every edge of a road tile must meet another road or a town: routes run from town to town whole.
			for edge in HexGrid.mask_edges(roads[spot]):
				var other := HexGrid.neighbor(spot, edge)
				var joined: bool = roads.has(other) and (roads[other] & (1 << HexGrid.opposite(edge))) != 0
				if not (joined or world.has_town(other)):
					dangling += 1
		strays += _stray_road_groups(roads, world)
		unrouted += _unrouted_links(world, roads, rect)

		var again: Dictionary[Vector2i, int] = {}
		RoadNetwork.extend(world, rect, legal, again, {} as Dictionary[String, bool])
		_check(again == roads, "same world and rect give the same roads")

		# Growing the map only ever adds to the roads already laid, so nothing the player has seen moves.
		var grown := roads.duplicate()
		RoadNetwork.extend(world, rect.grow(10), legal, grown, routed, {})
		for spot: Vector2i in roads:
			if grown[spot] & roads[spot] != roads[spot]:
				changed += 1
		_check(grown.size() > roads.size(), "a bigger window brings more roads")

	print("Roads over 3 windows: %d routes (%d skipped), %d tiles, %d ms" % [routes, skipped, road_tiles, elapsed])
	_check(illegal == 0, "every road mask is a shape the sprites have (%d bad)" % illegal)
	_check(on_towns == 0, "no road on a town spot (%d)" % on_towns)
	_check(dangling == 0, "every road edge meets a road or a town (%d loose)" % dangling)
	_check(changed == 0, "growing the map never takes an edge off a road already laid (%d changed)" % changed)
	_check(strays == 0, "every road leads to a town (%d groups that don't)" % strays)
	_check(unrouted == 0, "linked towns in the window are joined by road (%d missing)" % unrouted)
	_check(routes > 0 and road_tiles > 0, "roads were built at all")
	return true


## Groups of connected road tiles that reach no town at all.
func _stray_road_groups(roads: Dictionary, world: TownWorld) -> int:
	var seen := {}
	var strays := 0
	for start in roads:
		if seen.has(start):
			continue
		seen[start] = true
		var queue: Array[Vector2i] = [start]
		var leads_somewhere := false
		var i := 0
		while i < queue.size():
			var spot := queue[i]
			i += 1
			for edge in HexGrid.mask_edges(roads[spot]):
				var other := HexGrid.neighbor(spot, edge)
				if world.has_town(other):
					leads_somewhere = true
				elif roads.has(other) and not seen.has(other):
					seen[other] = true
					queue.append(other)
		if not leads_somewhere:
			strays += 1
	return strays


## Links whose two towns both sit in the window but have no chain of road tiles between them.
func _unrouted_links(world: TownWorld, roads: Dictionary, rect: Rect2i) -> int:
	var missing := 0
	var checked := {}
	for spot in world.towns():
		if not rect.has_point(spot):
			continue
		for other in world.connections(spot):
			if not rect.has_point(other):
				continue
			var key := "%s%s" % ([spot, other] if spot < other else [other, spot])
			if checked.has(key):
				continue
			checked[key] = true
			if not _roads_join(roads, spot, other):
				missing += 1
	return missing


func _roads_join(roads: Dictionary, from_town: Vector2i, to_town: Vector2i) -> bool:
	var queue: Array[Vector2i] = []
	var seen := {}
	for edge in HexGrid.EDGES:
		var cell := HexGrid.neighbor(from_town, edge)
		if roads.has(cell) and (roads[cell] & (1 << HexGrid.opposite(edge))) != 0:
			seen[cell] = true
			queue.append(cell)
	var i := 0
	while i < queue.size():
		var spot := queue[i]
		i += 1
		for edge in HexGrid.mask_edges(roads[spot]):
			var other := HexGrid.neighbor(spot, edge)
			if other == to_town:
				return true
			if roads.has(other) and not seen.has(other) and (roads[other] & (1 << HexGrid.opposite(edge))) != 0:
				seen[other] = true
				queue.append(other)
	return false


func _weights_for(cell: Vector2i, layout: Dictionary[Vector2i, String]) -> Dictionary[String, float]:
	var envs: Dictionary[Vector2i, String] = {}
	var regions := EnvironmentGenerator.Regions.new()
	for placed in layout:
		envs[placed] = layout[placed]
		regions.add(placed, envs)
	return EnvironmentGenerator.choice_weights(cell, envs, regions)



## The map on disk: written, read back and drawn again exactly as it was. Nothing on the map may
## change -- not the land, not the roads, not the settlements, not the fog -- so the round trip is
## checked cell by cell rather than by spot checks, and every refusal is checked to leave the file
## alone.
## The Gollux cave: none before a wall is broken, then one a world, a few steps past the wall tile
## broken -- never on a wall's ring or a settlement -- and a set piece: no chest, no modifiers, no
## farming, no road through it, named for the cave, entered only stood on, and saved with the map.
func _test_the_cave() -> bool:
	_clear_map_save()
	var map: HexMap = load("res://Scenes/Map/hex_map.tscn").instantiate()
	root.add_child(map)
	var view := MapBuilder.create(map, TownWorld.generate(WORLD_SEED), Vector2i(128, 128), 99)
	_check(not view.place_cave(view.breach) and view.cave == HexMap.NO_CELL, "no cave while no wall has been broken")
	var reach := MapBuilder.START_LAND_RADIUS + MapBuilder.WALL_STEP
	var breach := _broken_wall(view)
	_check(view.place_cave(breach), "one goes down once a wall is broken")
	var cave := view.cave
	_check(_beside_breach(view, breach),
			"a few steps past the wall tile broken, off the walls and the settlements (%s, %d steps)"
			% [cave, HexGrid.distance(breach, cave)])
	_check(not view.place_cave(-breach) and view.cave == cave, "and only one a world")

	_check(not view.is_home(cave), "a homecoming cannot land on it unseen")
	# The wall down, so the cave's land is the player's, and all of it charted.
	view.land_radius = reach
	view._cover()
	view.reveal_all()
	_check(not view.can_farm(cave) and not view.has_chest(cave) and view.mods_of(cave).is_empty()
			and view.road_at(cave) == 0 and view.best_farm() != cave,
			"a set piece: no run, no chest, no modifiers, no road through it")
	_check(view.name_of(cave).get_slice(" ", 1) in TileNames.CAVE_FEATURES,
			"named for the cave (%s)" % view.name_of(cave))
	_check(view.is_home(cave) and cave in view.homes(), "charted, the fortuneteller's homecoming can land on it")
	_check(not view.can_enter_cave(cave), "entered only by the player standing on it")
	view.player_cell = cave
	_check(view.can_enter_cave(cave) and not view.can_enter_cave(MapBuilder.CENTER), "and then only there")
	if ResourceLoader.exists(HexMap.CAVE_ART % view.env_at(cave)):
		_check(map.towns.has_node(HexMap.CAVE_NODE), "its mouth is drawn over its tile")

	_check(view.to_save().save(TEST_MAP_PATH), "the map with a cave writes itself")
	var problem: Array = []
	var save := MapSave.load_from(TEST_MAP_PATH, problem, MapSave.fingerprint(map.tileset))
	_check(save != null and save.cave == cave, "and the cave comes back off the save")
	if save != null:
		var other: HexMap = load("res://Scenes/Map/hex_map.tscn").instantiate()
		root.add_child(other)
		_check(MapBuilder.restore(other, TownWorld.from_dict(save.towns), save).cave == cave,
				"where the restored map puts it")
		other.queue_free()
		save.cave = HexMap.NO_CELL
		save.save(TEST_MAP_PATH)
		_check(MapSave.load_from(TEST_MAP_PATH, problem).cave == HexMap.NO_CELL, "and a world with none has none")

	# Wherever the seed puts it, it keeps beside the breach.
	var strays := 0
	for seed_value in 8:
		var world := MapBuilder.create(map, TownWorld.generate(WORLD_SEED), Vector2i(128, 128), 1000 + seed_value)
		var broken := _broken_wall(world, seed_value)
		if not world.place_cave(broken) or not _beside_breach(world, broken):
			strays += 1
	_check(strays == 0, "every seed keeps it beside the breach (%d strays)" % strays)
	map.queue_free()
	_clear_map_save()
	return true


## The first wall broken at one of its tiles (the `nth` round it), as `MapBuilder.chart` breaks it: the
## land moved out a wall step. Returns that tile.
func _broken_wall(view: MapBuilder, nth := 0) -> Vector2i:
	var wall := FortuneTeller.scour_cells(MapBuilder.CENTER, view.land_radius + 1).filter(view.is_wall)
	view.land_radius += view.wall_step
	return wall[nth * 7 % wall.size()]


## Whether the cave stands where a wall broken at `breach` puts it: within `CAVE_NEAR` steps, past the
## wall, on the land it opened, off every wall's ring and every settlement.
func _beside_breach(view: MapBuilder, breach: Vector2i) -> bool:
	var cave := view.cave
	return HexGrid.distance(breach, cave) <= MapBuilder.CAVE_NEAR and view.is_land(cave) \
			and HexGrid.distance(MapBuilder.CENTER, cave) > HexGrid.distance(MapBuilder.CENTER, breach) \
			and not view.on_wall_ring(cave) and not view.towns.has_town(view.origin + cave)


## Two things only an old save still needs, each kept by a few lines nothing else runs: the words the
## states were written in before "discover" became "chart" (`MapSave.OLD_STATE_NAMES`), and the tiles of
## a save from before tiles were named, which `MapBuilder.restore` names as it loads.
func _test_old_saves() -> bool:
	_clear_map_save()
	var map: HexMap = load("res://Scenes/Map/hex_map.tscn").instantiate()
	root.add_child(map)
	var view := MapBuilder.create(map, TownWorld.generate(WORLD_SEED), Vector2i(128, 128), 99)
	view.chart(HexGrid.neighbor(MapBuilder.CENTER, HexGrid.Edge.E))
	map.player.finish_walk()
	var now := view.to_save()
	now.save(TEST_MAP_PATH)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TEST_MAP_PATH))
	var old_words := (data["states"] as Array).map(func(state: String) -> String:
		var old: Variant = MapSave.OLD_STATE_NAMES.find_key(state)
		return state if old == null else str(old))
	_check(old_words != data["states"], "the states had other words once (%s)" % [old_words])
	data["states"] = old_words
	data["version"] = 1
	data.erase("names")
	var file := FileAccess.open(TEST_MAP_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	var problem: Array = []
	var old := MapSave.load_from(TEST_MAP_PATH, problem, MapSave.fingerprint(map.tileset))
	_check(old != null and problem.is_empty(), "a save in the old words still loads (%s)" % [problem])
	if old != null:
		_check(old.states == now.states, "with what was discovered read as charted, and the rest as it was")
		_check(old.names.is_empty() and not now.names.is_empty(), "a save from before tiles were named carries no names")
		var restored := MapBuilder.restore(map, TownWorld.from_dict(old.towns), old)
		_check(restored.to_save().names == now.names, "and every tile it has seen is named as it loads")
	map.queue_free()
	_clear_map_save()
	return true


## What is on the map the moment a wall falls and the cave goes down, without a reload to put it right.
## The fallen wall's own ring is land from then on, so a chest on it is drawn there and then; and the
## cave, put down on a tile the breach has just shown, takes that tile's name and the chest off it.
## The seed and the wall tile are a world where both happen -- a chest on the ring, and the cave on a
## chest's tile -- and the checks of that say so if it ever stops being true.
func _test_what_a_fall_draws() -> bool:
	var map: HexMap = load("res://Scenes/Map/hex_map.tscn").instantiate()
	root.add_child(map)
	var wall := Vector2i(4, -12)
	# The whole wall in sight before it falls.
	var view := MapBuilder.create(map, TownWorld.generate(WORLD_SEED), Vector2i(128, 128), 7)
	view.reveal_all()
	var ring := FortuneTeller.scour_cells(MapBuilder.CENTER, view.land_radius + 1).filter(view.is_wall)
	_check(wall in ring and view.chart(wall) >= 0, "the wall is broken at %s" % wall)
	map.player.finish_walk()
	var ring_chests := ring.filter(view.has_chest)
	_check(not ring_chests.is_empty(), "this world has a chest on the fallen wall's ring")
	_check(ring_chests.all(func(cell: Vector2i) -> bool: return cell in _chests_drawn(map)),
			"a chest on the fallen wall's ring is drawn as the wall falls (%s)" % [ring_chests])

	# The same world again with nothing past the wall seen until it falls: the dev's skip charts the whole
	# way to the wall, and the land round the breach comes out of the fog as the land it now is.
	view = MapBuilder.create(map, TownWorld.generate(WORLD_SEED), Vector2i(128, 128), 7)
	var to_the_wall := view.land_radius + 1
	view.dark_reach = func() -> int: return to_the_wall
	_check(view.chart(wall, MapBuilder.CAVE_NEAR) > 0, "the wall is broken again, in the dark")
	map.player.finish_walk()
	var named := view.to_save().names.duplicate()
	var chests := _chests_drawn(map)
	_check(view.place_cave(view.breach), "the cave goes down beside the breach")
	var cave := view.cave
	# Read before anything asks for the name, which would give it one.
	var carried: Variant = view.to_save().names.get(cave)
	_check(named.has(cave) and cave in chests, "on a tile already seen and named, a chest drawn on it (%s)" % cave)
	_check(view.name_of(cave).get_slice(" ", 1) in TileNames.CAVE_FEATURES and view.name_of(cave) != named.get(cave),
			"the tile is called after the cave from then on (%s, was %s)" % [view.name_of(cave), named.get(cave)])
	_check(carried == view.name_of(cave), "which is the name the save carries, unasked (%s)" % [carried])
	_check(not view.has_chest(cave) and not (cave in _chests_drawn(map)), "and the chest's picture is off it")
	map.queue_free()
	return true


## The cells a chest's picture stands on, read off the map's own sprites; one being freed is gone already.
func _chests_drawn(map: HexMap) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for chest in map.chests.get_children():
		if chest is Sprite2D and not chest.is_queued_for_deletion():
			cells.append(map.ground_layer.local_to_map(chest.position))
	return cells


func _test_map_saving() -> bool:
	_clear_map_save()
	var map: HexMap = load("res://Scenes/Map/hex_map.tscn").instantiate()
	root.add_child(map)
	var world := TownWorld.generate(WORLD_SEED)
	var town: Vector2i = world.towns().filter(func(spot: Vector2i) -> bool:
			return spot.x > 20 and spot.y > 20 and spot.x < 230 and spot.y < 230)[0]
	var origin := Vector2i(town.x, town.y & ~1)
	var view := MapBuilder.create(map, world, origin, 99)

	# Walk somewhere, so the save holds a half-explored map rather than the seven starting tiles.
	for step in 6:
		var ahead := Vector2i(view.player_cell.x + 1, 0)
		if view.can_chart(ahead):
			view.chart(ahead)
			map.player.finish_walk()
	_check(view.player_cell != MapBuilder.CENTER, "the player has walked off the middle of the map")

	var before := _map_fingerprint(map, view)
	_check(view.to_save().save(TEST_MAP_PATH), "the map writes itself to disk")

	var problem: Array = []
	var save := MapSave.load_from(TEST_MAP_PATH, problem, MapSave.fingerprint(map.tileset))
	_check(save != null and problem.is_empty(), "and reads back without complaint")
	if save == null:
		map.queue_free()
		return true

	# A fresh HexMap, so nothing of the first drawing can be left standing behind the second.
	var other: HexMap = load("res://Scenes/Map/hex_map.tscn").instantiate()
	root.add_child(other)
	var restored := MapBuilder.restore(other, TownWorld.from_dict(save.towns), save)
	_check(restored.rect == view.rect, "the restored map covers the same window")
	_check(restored.land_radius == view.land_radius, "with the wall where it was")
	# A save from before the wall: the wall goes past the farthest tile the player has seen.
	_check(MapBuilder.migrated_radius({}) == MapBuilder.START_LAND_RADIUS
			and MapBuilder.migrated_radius({Vector2i(MapBuilder.START_LAND_RADIUS, 0): 2})
					== MapBuilder.START_LAND_RADIUS
			and MapBuilder.migrated_radius({Vector2i(MapBuilder.START_LAND_RADIUS + 3, 0): 1,
					Vector2i(MapBuilder.START_LAND_RADIUS + 2 * MapBuilder.WALL_STEP, 0): 0})
					== MapBuilder.START_LAND_RADIUS + MapBuilder.WALL_STEP
			and MapBuilder.migrated_radius({Vector2i(MapBuilder.START_LAND_RADIUS + MapBuilder.WALL_STEP + 1, 0): 1})
					== MapBuilder.START_LAND_RADIUS + 2 * MapBuilder.WALL_STEP,
			"an old save's wall goes on the first ring past what was seen")
	_check(restored.player_cell == view.player_cell, "with the player where they were left")
	_check(restored.start_town == view.start_town, "and the same first town")
	_check(_map_fingerprint(other, restored) == before, "and every cell of it comes back identical")
	# Cell by cell over the window says nothing about cells outside it, and the bulk draw writes
	# straight to the layers rather than through _show's guard.
	_check(other.ground_layer.get_used_cells().size() == map.ground_layer.get_used_cells().size(),
			"with nothing drawn that was not drawn before (%d vs %d)"
			% [other.ground_layer.get_used_cells().size(), map.ground_layer.get_used_cells().size()])
	_check(other.road_layer.get_used_cells().size() == map.road_layer.get_used_cells().size(),
			"and the same roads on it")
	var fog_before := map.fog.cells()
	var fog_after := other.fog.cells()
	fog_before.sort()
	fog_after.sort()
	_check(fog_before == fog_after, "the fog lies over exactly the tiles it did (%d vs %d)"
			% [fog_before.size(), fog_after.size()])

	# Names come out of the save rather than being worked out again, which is the whole reason they
	# are written down: the tables could change under a player and the place must not be renamed.
	var kept := 0
	for cell: Vector2i in view.to_save().names:
		kept += 1
		_check(restored.name_of(cell) == view.name_of(cell),
				"%s comes back as %s" % [cell, view.name_of(cell)])
	_check(kept > 0, "the save carried names at all (%d)" % kept)

	_check(_test_saved_settlements(restored, view) == true, "saved settlement tests ran to the end")
	_check(_test_restored_growth(other, restored, before) == true, "restored growth tests ran to the end")
	_check(_test_save_refusals(map) == true, "save refusal tests ran to the end")

	# The legend the state rows are written through has to line up with the enum it spells, or a
	# save reads its own fog back as something else.
	_check(MapSave.STATE_NAMES.size() == MapBuilder.State.size(),
			"every state has a name in the save's legend")
	for state_name: String in MapBuilder.State:
		_check(MapSave.STATE_NAMES[MapBuilder.State[state_name]] == state_name.to_lower(),
				"%s sits at its own value in the legend" % state_name)

	map.queue_free()
	other.queue_free()
	_clear_map_save()
	return true


## Everything about one cell that a save has to bring back, for every cell of the window: what the
## land is, what is drawn on it, what the player knows about it, and what it would fight on.
func _map_fingerprint(map: HexMap, view: MapBuilder) -> Dictionary:
	var fingerprint := {}
	for y in range(view.rect.position.y, view.rect.end.y):
		for x in range(view.rect.position.x, view.rect.end.x):
			var cell := Vector2i(x, y)
			var info := map.get_tile_info(cell)
			fingerprint[cell] = [view.state(cell), view.env_at(cell), view.road_at(cell),
					view.area_variant(cell), info.get("name", ""), info.get("road", ""),
					info.get("blends", [])]
	return fingerprint


## The settlements come out of the save, not out of a seed. Restoring against a town world built
## from a different seed must change nothing: if it did, the towns would be being regenerated.
func _test_saved_settlements(restored: MapBuilder, view: MapBuilder) -> bool:
	var moved := 0
	for y in range(view.rect.position.y, view.rect.end.y):
		for x in range(view.rect.position.x, view.rect.end.x):
			var spot := view.origin + Vector2i(x, y)
			if restored.towns.tier_at(spot) != view.towns.tier_at(spot):
				moved += 1
	_check(moved == 0, "every settlement in the window came back where it was (%d moved)" % moved)

	# And the world itself survives a round trip whole, links and all, in both directions.
	var world := TownWorld.generate(WORLD_SEED + 1)
	var copy := TownWorld.from_dict(world.to_dict())
	_check(copy != null and copy.towns().size() == world.towns().size(),
			"a town world round trips with all of its towns")
	var wrong_tier := 0
	var wrong_links := 0
	for spot in world.towns():
		if copy.tier_at(spot) != world.tier_at(spot):
			wrong_tier += 1
		var was := world.connections(spot)
		var now := copy.connections(spot)
		was.sort()
		now.sort()
		if was != now:
			wrong_links += 1
		for other in was:
			if not copy.are_connected(other, spot):
				wrong_links += 1  # A link is symmetric, and both halves have to come back.
	_check(wrong_tier == 0, "every town keeps its tier (%d wrong)" % wrong_tier)
	_check(wrong_links == 0, "and its links, both ways round (%d wrong)" % wrong_links)
	return true


## A restored map is a working map: its wall still falls, and the growth still leaves what the player
## has already seen alone.
func _test_restored_growth(map: HexMap, view: MapBuilder, before: Dictionary) -> bool:
	var was := view.rect
	view.reveal_all()
	var wall := Vector2i(view.land_radius + 1, 0)
	_check(view.chart(wall) >= 0, "the restored map's wall can be beaten")
	map.player.finish_walk()
	_check(view.rect.end.x > was.end.x, "and the map grows when it falls")

	var changed := 0
	for cell: Vector2i in before:
		if before[cell][1] != view.env_at(cell) or before[cell][2] != view.road_at(cell):
			changed += 1
	_check(changed == 0, "the land it was restored with is untouched by the growth (%d changed)" % changed)

	var ungenerated := 0
	for y in range(view.rect.position.y, view.rect.end.y):
		for x in range(view.rect.position.x, view.rect.end.x):
			if view.env_at(Vector2i(x, y)) == "":
				ungenerated += 1
	_check(ungenerated == 0, "and the new land is generated like any other (%d missing)" % ungenerated)
	return true


## A save that cannot be honoured is refused, and -- the half that matters -- is left on disk
## exactly as it was. Overwriting is how a save gets eaten, and the build that wrote it can still
## read it.
func _test_save_refusals(map: HexMap) -> bool:
	var problem: Array = []
	var sheet := MapSave.fingerprint(map.tileset)
	var good := FileAccess.get_file_as_string(TEST_MAP_PATH)
	_clear_map_save()
	_check(MapSave.load_from(TEST_MAP_PATH, problem, sheet) == null and problem.is_empty(),
			"no file at all is a first run, not a refusal")

	var cases: Array = [
			["{ not a save file at all", "a file that is not JSON"],
			["{\"version\": 99}", "a save from a newer build"],
			["{\"version\": 1, \"sheet\": \"%s\"}" % sheet, "a save with no window"],
			[good.replace(sheet, "0" + sheet.substr(1)), "a save drawn with other tiles"]]
	# The save itself with one thing in it the wrong shape: still a file, still JSON, and refused with a
	# reason all the same -- a null with none would pass for a first run and be written over.
	var whole: Dictionary = JSON.parse_string(good)
	var no_legend: Dictionary = (whole["towns"] as Dictionary).duplicate()
	no_legend.erase("tiers")
	var bent_towns: Dictionary = (whole["towns"] as Dictionary).duplicate()
	bent_towns["spots"] = [[1], 2, 0]
	for bent: Array in [["version", [MapSave.VERSION]], ["world_seed", {}], ["origin", "here"], ["cave", 7],
			["rect", [[0], 0, 1, 1]], ["towns", no_legend], ["towns", bent_towns], ["environments", 5],
			["environments", []], ["states", null], ["roads", [[1], 2, 3]], ["routed_links", null]]:
		var data := whole.duplicate()
		data[bent[0]] = bent[1]
		cases.append([JSON.stringify(data), "a save whose %s is %s" % [bent[0], JSON.stringify(bent[1]).left(40)]])
	for bad: Array in cases:
		var file := FileAccess.open(TEST_MAP_PATH, FileAccess.WRITE)
		file.store_string(str(bad[0]))
		file.close()
		problem = []
		_check(MapSave.load_from(TEST_MAP_PATH, problem, sheet) == null and not problem.is_empty(),
				"%s is refused" % bad[1])
		_check(FileAccess.get_file_as_string(TEST_MAP_PATH) == str(bad[0]),
				"and left on disk untouched")

	# A map drawn before the borders were widened reads under the sheet that widened them, and no other.
	var older: String = MapSave.WIDENED_SHEETS.keys()[0]
	var widened_file := FileAccess.open(TEST_MAP_PATH, FileAccess.WRITE)
	widened_file.store_string(good.replace(sheet, older))
	widened_file.close()
	problem = []
	_check(MapSave.load_from(TEST_MAP_PATH, problem, MapSave.WIDENED_SHEETS[older]) != null and problem.is_empty(),
			"a save from before the borders were widened still loads")
	problem = []
	_check(MapSave.load_from(TEST_MAP_PATH, problem, "0" + sheet.substr(1)) == null and not problem.is_empty(),
			"but not under any other sheet")
	_clear_map_save()
	return true


## Cleared at the *start* of what uses them as well as the end: the scene writes its map from
## _exit_tree, which fires as the tree comes down, so a run always leaves one behind and only the
## next run starting clean can be relied on.
func _clear_map_save() -> void:
	for path in [TEST_MAP_PATH, SCRATCH_INVENTORY]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## The whole way round, through the scene that owns the save: play a little, close the game, open it
## again, and find the same map. The round trip above checks MapBuilder and MapSave against each
## other; this checks the wiring between them -- that _exit_tree writes, that _ready reads, and that
## the seed guard lets a save of the world it asks for through.
func _test_the_map_comes_back() -> bool:
	_clear_map_save()
	var main: Node = _open_game()
	for i in 3:
		await process_frame

	# Take a tile, which is what a session of this game consists of.
	var taken := Vector2i(1, 0)
	main.view.chart(taken)
	main.map.player.finish_walk()
	await process_frame
	var before := _map_fingerprint(main.map, main.view)
	var was_rect: Rect2i = main.view.rect
	_check(main.view.player_cell == taken, "the player took a tile before the game was closed")

	# The hero's badge: down while they are on screen, up once the map is dragged off them, and its
	# press brings the camera back.
	_check(not main._hero_pointer.visible, "no badge points at a hero on screen")
	main._on_map_dragged(Vector2(-5000, 0))
	await process_frame
	_check(main._hero_pointer.visible, "the hero's badge is up once the map is dragged off them")
	var animations := Settings.animations
	Settings.animations = Settings.Anim.NONE
	(main._hero_pointer.get_child(main._hero_pointer.get_child_count() - 1) as Button).pressed.emit()
	Settings.animations = animations
	await process_frame
	_check(not main._hero_pointer.visible, "and pressing it brings the camera back over them")

	main.queue_free()  # _exit_tree writes the map.
	await process_frame
	_check(FileAccess.file_exists(TEST_MAP_PATH), "closing the game leaves a map on disk")

	var reopened: Node = _open_game()
	for i in 3:
		await process_frame
	_check(reopened.view.player_cell == taken, "reopening it stands the player back where they were")
	_check(reopened.view.rect == was_rect, "on a map covering the same window")
	_check(_map_fingerprint(reopened.map, reopened.view) == before, "with every cell of it unchanged")

	# And a seed asking for another world is a deliberate request, which wins over the save.
	reopened.queue_free()
	await process_frame
	var elsewhere: Node = _open_game(MapBuilder.CENTER.x + 4242)
	for i in 3:
		await process_frame
	_check(elsewhere.view.player_cell == MapBuilder.CENTER,
			"a different map seed starts that world instead of loading the save")
	elsewhere.queue_free()
	await process_frame
	_clear_map_save()

	# An inventory that cannot be read stops the game as a bad map does: nothing is generated, and
	# closing the window writes over neither file.
	var file := FileAccess.open(SCRATCH_INVENTORY, FileAccess.WRITE)
	file.store_string("{ not a save")
	file.close()
	var refused: Node = _open_game()
	for i in 3:
		await process_frame
	_check(refused.view == null, "a corrupt inventory builds no map")
	refused.queue_free()
	await process_frame
	_check(FileAccess.get_file_as_string(SCRATCH_INVENTORY) == "{ not a save", "and is left untouched")
	_check(not FileAccess.file_exists(TEST_MAP_PATH), "and no map is written beside it")
	_clear_map_save()
	return true


## The game as the player starts it, pointed away from their own two saves.
func _open_game(map_seed := 7) -> Node:
	var main: Node = load("res://Scenes/main_scene.tscn").instantiate()
	main.world_seed = WORLD_SEED
	main.map_seed = map_seed
	main.inventory_path = SCRATCH_INVENTORY
	main.map_path = TEST_MAP_PATH
	root.add_child(main)
	return main
