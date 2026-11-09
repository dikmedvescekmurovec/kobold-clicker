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
	_check(_test_tile_levels() == true, "tile level tests ran to the end")
	_report("generation")


## Seeds generate what they always generated: the environments of a window and the town world. (The
## hex map's own digest went with it on 2026-11-06; the chart's are `test_chart`'s.)
func _test_golden_seeds() -> bool:
	for seed_value: int in GOLDEN:
		var got := {
			"envs": _spell_cells(EnvironmentGenerator.generate(GEN_RECT, seed_value), GEN_RECT),
			"towns": _spell_towns(TownWorld.generate(seed_value).to_dict()),
		}
		for part: String in got:
			var digest: String = got[part].sha256_text()
			_check(digest == GOLDEN[seed_value][part],
					"seed %d generates the %s it always did (%s)" % [seed_value, part, digest])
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


## Two things written only in prose. `FortuneTeller.scour_cells` hands out the chart's diamond row by row,
## each row from the west (`HexMap.near`). And the walls stand on level-band edges, which is what makes
## the land past a wall a level above the land inside it.
func _test_orders_and_edges() -> bool:
	var cells := FortuneTeller.scour_cells(Vector2i(3, 5), 1)
	_check(cells == ([Vector2i(3, 4), Vector2i(2, 5), Vector2i(3, 5), Vector2i(4, 5), Vector2i(3, 6)] as Array[Vector2i]),
			"a scour's cells come row by row, each row from the west (%s)" % [cells])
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


## A node's level is its column, never under 1; its item level comes in even bands of `LEVEL_TILES`
## columns, the ceiling on what can drop there.
func _test_tile_levels() -> bool:
	_check(MapBuilder.level_of(MapBuilder.CENTER) == 1, "the start is level 1")
	for steps in range(1, 40):
		_check(MapBuilder.level_of(Vector2i(steps * TILES, 5)) == steps, "column %d is level %d" % [steps, steps])
	_check(MapBuilder.item_level_of(MapBuilder.CENTER) == 1, "the start deals item level 1")

	# Band n starts exactly at `first_step(n)` and is exactly LEVEL_TILES wide. This is the whole curve:
	# if it holds out to level 10 it holds everywhere, because the formula has no other moving part.
	for n in range(1, 11):
		var starts := MapBuilder.first_step(n)
		for steps in range(starts, starts + MapBuilder.LEVEL_TILES):
			_check(MapBuilder.item_level_of(Vector2i(steps * TILES, 0)) == n,
					"%d steps out is level %d, not %d" % [steps, n, MapBuilder.item_level_of(Vector2i(steps * TILES, 0))])
		_check(MapBuilder.item_level_of(Vector2i((starts - 1) * TILES, 0)) == n - 1 if n > 1 else true,
				"the tile before band %d belongs to the one under it" % n)

	# The same answer anywhere across a column, because it is a function of depth and nothing else.
	for lateral in [-40, -3, 0, 7, 55]:
		for steps in range(0, 30):
			_check(MapBuilder.item_level_of(Vector2i(steps * TILES, lateral)) == MapBuilder.item_level_of(Vector2i(steps * TILES, 0)),
					"depth %d is one level across the chart (lateral %d)" % [steps, lateral])

	# Never falls as the walk gets longer, and never jumps: one step can cost at most one level, which
	# is what lets the number on the panel mean anything as the player moves.
	for steps in range(1, 60):
		var here := MapBuilder.item_level_of(Vector2i(steps * TILES, 0))
		var back := MapBuilder.item_level_of(Vector2i((steps - 1) * TILES, 0))
		_check(here == back or here == back + 1, "step %d went from level %d to %d" % [steps, back, here])
	for cell: Vector2i in [Vector2i(4, 4), Vector2i(7, 0), Vector2i(-3, 6)]:
		for next in HexGrid.neighbors(cell):
			_check(absi(MapBuilder.item_level_of(cell) - MapBuilder.item_level_of(next)) <= 1,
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
	_check(TownWorld.RING == MapBuilder.WALL_STEP and TownWorld.FIRST_RING == MapBuilder.START_LAND_RADIUS,
			"TownWorld's ring is MapBuilder's")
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
	for cell in FortuneTeller.scour_cells(Vector2i.ZERO, 5):
		if HexGrid.distance(Vector2i.ZERO, cell) == 5:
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


func _weights_for(cell: Vector2i, layout: Dictionary[Vector2i, String]) -> Dictionary[String, float]:
	var envs: Dictionary[Vector2i, String] = {}
	var regions := EnvironmentGenerator.Regions.new()
	for placed in layout:
		envs[placed] = layout[placed]
		regions.add(placed, envs)
	return EnvironmentGenerator.choice_weights(cell, envs, regions)


