class_name ToolModels
extends RefCounted
## The tools as they look packed away: small, flat on, made to fit the squares they take up.
## One square is 1 x 1; +Z is toward whoever is looking, and the middle of the block is the origin.

const WOOD := Color(0.56, 0.38, 0.21)
const BRASS := Color(0.85, 0.66, 0.29)
const INK := Color(0.13, 0.1, 0.08)
const IRON := Color(0.36, 0.35, 0.34)


static func make(tool: StringName, squares: Vector2i) -> Node3D:
	var model := Node3D.new()
	var wide := float(squares.x)
	var tall := float(squares.y)
	var small := minf(wide, tall)
	match tool:
		&"staff":
			_box(model, Vector3(wide * 0.9, 0.1, 0.16), WOOD, Vector3(0, -small * 0.27, 0))
			for side: float in [-1.0, 1.0]:
				var x := side * (wide * 0.45 - 0.14)
				for edge: float in [-1.0, 1.0]:
					_box(model, Vector3(0.045, small * 0.58, 0.05), BRASS, Vector3(x + edge * 0.08, small * 0.05, 0))
				_box(model, Vector3(0.205, 0.05, 0.05), BRASS, Vector3(x, small * 0.34, 0))
				_box(model, Vector3(0.016, small * 0.58, 0.02), INK, Vector3(x, small * 0.05, 0))
		&"clinometer":
			var radius := small * 0.64
			var pin := Vector3(0, small * 0.34, 0)
			_add(model, _slice(radius), BRASS, pin)
			for degrees: int in range(-40, 41, 10):
				var down := Vector3(sin(deg_to_rad(degrees)), -cos(deg_to_rad(degrees)), 0)
				var tick := _box(model, Vector3(0.02, 0.1, 0.02), INK, pin + down * (radius - 0.08) + Vector3(0, 0, 0.02))
				tick.rotation.z = deg_to_rad(degrees)
			var tube := _rod(model, 0.07 * small, small * 0.82, BRASS.darkened(0.15), pin + Vector3(0, 0.02, 0.03))
			tube.rotation.z = PI * 0.5
			_box(model, Vector3(0.022, radius * 0.94, 0.02), INK, pin + Vector3(0, -radius * 0.47, 0.06))
			_ball(model, 0.055 * small, INK, pin + Vector3(0, -radius * 0.94, 0.07))
		&"groma":
			for turn: float in [PI * 0.25, -PI * 0.25]:
				var bar := _box(model, Vector3(small * 1.12, 0.11, 0.08), IRON, Vector3.ZERO)
				bar.rotation.z = turn
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				_ball(model, 0.08 * small * 0.5 + 0.03, BRASS, Vector3(corner.x, corner.y, 0) * small * 0.37 + Vector3(0, 0, 0.05))
			_ball(model, 0.09, BRASS, Vector3(0, 0, 0.05))
		_:
			# The scope: a tube in three drawn-out pieces.
			var left := -wide * 0.45
			for piece: Array in [[0.4, 0.22], [0.34, 0.18], [0.26, 0.14]]:
				var length: float = wide * 0.9 * piece[0]
				var tube := _rod(model, small * piece[1], length, BRASS if piece[0] != 0.34 else WOOD, Vector3(left + length * 0.5, 0, 0))
				tube.rotation.z = PI * 0.5
				left += length
	return model


static func _box(parent: Node3D, size: Vector3, colour: Color, at: Vector3) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _add(parent, mesh, colour, at)


static func _rod(parent: Node3D, radius: float, length: float, colour: Color, at: Vector3) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 16
	return _add(parent, mesh, colour, at)


static func _ball(parent: Node3D, radius: float, colour: Color, at: Vector3) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 14
	mesh.rings = 8
	return _add(parent, mesh, colour, at)


static func _add(parent: Node3D, mesh: Mesh, colour: Color, at: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	var paint := StandardMaterial3D.new()
	paint.albedo_color = colour
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	# A little light of its own, so it reads inside the dark of the bag.
	paint.emission_enabled = true
	paint.emission = colour * 0.3
	part.material_override = paint
	part.position = at
	parent.add_child(part)
	return part


## A flat slice of a circle hanging from the origin.
static func _slice(radius: float) -> ArrayMesh:
	var build := SurfaceTool.new()
	build.begin(Mesh.PRIMITIVE_TRIANGLES)
	build.set_normal(Vector3.BACK)
	var steps := 16
	for i: int in steps:
		for at: float in [-1.0, float(i) / steps, float(i + 1) / steps]:
			var angle := lerpf(-0.8, 0.8, at)
			build.add_vertex(Vector3.ZERO if at < 0.0 else Vector3(sin(angle), -cos(angle), 0) * radius)
	return build.commit()
