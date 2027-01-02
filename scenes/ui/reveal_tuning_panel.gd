class_name RevealTuningPanel
extends CanvasLayer
## Testing-only panel for tuning the game while playing, in tabs by category:
## Movement (walking and the camera), Backpack (its squares and what each tool takes up), Reveal (how mapped land looks), Distance (haze and blur), White (unmapped land and its fog), Talking, Survey (the chain and the rules), Sky, Day and night (the clock, and how each hour looks), Map page, Testing.
## "Save as defaults" saves every slider to res://config/reveal_defaults.tres.
## The game menu opens it (GameMenu). It removes itself from release builds (OS.is_debug_build() is false there).

signal closed

## Sliders by tab. Each edits a RevealSettings property.
const TABS: Dictionary = {
	"Movement": [
		{"property": "camera_smoothing", "label": "Camera smoothing: turning", "min": 0.0, "max": 0.6, "step": 0.01, "unit": " s"},
		{"property": "camera_follow_smoothing", "label": "Camera smoothing: following", "min": 0.0, "max": 1.0, "step": 0.01, "unit": " s"},
		{"property": "camera_mouse_sensitivity", "label": "Mouse sensitivity", "min": 0.02, "max": 0.4, "step": 0.01, "unit": "°/px"},
		{"property": "camera_stick_speed", "label": "Right stick speed", "min": 40.0, "max": 300.0, "step": 5.0, "unit": "°/s"},
		{"property": "camera_distance", "label": "Camera distance", "min": 2.0, "max": 20.0, "step": 0.25, "unit": " m"},
		{"property": "walk_speed", "label": "Walking speed", "min": 1.0, "max": 10.0, "step": 0.1, "unit": " m/s"},
		{"property": "sprint_speed", "label": "Sprint (Shift / click left stick)", "min": 2.0, "max": 15.0, "step": 0.1, "unit": " m/s"},
		{"property": "slow_speed", "label": "Walk slowly (Ctrl)", "min": 0.2, "max": 4.0, "step": 0.1, "unit": " m/s"},
		{"property": "staff_carry_speed", "label": "Walking with the alidade out", "min": 0.2, "max": 6.0, "step": 0.1, "unit": " m/s"},
		{"property": "staff_shuffle_speed", "label": "Shuffling while sighting", "min": 0.05, "max": 1.5, "step": 0.05, "unit": " m/s"},
	],
	"Backpack": [
		{"property": "pack_columns", "label": "Pack: squares across", "min": 1.0, "max": 6.0, "step": 1.0, "unit": ""},
		{"property": "pack_rows", "label": "Pack: squares down", "min": 1.0, "max": 6.0, "step": 1.0, "unit": ""},
		{"property": "alidade_columns", "label": "Alidade: across", "min": 1.0, "max": 5.0, "step": 1.0, "unit": ""},
		{"property": "alidade_rows", "label": "Alidade: down", "min": 1.0, "max": 5.0, "step": 1.0, "unit": ""},
		{"property": "clinometer_columns", "label": "Clinometer: across", "min": 1.0, "max": 5.0, "step": 1.0, "unit": ""},
		{"property": "clinometer_rows", "label": "Clinometer: down", "min": 1.0, "max": 5.0, "step": 1.0, "unit": ""},
		{"property": "groma_columns", "label": "Groma (stand-in): across", "min": 1.0, "max": 5.0, "step": 1.0, "unit": ""},
		{"property": "groma_rows", "label": "Groma (stand-in): down", "min": 1.0, "max": 5.0, "step": 1.0, "unit": ""},
		{"property": "scope_columns", "label": "Scope (stand-in): across", "min": 1.0, "max": 5.0, "step": 1.0, "unit": ""},
		{"property": "scope_rows", "label": "Scope (stand-in): down", "min": 1.0, "max": 5.0, "step": 1.0, "unit": ""},
	],
	"Reveal": [
		{"property": "full_reach", "label": "Full color past edge", "min": 0.0, "max": 20.0, "step": 0.5, "unit": " m"},
		{"property": "faded_reach", "label": "Faded past edge", "min": 0.0, "max": 30.0, "step": 0.5, "unit": " m"},
		{"property": "sketch_reach", "label": "Sketch past edge", "min": 0.0, "max": 50.0, "step": 0.5, "unit": " m"},
		{"property": "softness", "label": "Fade-out width", "min": 0.0, "max": 15.0, "step": 0.5, "unit": " m"},
		{"property": "link_reach_scale", "label": "Single measurement reach ×", "min": 0.0, "max": 3.0, "step": 0.05, "unit": ""},
		{"property": "contour_spacing", "label": "Contour spacing", "min": 0.25, "max": 6.0, "step": 0.25, "unit": " m"},
	],
	"Distance": [
		{"property": "haze_strength", "label": "Haze before mapping (0 = none)", "min": 0.0, "max": 1.0, "step": 0.05, "unit": ""},
		{"property": "haze_when_mapped", "label": "Haze left at 100% mapped", "min": 0.0, "max": 1.0, "step": 0.05, "unit": ""},
		{"property": "haze_start", "label": "Haze starts at", "min": 0.0, "max": 200.0, "step": 5.0, "unit": " m"},
		{"property": "haze_end", "label": "Haze at its palest by", "min": 20.0, "max": 500.0, "step": 5.0, "unit": " m"},
		{"property": "far_blur", "label": "Far blur (0 = off)", "min": 0.0, "max": 0.2, "step": 0.005, "unit": ""},
		{"property": "far_blur_start", "label": "Blur starts at", "min": 20.0, "max": 300.0, "step": 5.0, "unit": " m"},
	],
	"White": [
		{"property": "white_see_distance", "label": "See people and stakes from", "min": 10.0, "max": 200.0, "step": 1.0, "unit": " m"},
		{"property": "white_fog_starts", "label": "Fog starts, from mapped land", "min": 0.0, "max": 60.0, "step": 1.0, "unit": " m"},
		{"property": "white_fog_thickens", "label": "Fog thickens over", "min": 1.0, "max": 100.0, "step": 1.0, "unit": " m"},
		{"property": "white_fog_distance", "label": "See this far in thick fog", "min": 5.0, "max": 200.0, "step": 1.0, "unit": " m"},
		{"property": "find_distance", "label": "Find survey stones within", "min": 1.0, "max": 30.0, "step": 0.5, "unit": " m"},
		{"property": "lost_seconds", "label": "Offer the way back after", "min": 5.0, "max": 300.0, "step": 5.0, "unit": " s"},
	],
	"Talking": [
		{"property": "speech_text_size", "label": "Speech bubble text size", "min": 12.0, "max": 28.0, "step": 1.0, "unit": ""},
		{"property": "speech_notice_seconds", "label": "Bubble stays at least", "min": 0.5, "max": 6.0, "step": 0.25, "unit": " s"},
		{"property": "speech_seconds_per_letter", "label": "And per letter", "min": 0.01, "max": 0.12, "step": 0.005, "unit": " s"},
		{"property": "grandfather_pace", "label": "Grandfather's walking pace", "min": 0.5, "max": 6.0, "step": 0.1, "unit": " m/s"},
		{"property": "grandfather_follows_at", "label": "He stays behind by", "min": 3.0, "max": 12.0, "step": 0.5, "unit": " m"},
	],
	"Survey": [
		{"property": "chain_length", "label": "Chain length", "min": 1.0, "max": 100.0, "step": 1.0, "unit": " m"},
		{"property": "measure_tolerance_percent", "label": "Reading tolerance (% of distance)", "min": 0.0, "max": 3.0, "step": 0.05, "unit": "%"},
		{"property": "min_fix_angle", "label": "Min angle to fix a stake", "min": 0.0, "max": 60.0, "step": 1.0, "unit": "°"},
		{"property": "sight_tolerance_degrees", "label": "Alidade tolerance", "min": 0.05, "max": 3.0, "step": 0.05, "unit": "°"},
		{"property": "stake_capacity", "label": "Stakes the player carries", "min": 2.0, "max": 60.0, "step": 1.0, "unit": ""},
	],
	"Sky": [
		{"property": "sky_edge_blend", "label": "Edge: blue to white", "min": 0.0, "max": 30.0, "step": 0.5, "unit": "°"},
		{"property": "sky_pencil_line", "label": "Edge pencil line", "min": 0.0, "max": 1.0, "step": 0.05, "unit": ""},
		{"property": "sky_fade", "label": "Paling to horizon", "min": 0.1, "max": 3.0, "step": 0.05, "unit": ""},
	],
	"Day and night": [
		{"property": "day_minutes", "label": "Daylight lasts", "min": 1.0, "max": 120.0, "step": 0.5, "unit": " min"},
		{"property": "twilight_minutes", "label": "Sunset lasts (and sunrise)", "min": 0.25, "max": 30.0, "step": 0.25, "unit": " min"},
		{"property": "night_minutes", "label": "Night lasts", "min": 0.5, "max": 60.0, "step": 0.5, "unit": " min"},
		{"property": "noon_height", "label": "Sun and moon climb to", "min": 15.0, "max": 89.0, "step": 1.0, "unit": "°"},
		{"property": "sunlight", "label": "Sunlight", "min": 0.0, "max": 2.0, "step": 0.05, "unit": ""},
		{"property": "moonlight", "label": "Moonlight", "min": 0.0, "max": 1.0, "step": 0.01, "unit": ""},
		{"property": "night_shade", "label": "Light in the shade at night", "min": 0.0, "max": 1.0, "step": 0.01, "unit": ""},
		{"property": "star_strength", "label": "Stars", "min": 0.0, "max": 2.0, "step": 0.05, "unit": ""},
		{"property": "lamp_light", "label": "Lamps: how bright", "min": 0.0, "max": 12.0, "step": 0.1, "unit": ""},
		{"property": "lamp_reach", "label": "Lamps: light reaches", "min": 3.0, "max": 40.0, "step": 0.5, "unit": " m"},
		{"property": "torch_light", "label": "Torch: how bright", "min": 0.0, "max": 12.0, "step": 0.1, "unit": ""},
		{"property": "torch_reach", "label": "Torch: light reaches", "min": 3.0, "max": 40.0, "step": 0.5, "unit": " m"},
		{"property": "night_sight", "label": "Stakes seen by lamp or torch", "min": 10.0, "max": 80.0, "step": 1.0, "unit": " m"},
	],
	"Map page": [		{"property": "sun_bearing", "label": "Its light comes from (bearing)", "min": 0.0, "max": 360.0, "step": 1.0, "unit": "°"},
		{"property": "sun_height", "label": "Its light's height (low = long shadows)", "min": 10.0, "max": 89.0, "step": 1.0, "unit": "°"},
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
var _tabs := TabContainer.new()
var _backpack_page: Control
var _day_page: Control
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
	visible = false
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
	var close := Button.new()
	close.text = "Close (Esc)"
	close.custom_minimum_size = Vector2(64, 36)
	close.pressed.connect(func() -> void: closed.emit())
	header.add_child(close)

	_body = VBoxContainer.new()
	column.add_child(_body)

	var tabs := _tabs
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

	_add_setting_check(pages["Movement"], "Player can zoom (instead of a fixed distance)", "camera_zoom")
	_add_setting_check(pages["Movement"], "Player always faces where the camera looks", "face_with_camera")

	_note(pages["Reveal"], "Full color only inside triangles of fixed points.\n\"Past edge\" = how far each band spreads beyond a triangle (or a measurement).", true)
	_add_check(pages["Reveal"], "Height tool unlocked (clinometer + contours)", SurveyMap.height_tool,
			SurveyMap.set_height_tool, SurveyMap.height_tool_changed)
	_add_check(pages["Reveal"], "Alidade unlocked", SurveyMap.staff, SurveyMap.set_staff, SurveyMap.staff_changed)
	_add_check(pages["Reveal"], "Coverage heat map", SurveyMap.heat_map, SurveyMap.set_heat_map, SurveyMap.heat_map_changed)

	_add_check(pages["Survey"], "Founding triangle drawn (Grandfather will do this)", SurveyMap.founding_drawn,
			SurveyMap.set_founding_drawn, SurveyMap.founding_drawn_changed)
	_add_check(pages["Survey"], "Cartographer mode (every triangle side must be measured)", SurveyMap.cartographer_mode,
			SurveyMap.set_cartographer_mode, SurveyMap.cartographer_mode_changed)
	_add_setting_check(pages["Survey"], "The chain is always tight in Explore mode", "explore_keeps_tight")

	_note(pages["Distance"], "Stakes and stones always fade out near 80 m, as far as the alidade can sight.\nThe haze clears as the map is completed (try it with \"Test the sky at\" in\nthe Sky tab). Blank paper never takes it.")

	_backpack_page = pages["Backpack"]

	_day_page = pages["Day and night"]
	for colour: Array in [["Unmapped land: sunset begins", "sunset_early"], ["Sun on the horizon", "sunset_middle"],
			["Last of the light", "sunset_late"], ["At night", "night_paper"]]:
		_add_colour(_day_page, colour[0], colour[1])
	_add_sky_test(pages["Sky"])
	_note(pages["Sky"], "The sky shows from straight up down to 90° × (1 − map complete).\nTilt the camera all the way up to see it.")

	_add_setting_check(pages["Map page"], "Shadows on the map page", "map_shadows", true)
	_note(pages["Map page"], "The map paints the world: shadow strength, paint softness and the\nwash change both. Buildings and the arrow show in Explore mode only.", true)

	_add_check(pages["Testing"], "Click the ground to place stations (while the cursor is free)", SurveyMap.tap_places_stations,
			func(on: bool) -> void: SurveyMap.tap_places_stations = on)
	_add_check(pages["Testing"], "Show measurement truth (green good, red bad)", SurveyMap.debug_truth,
			SurveyMap.set_debug_truth, SurveyMap.debug_truth_changed)
	_add_check(pages["Testing"], "Map page shows the whole island as mapped", SurveyMap.debug_map_all,
			SurveyMap.set_debug_map_all)
	_add_check(pages["Testing"], "World shows the whole island as mapped", SurveyMap.debug_show_all,
			SurveyMap.set_debug_show_all)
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


## Switches for the stand-in tools. Called by the scene once there's a pack to put them in.
func add_stand_ins(kit: ToolKit) -> void:
	for tool: StringName in ToolKit.TOOLS:
		if ToolKit.TOOLS[tool]["stand_in"]:
			var check := _add_check(_backpack_page, "Have the %s" % ToolKit.name_of(tool).to_lower(), kit.owns(tool),
					func(on: bool) -> void: kit.set_stand_in(tool, on))
			kit.changed.connect(func() -> void: check.set_pressed_no_signal(kit.owns(tool)))
	_note(_backpack_page, "Stand-ins do nothing but take up room, to feel how tight the pack is.\nA tool that no longer fits goes to Grandfather's chest, and comes back\nif you make room again. What you have is part of the saved game.")


## What time it is, and stopping or hurrying it. Called by the scene. None of it is saved as a default.
func add_clock(day: DayNight) -> void:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.custom_minimum_size = Vector2(250, 0)
	label.add_theme_font_size_override("font_size", 14)
	row.add_child(label)
	var slider := HSlider.new()
	slider.max_value = 24.0
	slider.step = 0.05
	slider.custom_minimum_size = Vector2(242, 32)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slider)
	slider.value_changed.connect(func(value: float) -> void: day.hour = value)
	var buttons := HBoxContainer.new()
	for time: Array in [["Sunrise", 6.0], ["Morning", 9.0], ["Noon", 13.0], ["Sunset", 20.0], ["Night", 23.0]]:
		var button := Button.new()
		button.text = time[0]
		button.custom_minimum_size = Vector2(0, 32)
		button.pressed.connect(func() -> void: day.hour = time[1])
		buttons.add_child(button)
	_day_page.add_child(row)
	_day_page.add_child(buttons)
	_day_page.move_child(row, 0)
	_day_page.move_child(buttons, 1)
	var hold := _add_check(_day_page, "Hold the time still", day.held, func(on: bool) -> void: day.held = on)
	var hurry := _add_check(_day_page, "Run time 30 times faster", day.speed > 1.0, func(on: bool) -> void: day.speed = 30.0 if on else 1.0)
	_day_page.move_child(hold, 2)
	_day_page.move_child(hurry, 3)
	_note(_day_page, "Time stops while this panel is open: pick an hour to see it, close the\npanel to let it run. The hour is part of the saved game.")
	get_tree().process_frame.connect(func() -> void:
		if visible:
			label.text = "The time is %s" % DayMath.as_clock(day.hour)
			slider.set_value_no_signal(day.hour))


## A colour, saved with the sliders.
func _add_colour(page: Control, text: String, property: String) -> void:
	var row := HBoxContainer.new()
	page.add_child(row)
	var label := Label.new()
	label.text = text
	label.custom_minimum_size = Vector2(250, 0)
	label.add_theme_font_size_override("font_size", 14)
	row.add_child(label)
	var pick := ColorPickerButton.new()
	pick.color = SurveyMap.settings.get(property)
	pick.edit_alpha = false
	pick.custom_minimum_size = Vector2(170, 32)
	pick.color_changed.connect(func(colour: Color) -> void:
		SurveyMap.settings.set(property, colour)
		SurveyMap.settings_changed())
	row.add_child(pick)


func _note(page: Control, text: String, at_top: bool = false) -> void:
	var note := Label.new()
	note.text = text
	note.add_theme_font_size_override("font_size", 12)
	note.modulate = Color(1, 1, 1, 0.7)
	page.add_child(note)
	if at_top:
		page.move_child(note, 0)


## A switch for a yes-or-no setting, saved with the sliders.
func _add_setting_check(page: Control, text: String, property: String, at_top: bool = false) -> void:
	var check := _add_check(page, text, SurveyMap.settings.get(property), func(on: bool) -> void:
		SurveyMap.settings.set(property, on)
		SurveyMap.settings_changed())
	if at_top:
		page.move_child(check, 0)


## A switch: starts at `on`, calls `set_value` when flipped, follows `changed` if given.
func _add_check(page: Control, text: String, on: bool, set_value: Callable, changed: Signal = Signal()) -> CheckButton:
	var check := CheckButton.new()
	check.text = text
	check.button_pressed = on
	check.toggled.connect(set_value)
	if not changed.is_null():
		changed.connect(check.set_pressed_no_signal)
	page.add_child(check)
	return check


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
	name_label.custom_minimum_size = Vector2(250, 0)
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
	(_value_labels[property] as Label).text = ("%.0f%s" if typeof(SurveyMap.settings.get(property)) == TYPE_INT else "%.3f%s" if property == "far_blur" else "%.2f%s") % [value, unit]


func open() -> void:
	visible = true
	_panel.reset_size()


func show_tab(tab_name: String) -> void:
	if TABS.has(tab_name):
		_tabs.current_tab = TABS.keys().find(tab_name)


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
