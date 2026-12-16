class_name ItemCard
extends PanelContainer
## The floating card for the piece under the cursor: its `ItemDetails` block on cream beside its square,
## the worn piece's past it under Alt, the keys a press answers at its foot, and a light behind it.
##
## One card for every square in the game, not one a page. An `ItemSlot` takes no mouse, so no square can
## say it is hovered: every square with a card joins `ItemSlot.GROUP`, and the card asks each frame which
## of them the cursor is over (`slot_at`). Whatever draws a square next gets its card for nothing.

## `OrbCard.WIDTH`: the width of every floating block of text.
const WIDTH := 150.0
## The air between the card and the square it describes, in panel pixels.
const GAP := 4

# The metas a square may carry to steer its card.
## A Control standing beside the square (the bag's buttons): the card is placed past the two of them
## together, so it never covers what the square has to press.
const BESIDE := "beside"
## The keys a click on the square answers to, key -> the word the card writes beside that key's
## picture: `{"shift": "equip", "ctrl": "sell"}`. Set by the page that draws the square; Alt is the
## card's own.
const KEYS := "keys"
## A second card of the square's own for Alt, a `func(rows, width)` like its `hint`: an achievement's
## square writes the unique it unlocks, a unique's square in the log its achievement (the user's,
## 2026-10-02). The word Alt is offered under goes in its `KEYS`.
const ALT_CARD := "alt_card"
## Holds the piece up against nothing: one shown as worn on a page that is not its doll's (the
## character page's uniques), where the ordinary doll is the wrong one for an heirloom.
const NO_COMPARE := "no_compare"
## The square's own press is read on its card (a skill point going into a node): the card stays up
## through a press that stays on it, as it does under a held orb.
const STAYS := "stays"
## Keeps the card up while the cursor is on no square at all: the unique picked on the fortuneteller's
## banishing screen, read while the button under it is found.
const PINNED := "pinned"
## Every square `pin` pinned, so the frame's look for one walks those few, never every square there is.
const PINNED_GROUP := &"item_card_pinned"
## Stands the card (and its second) under the square, or over it near the window's foot: an achievement's.
const UNDER := "under"

## How far in from the worn card's right edge its "Equipped" chip hangs, in panel pixels.
const TAG_INSET := 8.0

## How strong a skill point's light is, of an orb's 0 to 1 (`flash`): under the least that has rays.
const POINT_POWER := 0.25
const ORB_SHINE := preload("res://Scenes/UI/orb_shine.gdshader")
## How long the light behind the card takes to swell in, and to die after the least orb and after the
## best, in seconds (`shine`); and the most it reaches past the card's edges, in the card's pixels.
const SHINE_RISE := 0.1
const SHINE_TIME := Vector2(0.4, 1.0)
const SHINE_REACH := 40.0
## The child `flash` adds.
const SHINE_NAME := "Shine"
## How bright the light behind the card stands while the orb in hand could go into the piece under
## it (`lights`): `flash`'s light held low and still, with no rays.
const HOVER_LIFE := 1
## The keys' pictures, cut from the keyboard pack by `tools/ui_kit.py`.
const KEY_ICONS := {
	"alt": "res://Assets/UI/ui_key_alt.png",
	"shift": "res://Assets/UI/ui_key_shift.png",
	"ctrl": "res://Assets/UI/ui_key_ctrl.png",
}

## What the player has on, for the second card. The main scene sets it; without it there is no second card.
var equipment: Equipment
var _ui_scale: float
var _rows: VBoxContainer
var _shown: ItemSlot
## The second card, up while Alt is held: the piece the player is wearing where the hovered one would
## go. A sibling and not a child, because a PanelContainer would lay a child out inside itself.
var _worn := PanelContainer.new()
var _worn_rows: VBoxContainer
## The "Equipped" chip hung on the worn card's top edge (the user's pick, 2026-12-11), on a `Node2D` child
## so the container leaves it be: it moves, scales and hides with `_worn`. Off for an `ALT_CARD`.
var _tag := Node2D.new()
## Which of the sockets with something to lose the worn card holds the piece against (`choices`), and the
## buttons at that card's foot that pick it, Alt+1 / Alt+2 or a tap (the user's ask, 2026-12-11: a ring
## held against either finger). Kept for the session, so every ring in the bag reads against the same finger.
var _choice := 0
var _choice_buttons: Array[Button] = []
const CHOICE_KEYS := [KEY_1, KEY_2]
var _alt := false
## The square last pressed and where, which `hovered` keeps quiet about until the cursor leaves it.
## The square's place and not its piece: a redraw makes new squares, and a vendor's shelf makes new
## `Item`s too (`VendorStock.items`), so nothing pressed is still there to be compared with.
var _muted := Rect2()
var _pressed_at := Vector2.INF
## Under a finger: whether one is down, where the square whose card was up as it came down stood
## (`Rect2()` for none), and whether the tap that lifted there put that card away -- a second tap on a
## piece shuts it (the user's, 2026-11-08), and the card stays down until the next tap.
var _finger_down := false
var _up_at := Rect2()
var _tapped_away := false
## Under a finger, a tap on the card itself is a tap on its square where the page under it says so
## (the user's, 2026-11-08: an orb in hand, a point to spend): `tap.call(slot, false)` asks, and
## `tap.call(slot, true)` does it. Set by the main scene.
var tap: Callable
## Where the square a tap on the card was for stands, by place since the deed redraws it, until the next
## press lands anywhere else: the card stays on it, where the result is read.
var _card_at := Vector2.INF
## Whether an orb was in the hand as the press under way began. The press that spends the last orb
## puts it down before the button is let go of, and its card is still where the result is read.
var _orb_press := false
## The orb in a bag page's hand, or "" (`BagPage.held_changed`, wired in the main scene).
var held := ""
## The light `lights` stands behind the card (`_light`), and its material.
var _hover: Node2D
var _hover_glow: ShaderMaterial
## Whether what the card reads moved under it (`flash`), so it is written again where it stands.
var _stale := false
## What the card was last placed against, so it is placed again as its wrapped lines settle (`_init`).
var _anchor := Rect2()


func _init(ui_scale: float) -> void:
	_ui_scale = ui_scale
	_rows = _dress(self)
	_worn_rows = _dress(_worn)
	_worn.hide()
	var chip := UITheme.chip("Equipped")
	# Its own theme: a `Node2D` breaks the chain a Control finds its theme through.
	chip.theme = UITheme.theme()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tag.add_child(chip)
	_worn.add_child(_tag)
	_worn.resized.connect(func() -> void:
		_tag.position = Vector2(_worn.size.x - chip.get_combined_minimum_size().x - TAG_INSET,
				-chip.get_combined_minimum_size().y / 2.0))
	_hover = _light()
	_hover_glow = _hover.material
	_hover.hide()
	_hover.draw.connect(func() -> void: _hover_glow.set_shader_parameter("card", size))
	resized.connect(_hover.queue_redraw)
	add_child(_hover)
	# Both of `_process`'s passes can measure a fresh card before its lines wrap: a size kept from then
	# left it tall, and under its square flipped it over the square to the window's top.
	for panel: PanelContainer in [self, _worn]:
		panel.minimum_size_changed.connect(func() -> void: _place(_anchor))
	hide()


## `panel` as a card: cream, notched, at the interface's scale, and deaf to the mouse -- it stands
## beside the cursor and must never take a press meant for what is under it. Returns the rows it is
## written in.
func _dress(panel: PanelContainer) -> VBoxContainer:
	panel.theme = UITheme.theme()
	panel.theme_type_variation = "TextPanel"
	UITheme.notched(panel)
	panel.scale = Vector2(_ui_scale, _ui_scale)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rows := UITheme.vbox(2, WIDTH)
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(rows)
	return rows


## A light for behind the card (`orb_shine.gdshader`), not yet a child. A `Node2D` drawn behind the
## card's panel, so the card (a container) leaves it be and it can reach `SHINE_REACH` past the edges;
## it moves, scales and hides with the card, and outlives a redraw, which only refills `_rows`.
func _light() -> Node2D:
	var light := Node2D.new()
	light.show_behind_parent = true
	var glow := ShaderMaterial.new()
	glow.shader = ORB_SHINE
	glow.set_shader_parameter("reach", SHINE_REACH)
	light.material = glow
	light.draw.connect(func() -> void:
		light.draw_rect(Rect2(-Vector2.ONE * SHINE_REACH, size + Vector2.ONE * SHINE_REACH * 2.0), Color.WHITE))
	return light


func _ready() -> void:
	add_sibling.call_deferred(_worn)


func _exit_tree() -> void:
	_worn.queue_free()


## Before every page's `_input` (the card is drawn last), so a held orb is not put down by the press.
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.alt_pressed \
			and event.keycode in CHOICE_KEYS and _worn.visible \
			and CHOICE_KEYS.find(event.keycode) < _choice_buttons.size():
		_choose(CHOICE_KEYS.find(event.keycode))
		get_viewport().set_input_as_handled()
		return
	if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed):
		return
	# Under a finger the worn card is up with the first, and its buttons answer a tap.
	for n in _choice_buttons.size():
		var button := _choice_buttons[n]
		if is_instance_valid(button) and _worn.visible and is_instance_valid(_shown) \
				and (button.get_global_transform() * Rect2(Vector2.ZERO, button.size)).has_point(event.position):
			get_viewport().set_input_as_handled()
			Cursors.feel(event)
			# By place, as a tap on the card is: the card stays on its square through the press.
			_card_at = _shown.get_global_rect().get_center()
			_choose(n)
			return
	var on_card := Cursors.touched and visible and is_instance_valid(_shown) \
			and (get_global_transform() * Rect2(Vector2.ZERO, size)).has_point(event.position)
	if not on_card or not tap.is_valid() or not bool(tap.call(_shown, false)):
		_card_at = Vector2.INF
		return
	get_viewport().set_input_as_handled()
	# The main scene's `_input`, which counts a finger's taps (`Cursors.applies`), never hears this press.
	Cursors.feel(event)
	_card_at = _shown.get_global_rect().get_center()
	tap.call(_shown, true)


func _process(_delta: float) -> void:
	var slot := hovered(get_viewport().get_mouse_position(),
			Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
	if slot == null:
		slot = pinned()
	# A finger has no Alt to hold: under one the worn piece is always the second card.
	var alt := Input.is_key_pressed(KEY_ALT) or Cursors.touched
	var lit := lights(slot)
	if lit != _hover.visible:
		_hover.visible = lit
		if lit:
			_hover_glow.set_shader_parameter("colour", _glow_of(held))
			_hover.create_tween().tween_method(func(life: float) -> void:
				_hover_glow.set_shader_parameter("life", life), 0.0, HOVER_LIFE, SHINE_RISE)
	# `is_instance_valid`: a square freed by a redraw compares equal to null, which would read as "still
	# nothing" and leave the card of a square that is gone standing (a vendor's shelf on a press).
	if not _stale and alt == _alt \
			and (is_instance_valid(_shown) and slot == _shown or (slot == null and not visible)):
		return
	_stale = false
	_alt = alt
	_shown = slot
	_worn.hide()
	if slot == null:
		hide()
		return
	UITheme.clear(_rows)
	if slot.hint.is_valid():
		slot.hint.call(_rows, WIDTH)
	else:
		ItemDetails.fill(_rows, slot.item, WIDTH)
	# A finger has no keys to press, so none are offered.
	var hints := {} if Cursors.touched else hints_for(slot, alt)
	if not hints.is_empty():
		_rows.add_child(UITheme.rule())
		_rows.add_child(key_row(hints))
	if alt and write_second(slot):
		_worn.show()
	show()
	var anchor := slot.get_global_rect()
	if slot.has_meta(BESIDE) and (slot.get_meta(BESIDE) as Control).visible:
		anchor = anchor.merge((slot.get_meta(BESIDE) as Control).get_global_rect())
	# Placed now and again deferred: the first pass measures labels that have not laid out yet.
	_place(anchor)
	_place.call_deferred(anchor)


## The square the card should be describing, or null.
## Nothing while the button is down (a drag scrolling the bag, or a press opening the piece), and a
## press puts the card away for good: the place pressed says nothing more until the cursor has been
## somewhere else, whatever the press did or a sale slid under a cursor that has not moved. But not
## with an orb in the hand: that press crafts the piece where it lies, and the card is where the result
## is read -- even when it spent the last orb and the hand is empty before the release (`_orb_press`).
## A finger has no hover: its tap is how a piece is asked about, so the card comes up as it lifts and
## stays until the next tap lands somewhere else.
func hovered(at: Vector2, pressed: bool) -> ItemSlot:
	if _card_at != Vector2.INF:
		return slot_at(_card_at)
	var slot := slot_at(at)
	# A press that stays on a `STAYS` square the card was already on keeps it (a finger held down there
	# is spending points the card counts); a tree dragged about under the press says nothing.
	var stays := slot != null and slot == _shown and slot.has_meta(STAYS)
	if pressed and Cursors.touched:
		if not _finger_down:
			_finger_down = true
			_tapped_away = false
			_up_at = _shown.get_global_rect() if is_instance_valid(_shown) and visible else Rect2()
		return slot if stays else null
	if Cursors.touched and _finger_down:
		_finger_down = false
		# By place, as `_muted` is: the tap that shut the piece redrew its square. `_orb_press`: the tap that
		# spent the last orb emptied the hand before it lifted.
		_tapped_away = slot != null and _up_at.has_point(at) and not (_orb_press or Cursors.holding()) \
				and not slot.has_meta(STAYS)
	if Cursors.touched and _tapped_away:
		return null
	if not pressed:
		_orb_press = Cursors.holding()
	if _orb_press or Cursors.holding():
		return slot
	if pressed:
		if stays:
			return slot
		_muted = slot.get_global_rect() if slot != null else Rect2()
		_pressed_at = at
		return null
	if at == _pressed_at or _muted.has_point(at):
		return null
	_muted = Rect2()
	_pressed_at = Vector2.INF
	return slot


## Pins `slot` (`PINNED`): its card stays up with the cursor on no square.
static func pin(slot: ItemSlot) -> void:
	slot.set_meta(PINNED, true)
	slot.add_to_group(PINNED_GROUP)


## The square that keeps its card up with the cursor on none (`PINNED`), or null. Asked every frame.
func pinned() -> ItemSlot:
	for slot: ItemSlot in get_tree().get_nodes_in_group(PINNED_GROUP):
		if slot.is_in_group(ItemSlot.GROUP) and slot.is_visible_in_tree():
			return slot
	return null


## Whether the card over `slot` wears a faint, still light in the held orb's colour: the orb would go
## into its piece. Not on a square with a `hint`, which is no piece of the player's.
func lights(slot: ItemSlot) -> bool:
	if slot == null or held == "" or slot.hint.is_valid() or Settings.animations == Settings.Anim.NONE:
		return false
	return OrbTable.can_apply(held, slot.item)


static func _glow_of(orb: String) -> Color:
	return OrbTable.ORBS[orb].glow


## `flash` in `orb`'s colour: the orb has just gone into the piece. The better the orb, the more light
## and the longer -- its place in the tray.
func shine(orb: String) -> void:
	# Written again once the fresh lines' mark has run out (`ItemDetails.FRESH_MS`).
	get_tree().create_timer(ItemDetails.FRESH_MS / 1000.0).timeout.connect(set.bind("_stale", true))
	flash(_glow_of(orb), (OrbTable.orbs().find(orb) + 1.0) / (OrbTable.orbs().size() + 1.0))


## Light from behind the card in `colour`, swelling in and dying away, more and longer the more `power`
## (0 to 1): what the card reads has just changed under it -- an orb into its piece, a skill point into
## its node (`SkillsPage.learned`) -- so it is written again as well. A second one puts the last one's
## light out and swells on from where that had got to, so a press held down holds the light up.
func flash(colour: Color, power := POINT_POWER) -> void:
	_stale = true
	if Settings.animations == Settings.Anim.NONE:
		return
	var from := 0.0
	var old := get_node_or_null(SHINE_NAME) as Node2D
	if old != null:
		from = float((old.material as ShaderMaterial).get_shader_parameter("life"))
		remove_child(old)
		old.queue_free()
	var light := _light()
	light.name = SHINE_NAME
	var glow := light.material as ShaderMaterial
	glow.set_shader_parameter("colour", colour)
	glow.set_shader_parameter("power", power)
	# Set before the tween's first step: the next light may come in the same frame and reads it.
	glow.set_shader_parameter("life", from)
	add_child(light)
	# The card is measured again with every piece it writes, so the light follows its size as it goes.
	var lit := func(life: float) -> void:
		glow.set_shader_parameter("life", life)
		glow.set_shader_parameter("card", size)
		light.queue_redraw()
	var fade := light.create_tween()
	fade.tween_method(lit, from, 1.0, SHINE_RISE).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fade.tween_method(lit, 1.0, 0.0, lerpf(SHINE_TIME.x, SHINE_TIME.y, power)) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fade.tween_callback(light.queue_free)


## The square under `at` (in viewport pixels), or null.
func slot_at(at: Vector2) -> ItemSlot:
	return square_at(get_tree(), at)


## `slot_at` for whoever has no card to ask: the bag, putting a held orb down off any square. A square
## scrolled out of its box is still where it was as far as its own rect knows, so every clipping
## ancestor has to hold the point too.
static func square_at(tree: SceneTree, at: Vector2) -> ItemSlot:
	for slot: ItemSlot in tree.get_nodes_in_group(ItemSlot.GROUP):
		# A square with no piece still has a card where it carries its own words (the skill tree's root). The rect
		# before `is_visible_in_tree`, which walks every parent: asked every frame of every square, hidden pages' too.
		if (slot.item == null and not slot.hint.is_valid()) or not slot.get_global_rect().has_point(at) \
				or not slot.is_visible_in_tree():
			continue
		var clipped := false
		var above := slot.get_parent()
		while above != null and not clipped:
			clipped = above is Control and (above as Control).clip_contents \
					and not (above as Control).get_global_rect().has_point(at)
			above = above.get_parent()
		if not clipped:
			return slot
	return null


## The piece `item` would take off, or null: it would take nothing off, or `item` is itself what is
## on. The first socket `Equipment.sockets_for` names that has anything to lose, so a ring is held
## against the left finger -- and a shield against the greatsword whose hand it wants, which is worn
## in another socket entirely.
## With a ring and both fingers filled, the finger `_choice` picks.
func worn_for(item: Item) -> Item:
	var sockets := choices(item)
	if sockets.is_empty():
		return null
	return equipment.displaced_by(sockets[mini(_choice, sockets.size() - 1)], item)[0]


## The sockets `item` would take something off in, in `Equipment.sockets_for`'s order; none while it is worn.
func choices(item: Item) -> Array:
	var out := []
	if equipment == null or item in equipment.worn.values():
		return out
	for socket: Equipment.Socket in equipment.sockets_for(item):
		if not equipment.displaced_by(socket, item).is_empty():
			out.append(socket)
	return out


func _choose(n: int) -> void:
	_choice = n
	_stale = true


## The second card for `slot`, written into its rows: the square's own (`ALT_CARD`), or else -- for a
## piece, not a square with a `hint` -- the piece worn where it would go. False when there is nothing
## to say (nothing worn there: the user's, 2026-10-29), and the card stays down.
func write_second(slot: ItemSlot) -> bool:
	UITheme.clear(_worn_rows)
	_choice_buttons.clear()
	_tag.hide()
	if slot.has_meta(ALT_CARD):
		(slot.get_meta(ALT_CARD) as Callable).call(_worn_rows, WIDTH)
		return true
	if slot.hint.is_valid() or slot.has_meta(NO_COMPARE):
		return false
	var worn := worn_for(slot.item)
	if worn == null:
		return false
	ItemDetails.fill(_worn_rows, worn, WIDTH)
	# On the frame, not over the name: a heading would push every row a line below its fellow.
	_tag.show()
	var sockets := choices(slot.item)
	if sockets.size() > 1:
		# At the foot, as the loadouts' 1 2 3, the one compared green: at the top it would meet the chip.
		_worn_rows.add_child(UITheme.rule())
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for n in mini(sockets.size(), CHOICE_KEYS.size()):
			var picked := n == mini(_choice, sockets.size() - 1)
			var button := UITheme.button(str(n + 1), UITheme.GO_BUTTON if picked else "LightButton", "")
			button.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(button)
			_choice_buttons.append(button)
		_worn_rows.add_child(row)
	return true


## The keys a press or a hold on `slot` would answer, for the card's foot: Alt while it is not held
## (held, the second card is the answer) and the card has something to say under it, then whatever
## the square's page says a click does (`KEYS`).
func hints_for(slot: ItemSlot, alt: bool) -> Dictionary:
	var hints := {}
	# A square with a `hint` is not the player's piece, so it is held against nothing worn.
	if not alt and not slot.hint.is_valid() and not slot.has_meta(NO_COMPARE) \
			and worn_for(slot.item) != null:
		hints["alt"] = "compare"
	hints.merge(slot.get_meta(KEYS, {}))
	if alt:
		hints.erase("alt")
	return hints


## One row of `[key] word` pairs, the picture at its own size beside the word in the body font. A
## flow, so three pairs wrap inside the card's width instead of widening it, and each pair a box of its
## own, so a key never ends one line with its word starting the next.
static func key_row(hints: Dictionary) -> HFlowContainer:
	var row := HFlowContainer.new()
	row.custom_minimum_size = Vector2(WIDTH, 0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for key: String in hints:
		var pair := HBoxContainer.new()
		pair.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var picture := TextureRect.new()
		picture.texture = load(KEY_ICONS[key])
		picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pair.add_child(picture)
		var word := UITheme.label(str(hints[key]), Palette.TEXT_SOFT, true)
		word.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pair.add_child(word)
		row.add_child(pair)
	return row


## Where a card of `card` window pixels stands beside `anchor`: to its right, or to its left when the
## window's edge is in the way, and never off the window. Every floating card is placed by this. Where
## neither side has room -- a phone held upright -- it stands `under` the anchor instead.
static func beside(anchor: Rect2, card: Vector2, window: Vector2, gap: float) -> Vector2:
	var x := anchor.end.x + gap
	if x + card.x > window.x:
		x = anchor.position.x - gap - card.x
	if x < 0.0:
		return under(anchor, card, window, gap)
	return Vector2(x, anchor.position.y).clamp(Vector2.ZERO, (window - card).max(Vector2.ZERO))


## Where a card of `card` window pixels stands under `anchor`, centred on it -- or over it, where the
## window's foot is too near -- and never off the window.
static func under(anchor: Rect2, card: Vector2, window: Vector2, gap: float) -> Vector2:
	var y := anchor.end.y + gap
	if y + card.y > window.y:
		y = anchor.position.y - gap - card.y
	return Vector2(anchor.get_center().x - card.x / 2.0, y).clamp(Vector2.ZERO, (window - card).max(Vector2.ZERO))


func _place(anchor: Rect2) -> void:
	_anchor = anchor
	if not visible:
		return
	# Held upright the cards are padded only by their frame (the user's, 2026-11-11), which is what lets
	# the worn card stand beside the first across 324 panel pixels.
	var tight := UITheme.narrow(get_viewport_rect().size, _ui_scale)
	for panel: PanelContainer in [self, _worn]:
		if tight:
			panel.add_theme_stylebox_override("panel", _tight())
		else:
			panel.remove_theme_stylebox_override("panel")
	reset_size()
	var card := get_combined_minimum_size() * _ui_scale
	var window := get_viewport_rect().size
	var gap := GAP * _ui_scale
	var below := is_instance_valid(_shown) and _shown.has_meta(UNDER)
	position = under(anchor, card, window, gap) if below else beside(anchor, card, window, gap)
	if not _worn.visible:
		return
	_worn.reset_size()
	var worn := _worn.get_combined_minimum_size() * _ui_scale
	if below:
		_place_under(anchor, card, worn, window, gap)
		return
	# On past the first card, away from the square; across the square from it where the window ends first.
	var right := position.x > anchor.position.x
	var worn_x := position.x + card.x + gap if right else position.x - gap - worn.x
	if worn_x < 0 or worn_x + worn.x > window.x:
		worn_x = anchor.position.x - gap - worn.x if right else anchor.end.x + gap
	if worn_x < 0 or worn_x + worn.x > window.x:
		_place_under(anchor, card, worn, window, gap)
		return
	# One top for both, the taller card's: whichever the window's foot pushes up takes the other with it.
	position.y = clampf(anchor.position.y, _overhang(), maxf(window.y - maxf(card.y, worn.y), _overhang()))
	_worn.position = Vector2(clampf(worn_x, 0.0, maxf(window.x - worn.x, 0.0)), position.y)


static var _tight_box: StyleBoxTexture


## The cream panel with its lines straight inside the frame: `PANEL_MARGIN` cut to the texture's margins.
static func _tight() -> StyleBoxTexture:
	if _tight_box == null:
		_tight_box = UITheme.theme().get_stylebox("panel", "TextPanel").duplicate()
		for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			_tight_box.set_content_margin(side, _tight_box.get_texture_margin(side))
	return _tight_box


## Neither side of the square has room for the two cards (a phone held upright): they stand under it
## or over it together, side by side where the window is wide enough and the worn one under otherwise.
func _place_under(anchor: Rect2, card: Vector2, worn: Vector2, window: Vector2, gap: float) -> void:
	var across := card.x + gap + worn.x <= window.x
	var both := (Vector2(card.x + gap + worn.x, maxf(card.y, worn.y)) if across
			else Vector2(maxf(card.x, worn.x), card.y + gap + worn.y))
	position = under(anchor, both, window, gap)
	if across:
		position.y = maxf(position.y, _overhang())
	_worn.position = position + (Vector2(card.x + gap, 0.0) if across else Vector2(0.0, card.y + gap))


## How far the worn card's "Equipped" chip stands over its top, in window pixels: the room the card keeps
## from the window's top so the chip is never cut off.
func _overhang() -> float:
	return -_tag.position.y * _ui_scale if _worn.visible and _tag.visible else 0.0
