extends CanvasLayer
## Testing-only panel for tuning the mapping reveal while playing.
## It removes itself from release builds (OS.is_debug_build() is false there).

const SLIDERS: Array[Dictionary] = [
	{"property": "full_reach", "label": "Full color reach", "min": 0.0, "max": 60.0, "step": 0.5, "unit": " m"},
	{"property": "faded_reach", "label": "Faded reach", "min": 0.0, "max": 80.0, "step": 0.5, "unit": " m"},
	{"property": "sketch_reach", "label": "Sketch reach", "min": 0.0, "max": 120.0, "step": 0.5, "unit": " m"},
	{"property": "softness", "label": "Blend softness", "min": 0.0, "max": 15.0, "step": 0.1, "unit": " m"},
	{"property": "base_strength", "label": "Station base strength", "min": 0.0, "max": 3.0, "step": 0.05, "unit": ""},
	{"property": "strength_per_link", "label": "Strength per link", "min": 0.0, "max": 1.5, "step": 0.05, "unit": ""},
	{"property": "max_strength", "label": "Max strength", "min": 0.1, "max": 6.0, "step": 0.1, "unit": ""},
	{"property": "town_strength", "label": "Town square strength", "min": 0.1, "max": 10.0, "step": 0.1, "unit": ""},
	{"property": "link_range", "label": "Link range", "min": 0.0, "max": 100.0, "step": 1.0, "unit": " m"},
	{"property": "contour_spacing", "label": "Contour spacing", "min": 0.25, "max": 6.0, "step": 0.25, "unit": " m"},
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
	note.text = "Reach = metres for a station of strength 1.\nA station's real reach = reach × its strength."
	note.add_theme_font_size_override("font_size", 12)
	note.modulate = Color(1, 1, 1, 0.7)
	_body.add_child(note)

	for spec: Dictionary in SLIDERS:
		_add_slider(spec)

	var heat_map := CheckButton.new()
	heat_map.text = "Confidence heat map"
	heat_map.button_pressed = SurveyMap.heat_map
	heat_map.toggled.connect(SurveyMap.set_heat_map)
	SurveyMap.heat_map_changed.connect(heat_map.set_pressed_no_signal)
	_body.add_child(heat_map)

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

	var help := Label.new()
	help.text = "Tap the ground to set up a survey station  •  Tap a station to take it down  •  Drag to move  •  Pinch or scroll to zoom"
	help.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	help.grow_vertical = Control.GROW_DIRECTION_BEGIN
	help.offset_left = 12.0
	help.offset_bottom = -10.0
	help.mouse_filter = Control.MOUSE_FILTER_IGNORE
	help.add_theme_color_override("font_color", Color(0.1, 0.1, 0.15))
	help.add_theme_color_override("font_outline_color", Color(1, 1, 1))
	help.add_theme_constant_override("outline_size", 6)
	add_child(help)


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
	var unconnected := SurveyMap.connected.count(false)
	_info.text = "Stations: %d   Links: %d   Not linked to town: %d\n" % [SurveyMap.station_count(), SurveyMap.links.size(), unconnected]
	_info.text += "Town square reaches: full %d m · faded %d m · sketch %d m\n" % [
			roundi(s.full_reach * s.town_strength), roundi(s.faded_reach * s.town_strength), roundi(s.sketch_reach * s.town_strength)]
	_info.text += "A lone station sketches %d m (no color until linked to town)" % roundi(s.sketch_reach * s.base_strength)
