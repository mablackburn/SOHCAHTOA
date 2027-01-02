class_name PackView
extends Node3D
## The squares inside the player's real pack, and what the player does with them while looking in: move
## tools about, and choose which one goes on the tripod. At Grandfather's chest, its squares are on show
## beside the pack's, to carry tools from one to the other.
## It sits in the pack itself (Backpack), and the Journal runs it. The rules are ToolGrid's.
## Everything works the same by pointing with the mouse or stepping with the keys or the stick.

## What's under the cursor, or in hand, has changed.
signal changed

const ROOM := Vector2(0.31, 0.4)  # inside the bag, for the squares
const LINE := Color(0.62, 0.52, 0.38)
const FRAME := Color(1.0, 0.95, 0.8)
const CLASH := Color(0.85, 0.25, 0.15)
const PLANK := Color(0.47, 0.32, 0.19)
const PLANK_DARK := Color(0.3, 0.2, 0.12)
## The gap between the pack's middle and the near edge of the chest, as the viewer sees it.
const CHEST_FROM: float = 0.31
const REPEAT_FIRST: float = 0.38
const REPEAT_NEXT: float = 0.15

var kit: ToolKit
## Whether the chest is on show too.
var with_chest: bool = false:
	set(value):
		with_chest = value
		_on_chest = false
		_lay_out()

var _boards: Array[Node3D] = [Node3D.new(), Node3D.new()]  # the pack's squares, and the chest's
var _lines: Array[Node3D] = [Node3D.new(), Node3D.new()]
var _models: Dictionary = {}  # tool -> Node3D
var _frame := Node3D.new()
var _square: float = 0.1  # how big one is, in metres
var _cursor := Vector2i.ZERO
var _on_chest: bool = false
var _turned: bool = false  # the tool in hand
var _grabbed := Vector2i.ZERO  # which of its squares it's held by
var _came_from: Dictionary = {}  # {"grid", "at", "turned"}: where it goes if the player just leaves
var _step := Vector2i.ZERO
var _step_wait: float = 0.0
var _nudge: float = 0.0  # 1 = it has just been told no


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# As the viewer behind the player sees it: +X to the right, +Z toward them.
	basis = Basis(Vector3.UP, PI)
	position = Vector3(0, 0, -Backpack.SIZE.z * 0.45)
	for i: int in 2:
		add_child(_boards[i])
		_boards[i].add_child(_lines[i])
	add_child(_frame)
	visible = false
	set_process(false)
	kit.changed.connect(_lay_out)


func open() -> void:
	visible = true
	set_process(true)
	_cursor = Vector2i.ZERO
	_on_chest = false
	if kit.mounted != &"" and kit.pack.has(kit.mounted):
		_cursor = kit.pack.places[kit.mounted]["at"]
	_lay_out()


## Stop looking. A tool still in hand goes back where it came from.
func close() -> void:
	put_back()
	visible = false
	set_process(false)


func put_back() -> void:
	if kit.held == &"":
		return
	var tool := kit.held
	kit.held = &""
	var grid: ToolGrid = _came_from["grid"]
	if not grid.place(tool, _came_from["at"], _came_from["turned"]) and not kit.pack.add(tool):
		kit.home.add(tool)
	kit.rearranged()


# --- What the player can do -------------------------------------------------------------

## The tool under the cursor, or in hand; &"" for none.
func tool_here() -> StringName:
	return kit.held if kit.held != &"" else _grid().tool_at(_cursor)


func step(by: Vector2i) -> void:
	var to := _cursor + by
	var grid := _grid()
	if with_chest and not _on_chest and to.x >= grid.size.x:
		_on_chest = true
		to = Vector2i(0, clampi(to.y, 0, kit.home.size.y - 1))
	elif _on_chest and to.x < 0:
		_on_chest = false
		to = Vector2i(kit.pack.size.x - 1, clampi(to.y, 0, kit.pack.size.y - 1))
	_cursor = to.clamp(Vector2i.ZERO, _grid().size - Vector2i.ONE)
	changed.emit()


## Pick up the tool here, or put down the one in hand. If just one tool is in the way, they change places:
## the other one is in hand then.
func pick() -> void:
	var grid := _grid()
	if kit.held == &"":
		var tool := grid.tool_at(_cursor)
		if tool == &"":
			return
		_take(grid, tool, _cursor - grid.area(tool).position)
	else:
		var at := _held_at()
		var in_the_way := grid.in_the_way(kit.held, at, _turned)
		if not grid.is_inside(kit.held, at, _turned) or in_the_way.size() > 1:
			_nudge = 1.0
			return
		var tool := kit.held
		var turned := _turned
		if in_the_way.is_empty():
			kit.held = &""
		else:
			_take(grid, in_the_way[0], Vector2i.ZERO)
		grid.place(tool, at, turned)
	kit.rearranged()


func _take(grid: ToolGrid, tool: StringName, by: Vector2i) -> void:
	_came_from = {"grid": grid, "at": grid.places[tool]["at"], "turned": grid.places[tool]["turned"]}
	_turned = _came_from["turned"]
	_grabbed = by
	grid.remove(tool)
	kit.held = tool


## Turn the tool in hand, or the one here if there's room for it, on its side.
func turn() -> void:
	if kit.held != &"":
		_turned = not _turned
		_grabbed = _grabbed.clamp(Vector2i.ZERO, kit.pack.block(kit.held, _turned) - Vector2i.ONE)
		changed.emit()
		return
	var grid := _grid()
	var tool := grid.tool_at(_cursor)
	if tool == &"":
		return
	var turned: bool = not grid.places[tool]["turned"]
	var at: Vector2i = (grid.places[tool]["at"] as Vector2i).min(grid.size - grid.block(tool, turned)).max(Vector2i.ZERO)
	if grid.place(tool, at, turned):
		kit.rearranged()
	else:
		_nudge = 1.0


## Put the tool here on the tripod.
func mount() -> void:
	var tool := tool_here()
	if kit.held == &"" and not _on_chest and ToolKit.goes_on_tripod(tool):
		kit.mount(tool)
	elif tool != &"":
		_nudge = 1.0


## Point with the mouse. False if it isn't over any square.
func point(from: Vector3, toward: Vector3) -> bool:
	for i: int in (2 if with_chest else 1):
		var board := _boards[i].global_transform
		var plane := Plane(board.basis.z.normalized(), board.origin)
		var hit: Variant = plane.intersects_ray(from, toward)
		if hit == null:
			continue
		var grid := kit.home if i == 1 else kit.pack
		var at: Vector3 = board.affine_inverse() * (hit as Vector3)
		var square := Vector2i(floori(at.x / _square + grid.size.x * 0.5), floori(grid.size.y * 0.5 - at.y / _square))
		if Rect2i(Vector2i.ZERO, grid.size).has_point(square):
			if square != _cursor or _on_chest != (i == 1):
				_cursor = square
				_on_chest = i == 1
				changed.emit()
			return true
	return false


# --- Drawing it -------------------------------------------------------------------------

func _grid() -> ToolGrid:
	return kit.home if _on_chest else kit.pack


## Where the tool in hand would go: held by the same square, but kept inside if it fits at all.
func _held_at() -> Vector2i:
	var room := _grid().size - _grid().block(kit.held, _turned)
	return (_cursor - _grabbed).min(room).max(Vector2i.ZERO)


## The middle of a block of squares, on its board.
func _middle(grid: ToolGrid, block: Rect2i) -> Vector3:
	return Vector3(block.position.x + block.size.x * 0.5 - grid.size.x * 0.5,
			grid.size.y * 0.5 - block.position.y - block.size.y * 0.5, 0) * _square


func _process(delta: float) -> void:
	_read_steps(delta)
	_nudge = maxf(_nudge - delta * 4.0, 0.0)
	var eased := 1.0 - exp(-20.0 * delta)
	for tool: StringName in _models:
		var model: Node3D = _models[tool]
		var goal := _goal(tool)
		model.position = model.position.lerp(goal.origin, eased)
		model.quaternion = model.quaternion.slerp(goal.basis.get_rotation_quaternion(), eased)
		model.scale = Vector3.ONE * _square
	_place_frame()


## Where a tool's model belongs, in this node's space.
func _goal(tool: StringName) -> Transform3D:
	var held := tool == kit.held
	var grid := _grid() if held else kit.home if kit.home.has(tool) else kit.pack
	var block := Rect2i(_held_at(), grid.block(tool, _turned)) if held else grid.area(tool)
	var turned: bool = _turned if held else grid.places[tool]["turned"]
	var at := _boards[1 if grid == kit.home else 0].position + _middle(grid, block)
	if held:
		at += Vector3(sin(_nudge * 18.0) * _nudge * 0.012, 0.012, 0.07)
	return Transform3D(Basis(Vector3.BACK, PI * 0.5 if turned else 0.0), at)


func _read_steps(delta: float) -> void:
	var stick := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	var pad := Input.get_vector(&"ui_left", &"ui_right", &"ui_up", &"ui_down")
	if pad.length() > stick.length():
		stick = pad
	var wanted := Vector2i.ZERO
	if stick.length() > 0.5:
		wanted = Vector2i(signi(roundi(stick.x * 10.0)), 0) if absf(stick.x) > absf(stick.y) else Vector2i(0, signi(roundi(stick.y * 10.0)))
	_step_wait -= delta
	if wanted != _step:
		_step = wanted
		_step_wait = REPEAT_FIRST
		if wanted != Vector2i.ZERO:
			step(wanted)
	elif wanted != Vector2i.ZERO and _step_wait <= 0.0:
		_step_wait = REPEAT_NEXT
		step(wanted)


## Draw the squares and the tools again, for whatever has changed.
func _lay_out() -> void:
	if not is_inside_tree() or not visible:
		return
	_square = minf(ROOM.x / kit.pack.size.x, ROOM.y / kit.pack.size.y)
	_boards[1].visible = with_chest
	_boards[1].position = Vector3(CHEST_FROM + kit.home.size.x * _square * 0.5, 0, 0)
	_cursor = _cursor.clamp(Vector2i.ZERO, _grid().size - Vector2i.ONE)
	_draw_squares(0, kit.pack)
	if with_chest:
		_draw_squares(1, kit.home)
	for tool: StringName in _models.keys():
		if not kit.owns(tool) or (kit.home.has(tool) and not with_chest) or _models[tool].get_meta(&"squares") != ToolKit.size_of(tool):
			_models[tool].queue_free()
			_models.erase(tool)
	for tool: StringName in ToolKit.TOOLS:
		if not kit.owns(tool) or (kit.home.has(tool) and not with_chest):
			continue
		if not _models.has(tool):
			var model := ToolModels.make(tool, ToolKit.size_of(tool))
			model.set_meta(&"squares", ToolKit.size_of(tool))
			add_child(model)
			model.transform = _goal(tool)
			_models[tool] = model
		# The one on the tripod keeps its place, but only its shadow is in it.
		for part: Node in _models[tool].get_children():
			(part as MeshInstance3D).transparency = 0.7 if tool == kit.mounted and tool != kit.held else 0.0
	changed.emit()


func _draw_squares(i: int, grid: ToolGrid) -> void:
	for old: Node in _lines[i].get_children():
		old.queue_free()
	var wide := grid.size.x * _square
	var tall := grid.size.y * _square
	var back := -0.021
	if i == 1:
		_bar(_lines[i], Vector3(wide + 0.05, tall + 0.05, 0.02), PLANK_DARK, Vector3(0, 0, back - 0.02))
		for side: float in [-1.0, 1.0]:
			_bar(_lines[i], Vector3(0.022, tall + 0.066, 0.075), PLANK, Vector3(side * (wide * 0.5 + 0.02), 0, back + 0.01))
			_bar(_lines[i], Vector3(wide + 0.02, 0.022, 0.075), PLANK, Vector3(0, side * (tall * 0.5 + 0.02), back + 0.01))
	for x: int in grid.size.x + 1:
		_bar(_lines[i], Vector3(0.0022, tall, 0.002), LINE, Vector3(x * _square - wide * 0.5, 0, back))
	for y: int in grid.size.y + 1:
		_bar(_lines[i], Vector3(wide, 0.0022, 0.002), LINE, Vector3(0, y * _square - tall * 0.5, back))


## Round the square the cursor is on, or the whole tool there. Solid where the tool in hand can go; where it
## can't, crossed out as well, so that the colour isn't the only sign.
func _place_frame() -> void:
	for old: Node in _frame.get_children():
		old.queue_free()
	var grid := _grid()
	var block := Rect2i(_cursor, Vector2i.ONE)
	var clash := false
	if kit.held != &"":
		block = Rect2i(_held_at(), grid.block(kit.held, _turned))
		clash = not grid.is_inside(kit.held, block.position, _turned) or grid.in_the_way(kit.held, block.position, _turned).size() > 1
	elif grid.tool_at(_cursor) != &"":
		block = grid.area(grid.tool_at(_cursor))
	_frame.position = _boards[1 if _on_chest else 0].position + _middle(grid, block) + Vector3(0, 0, 0.03)
	var half := Vector2(block.size) * _square * 0.5
	var colour := CLASH if clash else FRAME
	for side: float in [-1.0, 1.0]:
		_bar(_frame, Vector3(0.006, half.y * 2.0 + 0.006, 0.004), colour, Vector3(side * half.x, 0, 0))
		_bar(_frame, Vector3(half.x * 2.0 + 0.006, 0.006, 0.004), colour, Vector3(0, side * half.y, 0))
		if clash:
			var across := _bar(_frame, Vector3(half.length() * 2.0, 0.005, 0.004), colour, Vector3.ZERO)
			across.rotation.z = side * half.angle()


func _bar(parent: Node3D, size: Vector3, colour: Color, at: Vector3) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var paint := StandardMaterial3D.new()
	paint.albedo_color = colour
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var bar := MeshInstance3D.new()
	bar.mesh = mesh
	bar.material_override = paint
	bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bar.position = at
	parent.add_child(bar)
	return bar
