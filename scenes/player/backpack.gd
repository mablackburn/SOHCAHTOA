class_name Backpack
extends Node3D
## The pack on the player's back, always there to be seen (DESIGN.md, "The backpack").
## Three things have a place of their own on the outside: stakes in the side pocket on the left, as many
## as are left; the tripod on the right; and the chain, slung underneath when it isn't in the hands.
## Only the look of it: nothing here is ever measured, and it never gets in the way of walking.
## Its origin is the middle of the side against the back; -Z is away from the player.

const SIZE := Vector3(0.34, 0.44, 0.17)
const WALL: float = 0.014
const CANVAS := Color(0.2, 0.36, 0.38)
const CANVAS_DARK := Color(0.13, 0.24, 0.27)
const LINING := Color(0.33, 0.29, 0.24)
const LEATHER := Color(0.5, 0.33, 0.19)
const BRASS := Color(0.78, 0.6, 0.25)
const WOOD := Color(0.5, 0.34, 0.19)
const RED := Color(0.8, 0.1, 0.08)
const IRON := Color(0.32, 0.3, 0.28)
const STAKE_LENGTH: float = 0.58
const STAKE_RADIUS: float = 0.011
const POCKET_AT := Vector3(0.225, -0.13, -0.1)
const TRIPOD_AT := Vector3(-0.22, -0.02, -0.1)
## The chain's loops hang from here.
const CHAIN_AT := Vector3(0.0, -0.245, -0.09)
const LOOPS: int = 8
const LOOP_RADIUS: float = 0.1

## Whether the chain hangs here, rather than being in the player's hands.
var chain_hung: bool = true:
	set(value):
		chain_hung = value
		_loops.visible = value
## Whether the tripod is strapped on (the player has it, and it isn't standing somewhere).
var has_tripod: bool = false:
	set(value):
		has_tripod = value
		_tripod.visible = value

## Whether the front is rolled up, to look inside (PackView).
var open: bool = false
## The tool on the tripod, which shows at the top of it (ToolModels); &"" for none.
var mounted: StringName = &"":
	set(value):
		mounted = value
		for old: Node in _mounted_at.get_children():
			old.queue_free()
		if value != &"":
			_mounted_at.add_child(ToolModels.make(value, ToolKit.size_of(value)))

var _front := Node3D.new()
var _mounted_at := Node3D.new()
var _stakes := Node3D.new()
var _tripod := Node3D.new()
var _loops := Node3D.new()
var _paints: Dictionary = {}  # colour -> StandardMaterial3D


func _ready() -> void:
	_build_bag()
	_build_straps()
	_build_pocket()
	_build_tripod()
	_build_loops()
	_loops.visible = chain_hung
	_tripod.visible = has_tripod
	SurveyMap.changed.connect(_update_stakes)
	_update_stakes()


## Rolls up like the door of a tent, out of the way at the top.
func _process(delta: float) -> void:
	var rolled := 0.06 if open else 1.0
	if not is_equal_approx(_front.scale.y, rolled):
		_front.scale.y = move_toward(_front.scale.y, rolled, delta * 2.6)


## Where the chain hangs from, in the world, as drawn.
func chain_hook() -> Vector3:
	return _loops.get_global_transform_interpolated().origin


## As many stakes in the pocket as the player has left.
func _update_stakes() -> void:
	var left := SurveyMap.stakes_in_hand()
	while _stakes.get_child_count() < left:
		var k := _stakes.get_child_count()
		var spot := Vector2.from_angle(k * 2.4) * STAKE_RADIUS * 1.35 * sqrt(float(k))
		var stake := Node3D.new()
		stake.position = Vector3(spot.x, STAKE_LENGTH * 0.5, spot.y)
		# Each leans its own way a little, as loose things in a pocket do.
		stake.rotation = Vector3(spot.y, 0.0, -spot.x) * 1.2
		_rod(stake, STAKE_RADIUS, STAKE_LENGTH, RED, Vector3.ZERO)
		_rod(stake, STAKE_RADIUS * 1.15, 0.035, Color(0.98, 0.97, 0.93), Vector3(0, STAKE_LENGTH * 0.5 - 0.075, 0))
		_rod(stake, STAKE_RADIUS * 1.35, 0.014, BRASS, Vector3(0, STAKE_LENGTH * 0.5, 0))
		_rod(stake, STAKE_RADIUS * 0.5, 0.06, RED, Vector3(0, STAKE_LENGTH * 0.5 + 0.035, 0))
		_stakes.add_child(stake)
	for k: int in _stakes.get_child_count():
		(_stakes.get_child(k) as Node3D).visible = k < left


## The bag is hollow, with its inside on show whenever the front is off.
func _build_bag() -> void:
	var middle := Vector3(0, 0, -SIZE.z * 0.5)
	for side: float in [-1.0, 1.0]:
		_box(self, Vector3(WALL, SIZE.y, SIZE.z), CANVAS, middle + Vector3(side * (SIZE.x - WALL) * 0.5, 0, 0))
		_box(self, Vector3(SIZE.x, WALL, SIZE.z), CANVAS, middle + Vector3(0, side * (SIZE.y - WALL) * 0.5, 0))
	# The lining stands off the player's back, which bends into the bag a little.
	_box(self, Vector3(SIZE.x - WALL, SIZE.y - WALL, WALL), LINING, Vector3(0, 0, -0.045))
	_front.name = "Front"
	_front.position = Vector3(0, SIZE.y * 0.5, -SIZE.z)
	_front.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_front)
	var front := Node3D.new()
	front.position.y = -SIZE.y * 0.5  # so that it rolls up from the bottom
	_front.add_child(front)
	_box(front, Vector3(SIZE.x, SIZE.y, WALL), CANVAS, Vector3.ZERO)
	# A smaller pocket on the front, its zip, and two straps with buckles.
	_box(front, Vector3(SIZE.x * 0.78, SIZE.y * 0.38, 0.035), CANVAS_DARK, Vector3(0, -SIZE.y * 0.22, -0.02))
	_box(front, Vector3(SIZE.x * 0.66, 0.008, 0.006), BRASS, Vector3(0, -SIZE.y * 0.07, -0.038))
	for side: float in [-1.0, 1.0]:
		_box(front, Vector3(0.026, SIZE.y * 0.5, 0.008), LEATHER, Vector3(side * 0.09, SIZE.y * 0.24, -0.011))
		_box(front, Vector3(0.034, 0.022, 0.01), BRASS, Vector3(side * 0.09, SIZE.y * 0.06, -0.016))
	# The top folds over, rounded.
	var roll := _rod(self, SIZE.z * 0.5, SIZE.x, CANVAS_DARK, middle + Vector3(0, SIZE.y * 0.5, 0))
	roll.rotation.z = PI * 0.5
	roll.scale = Vector3(0.45, 1.0, 1.05)
	var grab := _rod(self, 0.008, 0.1, LEATHER, Vector3(0, SIZE.y * 0.5 + 0.055, -0.03))
	grab.rotation.z = PI * 0.5


## Over the shoulders, and back under the arms.
func _build_straps() -> void:
	for side: float in [-1.0, 1.0]:
		var way := PackedVector3Array([Vector3(0.1, 0.17, -0.01), Vector3(0.115, 0.235, 0.05), Vector3(0.12, 0.22, 0.135),
				Vector3(0.125, 0.125, 0.225), Vector3(0.13, 0.0, 0.228), Vector3(0.15, -0.1, 0.185), Vector3(0.165, -0.15, 0.1), Vector3(0.15, -0.17, -0.01)])
		for i: int in way.size() - 1:
			var a := way[i] * Vector3(side, 1, 1)
			var b := way[i + 1] * Vector3(side, 1, 1)
			var piece := _box(self, Vector3(0.042, 0.011, a.distance_to(b) + 0.012), LEATHER, (a + b) * 0.5)
			piece.basis = Basis.looking_at(b - a, Vector3(side * 0.25, 0.3, 1.0).normalized() if i > 1 else Vector3.UP)


func _build_pocket() -> void:
	_box(self, Vector3(0.1, 0.17, 0.12), CANVAS_DARK, POCKET_AT + Vector3(0, 0.0, 0))
	_box(self, Vector3(0.106, 0.016, 0.126), LEATHER, POCKET_AT + Vector3(0, 0.085, 0))
	_stakes.position = POCKET_AT + Vector3(0, -0.07, 0)
	add_child(_stakes)


## Folded up, its three legs together.
func _build_tripod() -> void:
	_tripod.position = TRIPOD_AT
	for k: int in 3:
		var out := Vector3(sin(TAU * k / 3.0), 0, cos(TAU * k / 3.0))
		_rod(_tripod, 0.013, 0.7, WOOD, out * 0.019)
		_rod(_tripod, 0.007, 0.06, IRON, out * 0.019 + Vector3(0, -0.38, 0))
	_rod(_tripod, 0.04, 0.02, BRASS, Vector3(0, 0.36, 0))
	for y: float in [-0.14, 0.14]:
		_box(_tripod, Vector3(0.09, 0.024, 0.085), LEATHER, Vector3(0.008, y, 0))
	_mounted_at.position = Vector3(0, 0.4, 0)
	_mounted_at.basis = Basis(Vector3.UP, PI).scaled(Vector3.ONE * 0.05)
	_tripod.add_child(_mounted_at)
	add_child(_tripod)


func _build_loops() -> void:
	_loops.position = CHAIN_AT
	var loop := TorusMesh.new()
	loop.inner_radius = LOOP_RADIUS - 0.011
	loop.outer_radius = LOOP_RADIUS + 0.011
	loop.rings = 20
	loop.ring_segments = 5
	loop.material = _paint(IRON)
	for k: int in LOOPS:
		var fan := k - (LOOPS - 1) * 0.5
		var hoop := MeshInstance3D.new()
		hoop.mesh = loop
		hoop.basis = Basis(Vector3.BACK, PI * 0.5 + fan * 0.07)
		hoop.position = Vector3(fan * 0.013, -LOOP_RADIUS * (0.88 + 0.06 * (k % 3)), 0)
		_loops.add_child(hoop)
	_box(_loops, Vector3(0.13, 0.03, 0.03), LEATHER, Vector3(0, 0.006, 0))
	add_child(_loops)


func _box(parent: Node3D, size: Vector3, colour: Color, at: Vector3) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _part(parent, mesh, colour, at)


func _rod(parent: Node3D, radius: float, length: float, colour: Color, at: Vector3) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 8 if radius < 0.03 else 18
	mesh.rings = 1
	return _part(parent, mesh, colour, at)


func _part(parent: Node3D, mesh: PrimitiveMesh, colour: Color, at: Vector3) -> MeshInstance3D:
	mesh.material = _paint(colour)
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = at
	parent.add_child(part)
	return part


func _paint(colour: Color) -> StandardMaterial3D:
	if not _paints.has(colour):
		var paint := StandardMaterial3D.new()
		paint.albedo_color = colour
		paint.roughness = 0.9
		_paints[colour] = paint
	return _paints[colour]
