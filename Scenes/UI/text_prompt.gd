class_name TextPrompt
extends Control
## A line of text asked for over the whole window (the character's name), built as `CloudQuestion` is: a
## holder under a titled panel with no X, which `Juice.popup` stands over the whole window. The field
## opens holding `text`, all of it selected. The verb (greyed while the field is blank) and Enter emit
## `entered`; Cancel and Escape emit nothing. Either way it shrinks away and frees itself. With `can_skip` it offers
## "Don't show this again", whose tick the verb and Cancel both say (`ticked`), Escape not, as `BagPage._ask`'s.

## What was typed, untrimmed: the caller decides what it will take.
signal entered(text: String)
## The verb or Cancel pressed with "Don't show this again" ticked, before `entered`.
signal ticked

var _title: String
var _text: String
var _verb: String
var _most: int
var _ui_scale: float
var _panel: VBoxContainer
var _field: LineEdit
var _go: Button
var _can_skip: bool
var _tick: Button


func _init(title: String, text: String, verb: String, most: int, ui_scale: float, can_skip := false) -> void:
	_can_skip = can_skip
	_title = title
	_text = text
	_verb = verb
	_most = most
	_ui_scale = ui_scale
	theme = UITheme.theme()


func _ready() -> void:
	_panel = UITheme.titled_panel(_title, "", Callable())
	add_child(_panel)
	var body := UITheme.body_of(_panel)
	_field = UITheme.text_field("", _most, BagPage.CONFIRM_WIDTH)
	_field.text = _text
	body.add_child(_field)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", BagPage.SLOT_GAP)
	_go = UITheme.button(_verb, UITheme.GO_BUTTON, "")
	for made: Button in [UITheme.button("Cancel", "LightButton", ""), _go]:
		made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		buttons.add_child(made)
	body.add_child(buttons)
	if _can_skip:
		var skip := BagPage.check_box("Don't show this again")
		_tick = skip.get_node(BagPage.TICK_NAME)
		body.add_child(skip)
	(buttons.get_child(0) as Button).pressed.connect(_cancel)
	_go.pressed.connect(_submit)
	_field.text_submitted.connect(func(_typed: String) -> void: _submit())
	_field.text_changed.connect(func(now: String) -> void: _go.disabled = now.strip_edges().is_empty())
	_go.disabled = _text.strip_edges().is_empty()
	Juice.popup(self, _panel, _ui_scale)
	# Selected first: a phone's keyboard is handed the selection only as `edit` opens it, so typing replaces.
	_field.select_all()
	_field.edit()


func _submit() -> void:
	if _go.disabled or Juice.leaving(_panel):
		return
	_say_tick()
	entered.emit(_field.text)
	_leave()


func _cancel() -> void:
	if Juice.leaving(_panel):
		return
	_say_tick()
	_leave()


func _say_tick() -> void:
	if _tick != null and _tick.button_pressed:
		ticked.emit()


func _leave() -> void:
	Juice.pop_out(_panel, queue_free)


## Escape is Cancel, taken before the field sees it (a field being typed in would only stop typing).
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_leave()


## Every other key the field did not take stops here, so a corner's hotkey never opens a page under it.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
