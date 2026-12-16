class_name BagPage
extends Control
## The bag against the left edge, the sheet beside it (the doll; on the stones page the skill tree) and
## the orb tray at its foot. Built four ways by `_init`'s flags: the bag, the heirlooms, and
## a transcension's bag and stones page. What each does and why: "bag_page.gd" in Scenes/UI/DESIGN.md
## and the rules it points to; how the bag came to be this way: Scenes/DESIGN.md.

signal closed
## The open piece changed, bag item or worn; null when none is open.
signal selection_changed(item: Item)
## An orb went into a piece.
signal crafted(orb: String)
## A point went into a node on the tree, whose light is `glow`, as `SkillsPage.learned`.
signal learned(glow: Color)
## The tree's free points moved: a point spent, or the Reset.
signal points_moved
## The page measured itself again: `column_origin` may have moved.
signal laid_out
## The orb in hand changed, "" for none.
signal held_changed(orb: String)
signal heirloom_made(item: Item)

## Four to a row is the narrowest a level's heading fits beside its mark; the gutter is the pack's
## own 7:1 square to gutter.
const GRID_COLS := 4
const SLOT_GAP := ItemSlot.SIDE / 7
const CLEAR_ICON := "res://Assets/UI/ui_icon_trash_brown.png"
const SELL_ICON := "res://Assets/UI/ui_icon_coins_brown.png"
## How far past a level's mark's outer side a finger still presses it (`HeadingMark`).
const MARK_REACH := 8
const COUNT_ICON := "res://Assets/UI/ui_icon_chest_brown.png"
const HIDE_ICON := "res://Assets/UI/ui_icon_caret_left.png"
const SHOW_ICON := "res://Assets/UI/ui_icon_caret_right.png"
## The meta on the Equip button of `sockets_for(item)`'s first socket, which Shift-click presses.
const EMPTIEST := "emptiest"
## Filter tab -> [mark, tooltip], in tab order: "" shows everything, the rest are `LootTable.slot_of`
## values. None for the skill nodes: they show only beside the skill tree (the user's, 2026-12-14).
const FILTERS := {
	"": ["slot_all", "All items"],
	"weapon": ["sword", "Weapons"],
	"offhand": ["slot_offhand", "Offhands"],
	"bag": ["slot_body", "Bags"],
	"boots": ["slot_boots", "Boots"],
	"ring": ["slot_ring", "Rings"],
	"amulet": ["slot_amulet", "Amulets"],
}
## Filled with a tab's mark and "green" (the open tab) or "brown".
const FILTER_MARK := "res://Assets/UI/ui_icon_%s_%s.png"
const FILTER_TAB := 18
const FILTER_GAP := 1
## Played together: the user's pairing.
const ORB_APPLIED_SOUNDS := [preload("res://Sounds/Sfx/orb_applied.ogg"),
		preload("res://Sounds/Sfx/orb_applied_layer.ogg")]
const EQUIP_SOUND := preload("res://Sounds/Sfx/equip.ogg")
## `SKIP_CONFIRM + id` in `inventory.tips` (the save): question `id` is not asked again.
const SKIP_CONFIRM := "skip_confirm_"
## `_craft`'s two questions: a working node made inert, a rarity lowered to magic.
const LULL := "lull_node"
const LOWER := "lower_rarity"
## The one question whose tick keeps the answer given, in `Settings.uniques`, not in the save.
const UNIQUES := "uniques"
const CONFIRM_WIDTH := 150.0
## The tick box's node name: how `_ask`, the other pages and the tests read it.
const TICK_NAME := "Tick"
## A question's panel inside its holder, found by name (`_close_confirm`): a win's wash would push it
## off child 0.
const CONFIRM_PANEL := "Panel"
const SLOTS_MARK: Array[String] = [
	"####......",
	"####......",
	".##.......",
	".##..#####",
	".#########",
	".##..#####",
	".##.......",
	".##..#####",
	".#########",
	".....#####",
]
const SLOTS_TIP := "Show empty slots"
## Rows flush left, the tree flattened (`Settings.tree_flat`).
const FLAT_MARK: Array[String] = [
	"##########",
	"##########",
	"..........",
	"..........",
	"##########",
	"##########",
	"..........",
	"..........",
	"##########",
	"##########",
]
const FLAT_TIP := "Flatten tree"
## Points dropping into a slot by themselves (`Settings.tree_auto`).
const AUTO_MARK: Array[String] = [
	"....##....",
	"....##....",
	"....##....",
	"..######..",
	"...####...",
	"....##....",
	"##......##",
	"##......##",
	"##########",
	"##########",
]
const AUTO_TIP := "Auto-fill"
## The tree's toggles, in panel pixels: their marks are 10 px, an even margin round each.
const TREE_TOGGLE := Vector2(20, 20)
const TICK: Array[String] = [
	"......#",
	".....##",
	"#...##.",
	"##.##..",
	".###...",
	"..#....",
]
## A square's upgrade arrow (`is_upgrade`): `#` leaf over an `o` ink outline, so it reads on any frame.
const UPGRADE: Array[String] = [
	"...o...",
	"..o#o..",
	".o###o.",
	"o#####o",
	"oo###oo",
	".o###o.",
	".ooooo.",
]
## The arrow's node name: how a test finds it.
const UPGRADE_NAME := "Upgrade"
static var _upgrade_texture: ImageTexture
## A square's bookmark, top-left: a loadout remembers the piece (`Item.loadouts`), so Sell all and the bin pass it
## by. Its node name is how a test finds it.
const KEPT: Array[String] = [
	"ooooo",
	"o###o",
	"o###o",
	"o###o",
	"o#o#o",
	"oo.oo",
]
const KEPT_NAME := "Kept"
static var _kept_texture: ImageTexture
## The loadout buttons over the doll (wall 5, `WallUnlocks.LOADOUTS`), each named this and its number. Until one
## is pressed (`LOADOUT_SEEN` in the save's tips) the others pulse, as a new corner button does.
const LOADOUT_NAME := "Loadout"
const LOADOUT_SEEN := "switched_loadout"
const LOADOUT_PULSE := Color(1.6, 1.6, 1.6)
const LOADOUT_PULSE_SECONDS := 0.5
## How many squares short of the cap the count turns rust.
const NEARLY_FULL := 4
const WIDTH := GRID_COLS * ItemSlot.SIDE + (GRID_COLS - 1) * SLOT_GAP
## Six orbs in one row across `WIDTH` (`test_ui_theme` holds the arithmetic).
const ORB_COLS := 6
const ORB_GAP := (WIDTH - ORB_COLS * OrbSlot.SIDE) / (ORB_COLS - 1)
## How far a press may travel, in panel pixels, and still be a click rather than a drag.
const DRAG_THRESHOLD := 4.0
## How long a finger sits still on a piece before moving it lifts it, in seconds: under `TipCard.DELAY`, which
## reads it instead (the user's ask, 2026-11-08).
const LIFT_HOLD := 0.3
## The outline round the square a dragged piece would drop into (`_process`), a pixel outside it, and
## its node name: how a test finds it.
const DROP_MARK := Palette.GOLD
const DROP_MARK_NAME := "DropMark"

## The air between the bag panel and the sheet.
const WORN_GAP := 6.0
## How much of the room's height the bag takes on a transcension's black screen.
const TRANSCEND_HEIGHT := 0.7
## Panel pixels left past the ordinary bag's tree: the corner buttons' column, then the character panel, which
## stands mirrored in the window's top-right beside it.
const TREE_COLUMN := 28.0
const CHARACTER_ROOM := 170.0
## The widest the star's tree panel stands, in panel pixels: a whole wide room was a cream field round a small
## tree (the user's, 2026-11-06).
const TREE_MOST := 2 * WIDTH
const FILL_TIP := "Every free point into the nodes, nearest the root first"
## Held upright under the star, the most of the window's height the nodes' bag takes, the tree having the rest:
## at `UITheme.dock`'s half the nodes took about two thirds of the screen with the bar (the user's, 2026-12-09).
const TREE_BAG_SHARE := 1.0 / 3.0
## How many rows of the grid a room held upright has to leave showing (`least_height`).
const LEAST_ROWS := 2
## Held upright at a counter, the tabs down the panel's right edge (`tabbed`; the user's sketch, 2026-10-29):
## [mark, tooltip] each, the grid's and the doll's. The open one is cream, breaking the frame `FRAME`
## columns deep and standing `TAB_OUT` past it; a shut one is tan against the frame, `TAB_SHUT_OUT` past it.
## Every tab off an edge is `TAB_TALL`, the town's too (`dress_tab`; the user's, 2026-12-08: the bag's the size of the
## town's).
const SIDE_TABS := [["chest", "Items"], ["slot_body", "Equipment"]]
## As deep as the frame's wobble patches (`ui_notch_right_*`), which reach that far in.
const FRAME := 7
const TAB_TALL := 28
const TAB_OUT := 26
const TAB_SHUT_OUT := 24
## How far under the title bar the first tab hangs, and the air between the two.
const TAB_DROP := 6
const TAB_GAP := 1
## a is the frame's outline, d its shade, c the cream, f a shut tab's fill. The open tab's first `FRAME`
## columns lie over the frame: clear on its top and foot rows, so the frame turns into the tab's outline.
const TAB_OPEN: Array[String] = [".......aa.", "ccccccccda", "ccccccccda", "cccccccdda", ".......aa."]
const TAB_SHUT: Array[String] = ["aaa.", "afda", "afda", "adda", "aaa."]

## Whose grid and doll this page shows: the player's inventory, or on the heirlooms' page the stash
## inside it (`Inventory.stash`).
var inventory: Inventory
## Always the player's inventory: the gold, the orbs, the tips, and the one thing saved.
var _purse: Inventory
## The heirlooms' page: nothing is sold or thrown away by the level, and a Discard always asks.
var _heirlooms := false
## On `TranscendPage`'s black screen: centred, and written to no file (`_save`). Over the bag a piece
## gets no buttons and Make heirloom stands in the tray's place; over the heirlooms there is no tray.
var _transcending := false
## The black screen's stones page: only the bag's stones, the ordinary orbs, and the skill tree in the
## doll's place (`_show_tree`).
var _stones := false
var _make_button: Button
var _save_path: String
var _ui_scale: float
## The room the main scene hands the page, in window pixels; empty is the whole window.
var area := Rect2()

## What the counter the bag stands at buys, by `TownServices` name: the town page's open tab, not
## everything the town offers. Empty outside a town.
var _services: PackedStringArray = []

var _panel: VBoxContainer
var _filter_tabs: HBoxContainer
## A key of `FILTERS`. The session's, never saved.
var _filter := ""
var _count: Label
var _gold: Label
var _scroll: ScrollContainer
## A heading, then a grid, per level, highest first. Each square carries its item's `bag_index` meta.
var _sections: VBoxContainer
## The selected square's buttons, a cream card stood beside it (`_place_actions`).
var _actions: PanelContainer
var _action_box: VBoxContainer
## The selected bag item's index in `inventory.items`, or -1. At most one of this and `_worn_selected`
## is set.
var _selected := -1
## Item -> its rarity when the bag was last sorted, which the grid sorts by: a piece an orb lifts stays
## under the cursor until the bag is shut or opened again (`open`).
var _sorted_as := {}
## The open worn piece's `Equipment.Socket`, or -1.
var _worn_selected := -1
## The doll put away, leaving `_show_button` where it stood. The session's, never saved.
var _doll_hidden := false
var _show_button: Button
## Held upright at a counter (the main scene's `_layout_ui`): no sheet over the bag, the doll the Equipment
## tab's instead, drawn in the grid's place.
var tabbed := false:
	set(on):
		if on == tabbed:
			return
		tabbed = on
		if is_node_ready():
			refresh()
## Whether Hide may fold the doll away: never until the main scene's first steps are all taken (`_tutored`),
## which may light a worn piece under a shade that covers Show (the user's, 2026-10-30).
var foldable := true:
	set(on):
		if on == foldable:
			return
		foldable = on
		_doll_hidden = _doll_hidden and on
		if is_node_ready():
			refresh()
## The Equipment tab open. The session's, never saved.
var _equipment_tab := false
## The corner's star pressed: the tree stands in the doll's place until the bag next goes away.
var tree_open := false
## Over and under the tree during a run: the free points, and the Reset.
var _tree_points: Label
var _tree_reset: Button
## Beside the Reset: every free point into the nodes at once (`Inventory.fill_tree`; the user's, 2026-12-09).
var _tree_fill: Button
## Beside the free points, at the tree's top right: every empty slot shown or not (`Settings.tree_slots`; the
## user's, 2026-12-11), a root and two branches on a toggled `BrownIconButton`, `SLOTS_MARK`.
var _tree_slots: Button
## Beside it: every row flush left (`Settings.tree_flat`; the user's, 2026-12-11), `FLAT_MARK`.
var _tree_flat: Button
## Left of both once the seventh wall has fallen: a level's points go into the nodes by themselves or wait
## (`Settings.tree_auto`; the user's, 2026-12-14), `AUTO_MARK`.
var _tree_auto: Button
## Items and Equipment (`SIDE_TABS`), shown only while `tabbed`.
var _side_tabs: Array[Button] = []
## Held upright the filter's tabs, one a `FILTERS` key in its order, hang down the panel's left edge in the
## side tabs' faces instead of the row over the grid (the user's, 2026-11-11).
var _filter_side: Array[Button] = []
## The press being followed, the grid's or the doll's: where it began, the grid's scroll then, and how
## far it has travelled.
var _drag_from := Vector2.ZERO
var _drag_scroll := 0
var _dragged := 0.0
## When the press under way came down (`Time.get_ticks_msec`), and whether it is a finger held still past
## `LIFT_HOLD` before it moved, which lifts the piece as a mouse's drag does (the user's, 2026-11-08).
var _pressed_ms := 0
var _finger_lift := false

var _worn_panel: PanelContainer
var _worn_body: VBoxContainer
## The doll, or null while the sheet is folded away or holds the tree.
var _doll: Doll
## The stones page's tree, or null.
var _tree: SkillTreeView
## The star's tree put away, kept out of the tree in its scroll for the next time it stands (`_refresh_worn`): putting
## a built tree back costs half of building it again (2026-12-16). Freed with the page.
var _spare_tree: SkillTreeView
## The bag as the grid was last drawn from it: `_pick` redraws only two squares while it still holds.
var _grid_items: Array[Item] = []

## The question standing over the page (`_ask`), or null.
var _confirm: Control

var _orb_rule: ColorRect
var _orb_tray: HBoxContainer
var _orb_card: OrbCard
## What a spent orb rolls with. Unseeded: a test that wants a known answer seeds it.
var _craft_rng := RandomNumberGenerator.new()
## The orb in hand, or "". Only ever assign it: the setter makes it the cursor and
## tells the listeners. What picks it up and puts it down: DESIGN.md, "Use an orb one way".
var _armed := "":
	set(orb):
		if orb == _armed:
			return
		_armed = orb
		Cursors.hold(null if orb == "" else OrbTable.icon(orb))
		_show_held_card()
		held_changed.emit(orb)

## A left press off any piece put the held orb down, and the redraw waits for its release (`_input`).
var _put_down := false
## The piece on the cursor (`_lift`) until the drag ends, or null: what cannot take it is dimmed.
var _lifted: Item
## The placed node picked up by a tap on its grip (`_carry`), or "": a tap on a free slot puts it there.
var _carried := ""
## The outline on the square `_lifted` would drop into, or null.
var _drop_mark: Panel
## A `refresh_items` waits for the frame's end, so several finds off one body redraw once.
var _items_owed := false


func _init(player_inventory: Inventory, save_path: String, ui_scale: float, heirlooms := false,
		transcending := false, stones := false) -> void:
	_purse = player_inventory
	_heirlooms = heirlooms
	_transcending = transcending
	_stones = stones
	inventory = player_inventory.stash() if heirlooms else player_inventory
	_save_path = save_path
	_ui_scale = ui_scale
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UITheme.theme()


func _ready() -> void:
	_panel = UITheme.titled_panel("Skill nodes" if _stones else "Heirlooms" if _heirlooms else "Items",
			"Back" if _transcending else "Close the heirlooms" if _heirlooms
			else "Close the item panel", closed.emit)
	_panel.scale = Vector2(_ui_scale, _ui_scale)
	add_child(_panel)
	var rows := UITheme.body_of(_panel)
	_build_top(rows)
	# The wheel is the scroll's own, a drag `_on_grid_input`'s; a worn piece off the doll drops here.
	_scroll = UITheme.scroll()
	_scroll.gui_input.connect(_on_grid_input)
	_scroll.set_drag_forwarding(Callable(), _can_drop_in_bag, _drop_in_bag)
	_scroll.get_v_scroll_bar().value_changed.connect(func(_at: float) -> void: _place_actions())
	rows.add_child(_scroll)
	_sections = UITheme.vbox(SLOT_GAP, WIDTH)
	_scroll.add_child(_sections)
	_build_trays(rows)
	if _choosing():
		_make_button = UITheme.button("Make heirloom", "LightButton", "")
		_make_button.pressed.connect(_on_make_pressed)
		rows.add_child(_make_button)

	_worn_body = UITheme.vbox(SLOT_GAP)
	# The doll stays centred in a sheet stretched to the corner column (`stretch_sheet`).
	_worn_body.alignment = BoxContainer.ALIGNMENT_CENTER
	_worn_panel = PanelContainer.new()
	if _stones:
		# The tree's own titled panel is the frame: the bag's twin, not the doll's wood.
		_worn_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	else:
		_worn_panel.theme_type_variation = "WoodPanel"
	_worn_panel.scale = Vector2(_ui_scale, _ui_scale)
	_worn_panel.add_child(_worn_body)
	add_child(_worn_panel)
	_show_button = UITheme.icon_button(load(SHOW_ICON), "Show what is equipped", _ui_scale)
	_show_button.pressed.connect(_on_fold_pressed)
	_show_button.hide()
	add_child(_show_button)
	for tab: Array in SIDE_TABS:
		var button := UITheme.button("", UITheme.BARE_BUTTON, tab[1])
		button.scale = Vector2(_ui_scale, _ui_scale)
		button.pressed.connect(_open_side_tab.bind(tab == SIDE_TABS[1]))
		add_child(button)
		_side_tabs.append(button)
	for slot: String in FILTERS:
		var button := UITheme.button("", UITheme.BARE_BUTTON, FILTERS[slot][1])
		button.scale = Vector2(_ui_scale, _ui_scale)
		button.pressed.connect(func() -> void:
			_filter = slot
			refresh())
		button.hide()
		add_child(button)
		_filter_side.append(button)

	# Tree order is draw order: the buttons over whichever panel holds the selected square, then the
	# orb card, which overhangs the sheet.
	_actions = PanelContainer.new()
	_actions.theme_type_variation = "TextPanel"
	_actions.scale = Vector2(_ui_scale, _ui_scale)
	_actions.hide()
	_action_box = UITheme.vbox(2)
	_actions.add_child(_action_box)
	add_child(_actions)
	_orb_card = OrbCard.new()
	_orb_card.scale = Vector2(_ui_scale, _ui_scale)
	_orb_card.hide()
	add_child(_orb_card)

	# However the bag goes away (its X, another page, a fight), no orb stays on the cursor and no
	# question stays asked where nobody can answer it (`asking`).
	visibility_changed.connect(func() -> void:
		if not is_visible_in_tree():
			_armed = ""
			_sorted_as.clear()
			tree_open = false
			_close_confirm())
	refresh()


## The count and the purse on one line, then the filter's tabs.
func _build_top(rows: VBoxContainer) -> void:
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", SLOT_GAP)
	top.custom_minimum_size = Vector2(WIDTH, 0)
	rows.add_child(top)
	if not _heirlooms:
		var chest := TextureRect.new()
		chest.texture = load(COUNT_ICON)
		chest.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		top.add_child(chest)
	_count = UITheme.label()
	_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_count)
	var coin := TextureRect.new()
	coin.texture = Coins.icon()
	coin.custom_minimum_size = Vector2(Coins.SIZE, Coins.SIZE)
	coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	top.add_child(coin)
	_gold = UITheme.label("", Palette.TEXT_SOFT)
	top.add_child(_gold)
	_filter_tabs = HBoxContainer.new()
	_filter_tabs.add_theme_constant_override("separation", 0)
	rows.add_child(_filter_tabs)


## The footer under the grid: a rule, then the orbs.
func _build_trays(rows: VBoxContainer) -> void:
	_orb_rule = UITheme.rule()
	rows.add_child(_orb_rule)
	_orb_tray = _tray_row()
	rows.add_child(_orb_tray)


## A rule that takes what its row has left, level with the row's middle.
static func _long_rule() -> ColorRect:
	var line := UITheme.rule()
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return line


static func _tray_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", ORB_GAP)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.custom_minimum_size = Vector2(WIDTH, 0)
	return row


## Whether this is the bag a transcension only chooses its heirloom from.
func _choosing() -> bool:
	return _transcending and not _heirlooms and not _stones


## Whether a piece here gets no buttons and names no keys: a transcension's bag and its stones page.
func _buttonless() -> bool:
	return _transcending and not _heirlooms


## Nothing open or held, and sorted afresh. A town's tab changing comes through here too (`shop`).
func open() -> void:
	_sorted_as.clear()
	_close_confirm()
	_selected = -1
	_worn_selected = -1
	_armed = ""
	refresh()


## Stands the bag at a counter that buys `services`, or with none takes it away from one.
func shop(services: PackedStringArray) -> void:
	_services = services
	open()


## The counter's redraw of the bag: a piece opened off its shelf, put back or bought. The bag draws
## nothing of the piece itself.
func offer(_item: Item) -> void:
	refresh()


## Whether the counter the bag stands at buys this: the one place that asks. No counter buys an heirloom.
func _buys(service: String) -> bool:
	if _heirlooms and service == TownServices.GEAR:
		return false
	return service in _services


func refresh_gold() -> void:
	_gold.text = BigNumber.format(_purse.gold)


func layout() -> void:
	var room := _room()
	# Turned between upright and across, the filter changes from the row to the edge's tabs.
	if (_filter_tabs.visible != (_filters_shown() and not _narrow())
			or _filter_side[0].visible != (_filters_shown() and _narrow())):
		_fill_tabs()
	# The grid kept at least as tall as the tabs down the edge reach, or they would hang past the panel's foot.
	_sections.custom_minimum_size.y = (maxf(0.0, _tabs_foot() - _panel.get_combined_minimum_size().y)
			if _filter_side[0].visible else 0.0)
	_worn_panel.size = _worn_panel.get_combined_minimum_size()
	_show_button.size = _show_button.get_combined_minimum_size()
	if _narrow():
		_sheet(room)
	else:
		_side_by_side(room)
	_place_side_tabs()
	_place_actions()
	laid_out.emit()


func _room() -> Rect2:
	return area if area.has_area() else get_viewport_rect()


func _narrow() -> bool:
	return UITheme.narrow(get_viewport_rect().size, _ui_scale)


## What stands by the bag: the sheet, or folded away the caret that brings it back.
func _beside() -> Control:
	return _worn_panel if _worn_panel.visible else _show_button if _show_button.visible else null


## Across a window: the bag against the room's left edge, the sheet beside it, level with it and as tall. On a transcension's screen the two stand in the room's middle, the bag `TRANSCEND_HEIGHT` of it.
func _side_by_side(room: Rect2) -> void:
	UITheme.dock(_panel, room, _ui_scale)
	var beside := _beside()
	var both := _panel.size.x + (0.0 if beside == null else WORN_GAP + beside.get_combined_minimum_size().x)
	if _transcending:
		_panel.size.y = _transcend_height(room)
		_panel.position = (room.position
				+ (room.size - Vector2(both, _panel.size.y) * _ui_scale) / 2.0).floor()
	# The sheet is the bag's twin: a tree's panel, and the doll's, which grown only down from a room-centred top
	# to the column's foot hung the doll below the bag's middle (the user's, 2026-12-11).
	_worn_panel.position = Vector2(_panel.position.x + (_panel.size.x + WORN_GAP) * _ui_scale, _panel.position.y)
	_worn_panel.size.y = maxf(_worn_panel.size.y, _panel.size.y)
	# The star's tree is the main panel, where the bag stands, and the bag beside it.
	if tree_first():
		_worn_panel.position.x = _panel.position.x
		_panel.position.x += (_worn_panel.size.x + WORN_GAP) * _ui_scale
	# The caret heads the column of corner buttons that stands beside the page, so it sits at the top.
	_show_button.position = Vector2(_worn_panel.position.x, _panel.position.y + WORN_GAP * _ui_scale)


## Held upright: the bag a sheet along the foot of the room (`UITheme.dock`) and the doll's sheet
## centred straight over it; or, folded away, its caret over the bag's right end.
func _sheet(room: Rect2) -> void:
	var over := _beside()
	var lift := 0.0 if over == null else (over.size.y + WORN_GAP) * _ui_scale
	UITheme.dock(_panel, Rect2(room.position.x, room.position.y + lift, room.size.x, room.size.y - lift),
			_ui_scale, UITheme.Dock.LEFT, layout, false, false, tabbed)
	# Over a counter it is pinned to the top of the window (the user's, 2026-10-29), not along its room's foot.
	if tabbed:
		_panel.position.y = room.position.y + UITheme.EDGE * _ui_scale
	_worn_panel.position = Vector2(
			floorf(room.position.x + (room.size.x - _worn_panel.size.x * _ui_scale) / 2.0),
			_panel.position.y - lift)
	_show_button.position = _panel.position + Vector2(
			(_panel.size.x - _show_button.size.x) * _ui_scale, -lift)


## The tabs down the panel's right edge under its title bar, the open one over the frame; the filter's on
## its left edge the same way, standing on its foot.
func _place_side_tabs() -> void:
	var at := _panel.position + Vector2(_panel.size.x - FRAME,
			(_panel.get_child(0) as Control).size.y + TAB_DROP) * _ui_scale
	for tab: Button in _side_tabs:
		var lit := (tab == _side_tabs[1]) == _equipment_tab
		tab.reset_size()
		tab.position = at + Vector2(0.0 if lit else FRAME - 1.0, 0.0) * _ui_scale
		at.y += (tab.size.y + TAB_GAP) * _ui_scale
	# Up from the foot, by a thumb and clear of the character strip over the top-left corner at a counter.
	at.x = _panel.position.x
	at.y = _panel.position.y + (_panel.size.y - TAB_DROP
			- _filter_side.size() * (TAB_TALL + TAB_GAP) + TAB_GAP) * _ui_scale
	for i in _filter_side.size():
		var tab := _filter_side[i]
		tab.reset_size()
		tab.position = at + Vector2((FRAME if FILTERS.keys()[i] == _filter else 1.0) - tab.size.x, 0.0) * _ui_scale
		at.y += (tab.size.y + TAB_GAP) * _ui_scale


## How far down the panel the filter's tabs down its edge reach, and the air under them, in panel pixels:
## nothing where there are none. Either side tab open, so a turn of them never asks the counter for more.
func _tabs_foot() -> float:
	if _stones or tree_first() or not _narrow():
		return 0.0
	return ((_panel.get_child(0) as Control).get_combined_minimum_size().y + 2 * TAB_DROP
			+ _filter_side.size() * (TAB_TALL + TAB_GAP))


## The least height, in window pixels, the page needs held upright: `LEAST_ROWS` of the grid, and the
## sheet over the bag. A town gives its counter what is left (the main scene's `_layout_ui`).
func least_height() -> float:
	var rows := float(LEAST_ROWS * (ItemSlot.SIDE + SLOT_GAP))
	if tabbed:
		# What either tab needs, so a turn of them never asks the counter for more: the doll stands in the
		# grid's place, the filter being down the edge held upright.
		rows = maxf(rows, Doll.extent().y)
	var tall := maxf(_panel.get_combined_minimum_size().y + rows, _tabs_foot()) + 2 * UITheme.EDGE
	if _worn_panel.visible:
		tall += _worn_panel.get_combined_minimum_size().y + WORN_GAP
	return tall * _ui_scale


## Where a column of buttons beside the page begins, in window pixels: `gap` past the sheet and level
## with its top; under the caret that brings the sheet back, in line with it; or `gap` past the bag
## itself at `top` where there is neither.
func column_origin(gap: float, top: float) -> Vector2:
	if tree_first() and not _narrow():
		return Vector2(_panel.position.x + (_panel.size.x + gap) * _ui_scale, _panel.position.y)
	if _worn_panel.visible:
		return Vector2(_worn_panel.position.x + (_worn_panel.size.x + gap) * _ui_scale,
				_worn_panel.position.y)
	if _show_button.visible:
		return Vector2(_show_button.position.x,
				_show_button.position.y + (_show_button.size.y + gap) * _ui_scale)
	return Vector2(_panel.position.x + (_panel.size.x + gap) * _ui_scale, top)


## What the page covers, in window pixels: the bag and the sheet beside or over it (the main scene's
## `_fight_popup_room`, which stands a fight's verdict clear of it).
func extent() -> Rect2:
	var out := Rect2(_panel.position, _panel.size * _ui_scale)
	var over := _beside()
	if over != null:
		out = out.merge(Rect2(over.position, over.size * _ui_scale))
	return out


## Across a window, the doll's sheet grown down to `bottom` (window pixels: the foot of the corner column the
## main scene stood beside it), so no button hangs past it (the user's, 2026-11-06). Emits no `laid_out`: the
## main scene calls it from what that signal runs, and `layout` sets the sheet back to its least first.
func stretch_sheet(bottom: float) -> void:
	if not _worn_panel.visible or _narrow() or _shows_tree():
		return
	_worn_panel.size.y = maxf(_worn_panel.get_combined_minimum_size().y,
			(bottom - _worn_panel.position.y) / _ui_scale)


## The bag panel's top-left corner in window pixels (`TranscendPage` stands its way back beside it).
func panel_corner() -> Vector2:
	return _panel.position


## Everything redrawn from the inventory, whatever was open still open.
func refresh() -> void:
	_fill_tabs()
	_fill_grid()
	_write_count()
	refresh_gold()
	refresh_orbs()
	_refresh_make()
	_dress_side_tabs()
	_refresh_worn()
	_refresh_actions()


## Finds landing in the open bag, as many as one body throws: one redraw at the frame's end, of only what a find
## changes -- the grid and its count, the open piece's buttons (a fuller bag may refuse a swap) and the tree's
## Spend all (nodes in the bag). The doll and the tree's rows stand: `refresh` built both again for every piece.
func refresh_items() -> void:
	if not _items_owed:
		_items_owed = true
		_refresh_items.call_deferred()


func _refresh_items() -> void:
	_items_owed = false
	# Put away meanwhile: every way back up (`open`, `shop`) is a whole `refresh`.
	if not is_visible_in_tree():
		return
	_fill_tabs()
	# Over the doll (`_wearing`) the grid's place holds the doll, which no find moves.
	if not _wearing():
		_fill_grid()
	_write_count()
	if _tree != null and is_instance_valid(_tree):
		_dress_tree()
	_refresh_actions()
	layout()
	layout.call_deferred()


func _write_count() -> void:
	if _heirlooms:
		_count.text = ""
		_count.add_theme_color_override("font_color", Palette.TEXT_SOFT)
		return
	var held := inventory.total()
	var room := inventory.capacity()
	_count.text = "%d / %d" % [held, room]
	_count.add_theme_color_override("font_color", Palette.RUST if held >= room - NEARLY_FULL else Palette.TEXT_SOFT)


## The open piece's buttons beside its square.
func _refresh_actions() -> void:
	UITheme.clear(_action_box)
	if _selected >= 0 and _selected < inventory.items.size():
		_show_item(_selected)
	elif _worn_selected >= 0 and inventory.equipment.item_at(_worn_selected) != null:
		_show_worn(_worn_selected)
	# Placed once the buttons have measured themselves.
	_place_actions.call_deferred()


func _fill_grid() -> void:
	UITheme.clear(_sections)
	# The doll stands in the grid's place (`_refresh_worn`).
	if _wearing():
		return
	for item in inventory.items:
		if not _sorted_as.has(item):
			_sorted_as[item] = item.rarity
	var by_level := {}
	for i in inventory.order(_sorted_as):
		if _shows(inventory.items[i]):
			by_level.get_or_add(inventory.items[i].level, []).append(i)
	var keys := _bag_keys()
	# Only until the first wall falls in any world (the user's, 2026-12-14): an arrow weighs its piece against the
	# whole doll, most of what a redraw cost. Nor on the way out of a world, where the bag is only chosen from.
	var arrows := not _transcending and _purse.walls_ever() == 0
	_grid_items = inventory.items.duplicate()
	for level: int in inventory.levels():
		# A filter leaves out a level holding none of its slot, but never one holding nothing at all:
		# a level under a rule keeps its heading, the only place the rule can be undone.
		if not by_level.has(level) and inventory.count_at(level) > 0:
			continue
		_sections.add_child(_section_heading(level))
		if not by_level.has(level):
			continue
		var grid := GridContainer.new()
		grid.columns = GRID_COLS
		grid.add_theme_constant_override("h_separation", SLOT_GAP)
		grid.add_theme_constant_override("v_separation", SLOT_GAP)
		_sections.add_child(grid)
		for i: int in by_level[level]:
			grid.add_child(_grid_slot(i, keys, arrows))


## The grid's square for the bag's `i`th piece. `keys` is `_bag_keys()`, `arrows` whether upgrades are marked.
func _grid_slot(i: int, keys: Dictionary, arrows: bool) -> ItemSlot:
	var item := inventory.items[i]
	var slot := ItemSlot.make(item, i == _selected)
	slot.set_meta("bag_index", i)
	if not keys.is_empty():
		slot.set_meta(ItemCard.KEYS, keys)
	if i == _selected:
		slot.set_meta(ItemCard.BESIDE, _actions)
		_pin_for_orb(slot)
	_dim_for_orb(slot, item)
	if arrows and is_upgrade(item, inventory):
		slot.add_child(_upgrade_mark())
	if not item.loadouts.is_empty():
		slot.add_child(_kept_mark())
	return slot


## Whether the filter lets this piece into the grid.
func _shows(item: Item) -> bool:
	if _stones or tree_first():
		return item.is_stone()
	return not item.is_stone() if _filter.is_empty() else LootTable.slot_of(item.type) == _filter


## None on the stones page, which is one kind already, beside the star's tree, or over the doll.
func _filters_shown() -> bool:
	return not _stones and not tree_first() and not _wearing()


## Built again with the grid: the open tab's face and mark change with it. Held upright the tabs down the
## panel's left edge instead of the row.
func _fill_tabs() -> void:
	UITheme.clear(_filter_tabs)
	var keys := FILTERS.keys()
	for i in _filter_side.size():
		_filter_side[i].visible = _filters_shown() and _narrow()
		dress_tab(_filter_side[i], _mark(FILTERS[keys[i]][0], keys[i] == _filter), keys[i] == _filter, true)
	_filter_tabs.visible = _filters_shown() and not _narrow()
	if not _filter_tabs.visible:
		return
	for slot: String in FILTERS:
		if _filter_tabs.get_child_count() > 0:
			_filter_tabs.add_child(TownPage.tab_line(FILTER_GAP))
		var tab := UITheme.button("", UITheme.BARE_BUTTON, FILTERS[slot][1])
		tab.icon = load(FILTER_MARK % [FILTERS[slot][0], "green" if slot == _filter else "brown"])
		TownPage.tab_faces(tab, slot == _filter, FILTER_TAB)
		tab.pressed.connect(func() -> void:
			_filter = slot
			refresh())
		_filter_tabs.add_child(tab)
	var rest := TownPage.tab_line(0)
	rest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_filter_tabs.add_child(rest)


## A level's heading on one line: its name, a rule, then the bin (DESIGN.md: "Give a level's
## heading marks, not words"). No marks on the heirlooms' page or a transcension's.
func _section_heading(level: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", SLOT_GAP)
	var title := UITheme.label("Level %d" % level, Palette.TEXT_SOFT, true)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# On the wood beside the star's tree the cream's inks cannot be read: outlined, as the tree's corner words are.
	if tree_first():
		title.add_theme_color_override("font_color", Palette.BONE)
		title.add_theme_color_override("font_outline_color", Palette.INK)
		title.add_theme_constant_override("outline_size", 4)
	row.add_child(title)
	row.add_child(_long_rule())
	if _heirlooms or _transcending:
		return row
	row.add_child(_clear_button(level))
	return row


## A level's bin, or at a counter that buys gear the coins that sell it. Either asks first.
func _clear_button(level: int) -> Button:
	var loose := _loose(level)
	var held := loose.size()
	var selling := _buys(TownServices.GEAR)
	var things := "item" if held == 1 else "items"
	var clear := _heading_mark("Sell %d level %d %s for %s gold" % [held, level, things,
				BigNumber.format(TownPrices.sell_total(loose))] if selling
			else "Discard %d level %d %s" % [held, level, things], MARK_REACH, MARK_REACH)
	clear.icon = load(SELL_ICON if selling else CLEAR_ICON)
	clear.disabled = held == 0
	clear.pressed.connect(_ask.bind("sell" if selling else "clear", "Sell all" if selling else "Discard",
			clear.tooltip_text + "?", "Sell" if selling else "Discard",
			"LightButton" if selling else "LightDangerButton", _drop_level.bind(level, selling)))
	return clear


## A level's mark drawn at its 16 px but pressed in a larger box round it on a touchscreen (the user's,
## 2026-12-09), reaching only into air: `SLOT_GAP` over and under (the grid under the row is a later sibling
## and keeps its own rect), `MARK_REACH` to either side.
class HeadingMark extends Button:
	var left := 0.0
	var right := 0.0
	var tall := 0.0

	func _has_point(point: Vector2) -> bool:
		return Rect2(Vector2.ZERO, size).grow_individual(left, tall, right, tall).has_point(point)


func _heading_mark(tooltip: String, left: float, right: float) -> HeadingMark:
	var made := HeadingMark.new()
	made.theme_type_variation = UITheme.BARE_BUTTON
	made.tooltip_text = tooltip
	if DisplayServer.is_touchscreen_available():
		made.left = left
		made.right = right
		made.tall = SLOT_GAP
	return made


## What a level's bin or Sell all would take: a locked piece stays, one a loadout remembers, and whatever the
## filter hides.
func _loose(level: int) -> Array:
	return inventory.items.filter(
			func(item: Item) -> bool:
				return item.level == level and not item.locked and item.loadouts.is_empty() and _shows(item))


## Asks before `deed` is done, unless question `id` has been ticked away (`SKIP_CONFIRM`). `can_skip`
## false is a question asked every time, with no tick; `no` is the first button's face.
func _ask(id: String, title: String, question: String, verb: String, variation: String,
		deed: Callable, can_skip := true, no := "Cancel") -> void:
	if can_skip and SKIP_CONFIRM + id in _purse.tips:
		deed.call()
		return
	var panel := _open_confirm(title)
	var body := UITheme.body_of(panel)
	var asked := UITheme.label(question, null, true)
	asked.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	asked.custom_minimum_size.x = CONFIRM_WIDTH
	body.add_child(asked)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", SLOT_GAP)
	body.add_child(buttons)
	# Built even where it is not offered, so the verb has a tick to read.
	var skip := check_box("Don't show this again")
	skip.visible = can_skip
	body.add_child(skip)
	var tick: Button = skip.get_node(TICK_NAME)
	for yes: bool in [false, true]:
		var made := UITheme.button(verb if yes else no, variation if yes else "LightButton", "")
		made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# Answered once: a button can still be pressed while the question shrinks away, and a second
		# press of the verb would do the deed again.
		made.pressed.connect(func() -> void:
			if Juice.leaving(panel):
				return
			_remember(id, tick.button_pressed, yes)
			_close_confirm()
			if yes:
				deed.call())
		buttons.add_child(made)
	Juice.popup(_confirm, panel, _ui_scale)


## An empty question panel in a fresh holder (`_confirm`), in the place of whatever question was up.
## The caller fills it, then brings it up: `Juice.popup(_confirm, panel, _ui_scale)`.
func _open_confirm(title: String) -> VBoxContainer:
	_close_confirm()
	_confirm = Control.new()
	add_child(_confirm)
	# Held upright the town's counter stands over the bag, and the question is centred across both.
	move_to_front()
	var panel := UITheme.titled_panel(title, "", Callable())
	panel.name = CONFIRM_PANEL
	_confirm.add_child(panel)
	return panel


## A ticked "Don't show this again". The uniques' question keeps the answer given, Sell or Keep, in the
## settings; any other only ever stops being asked, on a Yes, in the save (written by the deed's own
## save). Escape reads no tick.
func _remember(id: String, ticked: bool, yes: bool) -> void:
	if not ticked:
		return
	if id == UNIQUES:
		Settings.uniques = Settings.Uniques.SELL if yes else Settings.Uniques.KEEP
		Settings.save()
	elif yes:
		_purse.tips.append(SKIP_CONFIRM + id)


## Escape is a question's Cancel, else puts a held orb down, else shuts the open piece, and each time
## the page stays up; only a bare bag leaves the key to the main scene, which closes the page.
func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event.is_action_pressed("ui_cancel"):
		return
	if _confirm != null:
		_close_confirm()
	elif _armed != "":
		_armed = ""
		refresh()
	elif _open_piece() != null or not _carried.is_empty():
		_pick(-1, -1)
	else:
		return
	get_viewport().set_input_as_handled()


## A right click anywhere puts a held orb down, and so does a left press on anything but a piece or the
## tray. That press still goes on to do its own work, so nothing is redrawn under it (a heading's
## button would be freed before its release lands) until its release (`_put_down`). Not under a
## question, whose Use spends the orb. `_input`, not `_unhandled_input`: a panel eats a press over it.
func _input(event: InputEvent) -> void:
	if not event is InputEventMouseButton:
		return
	if _put_down and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_put_down = false
		refresh.call_deferred()
	if _armed == "" or not event.pressed:
		return
	if event.button_index == MOUSE_BUTTON_RIGHT:
		get_viewport().set_input_as_handled()
		_armed = ""
		refresh()
	elif event.button_index == MOUSE_BUTTON_LEFT and _confirm == null \
			and ItemCard.square_at(get_tree(), event.position) == null and not _over_tray(event.position):
		_armed = ""
		_put_down = true


func _over_tray(at: Vector2) -> bool:
	return _orb_tray.get_children().any(func(orb: Control) -> bool:
		return orb.is_visible_in_tree() and orb.get_global_rect().has_point(at))


## Whether a question stands over the window: the main scene holds banners and hotkeys behind it.
func asking() -> bool:
	return _confirm != null


## The question shrinks away, then goes. Let go of at once, so a deed that follows an answer, or the
## next question, never finds the old one.
func _close_confirm() -> void:
	if _confirm == null:
		return
	var holder := _confirm
	_confirm = null
	Juice.pop_out(holder.get_node(CONFIRM_PANEL), holder.queue_free)


## A tick box and its words, which press it too: a small toggled `BrownIconButton` named `TICK_NAME`,
## a cream tick on it while it is on.
static func check_box(text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", SLOT_GAP)
	# The blank is the tick's size, so the face does not change size as it is pressed.
	var marks: Array[ImageTexture] = []
	for inks: Dictionary in [{}, {"#": UITheme.FONT_COLOR}]:
		marks.append(ImageTexture.create_from_image(UITheme.stamp(TICK, inks)))
	var box := UITheme.button("", "BrownIconButton", "")
	box.name = TICK_NAME
	box.toggle_mode = true
	box.icon = marks[0]
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.toggled.connect(func(on: bool) -> void: box.icon = marks[int(on)])
	row.add_child(box)
	var words := UITheme.label(text, null, true)
	words.mouse_filter = Control.MOUSE_FILTER_STOP
	words.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			words.accept_event()  # Before the tick, which may redraw the row out of the tree (the curses).
			box.button_pressed = not box.button_pressed)
	row.add_child(words)
	return row


## A level's bin (or Sell all), once asked. The ordinary pieces go at once. The uniques go with them
## under the settings' Sell, stay under Keep, and under Ask are a second question, by name: its Don't
## sell or Escape leaves them, and its tick keeps the answer given (`_remember`).
func _drop_level(level: int, selling: bool) -> void:
	_take_level(level, selling, Settings.uniques == Settings.Uniques.SELL)
	var uniques := _loose(level).filter(
			func(item: Item) -> bool: return item.rarity == ItemRarity.Rarity.UNIQUE)
	if Settings.uniques != Settings.Uniques.ASK or uniques.is_empty():
		return
	var names := ", ".join(uniques.map(func(item: Item) -> String: return item.display_name()))
	var verb := "Sell" if selling else "Discard"
	var question := "%s %s unique. %s %s as well?" % [names, "is" if uniques.size() == 1 else "are",
			verb, "it" if uniques.size() == 1 else "them"]
	_ask(UNIQUES, "Uniques", question, verb, "LightButton" if selling else "LightDangerButton",
			_take_level.bind(level, selling, true), true, "Don't sell" if selling else "Don't discard")


## What the open filter shows of a level, sold or thrown away. Paid from what `discard_level` hands
## back, so the purse is paid for exactly what left the bag.
func _take_level(level: int, selling: bool, uniques: bool) -> void:
	var gone := inventory.discard_level(level, uniques, SkillTree.SLOT if tree_first() else _filter)
	if selling:
		var paid := TownPrices.sell_total(gone)
		_purse.sell_for(paid)
		print("Sold %d item(s) at level %d for %s gold" % [gone.size(), level, BigNumber.format(paid)])
	else:
		print("Discarded %d item(s) at level %d" % [gone.size(), level])
		_salvaged(gone)
	_save()
	_select_item(-1)


## Gear thrown away pays `Inventory.salvage`, which is nothing unless the Rag and Bone Sack is worn.
func _salvaged(gone: Array[Item]) -> void:
	for item: Item in gone:
		_purse.earn(_purse.salvage(item), "salvage")
		_purse.add_orb(_purse.salvage_orb())
	_purse.tick("discarded", gone.size())


## A press that stays put clicks the square under it; one that travels scrolls the grid, or lifts the
## piece it began on (`_lifts`).
func _on_grid_input(event: InputEvent) -> void:
	Cursors.over_squares(_scroll, event, _armed != "")
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_drag_from = event.position
			_drag_scroll = _scroll.scroll_vertical
			_pressed()
		elif _dragged < _slop():
			_on_clicked(event.position + Vector2(0.0, _scroll.scroll_vertical),
					event.shift_pressed, event.ctrl_pressed)
	elif _travelling(event):
		_moved(event)
		var index := _index_at(_drag_from + Vector2(0.0, _drag_scroll)) if _lifts() else -1
		if index < 0:
			_scroll.scroll_vertical = _drag_scroll - int(event.position.y - _drag_from.y)
		elif _dragged >= DRAG_THRESHOLD or _finger_lift:
			_lift(inventory.items[index])


## A press came down: nothing travelled yet, and the clock a finger's hold is read on starts.
func _pressed() -> void:
	_dragged = 0.0
	_pressed_ms = Time.get_ticks_msec()
	_finger_lift = false


## The press under way travelled by `event`: a finger that sat still `LIFT_HOLD` first lifts what it is on.
func _moved(event: InputEventMouseMotion) -> void:
	if Cursors.touched and _dragged < _slop() and Time.get_ticks_msec() - _pressed_ms >= LIFT_HOLD * 1000.0:
		_finger_lift = true
	_dragged += event.relative.length()


## Whether `event` is the mouse moving with its left button down and nothing on the cursor yet.
func _travelling(event: InputEvent) -> bool:
	return event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0 \
			and not get_viewport().gui_is_dragging()


## How far a press may travel, in panel pixels, and still be a click: a finger wobbles more.
func _slop() -> float:
	return Cursors.TOUCH_SLOP if Cursors.touched else DRAG_THRESHOLD


## A click at `at` (the sections' own space): a held orb goes into the square under it, a bare click
## opens or shuts it, and on bare panel shuts whatever is open. Under Shift or Ctrl the square is
## opened and its own button pressed for it (`_press_action`).
func _on_clicked(at: Vector2, shift := false, ctrl := false) -> void:
	var index := _index_at(at)
	if index < 0:
		_pick(-1, -1)
	elif _armed != "":
		_orb_on(inventory.items[index])
	elif shift or ctrl:
		_pick(index, -1)
		_press_action(shift)
	else:
		_pick(-1 if index == _selected else index, -1)


## Every square of the grid, level after level.
func _squares() -> Array[Node]:
	var squares: Array[Node] = []
	for section: Node in _sections.get_children():
		if section is GridContainer:
			squares.append_array(section.get_children())
	return squares


## The bag index of the square under `at` (in the sections' own space), or -1 on bare panel.
func _index_at(at: Vector2) -> int:
	for slot: Control in _squares():
		if Rect2((slot.get_parent() as Control).position + slot.position, slot.size).has_point(at):
			return slot.get_meta("bag_index", -1)
	return -1


## Whether a press that travels from a piece lifts it (`_lift`) rather than scrolls: a mouse's, or a
## finger's held still first (`_finger_lift`), a finger's quick drag being the only scroll it has; never with
## an orb in hand, nor on the bag a transcension only chooses from, where a piece has nowhere to go.
func _lifts() -> bool:
	return (_finger_lift or not Cursors.touched) and _armed == "" and not _choosing()


## `item` onto the cursor, its square centred under it, for the doll, the bag or the tree to take: a node
## placed already too, lifted by its grip (`SkillTreeView.lift_asked`). Whatever was open shuts: no buttons stand beside a piece being dragged (the user's,
## 2026-10-09). The square leaves `ItemSlot.GROUP`, or the hover card would read it rather than
## whatever it is held over. A skill stone, capstone or not, travels as its base's small disc, the tree's
## node at its smallest (the user's, 2026-11-06).
func _lift(item: Item) -> void:
	var square: Control
	if item.is_stone():
		square = TextureRect.new()
		(square as TextureRect).texture = SkillTree.icon("Stones/%s_small" % SkillTree.base_of(item).left(3))
	else:
		square = ItemSlot.make(item)
		square.remove_from_group(ItemSlot.GROUP)
	square.scale = Vector2(_ui_scale, _ui_scale)
	var side: float = square.texture.get_width() if square is TextureRect else float(ItemSlot.SIDE)
	square.position = -Vector2.ONE * side * _ui_scale / 2.0
	var preview := Control.new()
	preview.theme = UITheme.theme()
	preview.add_child(square)
	force_drag(item, preview)
	_lifted = item
	_select_item(-1)


## A drag over, dropped or not: nothing is dimmed for it any more.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_spare_tree):
		_spare_tree.get_parent().free()
	if what == NOTIFICATION_DRAG_END and _lifted != null:
		_lifted = null
		_refresh_worn()


## Keeps the outline (`DROP_MARK`) on the square a drop would land in: found every frame from the
## mouse, since nothing tells a socket the cursor has left it mid-drag.
func _process(_delta: float) -> void:
	var host: Control = _drop_square() if _lifted != null else null
	if is_instance_valid(_drop_mark) and _drop_mark.get_parent() == host:
		return
	if is_instance_valid(_drop_mark):
		_drop_mark.queue_free()
	_drop_mark = null
	if host == null:
		return
	var outline := StyleBoxFlat.new()
	outline.draw_center = false
	outline.set_border_width_all(1)
	outline.set_expand_margin_all(1)
	outline.border_color = DROP_MARK
	outline.anti_aliasing = false
	_drop_mark = Panel.new()
	_drop_mark.name = DROP_MARK_NAME
	_drop_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drop_mark.add_theme_stylebox_override("panel", outline)
	_drop_mark.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.add_child(_drop_mark)


## The square under the mouse that would take `_lifted` were it let go now: a doll socket, or a slot of
## the stones page's tree inside the box it scrolls in. Null with neither.
func _drop_square() -> Control:
	if _doll != null and _doll.is_visible_in_tree():
		var at := _doll.get_local_mouse_position()
		if _can_drop_on_doll(at, _lifted):
			return _doll.squares[_doll.socket_at(at)]
	if _tree != null and _tree.is_visible_in_tree() \
			and (_tree.get_parent() as Control).get_global_rect().has_point(get_global_mouse_position()):
		var at := _tree.get_local_mouse_position()
		if _can_drop_on_tree(at, _lifted):
			return _tree.shelves[_tree.slot_at(at)]
	return null


## The three places a lifted piece drops (`set_drag_forwarding`). Each drop calls the button's own
## handler, so every refusal is the button's.
func _can_drop_on_doll(at: Vector2, data: Variant) -> bool:
	var socket := _doll.socket_at(at)
	return data is Item and socket >= 0 and inventory.items.has(data) and inventory.can_equip(data, socket)


func _drop_on_doll(at: Vector2, data: Variant) -> void:
	_on_equip_pressed(data, _doll.socket_at(at))


func _can_drop_in_bag(_at: Vector2, data: Variant) -> bool:
	var socket: Variant = inventory.equipment.worn.find_key(data) if data is Item else null
	return socket != null and inventory.can_unequip(socket)


func _drop_in_bag(_at: Vector2, data: Variant) -> void:
	_on_unequip_pressed(inventory.equipment.worn.find_key(data))


func _can_drop_on_tree(at: Vector2, data: Variant) -> bool:
	var path: Variant = _tree.slot_at(at)
	if not (data is Item and path is String):
		return false
	var fits := _fits(path, data)
	if not fits:
		_tell_too_deep(data, path)
	return fits


func _drop_on_tree(at: Vector2, data: Variant) -> void:
	_put(data, _tree.slot_at(at))


## Which keys a click on a bag square answers to, for the hover card's foot.
func _bag_keys() -> Dictionary:
	if _buttonless():
		return {}
	return {"shift": "equip", "ctrl": "sell" if _buys(TownServices.GEAR) else "discard"}


## A Shift-click's Equip or Unequip, a Ctrl-click's Sell or Discard: the open square's own button,
## pressed, so every refusal and every question is the button's. A grey button leaves the square open
## with the reason on it.
func _press_action(shift: bool) -> void:
	var verbs := ["Equip", "Unequip"] if shift else ["Sell", "Discard"]
	var buttons := _action_box.get_children()
	# A ring's Shift-click goes on the emptiest finger, whichever of its two buttons that is.
	for button: Node in buttons:
		if button.has_meta(EMPTIEST):
			buttons.push_front(button)
			break
	for button: Node in buttons:
		if button is Button and not (button as Button).disabled \
				and verbs.any(func(verb: String) -> bool: return (button as Button).text.begins_with(verb)):
			(button as Button).pressed.emit()
			return


## -1 shuts whatever is open.
func _select_item(index: int) -> void:
	_select(index, -1)


## A finger's tap on the card of `slot` (`ItemCard.tap`): with an orb in hand it spends the orb on that piece,
## carried, worn or a node of the tree, the only way a finger does; with nothing in hand, on a node's card, a
## point spent. Whether it does anything there; only `act` does it.
func card_tap(slot: ItemSlot, act: bool) -> bool:
	if not is_visible_in_tree() or _confirm != null or slot == null:
		return false
	var path: Variant = null
	if _tree != null and _tree.is_visible_in_tree():
		for at: String in _tree.squares:
			if _tree.squares[at] == slot:
				path = at
	if _armed != "":
		if slot.item == null or path == null and not (slot.item in inventory.items
				or slot.item in inventory.equipment.worn.values()):
			return false
		if act:
			Cursors.applies(slot.item)  # Kept selected, so the orb's spotlight stays on its last line.
			_craft(_armed, slot.item)
		return true
	var piece := _open_piece()
	if path == null or _stones or (piece != null and piece.is_stone()):
		return false
	if act:
		_on_tree_pressed(path)
	return true


## Opens `item` as a press on its square would, carried or worn.
func select_piece(item: Item) -> void:
	for socket: int in inventory.equipment.worn:
		if inventory.equipment.worn[socket] == item:
			_select_socket(socket)
			return
	_select_item(inventory.items.find(item))


## -1 shuts whatever is open.
func _select_socket(socket: int) -> void:
	_select(-1, socket)


## Every change of selection puts a held orb down, and a carried node: an open piece and either in hand never
## stand together.
func _select(index: int, socket: int, carried := "") -> void:
	_selected = index
	_worn_selected = socket
	_carried = carried
	_armed = ""
	refresh()
	selection_changed.emit(_open_piece())


## A press that only opens or shuts a piece: the two squares whose look that changes are made again, with the doll
## (or tree), the buttons and Make heirloom -- not the whole bag, a grown one's grid being most of a redraw (2026-12-16).
## Anything more at stake (an orb held, a node carried or lifted, the bag changed since the grid was drawn) is
## `_select`'s whole redraw.
func _pick(index: int, socket: int) -> void:
	if _armed != "" or not _carried.is_empty() or _lifted != null or inventory.items != _grid_items:
		_select(index, socket)
		return
	var was := _selected
	_selected = index
	_worn_selected = socket
	var keys := _bag_keys()
	var arrows := not _transcending and _purse.walls_ever() == 0
	for slot: Node in _squares():
		var at := int(slot.get_meta("bag_index", -1))
		if at >= 0 and at != index and at != was or at < 0:
			continue
		var fresh := _grid_slot(at, keys, arrows)
		var grid := slot.get_parent()
		grid.add_child(fresh)
		grid.move_child(fresh, slot.get_index())
		grid.remove_child(slot)
		slot.queue_free()
	_refresh_worn()
	_refresh_make()
	_refresh_actions()
	selection_changed.emit(_open_piece())


## A bag item's buttons, stacked: Equip (a ring's two), Sell or Discard, Never sell. No Back: the
## square pressed again, or bare panel, is the way out.
func _show_item(index: int) -> void:
	if _buttonless():
		return
	var item := inventory.items[index]
	_add_equip(item)
	# One button, Sell or Discard, never both. Neither asks (but an heirloom's Discard, every time):
	# two clicks deep already, and asking twice teaches clicking through.
	if _buys(TownServices.GEAR):
		var price := TownPrices.sell_price(item)
		var sell := UITheme.priced_button("Sell", price, "LightButton",
				"Never sell is on" if item.locked
				else "Sell this to the merchant for %s gold" % BigNumber.format(price))
		sell.disabled = item.locked
		sell.pressed.connect(_on_sell_pressed.bind(item))
		_add_action(sell)
	else:
		var discard := UITheme.button("Discard", "LightDangerButton", "Discard this for good")
		if _heirlooms:
			discard.pressed.connect(_ask.bind("discard_heirloom", "Discard",
					"Discard %s for good? The choice that made it an heirloom does not come back."
					% item.display_name(), "Discard", "LightDangerButton",
					_on_discard_pressed.bind(item), false))
		else:
			discard.pressed.connect(_on_discard_pressed.bind(item))
		_add_action(discard)
	if not _heirlooms:
		# "Never sell", never "Lock", which is the smith's word. Green while on.
		var lock := UITheme.button("Never sell", UITheme.GO_BUTTON if item.locked else "LightButton",
				"Let Sell all and the bin take this" if item.locked
				else "Sell all and the bin skip this")
		lock.icon = ItemSlot.lock_texture()
		lock.toggle_mode = true
		lock.button_pressed = item.locked
		lock.toggled.connect(_on_lock_toggled.bind(item))
		_add_action(lock)


## Equip, one a socket the piece fits: a ring gets Equip left over Equip right, always in that order
## (the user's pick, 2026-10-29, over a Swap that turned one Equip between fingers).
func _add_equip(item: Item) -> void:
	var sockets := inventory.equipment.sockets_for(item)
	var in_order := sockets.duplicate()
	in_order.sort()
	for socket: Equipment.Socket in in_order:
		# The tooltip is the only place the player is told what the press takes off before pressing: a
		# two-hander hands back the offhand as well.
		var coming_off := PackedStringArray()
		for piece: Item in inventory.equipment.displaced_by(socket, item):
			coming_off.append(piece.display_name())
		# Greyed, with the reason, rather than destroying a piece to make room for what comes off.
		var refusal := inventory.why_not_equip(item, socket)
		var label: String = Equipment.LABELS[socket]
		var face := "Equip" if sockets.size() == 1 else "Equip " + label.get_slice(" ", 0).to_lower()
		var equip := UITheme.button(face, "LightButton", refusal if not refusal.is_empty()
				else "Wear this in the %s slot%s" % [label.to_lower(),
					"" if coming_off.is_empty() else ", putting %s back in the bag" % ", ".join(coming_off)])
		equip.disabled = not refusal.is_empty()
		equip.pressed.connect(_on_equip_pressed.bind(item, socket))
		if socket == sockets[0]:
			equip.set_meta(EMPTIEST, true)
		_add_action(equip)


func _add_action(button: Button) -> void:
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_action_box.add_child(button)


func _on_lock_toggled(on: bool, item: Item) -> void:
	item.locked = on
	_save()
	refresh()


## A worn piece's one button, greyed on a full bag rather than destroying something to make room. No
## Discard: the cap is the bag's alone, so nothing pushes the player to destroy what they wear.
func _show_worn(socket: Equipment.Socket) -> void:
	if _buttonless():
		return
	var full := not inventory.can_unequip(socket)
	var unequip := UITheme.button("Unequip", "LightButton",
			"The bag is full" if full else "Take this off and put it back in the bag")
	unequip.disabled = full
	unequip.pressed.connect(_on_unequip_pressed.bind(socket))
	_add_action(unequip)


## The buttons stood beside the selected square, bag or doll, or put away: with nothing selected, with
## nothing to press, or while the square is scrolled out of the grid.
func _place_actions() -> void:
	var square := _selected_square()
	var shown := square != null and _action_box.get_child_count() > 0
	if shown and _scroll.is_ancestor_of(square):
		shown = _scroll.get_global_rect().has_point(square.get_global_rect().get_center())
	_actions.visible = shown
	if not shown:
		return
	_actions.reset_size()
	# Beside a doll socket the card keeps to the page: past the sheet stands a town's own panel, which
	# would cover it, so there it flips left over the figure instead. Tabbed, the town is under the bag.
	var window := get_viewport_rect().size
	if square.has_meta("socket") and not tabbed:
		window.x = _worn_panel.position.x + _worn_panel.size.x * _ui_scale
	# Across a window a node's keep to the bag: over the tree beside it they would hide the slots it is open for.
	elif _tree != null and not _narrow() and not tree_first():
		window.x = _panel.position.x + _panel.size.x * _ui_scale
	_actions.position = ItemCard.beside(square.get_global_rect(),
			_actions.get_combined_minimum_size() * _ui_scale, window, ItemCard.GAP * _ui_scale)


## The square the selection points at, in the grid or on the doll, or null.
func _selected_square() -> Control:
	if _selected >= 0:
		for slot: Control in _squares():
			if slot.get_meta("bag_index", -1) == _selected:
				return slot
	elif _worn_selected >= 0 and _doll != null:
		return _doll.squares.get(_worn_selected)
	return null


## Make heirloom, at the foot of a transcension's bag: live while the open piece, bag or worn, can be
## made one.
func _refresh_make() -> void:
	if _make_button == null:
		return
	var item := _open_piece()
	_make_button.disabled = not _purse.can_make_heirloom(item)
	_make_button.tooltip_text = ("Open the item you would keep" if item == null
			else "This item is broken" if item.broken else "Keep this when the world is left behind")


func _on_make_pressed() -> void:
	var item := _open_piece()
	if item != null:
		_ask("heirloom", "Heirloom", "Make %s an heirloom? It is the one item of this world you keep."
				% item.display_name(), "Keep", "LightButton", _on_heirloom_pressed.bind(item), false)


func _on_heirloom_pressed(item: Item) -> void:
	if not _purse.make_heirloom(item):
		return
	print("Made %s (%s, level %d) an heirloom" % [item.display_name(), item.rarity_name(), item.level])
	_select_item(-1)
	heirloom_made.emit(item)


## Every write the page makes. Nothing without a path: a transcension's pages have none, the main scene
## making that one write as the black screen is left.
func _save() -> void:
	if not _save_path.is_empty():
		_purse.save(_save_path)


func _on_equip_pressed(item: Item, socket: Equipment.Socket) -> void:
	if inventory.equip(item, socket):
		Juice.sound(EQUIP_SOUND)
		_save()
	_select_item(-1)


func _on_unequip_pressed(socket: Equipment.Socket) -> void:
	if inventory.unequip(socket):
		Juice.sound(EQUIP_SOUND)
		_save()
	_select_socket(-1)


func _on_discard_pressed(item: Item) -> void:
	if inventory.remove(item):
		print("Discarded %s (%s, level %d)" % [item.type, item.rarity_name(), item.level])
		_salvaged([item])
		_save()
	_select_item(-1)


## Priced and taken out first, paid for second, so a piece no longer in the bag is never paid for.
func _on_sell_pressed(item: Item) -> void:
	var price := TownPrices.sell_price(item)
	if inventory.remove(item):
		_purse.sell_for(price)
		print("Sold %s (%s, level %d) for %s gold"
				% [item.type, item.rarity_name(), item.level, BigNumber.format(price)])
		_save()
	_select_item(-1)


## The sheet redrawn: the doll (the stones page's tree), or folded away only the caret that brings it
## back. What a selected piece would replace is never written here: that is the hover card's, under Alt.
func _refresh_worn() -> void:
	# The tree redrawn (a craft, a placing) stays where it was scrolled to: its new scroll starts at the top
	# (a tester's report, 2026-12-16). Zero when no tree stood here, so a tree just opened starts at the top.
	var kept := 0
	if _tree != null and is_instance_valid(_tree) and _tree.get_parent() is ScrollContainer:
		kept = (_tree.get_parent() as ScrollContainer).scroll_vertical
	var tree := _shows_tree()
	# The tree standing again in the same frame keeps its scroll, and the frame round it, where they stand: only the
	# bars over and under it are made again. Its shelves are re-dressed, and built again only where its rows changed
	# (`SkillTreeView.fill`); building them all again at every redraw of the bag froze a phone for a second at a tap,
	# and moving them into a new scroll costs half of that, the theme running down every shelf again (2026-12-16).
	var standing := _standing_tree(tree)
	if standing.is_empty() and _tree != null and is_instance_valid(_tree) and _tree.black == _stones \
			and _tree.get_parent() is ScrollContainer:
		if is_instance_valid(_spare_tree):
			_spare_tree.get_parent().free()
		var scroll := _tree.get_parent()
		scroll.get_parent().remove_child(scroll)
		_spare_tree = _tree
	_doll = null
	_tree = null
	if standing.is_empty():
		UITheme.clear(_worn_body)
	else:
		UITheme.clear(_worn_body, standing[1])
		if standing[1] != standing[0].get_parent():
			UITheme.clear(UITheme.body_of(standing[1]), standing[0].get_parent())
	if not _stones and not _heirlooms:
		# Beside the star's tree the bag is dressed as the doll's sheet (the user's, 2026-11-05): bare wood, no bar, no
		# count, the X on the tree's bar instead.
		_panel.get_child(0).visible = not tree_first()
		(_panel.get_child(1) as PanelContainer).theme_type_variation = "WoodPanel" if tree_first() else "HeadedPanel"
		_count.get_parent().visible = not tree_first()
		# The star's tree is a titled panel of its own, as on the stones page, never on the sheet's wood.
		if tree_first():
			_worn_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		else:
			_worn_panel.remove_theme_stylebox_override("panel")
	# Hide folds the doll away, never the only place a node can go.
	_worn_panel.visible = (tree or not _doll_hidden) and not tabbed
	_show_button.visible = _doll_hidden and not tree and not tabbed
	if _wearing():
		UITheme.clear(_sections)
		_show_doll(_sections)
	elif _worn_panel.visible:
		if tree:
			_show_tree(standing)
		else:
			_show_doll(_worn_body)
	# Measured again deferred: a container's minimum is only right once it has laid out its new children.
	layout()
	layout.call_deferred()
	if _tree != null and kept > 0:
		_keep_tree_scroll(kept)


## `kept` put back on the new tree's scroll as the frame's layout ends and once more the next frame: until its
## shelves have laid out (wrapped lines measure a frame late) the scroll is short and would clamp it to the top.
func _keep_tree_scroll(kept: int) -> void:
	if not is_inside_tree():
		return
	var scroll := _tree.get_parent() as ScrollContainer
	var put := func() -> void:
		if is_instance_valid(scroll):
			scroll.scroll_vertical = kept
	put.call_deferred()
	get_tree().process_frame.connect(put, CONNECT_ONE_SHOT)


## Whether the tree stands in the doll's place: always on the stones page; on the ordinary bag once the star is
## pressed, never at a counter, which keeps its doll (the user's, 2026-11-05).
func _shows_tree() -> bool:
	if _stones:
		return true
	if _heirlooms or _transcending or tabbed or not _services.is_empty():
		return false
	return tree_open


## Whether the star's tree is the main panel, standing where the bag does, with the bag beside it showing only
## the nodes (the user's, 2026-11-05): the ordinary bag's, never at a counter.
func tree_first() -> bool:
	return tree_open and not (_stones or _heirlooms or _transcending or tabbed or not _services.is_empty())


## The first free slot the tree shows for the node held, or null: what the first node's step lights.
func free_slot() -> Control:
	if _tree == null:
		return null
	for path: String in _tree.squares:
		if path != "" and not _purse.skills.stones.has(path):
			return _tree.squares[path]
	return null


## The tree's shelf or free slot at `path` where it stands, or null: what `DEEP_STEP` lights.
func tree_square(path: String) -> Control:
	return _tree.squares.get(path) if _tree != null else null


## The tree's root shelf where it stands, or null: what a first point lights, its lines and all (the user's,
## 2026-12-11).
func root_square() -> Control:
	return _tree.shelves.get("") if _tree != null else null


## The doll into `holder`, its squares dressed for what is selected, held or on the cursor, and Hide in its
## corner on the sheet; centred in the grid's place, where the tab is the way back.
func _show_doll(holder: VBoxContainer) -> void:
	_doll = Doll.new(inventory.equipment, _worn_selected)
	_doll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_doll.gui_input.connect(_on_doll_input)
	_doll.set_drag_forwarding(Callable(), _can_drop_on_doll, _drop_on_doll)
	for socket: Equipment.Socket in _doll.squares:
		var slot: ItemSlot = _doll.squares[socket]
		var item := inventory.equipment.item_at(socket)
		if item != null and not _buttonless():
			slot.set_meta(ItemCard.KEYS, {"shift": "unequip"})
		if socket == _worn_selected:
			slot.set_meta(ItemCard.BESIDE, _actions)
			_pin_for_orb(slot)
		_dim_for_orb(slot, item)
		# A bag piece on the cursor dims every socket its Equip would refuse.
		if _lifted != null and inventory.items.has(_lifted) and not inventory.can_equip(_lifted, socket):
			slot.modulate = OrbSlot.DIM
	if _has_loadouts():
		holder.add_child(_loadout_row())
	holder.add_child(_doll)
	if holder != _worn_body or not foldable:
		return
	# Hide, in the corner the figure leaves empty. Anchored and grown leftwards because a button's
	# size is not known until the theme reaches it.
	var fold := UITheme.button("", "BrownIconButton", "Hide what is equipped")
	fold.icon = load(HIDE_ICON)
	fold.anchor_left = 1.0
	fold.anchor_right = 1.0
	fold.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	fold.pressed.connect(_on_fold_pressed)
	_doll.add_child(fold)


## Whether the doll stands under the loadout buttons: once the fifth wall is down or the dev tick says so, never on
## the way out of a world.
func _has_loadouts() -> bool:
	var opened := WallUnlocks.has(_purse.walls_ever(), WallUnlocks.LOADOUTS) or Settings.loadouts_unlocked()
	return opened and not _transcending


## 1 2 3, the one worn raised in the go button's green.
func _loadout_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for n in Inventory.LOADOUTS:
		var worn := n == inventory.loadout
		var button := UITheme.button(str(n + 1), UITheme.GO_BUTTON if worn else "LightButton", "")
		button.name = LOADOUT_NAME + str(n + 1)
		button.pressed.connect(_on_loadout_pressed.bind(n))
		if not worn and LOADOUT_SEEN not in _purse.tips:
			var tween := button.create_tween().set_loops()
			tween.tween_property(button, "modulate", LOADOUT_PULSE, LOADOUT_PULSE_SECONDS)
			tween.tween_property(button, "modulate", Color.WHITE, LOADOUT_PULSE_SECONDS)
		row.add_child(button)
	return row


## Loadout `n`'s button where it stands, or null: what keys 1 to 3 press (`main_scene`).
func loadout_button(n: int) -> Button:
	return find_child(LOADOUT_NAME + str(n + 1), true, false) as Button


func _on_loadout_pressed(n: int) -> void:
	if LOADOUT_SEEN not in _purse.tips:
		_purse.tips.append(LOADOUT_SEEN)
	if inventory.switch_loadout(n):
		Juice.sound(EQUIP_SOUND)
	_save()
	_select_item(-1)


## The tree drawn for what a press on it does now: placing the node held (`held_stone`), its free slots showing
## and what it would replace ringed, or an orb's work; with neither, during a run, spending a point.
func _dress_tree() -> void:
	var stone := held_stone()
	var from: Variant = _purse.skills.stones.find_key(stone)
	_tree.carried = "" if from == null else from
	_tree.all_slots = not _stones and Settings.tree_slots
	_tree.flat = Settings.tree_flat
	# Both dolls summed once for the whole redress, never once a question (2026-12-16).
	var more := {} if _stones else _purse.node_points()
	if _stones or stone != null or _armed != "":
		_tree.fill(_purse.skills, false, _fits.bind(stone) if stone != null else Callable())
	else:
		SkillsPage.fill_view(_purse, _tree, more)
	if not _stones:
		SkillsPage.show_points(_purse, _tree_points, _tree_reset)
		var why := _purse.why_not_fill(more)
		_tree_fill.disabled = not why.is_empty()
		_tree_fill.tooltip_text = why if not why.is_empty() else FILL_TIP
		# The cream's inks cannot be read on the wood: outlined instead, as the tree's corner words are.
		if not tree_first():
			_tree_points.add_theme_color_override("font_color",
					Palette.LEAF_LT if _purse.skills.points(_purse.level) > 0 else Palette.BONE)
	for path: String in _tree.squares:
		if _purse.skills.stones.has(path):
			var placed: Item = _purse.skills.stones[path]
			_dim_for_orb(_tree.squares[path], placed)


## The node a press on the tree would put somewhere: the one on the cursor, the placed one carried by its grip,
## or the one open in the bag; null for none.
func held_stone() -> Item:
	var held: Item = _lifted
	if held == null and not _carried.is_empty():
		held = _purse.skills.stones.get(_carried)
	if held == null:
		held = _open_piece()
	return held if held != null and held.is_stone() else null


## Whether `stone` may go to `path`: a placed one moving into a slot nothing stands in (`SkillTree.can_move`), one
## from the bag placed there, over a node too (`Inventory.can_place_stone`).
func _fits(path: String, stone: Item) -> bool:
	var from: Variant = _purse.skills.stones.find_key(stone)
	if from != null:
		return SkillTree.can_move(from, path, _purse.skills.stones)
	return _purse.can_place_stone(stone, path)


func _on_tree_fill_pressed() -> void:
	if _purse.fill_tree() > 0:
		_save()
		_dress_tree()
		points_moved.emit()


func _on_tree_slots_toggled(on: bool) -> void:
	Settings.tree_slots = on
	Settings.save()
	_dress_tree()


func _on_tree_flat_toggled(on: bool) -> void:
	Settings.tree_flat = on
	Settings.save()
	_dress_tree()


## Spends nothing itself: the points already waiting go in with the next level's, or by Spend all.
func _on_tree_auto_toggled(on: bool) -> void:
	Settings.tree_auto = on
	Settings.save()


func _on_tree_reset_pressed() -> void:
	if _purse.respec():
		_save()
		refresh_gold()
		_dress_tree()
		points_moved.emit()


## One of the toggles at the tree's top right, green while on (the user's, 2026-12-14).
func _tree_toggle(mark: Array[String], tip: String, on: bool, toggled: Callable) -> Button:
	var made := UITheme.button("", "BrownIconButton", tip)
	var dress := func(lit: bool) -> void:
		made.theme_type_variation = "GreenIconButton" if lit else "BrownIconButton"
		made.icon = ImageTexture.create_from_image(UITheme.stamp(mark,
				{"#": UITheme.GO_FONT_COLOR if lit else UITheme.FONT_COLOR}))
	made.toggle_mode = true
	made.button_pressed = on
	dress.call(on)
	made.toggled.connect(dress)
	made.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	made.custom_minimum_size = TREE_TOGGLE
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	made.toggled.connect(toggled)
	return made


## The skill tree in the doll's place: under a bar of its own on the stones page, during a run between the free
## points and the Reset, in the room `_tree_height` leaves it, at most `TREE_MOST` across. What its presses and
## drops do: `_on_tree_pressed`, `_put`, `_carry`.
## `standing` is `_standing_tree`'s: the tree already standing, kept with its scroll and frame.
func _show_tree(standing := []) -> void:
	var spare := standing.is_empty() and is_instance_valid(_spare_tree)
	var view: SkillTreeView = _spare_tree if spare else SkillTreeView.new() if standing.is_empty() else standing[0]
	_spare_tree = null
	_tree = view
	if standing.is_empty() and not spare:
		view.black = _stones
		view.slot_pressed.connect(_on_tree_pressed)
		view.grip_tapped.connect(_carry)
		view.lift_asked.connect(func(path: String) -> void:
			if _armed == "" and not _choosing() and _purse.skills.stones.has(path):
				_lift(_purse.skills.stones[path]))
		view.hold_ended.connect(_save)
		view.set_drag_forwarding(Callable(), _can_drop_on_tree, _drop_on_tree)
	if not _stones:
		_tree_points = UITheme.label()
		if not tree_first():
			_tree_points.add_theme_color_override("font_outline_color", Palette.INK)
			_tree_points.add_theme_constant_override("outline_size", 4)
		_tree_reset = UITheme.priced_button("Reset", 0.0, "SmallButton", SkillsPage.RESET_TIP)
		_tree_reset.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_tree_reset.pressed.connect(_on_tree_reset_pressed)
		_tree_fill = UITheme.button("Spend all", "SmallButton", FILL_TIP)
		_tree_fill.pressed.connect(_on_tree_fill_pressed)
		_tree_slots = _tree_toggle(SLOTS_MARK, SLOTS_TIP, Settings.tree_slots, _on_tree_slots_toggled)
		_tree_flat = _tree_toggle(FLAT_MARK, FLAT_TIP, Settings.tree_flat, _on_tree_flat_toggled)
		_tree_auto = _tree_toggle(AUTO_MARK, AUTO_TIP, Settings.tree_auto, _on_tree_auto_toggled)
		_tree_auto.visible = WallUnlocks.has(_purse.walls_ever(), WallUnlocks.AUTOFILL)
	_dress_tree()
	# On the black screen and as the star's main panel a titled panel of its own, the bag's twin.
	var outer: Control = _worn_body
	var body := _worn_body
	if not standing.is_empty() and standing[1] != view.get_parent():
		outer = standing[1]
		body = UITheme.body_of(standing[1])
	elif standing.is_empty() and (_stones or tree_first()):
		var framed := UITheme.titled_panel(SkillsPage.TITLE, "Close the skill tree" if tree_first() else "",
				closed.emit if tree_first() else Callable())
		framed.size_flags_vertical = Control.SIZE_EXPAND_FILL
		# No X, but as tall a bar as the bag's beside it, which has one.
		(UITheme.title_of(framed).get_parent() as Control).custom_minimum_size.y = UITheme.icon_size("CloseButton").y
		_worn_body.add_child(framed)
		outer = framed
		body = UITheme.body_of(framed)
	# A thin bar once the list runs past its box, as on the skills page.
	var scroll: ScrollContainer = view.get_parent()
	if spare:
		# A tree just opened starts at the top, as a new one would.
		scroll.scroll_vertical = 0
		body.add_child(scroll)
	elif standing.is_empty():
		scroll = UITheme.scroll()
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		scroll.add_child(view)
		body.add_child(scroll)
	if not _stones:
		var top := HBoxContainer.new()
		_tree_points.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(_tree_points)
		top.add_child(_tree_auto)
		top.add_child(_tree_flat)
		top.add_child(_tree_slots)
		body.add_child(top)
		body.move_child(top, scroll.get_index())
	if not _stones:
		var foot := HBoxContainer.new()
		foot.alignment = BoxContainer.ALIGNMENT_CENTER
		foot.add_theme_constant_override("separation", int(WORN_GAP))
		foot.add_child(_tree_fill)
		foot.add_child(_tree_reset)
		body.add_child(foot)
	# The bar and the frame: the panel less what stands in the scroll's place -- a kept scroll's last size not counted.
	scroll.custom_minimum_size = Vector2.ZERO
	var chrome := outer.get_combined_minimum_size()
	# Bare on the sheet, its frame is the wood's.
	if not _stones:
		chrome += _worn_panel.get_theme_stylebox("panel").get_minimum_size()
	var room := _room()
	var most := Vector2(room.size.x / _ui_scale - 2 * UITheme.EDGE, _tree_height(room)) - chrome
	if not _narrow():
		most.x -= _panel.get_combined_minimum_size().x + WORN_GAP
		if not _stones:
			# The star's tree covers the character panel's corner, as any page but the bag does.
			most.x -= TREE_COLUMN + (0.0 if tree_first() else CHARACTER_ROOM)
	# All the room it is given down the page, the list scrolling in it: a shorter panel would hand the room back
	# to the bag beside or under it, and move as nodes are placed.
	scroll.custom_minimum_size = Vector2(minf(most.x, TREE_MOST), most.y)


## [the tree, what stands for it in `_worn_body`: its scroll, or the frame round that] when the tree standing may stay
## for the next redraw (`tree`, it stands again): on this page's kind of screen and in the same frame. Else [].
func _standing_tree(tree: bool) -> Array:
	if not tree or _tree == null or not is_instance_valid(_tree) \
			or _tree.black != _stones or not _tree.get_parent() is ScrollContainer:
		return []
	var scroll := _tree.get_parent() as ScrollContainer
	var framed := _stones or tree_first()
	var holder: Node = scroll if scroll.get_parent() == _worn_body else scroll.get_parent().get_parent().get_parent()
	if holder.get_parent() != _worn_body or framed != (holder != scroll):
		return []
	return [_tree, holder]


## Panel pixels the tree's panel may stand: across a window the bag's height on the black screen; held
## upright what is left above the bag once it is docked (`UITheme.dock`: as tall as it holds, half the
## window at most, `TREE_BAG_SHARE` of it under the star).
func _tree_height(room: Rect2) -> float:
	if not _narrow():
		return room.size.y / _ui_scale - 2 * UITheme.EDGE if tree_first() else _transcend_height(room)
	var share := TREE_BAG_SHARE if tree_first() else 0.5
	var most := minf(room.size.y, get_viewport_rect().size.y * share) / _ui_scale - 2 * UITheme.EDGE
	return room.size.y / _ui_scale - 2 * UITheme.EDGE - minf(UITheme.natural_height(_panel), most) - WORN_GAP


## The bag's height on the black screen across a window: `TRANSCEND_HEIGHT` of what the edges leave.
func _transcend_height(room: Rect2) -> float:
	return floorf((room.size.y / _ui_scale - 2 * UITheme.EDGE) * TRANSCEND_HEIGHT)


## A press on the tree's shelf or free slot `path`: an orb in hand goes into the node placed there; a node carried
## by its grip goes there if it may, else is put down; otherwise the node open in the bag goes in, if it may; with
## none open, during a run, it is a point spent there.
func _on_tree_pressed(path: String) -> void:
	var placed: Item = _purse.skills.stones.get(path)
	if _armed != "":
		if placed != null:
			_orb_on(placed)
		return
	if not _carried.is_empty():
		var carried: Item = _purse.skills.stones[_carried]
		if _fits(path, carried):
			_put(carried, path)
		else:
			_select_item(-1)
		return
	var piece := _open_piece()
	if not _stones and (piece == null or not piece.is_stone()):
		if SkillsPage.learn(_purse, path, _tree, _save):
			_dress_tree()
			learned.emit(SkillTreeView.glow_of(_purse.skills.stones.get(path)))
			points_moved.emit()
		return
	if not _tell_too_deep(piece, path):
		_place(piece, path)


## Says on the tree why a node from the bag cannot go in `path` when the reason is its tier, and whether it did.
func _tell_too_deep(stone: Item, path: String) -> bool:
	if stone == null or _purse.skills.stones.values().has(stone):
		return false
	var why := SkillTree.too_deep(stone, path, _purse.skills.stones)
	if not why.is_empty():
		_tree.tell(path, why)
	return not why.is_empty()


## Whether an orb going into `item` puts it to sleep: a working node of the tree during a run (the user's,
## 2026-12-16; until then it refused every orb), so a world's power never grows from a craft mid-run.
func _lulls(item: Item) -> bool:
	return not _stones and not item.inert and _purse.skills.stones.values().has(item)


## A tap on a placed node's grip picks it up, its free slots showing, until a tap puts it in one (`_on_tree_pressed`)
## or anywhere else down; a tap on the grip again puts it down (the user's tap-and-place, 2026-12-10).
func _carry(path: String) -> void:
	if _armed == "" and not _choosing():
		_select(-1, -1, "" if path == _carried else path)


## `stone` to `path`: moved there with all that hangs off it if it is placed already, else placed from the bag.
func _put(stone: Item, path: String) -> void:
	var from: Variant = _purse.skills.stones.find_key(stone)
	if from == null:
		_place(stone, path)
		return
	if not _purse.skills.move(from, path):
		return
	print("Moved %s from %s to %s" % [stone.display_name(), from, path])
	_save()
	_select_item(-1)
	points_moved.emit()


## `stone` into the tree at `path`, if it may stand there: pressed there while open, or dropped there. What it
## replaces goes to the bag, and points left with nothing leading to them come back (`Skills.settle`).
func _place(stone: Item, path: String) -> void:
	if stone == null or not _purse.place_stone(stone, path, not _stones):
		return
	print("Placed %s at %s" % [stone.display_name(), path])
	_save()
	_select_item(-1)
	points_moved.emit()


## A click on a filled socket opens it, a second shuts it. Counted as it lets go, as the grid's is, so
## that a mouse's press that travels lifts the piece instead (`_lift`).
func _on_doll_input(event: InputEvent) -> void:
	Cursors.over_squares(_doll, event, _armed != "")
	if _travelling(event):
		_moved(event)
		var lifted := _doll.worn_at(_drag_from)
		if lifted >= 0 and _lifts() and (_dragged >= DRAG_THRESHOLD or _finger_lift):
			_lift(inventory.equipment.item_at(lifted))
		return
	if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		return
	# Before anything redraws the doll out of the tree: freed under its own press, it would let the
	# press through to the map behind it.
	_doll.accept_event()
	var press := event as InputEventMouseButton
	if press.pressed:
		_drag_from = press.position
		_pressed()
		return
	var socket := _doll.worn_at(press.position)
	if socket < 0 or _dragged >= _slop():
		return
	if _armed != "":
		_orb_on(inventory.equipment.item_at(socket))
	elif press.shift_pressed or press.ctrl_pressed:
		_pick(-1, socket)
		_press_action(press.shift_pressed)
	else:
		_pick(-1, -1 if socket == _worn_selected else socket)


func _on_fold_pressed() -> void:
	_doll_hidden = not _doll_hidden
	refresh()


## Whether the doll stands in the grid's place: `tabbed`, with the Equipment tab open.
func _wearing() -> bool:
	return tabbed and _equipment_tab


## Items or Equipment: what was open shuts, as at any other change of selection.
func _open_side_tab(equipment: bool) -> void:
	_equipment_tab = equipment
	_select(-1, -1)


func _dress_side_tabs() -> void:
	for i in _side_tabs.size():
		_side_tabs[i].visible = tabbed
		dress_tab(_side_tabs[i], _mark(SIDE_TABS[i][0], (i == 1) == _equipment_tab), (i == 1) == _equipment_tab)


static func _mark(mark: String, lit: bool) -> Texture2D:
	return load(FILTER_MARK % [mark, "green" if lit else "brown"])


## A tab off a panel's edge, `icon` its mark: its face for whether it is open (`TAB_OPEN`, `TAB_SHUT`), a shut one
## lit cream under the mouse; drawn for the right edge, or mirrored for the left (`left_edge`). `TownPage`'s too.
static func dress_tab(tab: Button, icon: Texture2D, lit: bool, left_edge := false) -> void:
	tab.icon = icon
	var wide := FRAME + TAB_OUT if lit else 1 + TAB_SHUT_OUT
	# The mark in the middle of what stands past the frame, short of the outer edge's two columns.
	var inner := (FRAME if lit else 1) + floorf((wide - (FRAME if lit else 1) - 2 - tab.icon.get_width()) / 2.0)
	var outer := wide - inner - tab.icon.get_width()
	var top := floorf((TAB_TALL - tab.icon.get_height()) / 2.0)
	var rows := TAB_OPEN if lit else TAB_SHUT
	for state: String in UITheme.STATES:
		var image := UITheme.stamp(rows, {"a": Palette.TEXT, "d": Palette.TEXT_SOFT, "c": Palette.PANEL_CREAM,
				"f": Palette.PANEL_CREAM if state == "hover" else Palette.SLOT_TAN})
		if left_edge:
			image.flip_x()
		var face := StyleBoxTexture.new()
		face.texture = ImageTexture.create_from_image(image)
		face.texture_margin_left = 2 if left_edge else rows[0].length() - 3
		face.texture_margin_right = rows[0].length() - 3 if left_edge else 2
		face.texture_margin_top = 1
		face.texture_margin_bottom = 2
		face.content_margin_left = outer if left_edge else inner
		face.content_margin_right = inner if left_edge else outer
		face.content_margin_top = top
		face.content_margin_bottom = TAB_TALL - top - tab.icon.get_height()
		tab.add_theme_stylebox_override(state, face)


## The piece the bag has open, bag item or worn, or null.
func _open_piece() -> Item:
	if _selected >= 0 and _selected < inventory.items.size():
		return inventory.items[_selected]
	if _worn_selected >= 0:
		return inventory.equipment.item_at(_worn_selected)
	return null


## Where `item` stands, its grid square or its socket on the doll, or null: what a first step lights
## (`main_scene._step_target`), as are `action`, `tray_square` and `orb_in_hand`.
func square_of(item: Item) -> Control:
	for slot: Node in _squares():
		if (slot as ItemSlot).item == item:
			return slot
	if _doll != null:
		for socket: Equipment.Socket in _doll.squares:
			if inventory.equipment.item_at(socket) == item:
				return _doll.squares[socket]
	return null


## The open piece's button that reads `text`, or null.
func action(text: String) -> Button:
	for button: Node in _action_box.get_children():
		if button is Button and (button as Button).text == text:
			return button
	return null


## The tray's square for `orb`, or null.
func tray_square(orb: String) -> Control:
	for slot: Node in _orb_tray.get_children():
		if (slot as OrbSlot).orb == orb:
			return slot
	return null


## The orb in hand, or "".
func orb_in_hand() -> String:
	return _armed


## The trays redrawn: every orb lit whatever is open, since an orb is picked up, never spent on the
## open piece.
func refresh_orbs() -> void:
	UITheme.clear(_orb_tray)
	# The square the card described has just been freed.
	_show_held_card()
	if _transcending and not _stones:
		# No tray over a transcension's bag or its heirlooms.
		_orb_tray.hide()
		_orb_rule.hide()
		return
	# No tray until the first orb; once seen it stays, even with every orb spent.
	var orbs := _purse.total_orbs() > 0 or "first_orb" in _purse.tips
	_orb_rule.visible = orbs
	_orb_tray.visible = orbs
	for orb: String in OrbTable.orbs():
		_orb_tray.add_child(_tray_slot(orb, _purse.orb_count(orb)))


func _tray_slot(orb: String, count: int) -> OrbSlot:
	var slot := OrbSlot.make(orb, count, true, orb == _armed)
	slot.picks_up = true
	slot.pressed.connect(_on_orb_pressed)
	slot.hovered.connect(_on_orb_hovered.bind(slot))
	slot.unhovered.connect(_show_held_card)
	return slot


## A press in the tray picks the orb up, or puts the held one down. An open piece stays open, its card
## pinned up (`PINNED`, set in `refresh`), so the next press on it or its card spends the orb there (the
## user's, 2026-12-11, over the 2026-10-01 rule that shut it).
func _on_orb_pressed(orb: String) -> void:
	if _count_of(orb) <= 0:
		return
	_armed = "" if orb == _armed else orb
	refresh()


## How many of `orb` the player has to spend.
func _count_of(orb: String) -> int:
	return _purse.orb_count(orb)


## The held orb on a piece that is not the bag's: one off a vendor's shelf. `written` is called between
## the change and the save, so whoever owns the piece writes it down in the same write the orb is
## spent in.
func craft_held(item: Item, written: Callable) -> void:
	if _armed != "":
		_craft(_armed, item, written)


## The held orb pressed on one of the player's own pieces: in the bag, worn, or a stone in the tree.
## Under a finger a tap on the piece only puts its card up and selects it (the orb's spotlight reads
## `Cursors.selected`); only a tap on that card spends the orb (`card_tap`; the user's, 2026-12-10).
func _orb_on(item: Item) -> void:
	if Cursors.touched:
		Cursors.applies(item)
		return
	_craft(_armed, item)


## Asked first where the orb costs more than itself, each question with its tick (the user's, 2026-12-16): a
## Transmutation lowering a rarity, and a working node going inert (`_lulls`). Nothing asks where it would do nothing.
func _craft(orb: String, item: Item, written := Callable()) -> void:
	var deed := _apply_orb.bind(orb, item, written)
	if OrbTable.can_apply(orb, item):
		if _lulls(item):
			deed = _ask.bind(LULL, "Inert node", "Crafting this node makes it inert until you transcend. "
					+ "The skill points in it and under it come back.", "Craft", "LightDangerButton", deed)
		if orb == "Orb of Transmutation" and item.rarity > ItemRarity.Rarity.UNCOMMON:
			deed = _ask.bind(LOWER, "Transmute", "Transmute this %s %s? It becomes magic, with new modifiers."
					% [item.rarity_label().to_lower(), item.display_name()], "Transmute", "LightDangerButton", deed)
	deed.call()


## Applied first and spent second: nothing is spent when the orb has nothing to do to the piece.
func _apply_orb(orb: String, item: Item, written: Callable) -> void:
	var before := item.mods.map(func(mod: Dictionary) -> Dictionary: return mod.duplicate(true))
	if not OrbTable.apply(orb, item, _craft_rng):
		return
	ItemDetails.note_fresh(orb, item, before)
	var lulled := _lulls(item)
	if lulled:
		_purse.skills.lull(_purse.skills.stones.find_key(item))
	if written.is_valid():
		written.call()
	_purse.spend_orb(orb)
	if orb == "Orb of Chaos":
		_purse.tick("chaos")
	_save()
	_spent(orb, item, _purse.orb_count(_armed))
	if lulled:
		points_moved.emit()


## What follows an orb going into `item`, `left` of the held one remaining: put down with the last,
## the page redrawn, heard and told (`crafted`).
func _spent(orb: String, item: Item, left: int) -> void:
	print("Spent %s on %s (%s, level %d)" % [orb, item.display_name(), item.rarity_name(), item.level])
	if left <= 0:
		_armed = ""
	refresh()
	_orb_applied()
	crafted.emit(orb)


## Silent where the orb had nothing to do: only a spent one is heard.
func _orb_applied() -> void:
	for layer: AudioStream in ORB_APPLIED_SOUNDS:
		Juice.sound(layer)


## Whether wearing `item` loses nothing and gains something against what Equip would take off (the
## emptiest socket it fits, both hands for a two-hander; nothing on a bare socket). A swap that trades
## one stat for another gets no mark, and nor does a piece Equip would refuse (`Inventory.can_equip`):
## an arrow over a greyed Equip is a promise the next press breaks.
static func is_upgrade(item: Item, player: Inventory) -> bool:
	var equipment := player.equipment
	if item in equipment.worn.values():
		return false
	var sockets := equipment.sockets_for(item)
	if sockets.is_empty() or not player.can_equip(item, sockets[0]):
		return false
	var changes := ItemDetails.deltas(item, equipment.displaced_by(sockets[0], item)).values()
	return not changes.is_empty() and changes.all(func(change: float) -> bool: return change >= 0.0)


## The arrow in a square's top-right corner that says `is_upgrade`.
static func _upgrade_mark() -> TextureRect:
	if _upgrade_texture == null:
		_upgrade_texture = ImageTexture.create_from_image(
				UITheme.stamp(UPGRADE, {"#": Palette.LEAF_LT, "o": Palette.INK}))
	var mark := TextureRect.new()
	mark.name = UPGRADE_NAME
	mark.texture = _upgrade_texture
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.position = Vector2(ItemSlot.SIDE - UPGRADE[0].length() - 1, 1)
	return mark


## The bookmark in a square's top-left corner that says a loadout remembers it.
static func _kept_mark() -> TextureRect:
	if _kept_texture == null:
		_kept_texture = ImageTexture.create_from_image(UITheme.stamp(KEPT, {"#": Palette.ICE, "o": Palette.INK}))
	var mark := TextureRect.new()
	mark.name = KEPT_NAME
	mark.texture = _kept_texture
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.position = Vector2(1, 1)
	return mark


## The open piece's square keeps its card up while an orb is held, the cursor off to the tray or nowhere.
func _pin_for_orb(slot: ItemSlot) -> void:
	if _armed != "":
		ItemCard.pin(slot)


## A square the held orb can do nothing to goes as grey as an orb with nothing to do.
func _dim_for_orb(slot: Control, item: Item) -> void:
	if _armed != "" and item != null and not OrbTable.can_apply(_armed, item):
		slot.modulate = OrbSlot.DIM


## Placed now and again deferred: the first pass measures labels that have not laid out yet.
func _on_orb_hovered(orb: String, slot: OrbSlot) -> void:
	_orb_card.fill(orb, _count_of(orb))
	_orb_card.show()
	_place_orb_card(slot.get_global_rect())
	_place_orb_card.call_deferred(slot.get_global_rect())


## Under a finger the orb in hand keeps its card up, centred at the window's top, clear of the pieces it
## is pressed on (the user's, 2026-10-29); otherwise the card goes. A held finger's read of another orb
## stands it by that square until the finger lifts.
func _show_held_card() -> void:
	if _orb_card == null:
		return
	if not Cursors.touched or _armed == "":
		_orb_card.hide()
		return
	_orb_card.fill(_armed, _count_of(_armed))
	_orb_card.show()
	_place_held_card()
	_place_held_card.call_deferred()


## Where the held orb's card at the window's top ends (`_show_held_card`), in window pixels, or 0.
func held_card_bottom() -> float:
	return _orb_card.get_global_rect().end.y if _orb_card.visible and Cursors.touched and _armed != "" else 0.0


func _place_held_card() -> void:
	if not _orb_card.visible or _armed == "":
		return
	var card := _orb_card.get_combined_minimum_size() * _ui_scale
	_orb_card.global_position = Vector2(roundf((get_viewport_rect().size.x - card.x) / 2.0),
			SLOT_GAP * _ui_scale)


## Above the square: the screen edge is on one side of the tray and the sheet on the other.
func _place_orb_card(anchor: Rect2) -> void:
	if not _orb_card.visible:
		return
	var card := _orb_card.get_combined_minimum_size() * _ui_scale
	var spot := Vector2(anchor.position.x, anchor.position.y - card.y - SLOT_GAP * _ui_scale)
	_orb_card.position = spot.clamp(Vector2.ZERO, (get_viewport_rect().size - card).max(Vector2.ZERO))
