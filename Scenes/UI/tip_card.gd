class_name TipCard
extends PanelContainer
## Every `tooltip_text` in the game, written on the cards' cream panel beside its Control instead of in
## Godot's tooltip, which `gui/timers/tooltip_delay_sec` in `project.godot` puts out of reach. The text
## stays on the Control, where the tests find buttons by it. One card for the whole game, built by the
## main scene; unlike the item card it waits (`DELAY`), a button's name being wanted by a cursor that
## has stopped on it, not by one passing over a row of them.

## Seconds the cursor stays over one Control before its card comes up.
const DELAY := 0.5
## A meta on a Control whose tooltip is all it is for (an info mark), which does not wait:
## `set_meta(TipCard.NOW, true)`.
const NOW := "tip_now"
## A meta naming the key that presses this Control (a corner button's hotkey, `set_meta(TipCard.KEY,
## "k")`), whose picture, cut from the keyboard pack by `tools/ui_kit.py`, the card shows after its words.
const KEY := "tip_key"
const KEY_PICTURE := "res://Assets/UI/ui_key_%s.png"
## A meta on a greyed Control that is no `BaseButton` (her refused spell squares): a press on it, as on a
## disabled button, puts its tooltip, the reason, up at once (`tells`).
const REFUSED := "tip_refused"
## A meta on a Control whose card stands centred at the window's top, clear of the finger on it (the
## character sheet's attributes; the user's, 2026-12-11).
const TOP := "tip_top"

var _ui_scale: float
var _line: Label
var _key: TextureRect
var _over: Control
## The greyed Control just pressed: its card is up at once and through the held press, until the cursor
## leaves it (the user's, 2026-11-06).
var _told: Control
var _text := ""
var _held := 0.0


func _init(ui_scale: float) -> void:
	_ui_scale = ui_scale
	theme = UITheme.theme()
	theme_type_variation = "TextPanel"
	scale = Vector2(ui_scale, ui_scale)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	_line = UITheme.label("", Palette.TEXT, true)
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_line)
	_key = TextureRect.new()
	_key.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_key.hide()
	row.add_child(_key)
	hide()


func _input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press != null and press.pressed and press.button_index == MOUSE_BUTTON_LEFT:
		var over := get_viewport().gui_get_hovered_control()
		if tells(over, get_viewport().get_mouse_position()):
			_told = over


## Whether a press on `control` should say why it is dead: a disabled button, or a `REFUSED` square,
## with words in its tooltip.
static func tells(control: Control, at: Vector2) -> bool:
	if control == null:
		return false
	var dead := (control is BaseButton and (control as BaseButton).disabled) or control.has_meta(REFUSED)
	return dead and not text_of(control, at).is_empty()


func _process(delta: float) -> void:
	var over := get_viewport().gui_get_hovered_control()
	if over != _told:
		_told = null
	var told := over != null and over == _told
	var text := text_of(over, get_viewport().get_mouse_position())
	if text.is_empty() or not (told or _asking(over)):
		_over = null
		hide()
		return
	if over != _over or text != _text:
		_over = over
		_text = text
		_held = 0.0
		hide()
	_held += delta
	# Up, it keeps beside its control, which may still be moving: a popup settling into its place.
	if visible:
		_place()
		return
	if _held < DELAY and not over.has_meta(NOW) and not told:
		return
	# As wide as its words up to the cards' width, and wrapped from there.
	_line.autowrap_mode = TextServer.AUTOWRAP_OFF
	_line.custom_minimum_size.x = 0
	_line.text = text
	if _line.get_minimum_size().x > ItemCard.WIDTH:
		_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_line.custom_minimum_size.x = ItemCard.WIDTH
	var key := str(over.get_meta(KEY, ""))
	_key.visible = not key.is_empty() and not Cursors.touched
	_key.texture = load(KEY_PICTURE % key) if _key.visible else null
	show()
	# A finger held on a button to read it has not pressed it: a button disabled and enabled again
	# forgets the press it was part way through, so letting go does nothing.
	var button := over as BaseButton
	if Cursors.touched and button != null and not button.disabled:
		button.disabled = true
		button.disabled = false
	# Placed now and again deferred: the first pass measures a label that has not laid out yet.
	_place()
	_place.call_deferred()


## Whether the card should be up over `over`. With a mouse, while no press is down: a press answers
## whatever the card would have said. A finger has no hover, so it asks by being held on the control, or
## at once over an info mark (`NOW`).
func _asking(over: Control) -> bool:
	var down := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if Cursors.touched:
		return down or over.has_meta(NOW)
	return not down


## What Godot would have said over `control`: its own tooltip, or the nearest ancestor's the mouse
## gets through to.
static func text_of(control: Control, at: Vector2) -> String:
	while control != null:
		var text := control.get_tooltip(control.get_global_transform_with_canvas().affine_inverse() * at)
		if not text.is_empty() or control.mouse_filter == Control.MOUSE_FILTER_STOP or control.top_level:
			return text
		control = control.get_parent() as Control
	return ""


func _place() -> void:
	if not visible or not is_instance_valid(_over):
		return
	reset_size()
	if _over.has_meta(TOP):
		var width := get_combined_minimum_size().x * _ui_scale
		position = Vector2(roundf((get_viewport_rect().size.x - width) / 2.0), ItemCard.GAP * _ui_scale)
		return
	# A Control answering for parts of itself (`SkillTreeView`'s slots) stands the card beside the part.
	var rect := _over.get_global_rect()
	if _over.has_method("tip_rect"):
		rect = _over.tip_rect(_over.get_local_mouse_position())
	position = ItemCard.beside(rect, get_combined_minimum_size() * _ui_scale,
			get_viewport_rect().size, ItemCard.GAP * _ui_scale)
