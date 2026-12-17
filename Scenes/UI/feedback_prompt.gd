class_name FeedbackPrompt
extends Control
## The feedback popup (the user's ask, 2026-12-17), from the corner's speech bubble and from "Could be better" on
## the question after the first Transcend (`ASKED`). Built as `TextPrompt` is: a titled panel with no X over the
## whole window. Taps first, since nobody likes writing a wall of text (the user's): `TOPICS` as toggles two by two,
## each picked one opening a small line under it for what exactly; then the labelled line at the foot, Cancel and a
## green Send, live once anything is picked or typed. Send waits on
## `Cloud.send_feedback` with every control greyed, then says "Thanks!" over Close, or writes the refusal in `BRICK`
## under the line and keeps it all. What Cancel or Escape leaves is `draft`, for the next time it opens this run.

## The corner button's tooltip.
const TITLE := "Feedback"
const HEADING := "What could be better?"
## Sent as `topics`' keys, word for word: change one and the old rows keep the old words.
const TOPICS: Array[String] = ["Too slow", "Too hard", "Too easy", "Confusing", "Boring", "Bugs"]
## The small line under a picked topic.
const DETAIL_HINT := "Details"
## Over the line at the foot.
const ELSE := "Anything else?"
const PICKED := "SmallGoButton"
## The most the line at the foot and a topic's line take; the server takes up to 2000 and 500.
const MOST := 300
const DETAIL_MOST := 200
## A topic's line's padding over and under its words, in panel pixels: small beside the line at the foot.
const DETAIL_PAD := 4.0
const WIDTH := 220.0
const THANKS := "Thanks!"
## The question after the first Transcend, in `inventory.tips` once queued (the main scene's `_check_enjoying`).
const ASKED := "asked_enjoying"
const QUESTION := "Are you enjoying the game?"
const BETTER := "Could be better"
const YES := "Yes"

## Whether the question is still owed: past the first Transcend, never asked, and only with the cloud on, since
## "Could be better" opens a form that sends.
static func owed(inventory: Inventory, cloud: Cloud) -> bool:
	return cloud != null and cloud.enabled() and ASKED not in inventory.tips \
			and int(inventory.tally.get("transcended", 0)) > 0


## What was picked and typed when the popup last went away unsent: the session's alone, never saved.
static var draft := {"topics": {}, "text": ""}

var _cloud: Cloud
var _ui_scale: float
var _panel: VBoxContainer
var _topics: Array[Button] = []
## Each topic's small line, in `_topics`' order.
var _details: Array[LineEdit] = []
var _field: LineEdit
var _go: Button
var _cancel_button: Button
var _refusal: Label
var _sending := false


func _init(cloud: Cloud, ui_scale: float) -> void:
	_cloud = cloud
	_ui_scale = ui_scale
	theme = UITheme.theme()


func _ready() -> void:
	_panel = UITheme.titled_panel(HEADING, "", Callable())
	add_child(_panel)
	var body := UITheme.body_of(_panel)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.custom_minimum_size.x = WIDTH
	for gap: String in ["h_separation", "v_separation"]:
		grid.add_theme_constant_override(gap, 2)
	# Picked is the green face itself, never `toggle_mode`, whose held-down face sits lower than its neighbours. A cell
	# is the topic over its line, so the line stands under its own topic and a row grows only where one is open.
	for topic: String in TOPICS:
		var cell := UITheme.vbox(2)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var made := UITheme.button(topic, PICKED if draft.topics.has(topic) else "SmallButton", "")
		var detail := _line(DETAIL_HINT, DETAIL_MOST, 0.0, DETAIL_PAD)
		detail.text = draft.topics.get(topic, "")
		detail.visible = draft.topics.has(topic)
		detail.text_submitted.connect(func(_now: String) -> void: _send())
		made.pressed.connect(func() -> void:
			made.theme_type_variation = "SmallButton" if made.theme_type_variation == PICKED else PICKED
			detail.visible = made.theme_type_variation == PICKED
			# A panel never shrinks by itself; its `resized` centres it again (`Juice.popup`).
			_panel.reset_size()
			_update())
		cell.add_child(made)
		cell.add_child(detail)
		grid.add_child(cell)
		_topics.append(made)
		_details.append(detail)
	body.add_child(grid)
	body.add_child(UITheme.label(ELSE, null, true))
	_field = _line("", MOST, WIDTH)
	_field.text = draft.text
	body.add_child(_field)
	_refusal = UITheme.label("", Palette.BRICK, true)
	_refusal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_refusal.custom_minimum_size.x = WIDTH
	_refusal.hide()
	body.add_child(_refusal)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", BagPage.SLOT_GAP)
	_cancel_button = UITheme.button("Cancel", "LightButton", "")
	_go = UITheme.button("Send", UITheme.GO_BUTTON, "")
	for made: Button in [_cancel_button, _go]:
		made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		buttons.add_child(made)
	body.add_child(buttons)
	_cancel_button.pressed.connect(_leave)
	_go.pressed.connect(_send)
	_field.text_changed.connect(func(_now: String) -> void: _update())
	_field.text_submitted.connect(func(_now: String) -> void: _send())
	_update()
	Juice.popup(self, _panel, _ui_scale)


## A line in the body font, as a block's lines are; `pad` overrides the cream frame's own top and bottom padding.
func _line(hint: String, most: int, width: float, pad := -1.0) -> LineEdit:
	var made := UITheme.text_field(hint, most, width)
	made.add_theme_font_override("font", theme.get_font("font", "SmallLabel"))
	made.add_theme_font_size_override("font_size", UITheme.small_size())
	if pad >= 0.0:
		var box: StyleBox = theme.get_stylebox("panel", "TextPanel").duplicate()
		box.content_margin_top = pad
		box.content_margin_bottom = pad
		for state: String in ["normal", "focus", "read_only"]:
			made.add_theme_stylebox_override(state, box)
	return made


## The picked topics, each to what was typed under it, trimmed ("" for nothing).
func picked() -> Dictionary:
	var topics := {}
	for at in _topics.size():
		if _topics[at].theme_type_variation == PICKED:
			topics[_topics[at].text] = _details[at].text.strip_edges()
	return topics


func _update() -> void:
	_go.disabled = _sending or (picked().is_empty() and _field.text.strip_edges().is_empty())


func _send() -> void:
	if _go.disabled or Juice.leaving(_panel):
		return
	_hold(true)
	var refused: String = await _cloud.send_feedback(_field.text.strip_edges(), picked())
	_hold(false)
	if refused.is_empty():
		draft = {"topics": {}, "text": ""}
		_thank()
	else:
		_refusal.text = refused
		_refusal.show()


## Every control greyed while a send is out, and back after.
func _hold(sending: bool) -> void:
	_sending = sending
	_cancel_button.disabled = sending
	_field.editable = not sending
	for made: Button in _topics:
		made.disabled = sending
	for detail: LineEdit in _details:
		detail.editable = not sending
	_update()


## The taps, the line and their buttons give way to the thanks and Close.
func _thank() -> void:
	var body := UITheme.body_of(_panel)
	UITheme.clear(body)
	var said := UITheme.label(THANKS)
	said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	said.custom_minimum_size.x = WIDTH
	body.add_child(said)
	var close := UITheme.button("Close", "LightButton", "")
	close.pressed.connect(_leave)
	body.add_child(close)
	_field = null
	_topics.clear()
	_details.clear()
	# A panel never shrinks by itself; its `resized` centres it again (`Juice.popup`).
	_panel.reset_size()


## Not while a send is out: the reply would come back to a popup that is gone.
func _leave() -> void:
	if _sending or Juice.leaving(_panel):
		return
	if _field != null:
		draft = {"topics": picked(), "text": _field.text}
	Juice.pop_out(_panel, queue_free)


## Escape is Cancel (or Close), taken before the line sees it.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_leave()


## Every other key the line did not take stops here, so a corner's hotkey never opens a page under it.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
