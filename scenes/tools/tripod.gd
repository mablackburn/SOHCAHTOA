class_name Tripod
extends Node3D
## The one tripod every tool stands on. Its origin is the top, under the tool: put that where it belongs,
## then stand() it on the ground or fold() it to be carried.

const SPREAD: float = 0.45
const FOLDED_LENGTH: float = 1.0
const WOOD := Color(0.5, 0.34, 0.19)
const BRASS := Color(0.78, 0.6, 0.25)

var _legs: Array[MeshInstance3D] = []


func _init() -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = WOOD
	var brass := StandardMaterial3D.new()
	brass.albedo_color = BRASS
	for i: int in 3:
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.02
		mesh.bottom_radius = 0.015
		mesh.height = 1.0
		mesh.radial_segments = 6
		mesh.material = wood
		var leg := MeshInstance3D.new()
		leg.mesh = mesh
		add_child(leg)
		_legs.append(leg)
	var plate := CylinderMesh.new()
	plate.top_radius = 0.05
	plate.bottom_radius = 0.04
	plate.height = 0.022
	plate.radial_segments = 16
	plate.material = brass
	var head := MeshInstance3D.new()
	head.mesh = plate
	add_child(head)


## Legs out, each foot on the ground wherever that is. yaw: the way the tool on top looks (radians), with two
## legs toward the player. ground: (x, z) -> height.
func stand(yaw: float, ground: Callable) -> void:
	for i: int in _legs.size():
		var around := yaw + TAU * (float(i) + 0.5) / _legs.size()
		var foot := global_position + Vector3(sin(around), 0.0, cos(around)) * SPREAD
		foot.y = float(ground.call(foot.x, foot.z))
		_set_leg(i, to_local(foot))


func fold() -> void:
	for i: int in _legs.size():
		var around := TAU * (float(i) + 0.5) / _legs.size()
		_set_leg(i, Vector3(sin(around) * 0.03, -FOLDED_LENGTH, cos(around) * 0.03))


func _set_leg(i: int, foot: Vector3) -> void:
	_legs[i].transform = Transform3D(Basis(Quaternion(Vector3.UP, -foot.normalized())).scaled_local(Vector3(1, foot.length(), 1)), foot * 0.5)
