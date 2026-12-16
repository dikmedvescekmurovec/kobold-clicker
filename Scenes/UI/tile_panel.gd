class_name TilePanel
extends RefCounted
## The tile panel against the right edge: the selected tile's name, kind and level, its lands, a
## settlement's services, the land's modifiers, the runes working on it with a row of the runes held, and
## an ice wall's unlocks, over the buttons that can be pressed. The main scene owns the one there is: it
## wires the buttons and the X (`closed`), says when the panel shows, and fills it as a tile is chosen (`fill`).

signal closed

## What a modifier's sentences wrap at, and the width of the scrolled column, so it never jumps as a
## name or a row comes and goes.
const MOD_WIDTH := 150.0
## The square an ice wall's unlock is drawn in.
const UNLOCK_ICON := 16
## `PAD` more padding round the body than a titled panel has, `GAP` between rows and twice that between
## the parts (the user: "give it more white space").
const PAD := 4
const GAP := 8
## What a settlement is called ahead of the tile's level, by `TownWorld.Tier`.
const SETTLEMENT_KINDS: Array[String] = ["Village", "Town", "Fortress"]
const CHART_TIP := "Fight for this tile and what lies behind it"
const FARM_TIP := "Fight here for as long as you like, for the loot"
## Chart's and Farm's tooltip while an overfull bag greys them, the cap (`Inventory.capacity`) written
## in, since the Packmule's Harness at IV moves it.
const ENCUMBERED_TIP := "Your bag is too heavy to fight with. Sell or discard gear until it holds %d or fewer"
const CAVE_TIP := "Go down to depth %d. Beat Gollux to go deeper: each depth won pays skulls"
## Between the rune row's squares: six `OrbSlot.SIDE` and five of these fit `MOD_WIDTH`.
const RUNE_GAP := int(MOD_WIDTH - 6 * OrbSlot.SIDE) / 5

var panel: VBoxContainer
var title: Label
## "Village · Level 4": how hard the tile fights and the ceiling on what drops there.
var level_label: Label
## "Item level 2" under it: what drops here rolls under (`MapBuilder.item_level_of`), the item filter's "Land"
## (the user's, 2026-12-09). Hidden on Gollux's cave, which drops no gear.
var item_level_label: Label
var env_rows := UITheme.vbox(GAP)
## A lair's lives, a boss's skull each, struck as he falls (the user's, 2026-11-08).
var lair_rows := UITheme.vbox(GAP)
var service_rows := UITheme.vbox(GAP)
var mod_rows := UITheme.vbox(GAP)
var rune_rows := UITheme.vbox(GAP)
var unlock_rows := UITheme.vbox(GAP)
var chart_button := UITheme.button("Chart", "LightButton", CHART_TIP)
var move_button := UITheme.button("Move here", "LightButton", "Walk to the selected tile")
var farm_button := UITheme.button("Farm", "LightButton", FARM_TIP)
## Green (`UITheme.GO_BUTTON`, as in town) is the main press alone (`main_button`), whichever it is.
var town_button := UITheme.button("Enter town", "LightButton", "Go inside and see what is traded here")
var cave_button := UITheme.button("Enter cave", "LightButton", "")
## Farm's place while a rune is picked (`rune`); the main scene spends it on the tile.
var rune_button := UITheme.button("Apply Rune", "LightButton", "")
## The rune picked in the row, or "". It stays picked from tile to tile until the last is spent or its
## square is pressed again (the user's, 2026-12-09), and is never saved.
var rune := ""
## Where the pages stand, in window pixels (`main_scene._pages_room`): the panel docks in it.
var room: Callable
## What the land on a cell does to its own fight (`main_scene._mods_of`).
var mods_of: Callable

var _map: HexMap
var _view: MapBuilder
var _inventory: Inventory
var _ui_scale: float
## What `update_buttons` last greyed the fights for (`watch_bag`).
var _was_encumbered := false
## The rune row's squares by rune, empty while the panel shows none.
var _slots := {}
## The picked or hovered rune's card, beside the panel across a window and over it held upright.
var _card := OrbCard.new()


## Built on `layer`, hidden until a tile is chosen.
func _init(layer: Node, map: HexMap, view: MapBuilder, inventory: Inventory, ui_scale: float) -> void:
	_map = map
	_view = view
	_inventory = inventory
	_ui_scale = ui_scale
	panel = UITheme.titled_panel("Tile", "Close and deselect the tile", closed.emit)
	panel.scale = Vector2(ui_scale, ui_scale)
	panel.hide()
	layer.add_child(panel)
	title = UITheme.title_of(panel)
	var rows := UITheme.body_of(panel)
	var body := panel.get_child(1) as PanelContainer
	var padded := body.get_theme_stylebox("panel").duplicate() as StyleBox
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		padded.set_content_margin(side, padded.get_content_margin(side) + PAD)
	body.add_theme_stylebox_override("panel", padded)
	rows.add_theme_constant_override("separation", GAP)
	level_label = UITheme.label("", Palette.TEXT_SOFT, true)
	rows.add_child(level_label)
	item_level_label = UITheme.label("", Palette.TEXT_SOFT, true)
	rows.add_child(item_level_label)
	# The parts scroll and the level and the buttons stay pinned: a fortress past the second wall
	# carries more rows than a 648 px window holds.
	var scroll := UITheme.scroll()
	rows.add_child(scroll)
	var scrolled := UITheme.vbox(GAP * 2, MOD_WIDTH)
	scroll.add_child(scrolled)
	for part: VBoxContainer in [lair_rows, env_rows, service_rows, mod_rows, rune_rows, unlock_rows]:
		scrolled.add_child(part)
	var buttons := UITheme.vbox(GAP)
	rows.add_child(buttons)
	Cursors.wear(chart_button, Cursors.SWORD)
	Cursors.wear(move_button, Cursors.BOOT)
	Cursors.wear(farm_button, Cursors.SWORD)
	for button: Button in [chart_button, move_button, rune_button, farm_button, town_button, cave_button]:
		buttons.add_child(button)
	# Added after the panel, so it is drawn over it (Scenes/UI/CLAUDE.md, "Add what overhangs last").
	_card.theme = UITheme.theme()
	_card.scale = Vector2(ui_scale, ui_scale)
	_card.hide()
	layer.add_child(_card)
	panel.visibility_changed.connect(_show_card)


## Everything the panel says about `cell`, `info` being what the map drew on it (nothing for a tile
## under the fog that can be taken blind).
func fill(cell: Vector2i, info: Dictionary) -> void:
	var spot := _view.origin + cell
	# The ice hides whatever land is under it, so a wall tile has no lands of its own.
	var weights: Dictionary = info.get("environments", {}) if _view.is_land(cell) else {}
	var parts := PackedStringArray()
	for env: String in weights:
		parts.append("%s %.1f%%" % [env, weights[env] * 100])
	var line := "Clicked %s (world %s): %s | %s" % [cell, spot, info.get("name", "fog"), ", ".join(parts)]
	if _view.towns.has_town(spot):
		line += " | town connected to %s" % [_view.towns.connections(spot)]
	print(line)
	# A tile is named as it comes out of the fog, and asking would name it now.
	var tile_name := _view.name_of(cell) if _view.seen(cell) else "Unknown land"
	title.text = tile_name if tile_name != "" else "Tile"
	var tier := _view.town_tier(cell) if _view.seen(cell) else -1
	var boss := _view.boss_at(cell) if _view.seen(cell) else ""
	var kind := SETTLEMENT_KINDS[tier] if tier != -1 else "Cave" if _is_cave(cell) \
			else "%s's Lair" % boss if boss != "" else ""
	level_label.text = ("%s · " % kind if kind != "" else "") + "Level %d" % _view.level_of(cell)
	item_level_label.text = "Item level %d" % MapBuilder.item_level_of(cell)
	item_level_label.visible = not _is_cave(cell)
	var lives: Array[Control] = []
	if boss != "":
		lives = _lives(cell)
	_put(lair_rows, lives)
	_put(env_rows, _lands(weights))
	_put(service_rows, _services(cell))
	_put(mod_rows, _mods(cell))
	show_runes(cell)
	_put(unlock_rows, _unlocks(cell))


## The runes' part alone: a rune spent on the tile, or a run's kills counting one down. The last of the
## picked rune spent puts it down.
func show_runes(cell: Vector2i) -> void:
	if rune != "" and _inventory.rune_count(rune) <= 0:
		rune = ""
	_put(rune_rows, _runes(cell))
	_show_card()


## Only the buttons that can be pressed are shown, never one that cannot, and none during a walk. An
## overfull bag greys the fights rather than hiding them, with the reason on each.
func update_buttons() -> void:
	var cell := _map.selected_cell
	chart_button.visible = _view.can_chart(cell)
	move_button.visible = _view.can_move_to(cell)
	rune_button.visible = rune != "" and _rune_ground(cell)
	if rune_button.visible:
		var why := RuneTable.why_not(rune, _own(cell), _inventory.rune_work(_view.origin + cell))
		rune_button.disabled = why != ""
		rune_button.tooltip_text = why
	farm_button.visible = _view.can_farm(cell) and _inventory.farm_unlocked() and not rune_button.visible
	_was_encumbered = _inventory.encumbered()
	for fight: Array in [[chart_button, CHART_TIP], [farm_button, FARM_TIP]]:
		var button: Button = fight[0]
		button.disabled = _was_encumbered
		button.tooltip_text = ENCUMBERED_TIP % _inventory.capacity() if _was_encumbered else fight[1]
	# Stood on, or a settlement Move here could reach: the press walks there first.
	town_button.visible = _view.can_visit(cell) or (move_button.visible and _view.town_tier(cell) != -1)
	cave_button.visible = _view.can_enter_cave(cell)
	cave_button.tooltip_text = CAVE_TIP % (_inventory.dungeon_depth + 1)
	var main := main_button()
	for button: Button in [chart_button, move_button, rune_button, farm_button, town_button, cave_button]:
		button.theme_type_variation = UITheme.GO_BUTTON if button == main else "LightButton"
	place()


## The press drawn green, which a second tap on the selected tile makes (the user's, 2026-11-08) unless
## it is Apply Rune (`main_scene._on_tile_reclicked`): the first shown and live of Enter town or cave,
## Chart, Move here, Apply Rune, Farm. Null for none.
func main_button() -> Button:
	for button: Button in [town_button, cave_button, chart_button, move_button, rune_button, farm_button]:
		if button.visible and not button.disabled:
			return button
	return null


## Every frame: the bag is emptied from several pages (a discard, a sale, Clear level), so the cap is
## watched here rather than wired to each, and the fight buttons come back the moment it is under.
## `encumbered` is the main scene's, off the capacity it keeps from the last save.
func watch_bag(encumbered: bool) -> void:
	if encumbered != _was_encumbered:
		update_buttons()


## Top-right, as tall as it holds (the user's, 2026-10-29). Run whenever a row or a button comes or goes:
## the column's size is its contents'.
func place() -> void:
	panel.reset_size()
	UITheme.dock(panel, room.call(), _ui_scale, UITheme.Dock.RIGHT, place, true)


## A part's rows swapped for `rows`. An empty part is hidden, or it would still take its gap.
func _put(part: VBoxContainer, rows: Array[Control]) -> void:
	UITheme.clear(part)
	for row: Control in rows:
		part.add_child(row)
	part.visible = not rows.is_empty()


## Whether `cell` is this world's cave, as far as the player can tell: seen, and not under the ice.
func _is_cave(cell: Vector2i) -> bool:
	return cell == _view.cave and _view.seen(cell) and _view.is_land(cell)


## One row per environment on the tile, its share written only where it has to share it.
func _lands(weights: Dictionary) -> Array[Control]:
	var rows: Array[Control] = []
	var envs := weights.keys()
	envs.sort_custom(func(a: String, b: String) -> bool: return weights[a] > weights[b])
	for env: String in envs:
		var text := HexTileset.env_name(env)
		if envs.size() > 1:
			text += " %d%%" % round(weights[env] * 100.0)
		rows.append(_named(_map.tileset.env_icon(env), text))
	return rows


## What the settlement on a tile trades in, for any town tile the player can see, taken or not: which
## town has a smith decides where to walk next. Each counter wears the mark its tab does in town.
## The lair's lives as boss skulls, one spent for each time he has fallen.
func _lives(cell: Vector2i) -> Array[Control]:
	var pips := KillPips.new(MapBuilder.LAIR_LIVES)
	for i in MapBuilder.LAIR_LIVES:
		(pips.get_child(i) as TextureRect).texture = KillPips.texture(EnemyRoster.Tier.BOSS, i < _view.lives_taken(cell))
	return [pips]


func _services(cell: Vector2i) -> Array[Control]:
	var rows: Array[Control] = []
	var tier := _view.town_tier(cell) if _view.seen(cell) else -1
	# The cave's panel is its name and Enter cave, nothing under them.
	if _is_cave(cell) or tier == -1:
		return rows
	rows.append(UITheme.section("Services"))
	var spot := _view.origin + cell
	for service: String in TownServices.services_for(tier, spot, _view.towns.seed_value, spot == _view.start_town):
		var icon := TextureRect.new()
		icon.texture = TownPage.tab_mark(service, false)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		rows.append(_named(icon, TownServices.label(service)))
	return rows


## What the land does to the fight for it, written out and never in a tooltip: it is what the tile is
## chosen on. Only for a tile the player can see.
func _mods(cell: Vector2i) -> Array[Control]:
	var rows: Array[Control] = []
	var mods: Array = mods_of.call(cell) if _view.seen(cell) else []
	if mods.is_empty():
		return rows
	rows.append(UITheme.section("Modifiers"))
	var shown := {}
	for id: String in mods:
		if not shown.has(id):
			shown[id] = true
			rows.append(_block(TileMods.describe(id, mods.count(id), _wild())))
	return rows


## Whether `cell` takes runes: ground a farm run can be fought on, once the third wall has opened them.
func _rune_ground(cell: Vector2i) -> bool:
	return WallUnlocks.has(_inventory.walls_ever(), WallUnlocks.RUNES) and _view.can_farm_ground(cell)


## The modifiers a rune is weighed against on `cell`: the land's own, as a farm run feels them.
func _own(cell: Vector2i) -> Array:
	return TileMods.farmable(mods_of.call(cell))


## What the runes on a tile are doing to it (`RuneTable`), each with the kills it has left, over a row
## of the six once one has ever been found: a lit one picks it for Apply Rune, a grey one does nothing
## here and its card says why.
func _runes(cell: Vector2i) -> Array[Control]:
	var rows: Array[Control] = []
	_slots.clear()
	if not _rune_ground(cell):
		return rows
	var work := _inventory.rune_work(_view.origin + cell)
	var found := Inventory.FIRST_RUNE in _inventory.tips
	if not RuneTable.working(work) and not found:
		return rows
	rows.append(UITheme.section("Runes"))
	for mod: Dictionary in work["mods"]:
		rows.append(_block(TileMods.describe(mod["id"], int(mod["tier"]), _wild()), int(mod["left"])))
	var depths: Array = work["depth"]
	if not depths.is_empty():
		rows.append(_block(PackedStringArray(["Depth +%d" % depths.size(), "Enemies are %d level%s higher."
				% [depths.size(), "" if depths.size() == 1 else "s"], ""]), int(depths.min())))
	if RuneTable.ascended(work):
		rows.append(_block(PackedStringArray(["Ascended", "What enemies drop may be ascended.", ""]),
				int(work["ascent"])))
	if not found:
		return rows
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", RUNE_GAP)
	var own := _own(cell)
	for name: String in RuneTable.names():
		# The picked one stays lit, so a press can still put it down where it would do nothing.
		var slot := OrbSlot.make(name, _inventory.rune_count(name),
				name == rune or RuneTable.can_apply(name, own, work), name == rune)
		slot.pressed.connect(_on_rune_pressed)
		slot.hovered.connect(_show_card)
		slot.unhovered.connect(_show_card)
		row.add_child(slot)
		_slots[name] = slot
	rows.append(row)
	return rows


## A lit rune pressed: picked, or put down if it was the one picked.
func _on_rune_pressed(name: String) -> void:
	rune = "" if name == rune else name
	show_runes(_map.selected_cell)
	update_buttons()


## The card of the rune under the cursor, else of the one picked, beside its square; none while the
## panel or the row is away.
func _show_card(hovered := "") -> void:
	var which := hovered if hovered != "" else rune
	if not panel.visible or not _slots.has(which):
		_card.hide()
		return
	var cell := _map.selected_cell
	var held := _inventory.rune_count(which)
	_card.fill(which, held,
			RuneTable.why_not(which, _own(cell), _inventory.rune_work(_view.origin + cell)) if held > 0 else "")
	_card.show()
	_card.move_to_front()
	# Twice: the row has not been laid out yet the first time. By name: a redraw may free the square.
	_place_card(which)
	_place_card.call_deferred(which)


## Across a window, left of the panel at the square's height; held upright, where the sheet leaves
## no room beside it, over the panel (`ItemCard.beside`, which falls back to that).
func _place_card(which: String) -> void:
	var slot: OrbSlot = _slots.get(which)
	if not _card.visible or slot == null or not slot.is_inside_tree():
		return
	var box := panel.get_global_rect()
	var at := slot.get_global_rect()
	var window := panel.get_viewport_rect().size
	var anchor := box if UITheme.narrow(window, _ui_scale) \
			else Rect2(box.position.x, at.position.y, box.size.x, at.size.y)
	_card.position = ItemCard.beside(anchor, _card.get_combined_minimum_size() * _ui_scale, window,
			GAP * _ui_scale).round()


## What the ice wall on a tile opens for good once broken (`WallUnlocks.of_wall`): each its mark and
## name, what it does in the tooltip, and one an earlier world already opened in colour, its name struck through.
func _unlocks(cell: Vector2i) -> Array[Control]:
	var rows: Array[Control] = []
	if not _view.is_wall(cell):
		return rows
	# The wall standing is always the next to fall: the number the land would reach past it, in whole
	# wall steps, as `Inventory.walls_ever` counts.
	var wall := (_view.land_radius + _view.wall_step - MapBuilder.START_LAND_RADIUS) / MapBuilder.WALL_STEP
	var unlocks := WallUnlocks.of_wall(wall)
	if unlocks.is_empty():
		return rows
	rows.append(UITheme.section("Unlocks"))
	var opened := _inventory.walls_ever() >= wall
	for unlock: Dictionary in unlocks:
		var icon := TextureRect.new()
		icon.texture = load(unlock["icon"])
		# A 32 px picture (an orb, the root) halved, a 14 px mark as it is. The mode before the size,
		# or the texture's own size wins (the root CLAUDE.md).
		if icon.texture.get_width() > UNLOCK_ICON:
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		else:
			icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		icon.custom_minimum_size = Vector2(UNLOCK_ICON, UNLOCK_ICON)
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var row := _named(icon, unlock["name"])
		row.tooltip_text = unlock["tip"]
		(row.get_child(1) as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		if opened:
			var strike := ColorRect.new()
			strike.color = Palette.TEXT
			strike.mouse_filter = Control.MOUSE_FILTER_IGNORE
			strike.anchor_right = 1.0
			strike.anchor_top = 0.5
			strike.anchor_bottom = 0.5
			strike.offset_bottom = 1.0
			row.get_child(1).add_child(strike)
		rows.append(row)
	return rows


func _wild() -> bool:
	return Curses.WILD_TILES in _inventory.curses


## A mark with its name beside it in the body font.
static func _named(icon: Control, text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.add_child(icon)
	var named := UITheme.label(text, Palette.TEXT, true)
	named.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(named)
	return row


## One thing done to a tile's fight, from `[name, what it does, what it pays]` (`TileMods.describe`),
## the pay in leaf; a rune's also says the kills it has `left`.
static func _block(lines: PackedStringArray, left := -1) -> VBoxContainer:
	var block := UITheme.vbox(2)
	block.add_child(UITheme.label(lines[0], Palette.TEXT))
	block.add_child(ItemDetails.line(lines[1], Palette.TEXT, MOD_WIDTH, true))
	if not lines[2].is_empty():
		block.add_child(ItemDetails.line(lines[2], Palette.LEAF, MOD_WIDTH, true))
	if left >= 0:
		block.add_child(ItemDetails.line("%d kill%s left" % [left, "" if left == 1 else "s"],
				Palette.TEXT_SOFT, MOD_WIDTH, true))
	return block
