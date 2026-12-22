extends Node3D
## Draws the survey stations as wooden posts with flags, and the links between them as
## ink lines labelled with their length. Nearest-neighbour pairs that couldn't be measured
## get a red line ("too steep") or an orange one ("blocked": something is in the way).
## These are the player's own tools, so they are always visible.
## Flag colors: gold = town square (permanent), red = linked back to the town,
## pale blue = not connected to the town yet (can only sketch).

const POST_HEIGHT: float = 1.8

var _post_mesh := CylinderMesh.new()
var _flag_mesh := BoxMesh.new()
var _post_material := StandardMaterial3D.new()
var _connected_flag := StandardMaterial3D.new()
var _unconnected_flag := StandardMaterial3D.new()
var _permanent_flag := StandardMaterial3D.new()
var _line_material := StandardMaterial3D.new()
var _steep_material := StandardMaterial3D.new()
var _blocked_material := StandardMaterial3D.new()
var _line_mesh := ImmediateMesh.new()
var _lines := MeshInstance3D.new()
var _markers := Node3D.new()


func _ready() -> void:
	_post_mesh.top_radius = 0.07
	_post_mesh.bottom_radius = 0.09
	_post_mesh.height = POST_HEIGHT
	_flag_mesh.size = Vector3(0.6, 0.4, 0.04)
	_post_material.albedo_color = Color(0.45, 0.3, 0.15)
	_connected_flag.albedo_color = Color(0.85, 0.15, 0.12)
	_unconnected_flag.albedo_color = Color(0.55, 0.75, 0.95)
	_permanent_flag.albedo_color = Color(0.95, 0.75, 0.15)
	_line_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_line_material.albedo_color = Color(0.12, 0.16, 0.35)
	_line_material.no_depth_test = true
	_steep_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_steep_material.albedo_color = Color(0.85, 0.25, 0.2)
	_steep_material.no_depth_test = true
	_blocked_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_blocked_material.albedo_color = Color(0.95, 0.55, 0.1)
	_blocked_material.no_depth_test = true

	_lines.mesh = _line_mesh
	add_child(_lines)
	add_child(_markers)
	SurveyMap.changed.connect(_rebuild)
	_rebuild()


func _rebuild() -> void:
	for child: Node in _markers.get_children():
		child.queue_free()
	for i: int in SurveyMap.positions.size():
		var base: Vector3 = SurveyMap.positions[i]
		var post := MeshInstance3D.new()
		post.mesh = _post_mesh
		post.material_override = _post_material
		post.position = base + Vector3(0, POST_HEIGHT * 0.5, 0)
		_markers.add_child(post)
		var flag := MeshInstance3D.new()
		flag.mesh = _flag_mesh
		if SurveyMap.permanent[i]:
			flag.material_override = _permanent_flag
		elif SurveyMap.connected[i]:
			flag.material_override = _connected_flag
		else:
			flag.material_override = _unconnected_flag
		flag.position = base + Vector3(0.3, POST_HEIGHT - 0.2, 0)
		_markers.add_child(flag)

	_line_mesh.clear_surfaces()
	_draw_lines(SurveyMap.links, _line_material, SurveyMath.Measure.OK)
	_draw_lines(SurveyMap.too_steep, _steep_material, SurveyMath.Measure.TOO_STEEP)
	_draw_lines(SurveyMap.blocked, _blocked_material, SurveyMath.Measure.BLOCKED)


func _draw_lines(pairs: Array[Vector2i], material: StandardMaterial3D, kind: SurveyMath.Measure) -> void:
	if pairs.is_empty():
		return
	_line_mesh.surface_begin(Mesh.PRIMITIVE_LINES, material)
	for pair: Vector2i in pairs:
		var a: Vector3 = SurveyMap.positions[pair.x] + Vector3(0, POST_HEIGHT, 0)
		var b: Vector3 = SurveyMap.positions[pair.y] + Vector3(0, POST_HEIGHT, 0)
		_line_mesh.surface_add_vertex(a)
		_line_mesh.surface_add_vertex(b)
		var text := "%d m" % roundi(SurveyMath.ground_distance(a, b))
		if kind == SurveyMath.Measure.TOO_STEEP:
			text = "too steep (%d%%)" % roundi(SurveyMath.slope_between(a, b) * 100.0)
		elif kind == SurveyMath.Measure.BLOCKED:
			text = "blocked"
		_markers.add_child(_label(a.lerp(b, 0.5), text, material.albedo_color))
	_line_mesh.surface_end()


func _label(at: Vector3, text: String, color: Color) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.position = at
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.fixed_size = true
	label.pixel_size = 0.0006
	label.font_size = 32
	label.outline_size = 10
	label.modulate = color
	label.outline_modulate = Color(1, 1, 1)
	label.no_depth_test = true
	return label
