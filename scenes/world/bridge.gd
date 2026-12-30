class_name Bridge
extends Node3D
## The bridge to the hamlet. It's always there to walk over, mapped or not; like everything else it
## only shows once the land round it does.
## The world places it (setup()).

const WIDTH: float = 3.4
## The deck's top, above the water. The banks are as high.
const DECK_HEIGHT: float = 0.6
const PLANK_LENGTH: float = 1.0
const WOOD := Color(0.52, 0.34, 0.18)


func setup(world: PlaceholderWorld) -> void:
	var along := PlaceholderWorld.BRIDGE_ALONG
	position = Vector3(PlaceholderWorld.BRIDGE_MIDDLE.x, PlaceholderWorld.WATER_LEVEL + DECK_HEIGHT, PlaceholderWorld.BRIDGE_MIDDLE.y)
	rotation.y = atan2(along.x, along.y)  # local +z runs to the far bank
	_build_planks()
	_build_deck()
	var ends := PackedVector2Array()
	for end: float in [-1.0, 1.0]:
		var p := world.bridge_point(PlaceholderWorld.BRIDGE_HALF_LENGTH * end)
		ends.append(Vector2(p.x, p.z))
	SurveyMap.add_feature("path", ends, WIDTH * 0.5)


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
		var along := -half + (i + 0.5) * PLANK_LENGTH
		_add_part(plank, Vector3(0, -0.07, along))
		for side: float in [-1.0, 1.0]:
			_add_part(rail, Vector3(side * WIDTH * 0.48, 0.95, along))
			if i % 3 == 0:
				_add_part(post, Vector3(side * WIDTH * 0.48, 0.45, along))
				_add_part(pile, Vector3(side * WIDTH * 0.42, -1.3, along))


func _add_part(mesh: Mesh, at: Vector3) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = RevealMaterials.surface(WOOD)
	part.position = at
	add_child(part)


## What people walk on. The banks are level with it, so it needs no ramps.
func _build_deck() -> void:
	var deck := StaticBody3D.new()
	deck.collision_mask = 0
	add_child(deck)
	var box := BoxShape3D.new()
	box.size = Vector3(WIDTH, 0.4, PlaceholderWorld.BRIDGE_HALF_LENGTH * 2.0)
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position.y = -0.2
	deck.add_child(shape)
