extends CanvasLayer
## The player's tool bar (part of the game, not a testing tool).
## Pick up the measuring chain, then drive or pull up stakes where you stand.
## Driven by the tool_toggle and tool_use input actions (see reveal_test.gd); the buttons
## also work with the mouse while the cursor is free (Esc). Buttons never take keyboard or
## controller focus, so pressing A / E doesn't trigger them a second time.

var _chain: MeasuringChain
var _chain_button: Button
var _action_button: Button
var _status: Label


## Call once with the chain tool to control.
func setup(chain: MeasuringChain) -> void:
	_chain = chain
	_chain.preview_changed.connect(_refresh)
	_refresh()


func _ready() -> void:
	var bar := PanelContainer.new()
	bar.add_to_group(&"ui_blocker")
	bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bar.offset_bottom = -12.0
	add_child(bar)

	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	bar.add_child(margin)
	var column := VBoxContainer.new()
	margin.add_child(column)

	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.custom_minimum_size = Vector2(420, 0)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_status)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(row)
	_chain_button = Button.new()
	_chain_button.toggle_mode = true
	_chain_button.custom_minimum_size = Vector2(220, 44)
	_chain_button.focus_mode = Control.FOCUS_NONE
	_chain_button.toggled.connect(func(on: bool) -> void: _chain.active = on)
	row.add_child(_chain_button)
	_action_button = Button.new()
	_action_button.custom_minimum_size = Vector2(220, 44)
	_action_button.focus_mode = Control.FOCUS_NONE
	_action_button.pressed.connect(func() -> void: _chain.use())
	row.add_child(_action_button)

	var help := Label.new()
	help.text = "Move: WASD / left stick   •   Camera: mouse / right stick   •   Zoom: wheel / D-pad ↑↓\nRecenter camera: middle mouse / R3   •   Esc frees the mouse cursor (click to look again)"
	help.set_anchors_preset(Control.PRESET_TOP_LEFT)
	help.offset_left = 12.0
	help.offset_top = 10.0
	help.mouse_filter = Control.MOUSE_FILTER_IGNORE
	help.add_theme_color_override("font_color", Color(0.1, 0.1, 0.15))
	help.add_theme_color_override("font_outline_color", Color(1, 1, 1))
	help.add_theme_constant_override("outline_size", 6)
	add_child(help)


func _refresh() -> void:
	if _chain == null:
		return
	_chain_button.text = "[Q / Y]  Measuring chain (%d m)" % roundi(SurveyMap.settings.chain_length)
	_chain_button.set_pressed_no_signal(_chain.active)
	_action_button.visible = _chain.active
	if not _chain.active:
		_status.text = "Press Q / Y to pick up the measuring chain."
		return

	if _chain.stake_here >= 0:
		if SurveyMap.permanent[_chain.stake_here]:
			_status.text = "This is a landmark on the town's surviving map."
			_action_button.disabled = true
			_action_button.text = "Landmark"
		else:
			_status.text = "You're standing at one of your stakes."
			_action_button.disabled = false
			_action_button.text = "[E / A]  Pull up stake"
		return

	_action_button.disabled = false
	_action_button.text = "[E / A]  Drive stake here"
	if _chain.preview.is_empty():
		_status.text = "Nothing within %d m. A stake here would stand alone." % roundi(SurveyMap.settings.chain_length)
		return
	var parts := PackedStringArray()
	for entry: Dictionary in _chain.preview:
		match entry["result"]:
			SurveyMath.Measure.OK:
				parts.append("%d m ✓" % roundi(entry["distance"]))
			SurveyMath.Measure.TOO_STEEP:
				parts.append("%d m too steep" % roundi(entry["distance"]))
			SurveyMath.Measure.BLOCKED:
				parts.append("%d m blocked" % roundi(entry["distance"]))
	_status.text = "A stake here would measure to:  " + "   ".join(parts)
