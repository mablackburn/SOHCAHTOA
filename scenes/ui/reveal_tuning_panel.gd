extends CanvasLayer
## Testing-only panel for tuning the mapping reveal while playing.
## It removes itself from release builds (OS.is_debug_build() is false there).

const SLIDERS: Array[Dictionary] = [
	{"property": "full_reach", "label": "Full color past edge", "min": 0.0, "max": 20.0, "step": 0.5, "unit": " m"},
	{"property": "faded_reach", "label": "Faded past edge", "min": 0.0, "max": 30.0, "step": 0.5, "unit": " m"},
	{"property": "sketch_reach", "label": "Sketch past edge", "min": 0.0, "max": 50.0, "step": 0.5, "unit": " m"},
	{"property": "softness", "label": "Fade-out width", "min": 0.0, "max": 15.0, "step": 0.5, "unit": " m"},
	{"property": "link_reach_scale", "label": "Single measurement reach ×", "min": 0.0, "max": 3.0, "step": 0.05, "unit": ""},
	{"property": "chain_length", "label": "Chain length", "min": 1.0, "max": 100.0, "step": 1.0, "unit": " m"},
	{"property": "measure_tolerance", "label": "Reading tolerance", "min": 0.0, "max": 1.0, "step": 0.01, "unit": " m"},
	{"property": "min_fix_angle", "label": "Min angle to fix a stake", "min": 0.0, "max": 60.0, "step": 1.0, "unit": "°"},
	{"property": "contour_spacing", "label": "Contour spacing", "min": 0.25, "max": 6.0, "step": 0.25, "unit": " m"},
	{"property": "sky_edge_blend", "label": "Sky edge: blue to white", "min": 0.0, "max": 30.0, "step": 0.5, "unit": "°"},
	{"property": "sky_pencil_line", "label": "Sky edge pencil line", "min": 0.0, "max": 1.0, "step": 0.05, "unit": ""},
	{"property": "sky_fade", "label": "Sky paling to horizon", "min": 0.1, "max": 3.0, "step": 0.05, "unit": ""},
]

var _panel: PanelContainer
var _body: VBoxContainer
var _toggle: Button
var _info: Label
var _status: Label
var _sliders: Dictionary = {}  # property -> HSlider
var _value_labels: Dictionary = {}  # property -> Label


func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()
		return
	layer = 10
	_build()
	SurveyMap.changed.connect(_update_info)
	_update_info()


func _build() -> void:
	_panel = PanelContainer.new()
	_panel.add_to_group(&"ui_blocker")
	_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_panel.offset_right = -10.0
	_panel.offset_top = 10.0
	add_child(_panel)

	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	_panel.add_child(margin)
	var column := VBoxContainer.new()
	margin.add_child(column)

	var header := HBoxContainer.new()
	column.add_child(header)
	var title := Label.new()
	title.text = "Reveal tuning (testing only)"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_toggle = Button.new()
	_toggle.text = "Hide"
	_toggle.custom_minimum_size = Vector2(64, 36)
	_toggle.pressed.connect(_on_toggle)
	header.add_child(_toggle)

	_body = VBoxContainer.new()
	column.add_child(_body)

	var note := Label.new()
	note.text = "Full color only inside triangles of fixed points.\n\"Past edge\" = how far each band spreads beyond a triangle (or a measurement)."
	note.add_theme_font_size_override("font_size", 12)
	note.modulate = Color(1, 1, 1, 0.7)
	_body.add_child(note)

	for spec: Dictionary in SLIDERS:
		_add_slider(spec)

	var founding := CheckButton.new()
	founding.text = "Founding triangle drawn (Grandfather will do this)"
	founding.button_pressed = SurveyMap.founding_drawn
	founding.toggled.connect(SurveyMap.set_founding_drawn)
	SurveyMap.founding_drawn_changed.connect(founding.set_pressed_no_signal)
	_body.add_child(founding)

	# Testing the sky without mapping half the island: pretend the map is this complete.
	var sky_row := HBoxContainer.new()
	_body.add_child(sky_row)
	var sky_toggle := CheckButton.new()
	sky_toggle.text = "Test the sky at"
	sky_row.add_child(sky_toggle)
	var sky_slider := HSlider.new()
	sky_slider.min_value = 0.0
	sky_slider.max_value = 100.0
	sky_slider.step = 1.0
	sky_slider.value = 50.0
	sky_slider.custom_minimum_size = Vector2(160, 0)
	sky_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sky_row.add_child(sky_slider)
	var sky_label := Label.new()
	sky_label.text = "50% complete"
	sky_row.add_child(sky_label)
	var apply_sky := func() -> void:
		sky_label.text = "%d%% complete" % roundi(sky_slider.value)
		SurveyMap.set_completion_override(sky_slider.value / 100.0 if sky_toggle.button_pressed else -1.0)
	sky_toggle.toggled.connect(func(_on: bool) -> void: apply_sky.call())
	sky_slider.value_changed.connect(func(_v: float) -> void: apply_sky.call())

	var cartographer := CheckButton.new()
	cartographer.text = "Cartographer mode (every triangle side must be measured)"
	cartographer.button_pressed = SurveyMap.cartographer_mode
	cartographer.toggled.connect(SurveyMap.set_cartographer_mode)
	SurveyMap.cartographer_mode_changed.connect(cartographer.set_pressed_no_signal)
	_body.add_child(cartographer)

	var tap_places := CheckButton.new()
	tap_places.text = "Click the ground to place stations (while the cursor is free)"
	tap_places.button_pressed = SurveyMap.tap_places_stations
	tap_places.toggled.connect(func(on: bool) -> void: SurveyMap.tap_places_stations = on)
	_body.add_child(tap_places)

	var height_tool := CheckButton.new()
	height_tool.text = "Height tool unlocked (level chain + contours)"
	height_tool.button_pressed = SurveyMap.height_tool
	height_tool.toggled.connect(SurveyMap.set_height_tool)
	SurveyMap.height_tool_changed.connect(height_tool.set_pressed_no_signal)
	_body.add_child(height_tool)

	var heat_map := CheckButton.new()
	heat_map.text = "Coverage heat map"
	heat_map.button_pressed = SurveyMap.heat_map
	heat_map.toggled.connect(SurveyMap.set_heat_map)
	SurveyMap.heat_map_changed.connect(heat_map.set_pressed_no_signal)
	_body.add_child(heat_map)

	var truth := CheckButton.new()
	truth.text = "Show measurement truth (green good, red bad)"
	truth.button_pressed = SurveyMap.debug_truth
	truth.toggled.connect(SurveyMap.set_debug_truth)
	SurveyMap.debug_truth_changed.connect(truth.set_pressed_no_signal)
	_body.add_child(truth)

	var buttons := HBoxContainer.new()
	_body.add_child(buttons)
	var clear := Button.new()
	clear.text = "Clear stations"
	clear.custom_minimum_size = Vector2(0, 36)
	clear.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clear.pressed.connect(SurveyMap.clear_player_stations)
	buttons.add_child(clear)
	var save := Button.new()
	save.text = "Save as defaults"
	save.custom_minimum_size = Vector2(0, 36)
	save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save.pressed.connect(_on_save)
	buttons.add_child(save)

	_info = Label.new()
	_body.add_child(_info)
	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 12)
	_body.add_child(_status)

	# Start folded away so it doesn't cover the game; "Tune" opens it.
	_on_toggle()


func _add_slider(spec: Dictionary) -> void:
	var property: String = spec["property"]
	var row := HBoxContainer.new()
	_body.add_child(row)
	var name_label := Label.new()
	name_label.text = spec["label"]
	name_label.custom_minimum_size = Vector2(180, 0)
	name_label.add_theme_font_size_override("font_size", 14)
	row.add_child(name_label)

	var slider := HSlider.new()
	slider.min_value = spec["min"]
	slider.max_value = spec["max"]
	slider.step = spec["step"]
	slider.value = SurveyMap.settings.get(property)
	slider.custom_minimum_size = Vector2(170, 32)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slider)

	var value_label := Label.new()
	value_label.custom_minimum_size = Vector2(72, 0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.add_theme_font_size_override("font_size", 14)
	row.add_child(value_label)
	_sliders[property] = slider
	_value_labels[property] = value_label
	_show_value(property, slider.value, spec["unit"])
	slider.value_changed.connect(func(value: float) -> void:
		if typeof(SurveyMap.settings.get(property)) == TYPE_INT:
			SurveyMap.settings.set(property, roundi(value))
		else:
			SurveyMap.settings.set(property, value)
		_show_value(property, value, spec["unit"])
		SurveyMap.settings_changed()
		_update_info())


func _show_value(property: String, value: float, unit: String) -> void:
	(_value_labels[property] as Label).text = "%.2f%s" % [value, unit]


func _on_toggle() -> void:
	_body.visible = not _body.visible
	_toggle.text = "Hide" if _body.visible else "Tune"
	_panel.reset_size()


func _on_save() -> void:
	var err := SurveyMap.save_defaults()
	if err == OK:
		_status.text = "Saved to " + SurveyMap.DEFAULTS_PATH
	else:
		_status.text = "Could not save (error %d). Run from the editor to save." % err


func _update_info() -> void:
	var s := SurveyMap.settings
	_info.text = "Stations: %d   Fixed: %d   Mapped triangles: %d   Map complete: %.2f%%\n" % [
			SurveyMap.station_count(), SurveyMap.fixed.count(true), SurveyMap.triangles.size(), SurveyMap.completion * 100.0]
	_info.text += "Measurements: %d   Good: %d   Not tied to town: %d\n" % [
			SurveyMap.measurements.size(), SurveyMap.good_pairs.size(), SurveyMap.connected.count(false)]
	_info.text += "A single measurement fades %.1f m and sketches %.1f m to each side" % [
			s.faded_reach * s.link_reach_scale, s.sketch_reach * s.link_reach_scale]
