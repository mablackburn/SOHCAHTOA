class_name Clinometer
extends Interactable
## Grandfather's clinometer: a brass quarter circle with a plumb line that shows how steep
## the ground is. With it the chain can measure across slopes (SurveyMap.height_tool); this is
## the one lying there to be found, and ClinometerSight is what using it looks like.
## It lies on a table by his old hut. Like any place it's blank until the land round it is
## mapped, and what can't be seen can't be picked up.

signal picked_up

const BRASS := Color(0.85, 0.65, 0.25)
const WOOD := Color(0.52, 0.34, 0.18)
const LINE := Color(0.25, 0.2, 0.16)
const RADIUS: float = 0.55
const THICKNESS: float = 0.06

var _taken: bool = false

@onready var _instrument: Node3D = $Instrument


func _ready() -> void:
	($Table as MeshInstance3D).material_override = RevealMaterials.surface(WOOD)
	($Instrument/PlumbLine as MeshInstance3D).material_override = RevealMaterials.surface(LINE, false)
	($Instrument/Weight as MeshInstance3D).material_override = RevealMaterials.surface(LINE, false)
	var arc := $Instrument/Arc as MeshInstance3D
	arc.mesh = _quarter_circle()
	arc.material_override = RevealMaterials.surface(BRASS, false)


func can_interact(from: Vector3) -> bool:
	return not _taken and super(from) and SurveyMap.is_visible_at(Vector2(global_position.x, global_position.z))


func prompt() -> String:
	return "Pick up the clinometer"


func interact() -> void:
	_take()
	SurveyMap.set_height_tool(true)
	picked_up.emit()


func _take() -> void:
	_taken = true
	_instrument.visible = false


## For SaveGame.
func save_state() -> Dictionary:
	return {"taken": _taken}


func load_state(state: Dictionary) -> void:
	if state.get("taken", false):
		_take()


## A flat quarter circle standing upright, its corner at the top left.
func _quarter_circle() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 12
	var half := Vector3(0, 0, THICKNESS * 0.5)
	for i: int in steps:
		var a := _rim(float(i) / steps)
		var b := _rim(float(i + 1) / steps)
		_add_face(st, [half, a + half, b + half], Vector3.BACK)
		_add_face(st, [-half, a - half, b - half], Vector3.FORWARD)
		var out := (a + b).normalized()
		_add_face(st, [a + half, a - half, b - half], out)
		_add_face(st, [a + half, b - half, b + half], out)
	for edge: Vector3 in [_rim(0.0), _rim(1.0)]:
		var out := Vector3.UP if absf(edge.y) < 0.001 else Vector3.LEFT
		_add_face(st, [half, -half, edge - half], out)
		_add_face(st, [half, edge - half, edge + half], out)
	return st.commit()


func _rim(t: float) -> Vector3:
	return Vector3(cos(t * PI * 0.5), -sin(t * PI * 0.5), 0.0) * RADIUS


## Adds a triangle facing `normal`, whichever way round its corners were given.
func _add_face(st: SurfaceTool, corners: Array[Vector3], normal: Vector3) -> void:
	# Godot treats clockwise triangles as front faces.
	if (corners[1] - corners[0]).cross(corners[2] - corners[0]).dot(normal) > 0.0:
		corners.reverse()
	for corner: Vector3 in corners:
		st.set_normal(normal)
		st.add_vertex(corner)
