class_name SkillsPage
extends Control
## The skills page on the left edge: the free points and the zoom over the player's skill tree
## (`SkillTreeView`), and a Reset that buys every point back for gold. A press on a stone puts a point in
## it, or on an inert one says why not; the tree itself is built from the bag (`BagPage`), never here.

## The black screen's card's and its tree panel's too: the tree is "Skill tree" wherever it stands, and
## what is placed in it a node (the review of 2026-10-09).
const TITLE := "Skill tree"
## The Reset's tooltip while it can be pressed; greyed, it says why (`show_points`).
const RESET_TIP := "Take back every point, for gold"

signal closed
## Redrawn, and the points to spend may have moved with it.
signal changed
## A point went into a node, whose light is `glow` (`SkillTreeView.glow_of`): the main scene hands it to
## `ItemCard.flash`, the card under the cursor being that node's.
signal learned(glow: Color)

var inventory: Inventory
var _save_path: String
var _ui_scale: float
var _panel: VBoxContainer
var _body: VBoxContainer
var _points: Label
var _scroll: ScrollContainer
var _view: SkillTreeView
var _reset: Button
var area := Rect2()


func _init(player_inventory: Inventory, save_path: String, ui_scale: float) -> void:
	inventory = player_inventory
	_save_path = save_path
	_ui_scale = ui_scale
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UITheme.theme()


func _ready() -> void:
	_panel = UITheme.titled_panel(TITLE, "Close the skill tree", closed.emit)
	_panel.scale = Vector2(_ui_scale, _ui_scale)
	add_child(_panel)
	_body = UITheme.body_of(_panel)
	var top := HBoxContainer.new()
	_body.add_child(top)
	_points = UITheme.label()
	_points.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_points)
	# Scrolled both ways under the points, which stay pinned: a grown tree is wider than a phone. Its
	# thin bars show only once the tree is bigger than its box, which says it can be dragged about.
	_scroll = UITheme.scroll()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_body.add_child(_scroll)
	_view = SkillTreeView.new()
	_view.slot_pressed.connect(_on_stone_pressed)
	_view.zoomed.connect(layout)
	_view.hold_ended.connect(func() -> void: inventory.save(_save_path))
	_scroll.add_child(_view)
	top.add_child(SkillTreeView.zoom_buttons(_view))
	_reset = UITheme.priced_button("Reset", 0.0, "SmallButton", RESET_TIP)
	_reset.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_reset.pressed.connect(_on_respec_pressed)
	_body.add_child(_reset)
	open()


## Redraws the page from the inventory: levels and gold both move while it is shut.
func open() -> void:
	changed.emit()
	show_points(inventory, _points, _reset)
	fill_view(inventory, _view)
	if is_inside_tree():
		layout()


## The free points and the Reset as the inventory has them: this page's, and the bag's tree's.
static func show_points(player: Inventory, points: Label, reset: Button) -> void:
	var free := player.skills.points(player.level)
	points.text = "%d skill point%s" % [free, "" if free == 1 else "s"]
	points.add_theme_color_override("font_color", Palette.LEAF if free > 0 else Palette.TEXT_SOFT)
	var cost := player.respec_cost()
	UITheme.set_price(reset, cost if player.skills.spent() > 0 else 0.0)
	reset.disabled = player.skills.spent() <= 0 or player.gold < cost
	reset.tooltip_text = ("No points spent" if player.skills.spent() <= 0
			else "Not enough gold" if player.gold < cost else RESET_TIP)


## `view` drawn for spending points.
static func fill_view(player: Inventory, view: SkillTreeView) -> void:
	# A new player's cue for where a point goes, over once one has ever been spent.
	view.teaching = Inventory.FIRST_POINT not in player.tips and player.skills.spent() == 0
	view.fill(player.skills, true, null, player.skills.points(player.level), player.node_points())


## A press on `path`, of a tree drawn for spending. Whether a point went in; `save` runs unless the press is
## being held, when `SkillTreeView.hold_ended` says so once. On an inert node `view` says why not.
static func learn(player: Inventory, path: String, view: SkillTreeView, save: Callable) -> bool:
	# A finger's first tap on a stone puts its card up, and the next learns it.
	if not Cursors.applies("node:" + path):
		return false
	if player.why_not_skill(path) == SkillTree.INERT:
		view.tell(path)
		return false
	if not player.rank_up_skill(path):
		return false
	if not view.repeating:
		save.call()
	if path.is_empty():
		print("Learned the root (%d)" % player.skills.rank_of(path))
	else:
		print("Learned %s at %s (%d/%d)" % [player.skills.stones[path].display_name(), path,
				player.skills.rank_of(path), SkillTree.most_ranks(player.skills.stones[path], player.node_points())])
	return true


## The tree's square at `path` ("" the root), or null: what a first step lights.
func square(path: String) -> Control:
	return _view.squares.get(path)


## Docked like every left page, the bag's width at the least; the tree scaled into what that leaves it,
## a whole window pixel at a time, and at the player's zoom scrolled in that box.
func layout() -> void:
	var room := area if area.has_area() else get_viewport_rect()
	var window := get_viewport_rect().size
	var tall := room.size.y
	if UITheme.narrow(window, _ui_scale):
		tall = minf(tall, window.y / 2.0)
	# The frame's sides and everything above and below the scroll, which takes no room of its own.
	_scroll.custom_minimum_size = Vector2.ZERO
	var outer := _panel.get_combined_minimum_size()
	var chrome := Vector2(outer.x - _body.get_combined_minimum_size().x, outer.y)
	var most := Vector2(room.size.x, tall) / _ui_scale - Vector2.ONE * 2.0 * UITheme.EDGE - chrome
	# As wide as the tree fits (the bag's width at the least), whatever the zoom: zoomed, it scrolls inside.
	var tree := _view.fit(most, _ui_scale)
	_scroll.custom_minimum_size.x = maxf(minf(tree.x, most.x), BagPage.WIDTH)
	UITheme.dock(_panel, area, _ui_scale, UITheme.Dock.LEFT, layout)


## One point into a stone; a refused press does nothing. A press held down puts one in again and again,
## saved once it lets go (`SkillTreeView.hold_ended`), so the save and the corner's damage float come
## once, not each point.
func _on_stone_pressed(path: String) -> void:
	if learn(inventory, path, _view, inventory.save.bind(_save_path)):
		open()
		learned.emit(SkillTreeView.glow_of(inventory.skills.stones.get(path)))


func _on_respec_pressed() -> void:
	var cost := inventory.respec_cost()
	if not inventory.respec():
		return
	inventory.save(_save_path)
	print("Reset the skill tree for %s gold" % BigNumber.format(cost))
	open()
