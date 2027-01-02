class_name Journal
extends CanvasLayer
## What the player can look at up close: the journal and the map, or their own pack
## (DESIGN.md, "Map, journal and backpack in the player's hands").
## - Tab (View) is for the journal and the map: it comes back to the last one used, and Q / E (LB / RB) go
##   from one to the other. I (D-pad up) is for the pack. Either goes straight there from the other.
## - The camera leaves the game's view and moves in on it; the same button, Esc or B goes back out.
## - The journal and the map are held in the player's hands (HeldPages), seen from their eyes.
## - In the journal, A / D (left stick, D-pad) turn the pages: one for each tool the player has (ToolPage).
## - The pack's squares are in the pack itself (PackView).
## The game is paused meanwhile, all but the player's body, which has to hold things.

signal opened
signal closed
## The player wants the torch lit, or out, while they look at something.
signal torch_wanted

enum View { JOURNAL, MAP, PACK }

const TITLES: Dictionary = {View.JOURNAL: "Journal", View.MAP: "Map", View.PACK: "Backpack"}
const HINTS: Dictionary = {
	View.JOURNAL: "[A D / left stick]  Turn the page",
	View.MAP: "[Wheel / D-pad]  Zoom      [Drag / left stick]  Move      [Middle click / R3]  Whole map",
}
## In the chain's hint, unless it's always tight.
const PULL_HINT: String = "      Hold right mouse / RT  pull it tight"
const TOOL_HINTS: Dictionary = {
	&"chain": "The chain:   Q / Y  take it out      E / A  hook it, drive a stake, read it%s      G / X  pull up a stake",
	&"staff": "The alidade:   Q / Y  take it out      E / A  stand it, then write down the line      WASD / left stick  shuffle      R / LB  step back",
	&"clinometer": "The clinometer, with the chain hooked:   R / LB  look back with it at the other stake      Mouse / stick  aim      E / A  read the angle",
}
## Seconds to move in, or from one thing to another, and to go back out.
const MOVE_SECONDS: float = 0.55
const OUT_SECONDS: float = 0.32
const PACK_FOV: float = 42.0
const PACK_DISTANCE: float = 0.98
const CHEST_DISTANCE: float = 1.12
## How far to the right the view moves to take in the chest.
const CHEST_ASIDE: float = 0.27

## The game's own camera just now, to leave from and go back to: func() -> Camera3D. Set by the scene.
var play_camera: Callable
## Whether the player is talking to someone: func() -> bool. Set by the scene.
var talking: Callable
## How dark the night is now, 0..1: func() -> float. Set by the scene.
var night: Callable
## The light the player reads by now: func() -> Color. Set by the scene.
var page_light: Callable

var _chain: MeasuringChain
var _staff: SightingStaff
var _sight: ClinometerSight
var _grandfather: Grandfather
var _kit: ToolKit
var _player: Player
var _view: View = View.JOURNAL
var _last_page: View = View.JOURNAL  # the journal or the map, for Tab to go to
var _open: bool = false
var _leaving: bool = false
var _moved: float = 1.0  # how far along the camera is, 0..1
var _from := Transform3D.IDENTITY  # where it set off, in the player figure's space (going out: in the world)
var _from_fov: float = 50.0
var _mouse_mode_before: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
var _page: StringName = &"chain"
var _pack_view := PackView.new()
var _camera := Camera3D.new()
## At night, just enough to sort through the pack by. Only while looking.
var _pack_light := OmniLight3D.new()
var _map := FieldMap.new()
var _tool_pages: Dictionary = {&"chain": ChainSketch.new(), &"staff": StaffSketch.new(), &"clinometer": ClinometerSketch.new()}
var _held := HeldPages.new()
var _labels := Control.new()
var _title := RichTextLabel.new()
var _about := Label.new()
var _hint := Label.new()


## Call once with the tools, so they can be put aside meanwhile, and with Grandfather, who the tools' pages
## come from.
func setup(chain: MeasuringChain, staff: SightingStaff, grandfather: Grandfather, kit: ToolKit) -> void:
	_chain = chain
	_staff = staff
	_sight = chain.sight
	_grandfather = grandfather
	_kit = kit
	_player = chain.player
	_map.player = _player
	_pack_view.kit = kit
	_pack_view.changed.connect(_update_labels)
	_player.pack.add_child(_pack_view)
	_held.player = _player


## Testing: zoom the map page in on its centre.
func zoom_map(factor: float) -> void:
	_map._zoom_at(_map.size * 0.5, factor)


## Open the journal at a tool's page (Grandfather has just drawn it).
func show_tool(tool: StringName) -> void:
	_page = tool
	show_view(View.JOURNAL)


## Look into the pack with the chest beside it.
func show_chest() -> void:
	_pack_view.with_chest = true
	show_view(View.PACK)


func is_open() -> bool:
	return _open


## For the scene to save: what Tab goes to next, the journal or the map.
func last_view() -> View:
	return _last_page


func set_last_view(view: View) -> void:
	_last_page = view if view != View.PACK else View.MAP  # games saved when Tab went to the pack too


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_camera.near = 0.03
	_camera.far = 1500.0
	add_child(_camera)
	_pack_light.omni_range = 2.2
	_pack_light.light_color = Color(1.0, 0.86, 0.66)
	_pack_light.position = Vector3(0.25, 0.3, 0)
	_pack_light.visible = false
	_camera.add_child(_pack_light)
	add_child(_held)
	_held.set_process(false)
	_held.add_page(_map, true)
	for tool: StringName in _tool_pages:
		_held.add_page(_tool_pages[tool])
	_labels.set_anchors_preset(Control.PRESET_FULL_RECT)
	_labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_labels)
	_title.bbcode_enabled = true
	_title.fit_content = true
	_title.scroll_active = false
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_title.offset_top = 8.0
	_title.add_theme_font_size_override("normal_font_size", 18)
	_title.add_theme_font_size_override("bold_font_size", 18)
	_title.add_theme_color_override("default_color", Color(0.12, 0.1, 0.08))
	_title.add_theme_color_override("font_outline_color", Color(1, 0.98, 0.92))
	_title.add_theme_constant_override("outline_size", 8)
	_labels.add_child(_title)
	for label: Label in [_about, _hint]:
		label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		label.grow_vertical = Control.GROW_DIRECTION_BEGIN
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_color_override("font_color", Color(0.12, 0.1, 0.08))
		label.add_theme_color_override("font_outline_color", Color(1, 0.98, 0.92))
		label.add_theme_constant_override("outline_size", 8)
		label.add_theme_font_size_override("font_size", 15)
		_labels.add_child(label)
	_hint.offset_bottom = -8.0
	_about.offset_bottom = -31.0
	set_process(false)


# --- Coming and going -------------------------------------------------------------------

func show_view(view: View) -> void:
	if _open and not _leaving:
		_go_to(view)
		return
	if not _open:
		_mouse_mode_before = Input.mouse_mode
		opened.emit()
	_open = true
	_leaving = false
	visible = true
	_labels.visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_put_tools_aside(true)
	_player.pose_to_look(_clear_way())
	var camera: Camera3D = play_camera.call()
	_from = _figure().affine_inverse() * camera.global_transform
	_from_fov = camera.fov
	_camera.global_transform = camera.global_transform
	_camera.fov = camera.fov
	_camera.make_current()
	_moved = 0.0
	set_process(true)
	_held.set_process(true)
	_arrive_at(view)


func _go_to(view: View) -> void:
	if view == _view:
		return
	if _view == View.PACK:
		_pack_view.close()
		_player.pack.open = false
	# Between the journal and the map the camera stays where it is.
	if view == View.PACK or _view == View.PACK:
		_from = _figure().affine_inverse() * _camera.global_transform
		_from_fov = _camera.fov
		_moved = 0.0
	_arrive_at(view)


func _arrive_at(view: View) -> void:
	_view = view
	if view != View.PACK:
		_last_page = view
	if view == View.PACK:
		_player.pack.open = true
		_pack_view.open()
	_held.hold_up({View.JOURNAL: HeldPages.Item.JOURNAL, View.MAP: HeldPages.Item.MAP}.get(view, -1))
	_refresh_pages()
	_held.show_page(_tool_pages[_page])
	_update_labels()


func close() -> void:
	if not _open or _leaving:
		return
	_leaving = true
	_from = _figure().affine_inverse() * _camera.global_transform
	_from_fov = _camera.fov
	_moved = 0.0
	if _view == View.PACK:
		_pack_view.close()
		_player.pack.open = false
	_pack_view.with_chest = false
	_held.hold_up(-1)
	_labels.visible = false


func _finish() -> void:
	_open = false
	_leaving = false
	visible = false
	set_process(false)
	_held.set_process(false)
	_held.put_away()
	_player.stop_looking()
	_put_tools_aside(false)
	(play_camera.call() as Camera3D).make_current()
	get_tree().paused = false
	Input.mouse_mode = _mouse_mode_before
	closed.emit()


## Hands empty, and nothing in front of the player, while they look at something else.
func _put_tools_aside(aside: bool) -> void:
	_chain.aside = aside
	_staff.aside = aside
	_sight.visible = not aside and _sight.is_open()
	_player.visible = aside or not (_sight.is_open() or _staff.is_open())


## Which way to face (a direction in the world) so that no wall or tree comes between the camera and the
## pack, or through the map: the way the player faces already if that will do.
func _clear_way() -> Vector3:
	var facing := _player.facing()
	var chest := _player.global_position + Vector3(0, 1.25, 0)
	var space := _player.get_world_3d().direct_space_state
	for turn: float in [0.0, 45.0, -45.0, 90.0, -90.0, 135.0, -135.0, 180.0]:
		var way := facing.rotated(Vector3.UP, deg_to_rad(turn))
		var across := way.cross(Vector3.UP) * 0.5
		var clear := true
		for to: Vector3 in [way * 0.85, way * -1.55, way * -1.5 + across, way * -1.5 - across]:
			if not space.intersect_ray(PhysicsRayQueryParameters3D.create(chest, chest + to, 1)).is_empty():
				clear = false
				break
		if clear:
			return way
	return facing


# --- The camera -------------------------------------------------------------------------

func _figure() -> Transform3D:
	return _player.figure_transform()


func _process(delta: float) -> void:
	_moved = minf(_moved + delta / (OUT_SECONDS if _leaving else MOVE_SECONDS), 1.0)
	_place_camera()
	if page_light.is_valid():
		_held.set_light(page_light.call())
	var in_pack := _moved if _view == View.PACK and not _leaving else 0.0
	_pack_light.light_energy = 0.9 * in_pack * (float(night.call()) if night.is_valid() else 0.0)
	_pack_light.visible = _pack_light.light_energy > 0.01
	if _leaving and _moved >= 1.0:
		_finish()
	if _leaving or not _open:
		return
	if not _camera.current:
		_camera.make_current()  # a tool that was put away took it back
	if _view == View.JOURNAL and _held.is_up(HeldPages.Item.JOURNAL):
		if Input.is_action_just_pressed(&"page_prev"):
			turn_page(-1)
		elif Input.is_action_just_pressed(&"page_next"):
			turn_page(1)


func is_settled() -> bool:
	return _open and not _leaving and _moved >= 1.0


func _place_camera() -> void:
	var t := smoothstep(0.0, 1.0, _moved)
	var live: Camera3D = play_camera.call()
	var figure := _figure()
	var goal := figure.affine_inverse() * (live.global_transform if _leaving else _view_from(_view))
	var now := _from.interpolate_with(goal, t)
	if _from.origin.z * goal.origin.z < 0.0:
		# From behind the player to in front, or back: past their shoulder, not through their head.
		now.origin += Vector3(0.5 if _from.origin.x + goal.origin.x > 0.1 else -0.5, 0.15, 0) * sin(t * PI)
	_camera.global_transform = figure * now
	_camera.fov = lerpf(_from_fov, live.fov if _leaving else _view_fov(_view), t)


## Where the camera ends up for a view, in the world.
func _view_from(view: View) -> Transform3D:
	if view != View.PACK:
		return _held.view(_figure())
	# Square on to the pack from behind, level, however the player is leaning.
	var pack := _player.pack.get_global_transform_interpolated().orthonormalized()
	var back := (pack.basis.z * Vector3(-1, 0, -1)).normalized()
	var at := pack * Vector3(0, 0, -Backpack.SIZE.z * 0.5)
	var away := PACK_DISTANCE
	if _pack_view.with_chest:
		at += back.cross(Vector3.DOWN) * CHEST_ASIDE
		away = CHEST_DISTANCE
	at.y += 0.04  # with the top of the tripod in view
	var eye := at + back * away + Vector3(0, 0.1, 0)
	return Transform3D(Basis.looking_at(at - eye, Vector3.UP), eye)


func _view_fov(view: View) -> float:
	return PACK_FOV if view == View.PACK else _held.view_fov()


# --- The pages --------------------------------------------------------------------------

## The tools the player has a page for, in order.
func _tools() -> Array[StringName]:
	var list: Array[StringName] = [&"chain"]
	if SurveyMap.staff:
		list.append(&"staff")
	if SurveyMap.height_tool:
		list.append(&"clinometer")
	return list


func turn_page(by: int) -> void:
	var tools := _tools()
	var to := tools.find(_page) + by
	if to < 0 or to >= tools.size():
		return
	_page = tools[to]
	_refresh_pages()
	_held.show_page(_tool_pages[_page], by)
	_update_labels()


## Only the tools the player has get a page, and only what they've been told is on it.
func _refresh_pages() -> void:
	if not _page in _tools():
		_page = &"chain"
	for tool: StringName in _tool_pages:
		var page: ToolPage = _tool_pages[tool]
		page.drawn = _grandfather.has_drawn(tool)
		page.notes = _grandfather.notes(tool)
		page.queue_redraw()


func _update_labels() -> void:
	if _view == View.PACK:
		_title.text = "[center][b]%s[/b][/center]" % TITLES[View.PACK]
	else:
		var names: PackedStringArray = []
		for view: View in [View.JOURNAL, View.MAP]:
			names.append("[b][u]%s[/u][/b]" % TITLES[view] if view == _view else TITLES[view])
		_title.text = "[center]Q / LB        %s        E / RB[/center]" % "        ".join(names)
	var hint: String = HINTS.get(_view, "")
	_about.text = ""
	match _view:
		View.JOURNAL:
			_about.text = TOOL_HINTS[_page]
			if _page == &"chain":
				_about.text %= "" if SurveyMap.chain_keeps_tight() else PULL_HINT
			if _tools().size() < 2:
				hint = ""
		View.PACK:
			_about.text = _about_pack()
			if not _kit.is_empty():
				hint = "[Click / Space / A]  %s      [R / X]  Turn it" % ("Put it down" if _kit.held != &"" else "Pick it up")
				if _pack_view.tool_here() != &"scope" and _kit.has_tripod():
					hint += "      [F / Y]  Put it on the tripod"
	if _view == View.MAP and night.is_valid() and night.call() > 0.3:
		hint += "      [T / D-pad right]  Torch"
	var ways_out := "[I / B]  Close      [Tab / View]  %s" % TITLES[_last_page] if _view == View.PACK else "[Tab / View]  Close"
	_hint.text = "%s      %s" % [hint, ways_out] if not hint.is_empty() else ways_out


## What's under the cursor, and the stakes.
func _about_pack() -> String:
	var tool := _pack_view.tool_here()
	var stakes := "%d of %d stakes with you, %d in the ground" % [
			SurveyMap.stakes_in_hand(), SurveyMap.settings.stake_capacity, SurveyMap.stakes_in_ground()]
	if tool == &"":
		return stakes
	return "%s%s      •      %s" % [ToolKit.name_of(tool), ", on the tripod" if tool == _kit.mounted else ", to look through: V / D-pad down" if tool == &"scope" else "", stakes]


# --- Input ------------------------------------------------------------------------------

# _input, not _unhandled_input: otherwise the map would swallow Tab (focus next).
func _input(event: InputEvent) -> void:
	if get_tree().paused and not _open:
		return  # the game menu is open
	if event.is_action_pressed(&"open_journal"):
		_open_or_close(_last_page, _view != View.PACK)
		return
	if event.is_action_pressed(&"open_pack") and not _pad_is_busy(event):
		_open_or_close(View.PACK, _view == View.PACK)
		return
	if not _open or _leaving:
		return
	# On a controller its button turns the journal's pages and moves about in the pack.
	if event.is_action_pressed(&"torch") and (_view == View.MAP or not event is InputEventJoypadButton):
		torch_wanted.emit()
	elif _view != View.PACK and (event.is_action_pressed(&"view_prev") or event.is_action_pressed(&"view_next")):
		_go_to(View.MAP if _view == View.JOURNAL else View.JOURNAL)
	elif event.is_action_pressed(&"ui_cancel"):
		close()
	elif _view == View.PACK:
		if not is_settled() or not _use_pack(event):
			return
	elif _view == View.MAP:
		if is_settled() and _held.is_up(HeldPages.Item.MAP):
			_held.pass_on(event, _camera)
		return
	else:
		return
	get_viewport().set_input_as_handled()


## Back out if it's what is being looked at already, or else go to it.
func _open_or_close(view: View, there_already: bool) -> void:
	if _open and not _leaving and there_already:
		close()
	else:
		show_view(view)
	get_viewport().set_input_as_handled()


## On a controller the pack's button is D-pad up, which zooms the map, moves about in the pack and picks what
## to say. So it only opens the pack from the game itself.
func _pad_is_busy(event: InputEvent) -> bool:
	return event is InputEventJoypadButton and ((_open and not _leaving) or (talking.is_valid() and talking.call()))


func _use_pack(event: InputEvent) -> bool:
	var mouse := event as InputEventMouse
	var on_square := true
	if mouse != null:
		on_square = _pack_view.point(_camera.project_ray_origin(mouse.position), _camera.project_ray_normal(mouse.position))
	if event.is_action_pressed(&"pack_pick"):
		if on_square:
			_pack_view.pick()
	elif event.is_action_pressed(&"pack_turn"):
		_pack_view.turn()
	elif event.is_action_pressed(&"pack_mount"):
		_pack_view.mount()
	else:
		return false
	return true
