class_name Bridge
extends Node3D
## The bridge to the hamlet. It went with the map: only the stumps on each bank are left. Once
## the whole crossing can be seen, the islanders lay it again, plank by plank from both banks,
## and it stays. Until then the gap it leaves in the water's edge is closed.
## The world places it and says where the crossing runs (setup()).

signal rebuilt

const WIDTH: float = 3.4
## The deck's top, above the water.
const DECK_HEIGHT: float = 0.6
const PLANK_LENGTH: float = 1.0
const WOOD := Color(0.52, 0.34, 0.18)

## Seconds for the two halves to meet in the middle.
@export var build_time: float = 5.0

var is_built: bool = false

var _world: PlaceholderWorld
var _planks: Array[Node3D] = []  # one bank to the other
var _built_for: float = 0.0
var _deck := StaticBody3D.new()
var _barrier := StaticBody3D.new()


func setup(world: PlaceholderWorld) -> void:
	_world = world
	var along := PlaceholderWorld.BRIDGE_ALONG
	position = Vector3(PlaceholderWorld.BRIDGE_MIDDLE.x, PlaceholderWorld.WATER_LEVEL + DECK_HEIGHT, PlaceholderWorld.BRIDGE_MIDDLE.y)
	rotation.y = atan2(along.x, along.y)  # local +z runs to the far bank
	_build_planks()
	_build_deck()
	_build_barrier()
	set_process(false)
	SurveyMap.changed.connect(_check_crossing)


func _check_crossing() -> void:
	if not is_built and SurveyMap.is_route_visible(_world.crossing_route()):
		is_built = true
		set_process(true)


## Lay the planks, a few at a time from each bank, then open it.
func _process(delta: float) -> void:
	_built_for += delta
	var laid := _built_for / build_time * _planks.size() * 0.5
	for i: int in _planks.size():
		if mini(i, _planks.size() - 1 - i) < laid:
			_planks[i].visible = true
	if _built_for >= build_time:
		_open()
		rebuilt.emit()


## The whole deck is down: people can walk on it, and it goes on the map.
func _open() -> void:
	set_process(false)
	_deck.collision_layer = 1
	_barrier.collision_layer = 0
	var ends := PackedVector2Array()
	for end: float in [-1.0, 1.0]:
		var p := _world.bridge_point(PlaceholderWorld.BRIDGE_HALF_LENGTH * end)
		ends.append(Vector2(p.x, p.z))
	SurveyMap.add_feature("path", ends, WIDTH * 0.5)


## For SaveGame. A bridge that was still being laid is finished on loading.
func save_state() -> Dictionary:
	return {"built": is_built}


func load_state(state: Dictionary) -> void:
	if not state.get("built", false):
		return
	is_built = true
	for plank: Node3D in _planks:
		plank.visible = true
	_open()


func _build_planks() -> void:
	var half := PlaceholderWorld.BRIDGE_HALF_LENGTH
	var count := roundi(half * 2.0 / PLANK_LENGTH)
	var plank := BoxMesh.new()
	plank.size = Vector3(WIDTH, 0.14, PLANK_LENGTH - 0.08)
	var rail := BoxMesh.new()
	rail.size = Vector3(0.14, 0.14, PLANK_LENGTH)
	var post := BoxMesh.new()
	post.size = Vector3(0.18, 1.0, 0.18)
	var pile := BoxMesh.new()
	pile.size = Vector3(0.3, 2.4, 0.3)
	for i: int in count:
		var piece := Node3D.new()
		piece.position.z = -half + (i + 0.5) * PLANK_LENGTH
		add_child(piece)
		_add_part(piece, plank, Vector3(0, -0.07, 0))
		for side: float in [-1.0, 1.0]:
			_add_part(piece, rail, Vector3(side * WIDTH * 0.48, 0.95, 0))
			if i % 3 == 0:
				_add_part(piece, post, Vector3(side * WIDTH * 0.48, 0.45, 0))
				_add_part(piece, pile, Vector3(side * WIDTH * 0.42, -1.3, 0))
		_planks.append(piece)
		piece.visible = i < 2 or i >= count - 2  # the stumps


func _add_part(parent: Node3D, mesh: Mesh, at: Vector3) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = RevealMaterials.surface(WOOD)
	part.position = at
	parent.add_child(part)


## What people walk on, with a ramp down to the ground at each end. Off until it's built.
func _build_deck() -> void:
	var half := PlaceholderWorld.BRIDGE_HALF_LENGTH
	_deck.collision_layer = 0
	_deck.collision_mask = 0
	add_child(_deck)
	_add_box(_deck, Vector3(WIDTH, 0.4, half * 2.0), Transform3D(Basis(), Vector3(0, -0.2, 0)))
	for side: float in [-1.0, 1.0]:
		var foot := _world.bridge_point(side * (half + 4.0)).y - position.y
		var top := Vector3(0, 0, side * (half - 0.1))
		var bottom := Vector3(0, foot, side * (half + 4.0))
		var slope := bottom - top
		var basis := Basis(Vector3.RIGHT, -atan2(slope.y, absf(slope.z)) * side)
		_add_box(_deck, Vector3(WIDTH, 0.4, slope.length()), Transform3D(basis, (top + bottom) * 0.5 - basis.y * 0.2))


## Closes the gap in the water's edge while the bridge is down.
func _build_barrier() -> void:
	_barrier.collision_layer = PlaceholderWorld.WATER_LAYER
	_barrier.collision_mask = 0
	add_child(_barrier)
	_add_box(_barrier, Vector3(WIDTH + 0.4, 12.0, (PlaceholderWorld.RIVER_HALF_WIDTH - 0.3) * 2.0), Transform3D.IDENTITY)


func _add_box(body: StaticBody3D, size: Vector3, at: Transform3D) -> void:
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.transform = at
	body.add_child(shape)