class_name CollectionPage
extends Control
## The collection log on the left edge: every unique the game has, one square each, the starters
## (`Achievements.STARTERS`) then the ones achievements unlock, each by name (the user's, 2026-10-02), over
## two bars, the achievements' ranks and the log's finds. It is the achievements' page too since 2026-12-11
## (the user's, `tools/qa/collection_bar_m3_a.png`): a trophy's achievement is its card under Alt.
##
## Every square carries its card as a `hint` (`write_hint`), a found one too, so `ItemCard` skips its
## Alt comparison on all of them -- which is right, because a square is a `specimen`, never the piece in
## the bag. It saves nothing: a find new to the log (`Inventory.uniques_new`) or a trophy whose achievement
## climbed (`achievements_new`) glints under the red pip until hovered or the page is closed, and then `seen`
## asks the main scene to save.

signal closed
## A new square was hovered, or the page closed over one, and it left `uniques_new` / `achievements_new`.
signal seen

## The foot's two figures, for the tests.
const ACHIEVED_NAME := "Achieved"
const FOUND_NAME := "Found"
## A bar's height, the foot's and a card's: Ark Pixel's line on it, outlined.
const BAR_HEIGHT := 12
const BAR_GAP := 2

var inventory: Inventory
var area := Rect2()
var _ui_scale: float
var _panel: VBoxContainer
var _rows: VBoxContainer
var _foot: VBoxContainer


func _init(player_inventory: Inventory, ui_scale: float) -> void:
	inventory = player_inventory
	_ui_scale = ui_scale
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UITheme.theme()


func _ready() -> void:
	_panel = UITheme.titled_panel("Collection", "Close the collection", closed.emit)
	_panel.scale = Vector2(_ui_scale, _ui_scale)
	add_child(_panel)
	var scroll := UITheme.scroll()
	UITheme.body_of(_panel).add_child(scroll)
	_rows = UITheme.vbox(BountyList.ROW_GAP, BagPage.WIDTH)
	scroll.add_child(_rows)
	# Under the scroll and not in it: how much is earned and found is true of the whole page.
	UITheme.body_of(_panel).add_child(UITheme.rule(BagPage.WIDTH))
	_foot = UITheme.vbox(BAR_GAP, BagPage.WIDTH)
	UITheme.body_of(_panel).add_child(_foot)
	visibility_changed.connect(_on_visibility_changed)
	open()


func open() -> void:
	UITheme.clear(_rows)
	UITheme.clear(_foot)
	var ranks := 0
	for id: String in inventory.achievements:
		ranks += Achievements.rank(inventory, id)
	var earned := clampf(float(ranks) / (Achievements.ACHIEVEMENTS.size() * UniqueTable.PEAK), 0.0, 1.0)
	_foot.add_child(bar(earned, Palette.LEAF_LT, BagPage.WIDTH, [["Achievements", HORIZONTAL_ALIGNMENT_LEFT],
			["%d%%" % roundi(earned * 100.0), HORIZONTAL_ALIGNMENT_RIGHT, ACHIEVED_NAME]]))
	var shown := shown_ids(inventory)
	var found := inventory.uniques_found.size()
	_foot.add_child(bar(float(found) / maxi(shown.size(), 1), Palette.GOLD, BagPage.WIDTH,
			[["Collection", HORIZONTAL_ALIGNMENT_LEFT], ["%d / %d" % [found, shown.size()], HORIZONTAL_ALIGNMENT_RIGHT,
			FOUND_NAME]]))
	var known := Achievements.state(inventory)
	for starters: bool in [true, false]:
		_rows.add_child(UITheme.section("Starters" if starters else "Trophies"))
		var squares := grid()
		_rows.add_child(squares)
		var ids := shown.filter(func(id: String) -> bool: return (id in Achievements.STARTERS) == starters)
		for id: String in by_name(ids, UniqueTable.UNIQUES):
			_add_square(squares, id, known)


## The uniques the log shows: all but a lair's whose boss was never beaten (the user's, 2026-12-08). His last
## life always drops it, and autodiscard never takes a unique, so found is beaten. The count's total is these.
static func shown_ids(player: Inventory) -> Array:
	return UniqueTable.ids().filter(func(id: String) -> bool:
		return Settings.show_all_uniques() or not UniqueTable.is_lair(id) or player.uniques_found.has(id))


## A grid of squares at the bag's columns and gaps.
static func grid() -> GridContainer:
	var made := GridContainer.new()
	made.columns = BagPage.GRID_COLS
	made.add_theme_constant_override("h_separation", BagPage.SLOT_GAP)
	made.add_theme_constant_override("v_separation", BagPage.SLOT_GAP)
	return made


## `ids` put in the order of their names in `table` (id -> a row with a "name"), and returned.
static func by_name(ids: Array, table: Dictionary) -> Array:
	ids.sort_custom(func(a: String, b: String) -> bool:
		return str(table[a]["name"]).naturalnocasecmp_to(str(table[b]["name"])) < 0)
	return ids


## One unique's square in `into`, glinting while it is a find new to the log, with the achievement
## that unlocks it under Alt (none for a starter).
func _add_square(into: GridContainer, id: String, known: Dictionary) -> void:
	# Dev (`Settings.show_all_uniques`): every square as found. The count and the bonus stay the save's.
	var found := Settings.show_all_uniques() or inventory.uniques_found.has(id)
	var slot := CollectionPage.square(id, found, Achievements.is_unlocked(inventory, id))
	if Achievements.ACHIEVEMENTS.has(id):
		slot.set_meta(ItemCard.ALT_CARD, CollectionPage.write_card.bind(inventory, id, known))
		slot.set_meta(ItemCard.KEYS, {"alt": "achievement"})
	into.add_child(slot)
	if (found and id in inventory.uniques_new) or id in inventory.achievements_new:
		slot.shine_until_hovered(_on_seen.bind(id))


func _on_seen(id: String) -> void:
	if inventory.uniques_new.has(id) or inventory.achievements_new.has(id):
		inventory.uniques_new.erase(id)
		inventory.achievements_new.erase(id)
		seen.emit()


## Closing the page is seeing what was new on it, hovered or not.
func _on_visibility_changed() -> void:
	if not visible and not (inventory.uniques_new.is_empty() and inventory.achievements_new.is_empty()):
		inventory.uniques_new.clear()
		inventory.achievements_new.clear()
		seen.emit()


## One unique's square. A specimen rather than the player's own: the log says what the thing *is*, at
## level 1 and the bottom of every band, and the one in the bag says what theirs rolled.
static func square(id: String, found: bool, unlocked := false) -> ItemSlot:
	var piece := CollectionPage.specimen(id)
	if found:
		# Still: only a find new to the log glints.
		var slot := ItemSlot.make(piece)
		slot.still()
		slot.hint = CollectionPage.write_hint.bind(piece, unlocked)
		return slot
	return ItemSlot.shadow(piece, CollectionPage.write_hint.bind(piece if unlocked else null, unlocked,
			false), unlocked)


## The log's own copy of a unique: level 1, every modifier at the bottom of its band.
static func specimen(id: String) -> Item:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	var piece := Item.rolled_unique(id, rng)
	for mod in piece.mods:
		mod["value"] = int(ModifierTable.band_for(str(mod["id"]), 1)[0])
	return piece


## What the card says beside a unique in the log:
## - no `specimen` (one still locked): only "Locked" -- what unlocks it is the achievements page's to
##   say (the user's call, 2026-09-28);
## - not `unlocked` (a find the player must earn again, or an achievement's square under Alt): its name
##   and its `UniqueTable.hint`, never its stats, modifiers or rule (the user's, 2026-10-07);
## - unlocked: the piece itself (the log's own), and "Not found yet" if it is not `found` -- a grey
##   square beside a full card was read as a piece in hand.
static func write_hint(rows: VBoxContainer, width: float, specimen: Item = null, unlocked := true,
		found := true) -> void:
	if specimen == null:
		rows.add_child(ItemDetails.line("Locked", Palette.TEXT_SOFT, width))
		return
	if not unlocked:
		rows.add_child(ItemDetails.line(specimen.display_name(), specimen.text_color(), width))
		rows.add_child(ItemDetails.line(UniqueTable.hint(specimen.unique), Palette.TEXT, width, true))
		rows.add_child(UITheme.rule())
		rows.add_child(ItemDetails.line("Locked", Palette.TEXT_SOFT, width, true))
		return
	# `fill` empties the rows it is given, so the piece goes in first.
	ItemDetails.fill(rows, specimen, width, [], Settings.item_details)
	if not found:
		rows.add_child(UITheme.rule())
		rows.add_child(ItemDetails.line("Not found yet", Palette.TEXT_SOFT, width, true))


## An ink trough filling with `colour` from the left, each of `said` ([text, alignment] and a node name if the
## tests want it) written over it outlined: the foot's two bars, and an achievement card's.
static func bar(share: float, colour: Color, width: float, said: Array) -> Control:
	var trough := ColorRect.new()
	trough.color = Palette.INK
	trough.custom_minimum_size = Vector2(width, BAR_HEIGHT)
	trough.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := ColorRect.new()
	fill.color = colour
	fill.position = Vector2.ONE
	fill.size = Vector2(floorf((width - 2) * clampf(share, 0.0, 1.0)), BAR_HEIGHT - 2)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trough.add_child(fill)
	for words: Array in said:
		var label := UITheme.label(words[0], Palette.BONE, true)
		if words.size() > 2:
			label.name = words[2]
		label.add_theme_color_override("font_outline_color", Palette.INK)
		label.add_theme_constant_override("outline_size", 4)
		label.horizontal_alignment = words[1]
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		# On the bar's middle line and grown both ways: the label's box is taller than the bar, and grown
		# down from its top the words sat low.
		label.set_anchors_preset(Control.PRESET_HCENTER_WIDE)
		label.grow_vertical = Control.GROW_DIRECTION_BOTH
		label.offset_left = 3
		label.offset_right = -3
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		trough.add_child(label)
	return trough


## What the card says for a trophy's achievement, under Alt, after the user's pick (2026-10-07,
## `tools/qa/achievement_card_m2.png`): the achievement's name with the rank reached at its right end
## ("I / IV"), what the next rank asks, and how far along as a bar -- full and gold at IV, the count running on
## past the need ("1241 / 500").
static func write_card(rows: VBoxContainer, width: float, player: Inventory, id: String,
		known: Dictionary) -> void:
	UITheme.clear(rows)
	var row: Dictionary = Achievements.ACHIEVEMENTS[id]
	var rank := Achievements.rank(player, id)
	var head := HBoxContainer.new()
	var title := ItemDetails.line(str(row["name"]), Palette.TEXT, 0.0)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	if rank > 0:
		var reached := UITheme.label("%s / %s" % [Achievements.RANK_NAMES[rank],
				Achievements.RANK_NAMES[UniqueTable.PEAK]], Palette.TEXT_SOFT, true)
		reached.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(reached)
	rows.add_child(head)
	var key := str(row["key"])
	if rank >= UniqueTable.PEAK:
		rows.add_child(ItemDetails.line(Achievements.text(id, rank), Palette.TEXT, width, true))
		var peak := Achievements.need_at(id, rank)
		var said := "Achieved"
		if _counts(key, peak):
			said = "%s / %s" % [BigNumber.format(Achievements.progress(player, id, known)), BigNumber.format(peak)]
		rows.add_child(bar(1.0, Palette.GOLD, width, [[said, HORIZONTAL_ALIGNMENT_CENTER]]))
		return
	rows.add_child(ItemDetails.line(Achievements.text(id, rank + 1), Palette.TEXT, width, true))
	var need := Achievements.need_at(id, rank + 1)
	var have := minf(Achievements.progress(player, id, known), need)
	if _counts(key, need):
		rows.add_child(bar(have / need, Palette.LEAF_LT, width,
				[["%s / %s" % [BigNumber.format(have), BigNumber.format(need)], HORIZONTAL_ALIGNMENT_CENTER]]))


## Whether a card's bar writes its figure: a feat done at a wall is a number of walls out, not a count
## to watch climb.
static func _counts(key: String, need: float) -> bool:
	return need > 1.0 and not key.begins_with("wall_") and key != "domino_wall"


func layout() -> void:
	UITheme.dock(_panel, area, _ui_scale, UITheme.Dock.LEFT, layout)
