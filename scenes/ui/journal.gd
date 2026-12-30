extends CanvasLayer
## The journal (Tab / View button): the player's map, their backpack, and Grandfather's sketch
## of the staff once he has drawn it.
## Opening it pauses the game and frees the mouse cursor; closing it puts things back.
## Switch pages with the tabs, Q / E, or LB / RB.

signal opened
signal closed

var _chain: MeasuringChain
var _staff: SightingStaff
var _root: Control
var _tabs: TabContainer
var _map: FieldMap
var _chain_button: Button
var _stakes_label: Label
var _clinometer_label: Label
var _staff_button: Button
var _empty_slot: Label
var _sketch_page: VBoxContainer
var _sketch: StaffSketch
var _mouse_mode_before: Input.MouseMode = Input.MOUSE_MODE_VISIBLE


## Call once with the tools, so the backpack can hand them to the player.
func setup(chain: MeasuringChain, staff: SightingStaff) -> void:
	_chain = chain
	_staff = staff
	_map.player = chain.player


## Testing: zoom the map page in on its centre.
func zoom_map(factor: float) -> void:
	_map._zoom_at(_map.size * 0.5, factor)


## Grandfather has drawn the staff sketch: keep it as a page, and look at it now.
func show_sketch() -> void:
	keep_sketch()
	_tabs.current_tab = _sketch_page.get_index()
	set_open(true)


## Have the sketch as a page, without opening the journal.
func keep_sketch() -> void:
	_tabs.set_tab_hidden(_sketch_page.get_index(), false)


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

	_sketch_page = VBoxContainer.new()
	_sketch_page.name = "Sketch"
	_tabs.add_child(_sketch_page)
	_sketch = StaffSketch.new()
	_sketch.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_sketch_page.add_child(_sketch)
	var buttons := _item_label("Staff:   Q / Y  take it out      E / A  stand it, then write down the line (a stake goes in there)      WASD / left stick  shuffle      R / LB  step back")
	buttons.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sketch_page.add_child(buttons)
	_tabs.set_tab_title(_sketch_page.get_index(), "Grandfather's sketch")
	_tabs.set_tab_hidden(_sketch_page.get_index(), true)

	var hint := Label.new()
	hint.text = "Tab / View: close     Q / E or LB / RB: change page     Map: wheel or D-pad zooms, drag or left stick moves, middle click or R3 resets"
	hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hint.offset_bottom = -12.0
	hint.add_theme_color_override("font_color", Color(1, 0.97, 0.9))
	_root.add_child(hint)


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
		if _tabs.is_tab_hidden(page):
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
		_focus_page()
		opened.emit()
	else:
		Input.mouse_mode = _mouse_mode_before
		closed.emit()


func _focus_page() -> void:
	if _tabs.get_current_tab_control().name == &"Backpack":
		_chain_button.grab_focus()
	elif _tabs.get_current_tab_control() == _sketch_page:
		_sketch.grab_focus()
	else:
		_map.grab_focus()  # so the stick and D-pad move and zoom the map


func _refresh_backpack() -> void:
	var out := _chain != null and _chain.active
	_chain_button.set_pressed_no_signal(out)
	_chain_button.text = "The old well chain (%d m)  —  %s" % [
			roundi(SurveyMap.settings.chain_length), "in hand" if out else "packed away"]
	var squaring := _staff != null and _staff.active
	_staff_button.visible = SurveyMap.staff
	_empty_slot.visible = not SurveyMap.staff
	_staff_button.set_pressed_no_signal(squaring)
	_staff_button.text = "The farmer's sighting staff, for long straight lines  —  %s" % ("in hand" if squaring else "packed away")
	_clinometer_label.text = "Grandfather's clinometer, for measuring on slopes" if SurveyMap.height_tool else "— empty —"
	_clinometer_label.modulate.a = 1.0 if SurveyMap.height_tool else 0.45
	_stakes_label.text = "Survey stakes, with red cloth  —  %d in the bag, %d in the ground (the bag holds %d)" % [
			SurveyMap.stakes_in_hand(), SurveyMap.stakes_in_ground(), SurveyMap.settings.stake_capacity]
