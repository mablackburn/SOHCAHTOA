extends CanvasLayer
## Testing-only panel for tuning the game while playing, in tabs by category:
## Reveal (how mapped land looks), Survey (the chain and the rules), Sky, Map page, Testing.
## "Save as defaults" saves every slider to res://config/reveal_defaults.tres.
## It removes itself from release builds (OS.is_debug_build() is false there).

## Sliders by tab. Each edits a RevealSettings property.
const TABS: Dictionary = {
	"Reveal": [
		{"property": "full_reach", "label": "Full color past edge", "min": 0.0, "max": 20.0, "step": 0.5, "unit": " m"},
		{"property": "faded_reach", "label": "Faded past edge", "min": 0.0, "max": 30.0, "step": 0.5, "unit": " m"},
		{"property": "sketch_reach", "label": "Sketch past edge", "min": 0.0, "max": 50.0, "step": 0.5, "unit": " m"},
		{"property": "softness", "label": "Fade-out width", "min": 0.0, "max": 15.0, "step": 0.5, "unit": " m"},
		{"property": "link_reach_scale", "label": "Single measurement reach ×", "min": 0.0, "max": 3.0, "step": 0.05, "unit": ""},
		{"property": "contour_spacing", "label": "Contour spacing", "min": 0.25, "max": 6.0, "step": 0.25, "unit": " m"},
	],
	"Survey": [
		{"property": "chain_length", "label": "Chain length", "min": 1.0, "max": 100.0, "step": 1.0, "unit": " m"},
		{"property": "measure_tolerance_percent", "label": "Reading tolerance (% of distance)", "min": 0.0, "max": 3.0, "step": 0.05, "unit": "%"},
		{"property": "min_fix_angle", "label": "Min angle to fix a stake", "min": 0.0, "max": 60.0, "step": 1.0, "unit": "°"},
		{"property": "sight_tolerance_degrees", "label": "Groma tolerance", "min": 0.05, "max": 3.0, "step": 0.05, "unit": "°"},
		{"property": "stake_capacity", "label": "Stakes the player carries", "min": 2.0, "max": 60.0, "step": 1.0, "unit": ""},
	],
	"Sky": [
		{"property": "sky_edge_blend", "label": "Edge: blue to white", "min": 0.0, "max": 30.0, "step": 0.5, "unit": "°"},
		{"property": "sky_pencil_line", "label": "Edge pencil line", "min": 0.0, "max": 1.0, "step": 0.05, "unit": ""},
		{"property": "sky_fade", "label": "Paling to horizon", "min": 0.1, "max": 3.0, "step": 0.05, "unit": ""},
	],
	"Map page": [
		{"property": "sun_bearing", "label": "Light comes from (bearing)", "min": 0.0, "max": 360.0, "step": 1.0, "unit": "°"},
		{"property": "sun_height", "label": "Light height (low = long shadows)", "min": 10.0, "max": 89.0, "step": 1.0, "unit": "°"},
		{"property": "shadow_strength", "label": "Shadows (map and world)", "min": 0.0, "max": 1.0, "step": 0.05, "unit": ""},
		{"property": "map_land_softness", "label": "Paint softness (map and world)", "min": 0.0, "max": 1.0, "step": 0.05, "unit": ""},
		{"property": "map_land_detail", "label": "Land colour detail", "min": 0.5, "max": 8.0, "step": 0.5, "unit": " m"},
		{"property": "map_object_opacity", "label": "Buildings, trees… opacity", "min": 0.0, "max": 1.0, "step": 0.05, "unit": ""},
		{"property": "map_ink_width", "label": "Founding triangle ink", "min": 0.5, "max": 6.0, "step": 0.25, "unit": " px"},
		{"property": "map_pencil_width", "label": "Reading lines", "min": 0.5, "max": 4.0, "step": 0.25, "unit": " px"},
		{"property": "map_label_size", "label": "Label size", "min": 8.0, "max": 24.0, "step": 1.0, "unit": " px"},
		{"property": "map_crossing_arc_length", "label": "Crossing arc length", "min": 0.0, "max": 60.0, "step": 1.0, "unit": " px"},
		{"property": "map_crossing_arc_width", "label": "Crossing arc width", "min": 0.5, "max": 4.0, "step": 0.1, "unit": " px"},
		{"property": "map_station_size", "label": "Station marks", "min": 2.0, "max": 12.0, "step": 0.5, "unit": " px"},
		{"property": "map_pulled_marks", "label": "Marks of pulled stakes", "min": 0.0, "max": 1.0, "step": 0.05, "unit": ""},
		{"property": "map_player_size", "label": "You-are-here arrow", "min": 4.0, "max": 24.0, "step": 1.0, "unit": " px"},
		{"property": "map_wobble", "label": "Hand-drawn wobble", "min": 0.0, "max": 5.0, "step": 0.1, "unit": " px"},
		{"property": "map_paper_grain", "label": "Paper grain", "min": 0.0, "max": 1.0, "step": 0.05, "unit": ""},
		{"property": "map_paper_age", "label": "Paper age (stains, folds)", "min": 0.0, "max": 1.0, "step": 0.05, "unit": ""},
		{"property": "map_watercolour", "label": "Watercolour wash (map and world)", "min": 0.0, "max": 1.0, "step": 0.05, "unit": ""},
		{"property": "map_hachures", "label": "Hachures on steep ground", "min": 0.0, "max": 1.0, "step": 0.05, "unit": ""},
		{"property": "map_hachure_spacing", "label": "Hachure spacing", "min": 1.0, "max": 10.0, "step": 0.5, "unit": " m"},
	],
	"Testing": [],
}

var _panel: PanelContainer
var _body: VBoxContainer
var _toggle: Button
var _info: Label
var _status: Label
var _value_labels: Dictionary = {}  # property -> Label


func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()
		return
	# Above everything (the journal is layer 20), and still working while the journal
	# pauses the game, so the map page can be tuned while it's open.
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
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
	title.text = "Tuning (testing only)"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_toggle = Button.new()
	_toggle.text = "Hide"
	_toggle.custom_minimum_size = Vector2(64, 36)
	_toggle.pressed.connect(_on_toggle)
	header.add_child(_toggle)

	_body = VBoxContainer.new()
	column.add_child(_body)

	var tabs := TabContainer.new()
	_body.add_child(tabs)
	var pages: Dictionary = {}
	for tab_name: String in TABS:
		# Each tab scrolls, so long ones (Map page) fit on small screens.
		var scroll := ScrollContainer.new()
		scroll.name = tab_name
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.custom_minimum_size = Vector2(0, 400)
		tabs.add_child(scroll)
		var page := VBoxContainer.new()
		page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(page)
		pages[tab_name] = page
		for spec: Dictionary in TABS[tab_name]:
			_add_slider(page, spec)

	_note(pages["Reveal"], "Full color only inside triangles of fixed points.\n\"Past edge\" = how far each band spreads beyond a triangle (or a measurement).", true)
	_add_check(pages["Reveal"], "Height tool unlocked (clinometer + contours)", SurveyMap.height_tool,
			SurveyMap.set_height_tool, SurveyMap.height_tool_changed)
	_add_check(pages["Reveal"], "Groma unlocked", SurveyMap.groma, SurveyMap.set_groma, SurveyMap.groma_changed)
	_add_check(pages["Reveal"], "Coverage heat map", SurveyMap.heat_map, SurveyMap.set_heat_map, SurveyMap.heat_map_changed)

	_add_check(pages["Survey"], "Founding triangle drawn (Grandfather will do this)", SurveyMap.founding_drawn,
			SurveyMap.set_founding_drawn, SurveyMap.founding_drawn_changed)
	_add_check(pages["Survey"], "Cartographer mode (every triangle side must be measured)", SurveyMap.cartographer_mode,
			SurveyMap.set_cartographer_mode, SurveyMap.cartographer_mode_changed)

	_add_sky_test(pages["Sky"])
	_note(pages["Sky"], "The sky shows from straight up down to 90° × (1 − map complete).\nTilt the camera all the way up to see it.")

	_note(pages["Map page"], "The map paints the world: light, shadows, paint softness and the\nwash change both. Buildings and the arrow show in Explore mode only.", true)

	_add_check(pages["Testing"], "Click the ground to place stations (while the cursor is free)", SurveyMap.tap_places_stations,
			func(on: bool) -> void: SurveyMap.tap_places_stations = on)
	_add_check(pages["Testing"], "Show measurement truth (green good, red bad)", SurveyMap.debug_truth,
			SurveyMap.set_debug_truth, SurveyMap.debug_truth_changed)
	_add_check(pages["Testing"], "Map page shows the whole island as mapped", SurveyMap.debug_map_all,
			SurveyMap.set_debug_map_all)
	var clear := Button.new()
	clear.text = "Clear stations"
	clear.custom_minimum_size = Vector2(0, 36)
	clear.pressed.connect(SurveyMap.clear_player_stations)
	pages["Testing"].add_child(clear)

	for action: Array in [["Start the game over (sets this one aside)", &"start_over"], ["Swap with the game set aside", &"bring_back"]]:
		var button := Button.new()
		button.text = action[0]
		button.custom_minimum_size = Vector2(0, 36)
		button.pressed.connect(func() -> void: get_tree().call_group(SaveGame.GROUP, action[1]))
		pages["Testing"].add_child(button)
	_note(pages["Testing"], "The game saves by itself and carries on from there next time.\nSliders aren't part of it: \"Save all sliders as defaults\" keeps those.")

	var save := Button.new()
	save.text = "Save all sliders as defaults"
	save.custom_minimum_size = Vector2(0, 36)
	save.pressed.connect(_on_save)
	_body.add_child(save)

	_info = Label.new()
	_info.add_theme_font_size_override("font_size", 13)
	_body.add_child(_info)
	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 12)
	_body.add_child(_status)

	# Start folded away so it doesn't cover the game; "Tune" opens it.
	_on_toggle()


func _note(page: Control, text: String, at_top: bool = false) -> void:
	var note := Label.new()
	note.text = text
	note.add_theme_font_size_override("font_size", 12)
	note.modulate = Color(1, 1, 1, 0.7)
	page.add_child(note)
	if at_top:
		page.move_child(note, 0)


## A switch: starts at `on`, calls `set_value` when flipped, follows `changed` if given.
func _add_check(page: Control, text: String, on: bool, set_value: Callable, changed: Signal = Signal()) -> void:
	var check := CheckButton.new()
	check.text = text
	check.button_pressed = on
	check.toggled.connect(set_value)
	if not changed.is_null():
		changed.connect(check.set_pressed_no_signal)
	page.add_child(check)


## Testing the sky without mapping half the island: pretend the map is this complete.
func _add_sky_test(page: Control) -> void:
	var row := HBoxContainer.new()
	page.add_child(row)
	var toggle := CheckButton.new()
	toggle.text = "Test the sky at"
	row.add_child(toggle)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 1.0
	slider.value = 50.0
	slider.custom_minimum_size = Vector2(160, 0)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slider)
	var label := Label.new()
	label.text = "50% complete"
	row.add_child(label)
	var apply := func() -> void:
		label.text = "%d%% complete" % roundi(slider.value)
		SurveyMap.set_completion_override(slider.value / 100.0 if toggle.button_pressed else -1.0)
	toggle.toggled.connect(func(_on: bool) -> void: apply.call())
	slider.value_changed.connect(func(_v: float) -> void: apply.call())


func _add_slider(page: Control, spec: Dictionary) -> void:
	var property: String = spec["property"]
	var row := HBoxContainer.new()
	page.add_child(row)
	var name_label := Label.new()
	name_label.text = spec["label"]
	name_label.custom_minimum_size = Vector2(190, 0)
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
	if _info == null:
		return
	var s := SurveyMap.settings
	_info.text = "Stations: %d   Fixed: %d   Mapped triangles: %d   Map complete: %.2f%%\n" % [
			SurveyMap.station_count(), SurveyMap.fixed.count(true), SurveyMap.triangles.size(), SurveyMap.completion * 100.0]
	_info.text += "Measurements: %d   Good: %d   Not tied to town: %d\n" % [
			SurveyMap.measurements.size(), SurveyMap.good_pairs.size(), SurveyMap.connected.count(false)]
	_info.text += "A single measurement fades %.1f m and sketches %.1f m to each side\n" % [
			s.faded_reach * s.link_reach_scale, s.sketch_reach * s.link_reach_scale]
	var slope := SurveyMath.max_chain_slope(s.measure_tolerance_percent)
	_info.text += "The chain without the clinometer measures ground up to a %.0f%% slope (%.1f°)" % [
			slope * 100.0, rad_to_deg(atan(slope))]
