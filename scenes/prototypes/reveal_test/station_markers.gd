extends Node3D
## Draws the survey stations as they'd look in the real world: the corners of the town's
## founding triangle, and Grandfather's survey stones, are carved stone pillars with a brass cap and hook ring, the player's
## stakes are plain wooden stakes with a strip of red cloth. All of them carry a painted
## band at SurveyMap.MARK_HEIGHT for the clinometer to sight. Nothing shows how they're connected or how far apart they are —
## that only goes on the player's map.
## Testing only: with SurveyMap.debug_truth on, every measurement is drawn as a line
## (green = good, red = bad) with its reading.

const STAKE_HEIGHT: float = SurveyMap.STAKE_HEIGHT
const MARKER_HEIGHT: float = SurveyMap.FOUNDING_MARKER_HEIGHT

## A station whose marker isn't drawn, because an instrument stands over it (-1 = none).
var hidden_station: int = -1:
	set(value):
		if value != hidden_station:
			hidden_station = value
			_rebuild()

var _stake_mesh := CylinderMesh.new()
var _cloth_mesh := BoxMesh.new()
var _marker_mesh := CylinderMesh.new()
var _cap_mesh := CylinderMesh.new()
var _stake_band := CylinderMesh.new()
var _stake_band_edge := CylinderMesh.new()
var _marker_band := CylinderMesh.new()
var _marker_band_edge := CylinderMesh.new()
var _wood := StandardMaterial3D.new()
var _cloth := StandardMaterial3D.new()
var _stone := StandardMaterial3D.new()
var _brass := StandardMaterial3D.new()
var _band_white := StandardMaterial3D.new()
var _band_dark := StandardMaterial3D.new()
var _good_line := StandardMaterial3D.new()
var _bad_line := StandardMaterial3D.new()
var _line_mesh := ImmediateMesh.new()
var _lines := MeshInstance3D.new()
var _markers := Node3D.new()


func _ready() -> void:
	_stake_mesh.top_radius = 0.03
	_stake_mesh.bottom_radius = 0.045
	_stake_mesh.height = STAKE_HEIGHT
	_stake_mesh.radial_segments = 8
	_cloth_mesh.size = Vector3(0.04, 0.22, 0.12)
	_marker_mesh.top_radius = 0.14
	_marker_mesh.bottom_radius = 0.26
	_marker_mesh.height = MARKER_HEIGHT
	_marker_mesh.radial_segments = 4
	_cap_mesh.top_radius = 0.1
	_cap_mesh.bottom_radius = 0.12
	_cap_mesh.height = 0.06
	# White between two dark rings: it shows against wood, stone, grass and blank paper alike.
	_size_band(_stake_band, 0.05, 0.08, 12)
	_size_band(_stake_band_edge, 0.048, 0.13, 12)
	_size_band(_marker_band, 0.175, 0.08, 4)
	_size_band(_marker_band_edge, 0.172, 0.13, 4)
	_band_white.albedo_color = Color(0.98, 0.97, 0.93)
	_band_dark.albedo_color = Color(0.1, 0.09, 0.1)
	_wood.albedo_color = Color(0.55, 0.38, 0.2)
	_wood.roughness = 0.9
	_cloth.albedo_color = Color(0.8, 0.12, 0.1)
	_cloth.roughness = 0.95
	_stone.albedo_color = Color(0.62, 0.6, 0.56)
	_stone.roughness = 0.95
	_brass.albedo_color = Color(0.78, 0.6, 0.25)
	_brass.metallic = 0.8
	_brass.roughness = 0.35
	for mat: StandardMaterial3D in [_good_line, _bad_line]:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.no_depth_test = true
	_good_line.albedo_color = Color(0.1, 0.65, 0.25)
	_bad_line.albedo_color = Color(0.9, 0.2, 0.15)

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
		if SurveyMap.pulled[i] or SurveyMap.landmark[i] or i == hidden_station:
			continue  # back in the bag, or something that was already standing there
		if SurveyMap.permanent[i]:
			_add_pillar(base)
		else:
			_add_mesh(_stake_mesh, _wood, base + Vector3(0, STAKE_HEIGHT * 0.5, 0))
			_add_mesh(_cloth_mesh, _cloth, base + Vector3(0.04, SurveyMap.MARK_HEIGHT - 0.25, 0))
			_add_mesh(_stake_band, _band_white, SurveyMap.mark_position(i))
			_add_mesh(_stake_band_edge, _band_dark, SurveyMap.mark_position(i))
	# The survey stones stand there whether or not they've been measured to yet.
	for spot: int in SurveyMap.landmark_spots.size():
		var base := SurveyMap.landmark_spots[spot]
		var hidden := hidden_station >= 0 and hidden_station < SurveyMap.station_count() and SurveyMap.positions[hidden_station] == base
		if SurveyMap.landmark_is_stone[spot] and not hidden:
			_add_pillar(base)

	_line_mesh.clear_surfaces()
	if OS.is_debug_build() and SurveyMap.debug_truth:
		_draw_truth(true, _good_line)
		_draw_truth(false, _bad_line)


## A permanent marker: a carved stone pillar with a brass cap.
func _add_pillar(base: Vector3) -> void:
	var mark := base + Vector3(0, SurveyMap.MARK_HEIGHT, 0)
	_add_mesh(_cap_mesh, _brass, base + Vector3(0, MARKER_HEIGHT - 0.03, 0))
	for part: MeshInstance3D in [
			_add_mesh(_marker_mesh, _stone, base + Vector3(0, MARKER_HEIGHT * 0.5 - 0.03, 0)),
			_add_mesh(_marker_band, _band_white, mark),
			_add_mesh(_marker_band_edge, _band_dark, mark)]:
		part.rotation.y = PI * 0.25


func _size_band(mesh: CylinderMesh, radius: float, height: float, sides: int) -> void:
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides


func _add_mesh(mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	_markers.add_child(instance)
	return instance


func _draw_truth(good: bool, material: StandardMaterial3D) -> void:
	var any := false
	for m: Dictionary in SurveyMap.measurements:
		if m["good"] != good:
			continue
		if not any:
			_line_mesh.surface_begin(Mesh.PRIMITIVE_LINES, material)
			any = true
		var a: Vector3 = SurveyMap.positions[m["a"]] + Vector3(0, 1.0, 0)
		var b: Vector3 = SurveyMap.positions[m["b"]] + Vector3(0, 1.0, 0)
		_line_mesh.surface_add_vertex(a)
		_line_mesh.surface_add_vertex(b)
		var true_distance := SurveyMath.ground_distance(a, b)
		_markers.add_child(_label(a.lerp(b, 0.5), "%.1f m (true %.1f)" % [m["reading"], true_distance], material.albedo_color))
	for s: Dictionary in SurveyMap.sightings:
		if s["good"] != good:
			continue
		if not any:
			_line_mesh.surface_begin(Mesh.PRIMITIVE_LINES, material)
			any = true
		var a := SurveyMap.mark_position(s["stand"])
		var b := SurveyMap.mark_position(s["target"])
		_line_mesh.surface_add_vertex(a)
		_line_mesh.surface_add_vertex(b)
		_markers.add_child(_label(a.lerp(b, 0.5), "%d x 90°, off by %.2f°" % [s["turns"], rad_to_deg(s["error"])], material.albedo_color))
	if any:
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
