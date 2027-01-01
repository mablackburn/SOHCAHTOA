extends CanvasLayer
## The journal (Tab / View button): the player's map, their backpack, and a page for each tool they
## have, with Grandfather's drawing of it and what they've learned (ToolPage).
## Opening it pauses the game and frees the mouse cursor; closing it puts things back.
## Switch pages with the tabs, Q / E, or LB / RB.

signal opened
signal closed

var _chain: MeasuringChain
var _staff: SightingStaff
var _grandfather: Grandfather
var _kit: ToolKit
var _root: Control
var _tabs: TabContainer
var _map: FieldMap
var _chain_button: Button
var _stakes_label: Label
var _clinometer_label: Label
var _staff_button: Button
var _empty_slot: Label
var _tool_tabs: Dictionary = {}  # tool -> its tab (VBoxContainer)
var _tool_pages: Dictionary = {}  # tool -> ToolPage
var _mouse_mode_before: Input.MouseMode = Input.MOUSE_MODE_VISIBLE


## Call once with the tools, so the backpack can hand them to the player, and with Grandfather, who
## the tools' pages come from.
func setup(chain: MeasuringChain, staff: SightingStaff, grandfather: Grandfather, kit: ToolKit) -> void:
	_kit = kit
	_grandfather = grandfather
	_chain = chain
	_staff = staff
	_map.player = chain.player


## Testing: zoom the map page in on its centre.
func zoom_map(factor: float) -> void:
	_map._zoom_at(_map.size * 0.5, factor)


## Open the journal at a tool's page (Grandfather has just drawn it).
func show_tool(tool: StringName) -> void:
	_refresh_tools()
	_tabs.current_tab = _tool_tabs[tool].get_index()
	set_open(true)


func is_open() -> bool:
	return _root.visible


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.visible = false
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.08, 0.06, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	_tabs = TabContainer.new()
	_tabs.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]:
		_tabs.set("offset_" + side, 60.0 if side == "left" else -60.0)
	_tabs.offset_top = 40.0
	_tabs.offset_bottom = -40.0
	_root.add_child(_tabs)

	_map = FieldMap.new()
	_map.name = "Map"
	_tabs.add_child(_map)

	var backpack := MarginContainer.new()
	backpack.name = "Backpack"
	for side: String in ["left", "right", "top", "bottom"]:
		backpack.add_theme_constant_override("margin_" + side, 24)
	_tabs.add_child(backpack)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 12)
	backpack.add_child(list)

	_chain_button = Button.new()
	_chain_button.toggle_mode = true
	_chain_button.custom_minimum_size = Vector2(360, 48)
	_chain_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_chain_button.toggled.connect(func(on: bool) -> void:
		if _chain != null:
			_staff.active = false
			_chain.active = on
		_refresh_backpack())
	list.add_child(_chain_button)
	_stakes_label = _item_label("")
	list.add_child(_stakes_label)
	list.add_child(_item_label("Field book — every reading and sighting goes in it, and onto the Map page."))
	_clinometer_label = _item_label("")
	list.add_child(_clinometer_label)
	_staff_button = Button.new()
	_staff_button.toggle_mode = true
	_staff_button.custom_minimum_size = Vector2(360, 48)
	_staff_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_staff_button.toggled.connect(func(on: bool) -> void:
		if _staff != null:
			_chain.active = false
			_staff.active = on
		_refresh_backpack())
	list.add_child(_staff_button)
	_empty_slot = _item_label("— empty —", 0.45)
	list.add_child(_empty_slot)
	list.add_child(_item_label("— empty —", 0.45))

	_add_tool_page(&"chain", "Chain", ChainSketch.new(),
			"Q / Y  take it out      E / A  hook it, drive a stake, read it      Hold right mouse / RT  pull it tight      G / X  pull up a stake")
	_add_tool_page(&"staff", "Alidade", StaffSketch.new(),
			"Q / Y  take it out      E / A  stand it, then write down the line (a stake goes in there)      WASD / left stick  shuffle      R / LB  step back")
	_add_tool_page(&"clinometer", "Clinometer", ClinometerSketch.new(),
			"With the chain hooked, at the other stake:      R / LB  look back with it      Mouse / stick  aim      E / A  read the angle")

	var hint := Label.new()
	hint.text = "Tab / View: close     Q / E or LB / RB: change page     Map: wheel or D-pad zooms, drag or left stick moves, middle click or R3 resets"
	hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hint.offset_bottom = -12.0
	hint.add_theme_color_override("font_color", Color(1, 0.97, 0.9))
	_root.add_child(hint)


func _add_tool_page(tool: StringName, title: String, page: ToolPage, buttons: String) -> void:
	var tab := VBoxContainer.new()
	tab.name = String(tool).capitalize()
	_tabs.add_child(tab)
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tab.add_child(page)
	var label := _item_label(buttons)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tab.add_child(label)
	_tabs.set_tab_title(tab.get_index(), title)
	_tool_tabs[tool] = tab
	_tool_pages[tool] = page


## Only the tools the player has get a page, and only what they've been told is on it.
func _refresh_tools() -> void:
	var held := {&"chain": true, &"staff": SurveyMap.staff, &"clinometer": SurveyMap.height_tool}
	for tool: StringName in _tool_tabs:
		_tabs.set_tab_hidden(_tool_tabs[tool].get_index(), not held[tool])
		var page: ToolPage = _tool_pages[tool]
		page.drawn = _grandfather.has_drawn(tool)
		page.notes = _grandfather.notes(tool)
		page.queue_redraw()


func _item_label(text: String, alpha: float = 1.0) -> Label:
	var label := Label.new()
	label.text = text
	label.modulate.a = alpha
	return label


# _input, not _unhandled_input: otherwise a focused button would swallow Tab (focus next).
func _input(event: InputEvent) -> void:
	if get_tree().paused and not is_open():
		return  # the game menu is open
	if event.is_action_pressed(&"open_journal"):
		set_open(not is_open())
		get_viewport().set_input_as_handled()
	elif is_open() and (event.is_action_pressed(&"journal_prev_page") or event.is_action_pressed(&"journal_next_page")):
		var step := -1 if event.is_action_pressed(&"journal_prev_page") else 1
		var page := wrapi(_tabs.current_tab + step, 0, _tabs.get_tab_count())
		while _tabs.is_tab_hidden(page):
			page = wrapi(page + step, 0, _tabs.get_tab_count())
		_tabs.current_tab = page
		_focus_page()
		get_viewport().set_input_as_handled()
	elif is_open() and event.is_action_pressed(&"ui_cancel"):
		set_open(false)
		get_viewport().set_input_as_handled()


func set_open(open: bool) -> void:
	if open == is_open():
		return
	_root.visible = open
	get_tree().paused = open
	if open:
		_mouse_mode_before = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_map.refresh()
		_refresh_backpack()
		_refresh_tools()
		_focus_page()
		opened.emit()
	else:
		Input.mouse_mode = _mouse_mode_before
		closed.emit()


func _focus_page() -> void:
	if _tabs.get_current_tab_control().name == &"Backpack":
		_chain_button.grab_focus()
	elif _tabs.get_current_tab_control() in _tool_tabs.values():
		(_tabs.get_current_tab_control().get_child(0) as Control).grab_focus()
	else:
		_map.grab_focus()  # so the stick and D-pad move and zoom the map


func _refresh_backpack() -> void:
	var out := _chain != null and _chain.active
	_chain_button.set_pressed_no_signal(out)
	_chain_button.text = "The old well chain (%d m)  —  %s" % [
			roundi(SurveyMap.settings.chain_length), "in hand" if out else "packed away"]
	var squaring := _staff != null and _staff.active
	_staff_button.visible = _kit != null and _kit.mounted == &"staff"
	_empty_slot.visible = not _staff_button.visible
	_staff_button.set_pressed_no_signal(squaring)
	_staff_button.text = "The farmer's alidade, for long straight lines  —  %s" % ("in hand" if squaring else "packed away")
	_clinometer_label.text = "Grandfather's clinometer, for measuring on slopes" if SurveyMap.height_tool else "— empty —"
	_clinometer_label.modulate.a = 1.0 if SurveyMap.height_tool else 0.45
	_stakes_label.text = "Survey stakes, with red cloth  —  %d in the bag, %d in the ground (the bag holds %d)" % [
			SurveyMap.stakes_in_hand(), SurveyMap.stakes_in_ground(), SurveyMap.settings.stake_capacity]
