class_name ToolChest
extends Interactable
## The chest where the tools that don't fit in the pack are kept, by Grandfather's place in the square until
## he has a house to put it in. Opening it shows its squares beside the pack's (PackView).
## What's in it is ToolKit.home; this is only the chest itself.

signal opened

const WOOD := Color(0.5, 0.34, 0.2)
const BANDS := Color(0.3, 0.29, 0.28)
const SIZE := Vector3(0.95, 0.42, 0.55)


func _ready() -> void:
	_part(Vector3(SIZE.x, SIZE.y, SIZE.z), WOOD, SIZE.y * 0.5, true)
	_part(Vector3(SIZE.x + 0.04, 0.12, SIZE.z + 0.04), WOOD.darkened(0.15), SIZE.y + 0.06, true)
	for side: float in [-1.0, 1.0]:
		var band := _part(Vector3(0.07, SIZE.y + 0.13, SIZE.z + 0.06), BANDS, (SIZE.y + 0.13) * 0.5, false)
		band.position.x = side * SIZE.x * 0.3
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(SIZE.x, SIZE.y + 0.12, SIZE.z)
	shape.shape = box
	shape.position.y = box.size.y * 0.5
	body.add_child(shape)
	add_child(body)


## Like any place, it's no use while it's blank.
func can_interact(from: Vector3) -> bool:
	return super(from) and SurveyMap.is_visible_at(Vector2(global_position.x, global_position.z))


func prompt() -> String:
	return "Open Grandfather's chest"


func interact() -> void:
	opened.emit()


func _part(size: Vector3, colour: Color, height: float, outlined: bool) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = RevealMaterials.surface(colour, outlined)
	part.position.y = height
	add_child(part)
	return part
