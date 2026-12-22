class_name PlaceholderWorld
extends Node3D
## Stand-in island for prototyping: rolling hills, a town square, a path to a farm,
## a watchtower, trees and a few villagers. Built from simple shapes in code so it can be
## thrown away once real art and levels exist.

const SIZE: float = 160.0
const HALF: float = SIZE * 0.5
const CELLS: int = 160
const TOWN_CENTER := Vector2(0.0, 0.0)
const FARM_CENTER := Vector2(46.0, 50.0)
const TOWER_SPOT := Vector2(-40.0, -34.0)
## Flat areas: (center x, center z, radius). Hills rise outside them.
const FLAT_ZONES: Array[Vector3] = [Vector3(0.0, 0.0, 22.0), Vector3(46.0, 50.0, 14.0)]

const GRASS := Color(0.45, 0.68, 0.32)
const ROCK := Color(0.58, 0.53, 0.47)
const STONE := Color(0.8, 0.76, 0.68)
const PLASTER := Color(0.94, 0.86, 0.7)
const ROOF := Color(0.74, 0.34, 0.22)
const WOOD := Color(0.52, 0.34, 0.18)
const LEAVES := Color(0.24, 0.52, 0.26)
const PINE := Color(0.16, 0.42, 0.3)
const PATH := Color(0.78, 0.65, 0.44)
const WHEAT := Color(0.92, 0.78, 0.34)
const CROPS := Color(0.5, 0.72, 0.2)
const BARN := Color(0.68, 0.2, 0.16)
const WATER := Color(0.32, 0.58, 0.78)

var _noise := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()
var _path_points := PackedVector2Array()


func _ready() -> void:
	_noise.seed = 7
	_noise.frequency = 0.018
	_noise.fractal_octaves = 3
	_rng.seed = 42
	_build_terrain()
	_build_path()
	_build_town()
	_build_farm()
	_build_tower()
	_build_trees()
	_build_villagers()


## Ground height at a point. Hills everywhere except the flat zones.
func height_at(x: float, z: float) -> float:
	var raw := (_noise.get_noise_2d(x, z) * 0.5 + 0.5) * 18.0
	var flat := 1.0
	for zone: Vector3 in FLAT_ZONES:
		var d := Vector2(x - zone.x, z - zone.y).length()
		flat = minf(flat, smoothstep(zone.z, zone.z + 18.0, d))
	return raw * flat


func ground_point(x: float, z: float) -> Vector3:
	return Vector3(x, height_at(x, z), z)


## Where a ray from the camera first hits the ground, or null if it misses the island.
func raycast_ground(origin: Vector3, direction: Vector3) -> Variant:
	var step := 0.5
	var t := 0.0
	while t < 600.0:
		t += step
		var p := origin + direction * t
		if p.y <= height_at(p.x, p.z):
			var a := t - step
			var b := t
			for i: int in 14:
				var m := (a + b) * 0.5
				var q := origin + direction * m
				if q.y <= height_at(q.x, q.z):
					b = m
				else:
					a = m
			var hit := origin + direction * b
			if absf(hit.x) > HALF or absf(hit.z) > HALF:
				return null
			return ground_point(hit.x, hit.z)
	return null


# --- Terrain -----------------------------------------------------------------

func _build_terrain() -> void:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var step := SIZE / CELLS
	for zi: int in CELLS + 1:
		for xi: int in CELLS + 1:
			var x := -HALF + xi * step
			var z := -HALF + zi * step
			verts.append(ground_point(x, z))
			normals.append(_normal_at(x, z))
	var row := CELLS + 1
	for zi: int in CELLS:
		for xi: int in CELLS:
			var i := zi * row + xi
			# Godot treats clockwise triangles (seen from above) as front faces.
			indices.append_array([i, i + 1, i + row, i + 1, i + row + 1, i + row])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var terrain := MeshInstance3D.new()
	terrain.name = "Terrain"
	terrain.mesh = mesh
	terrain.material_override = RevealMaterials.terrain(GRASS, ROCK)
	add_child(terrain)


func _normal_at(x: float, z: float) -> Vector3:
	var e := 0.5
	return Vector3(
			height_at(x - e, z) - height_at(x + e, z),
			2.0 * e,
			height_at(x, z - e) - height_at(x, z + e)).normalized()


# --- Path from the town square to the farm ------------------------------------

func _build_path() -> void:
	var curve := Curve2D.new()
	var control := [Vector2(0, 10), Vector2(5, 22), Vector2(14, 31), Vector2(26, 36), Vector2(36, 42), Vector2(44, 46)]
	for i: int in control.size():
		var prev: Vector2 = control[maxi(i - 1, 0)]
		var next: Vector2 = control[mini(i + 1, control.size() - 1)]
		var handle: Vector2 = (next - prev) * 0.2
		curve.add_point(control[i], -handle, handle)
	_path_points = curve.tessellate_even_length(5, 1.0)

	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var half_width := 1.3
	for i: int in _path_points.size():
		var p := _path_points[i]
		var a := _path_points[maxi(i - 1, 0)]
		var b := _path_points[mini(i + 1, _path_points.size() - 1)]
		var tangent := (b - a).normalized()
		var side := Vector2(-tangent.y, tangent.x) * half_width
		for s: Vector2 in [p + side, p - side]:
			verts.append(Vector3(s.x, height_at(s.x, s.y) + 0.12, s.y))
			normals.append(Vector3.UP)
	for i: int in _path_points.size() - 1:
		var l0 := i * 2
		_add_up_triangle(verts, indices, l0, l0 + 1, l0 + 2)
		_add_up_triangle(verts, indices, l0 + 1, l0 + 3, l0 + 2)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var path := MeshInstance3D.new()
	path.name = "PathToFarm"
	path.mesh = mesh
	path.material_override = RevealMaterials.path(PATH)
	add_child(path)


## Adds a triangle, flipping its winding if needed so it faces up.
func _add_up_triangle(verts: PackedVector3Array, indices: PackedInt32Array, a: int, b: int, c: int) -> void:
	var facing_up := (verts[c] - verts[a]).cross(verts[b] - verts[a]).y > 0.0
	if facing_up:
		indices.append_array([a, b, c])
	else:
		indices.append_array([a, c, b])


func _distance_to_path(p: Vector2) -> float:
	var best := INF
	for q: Vector2 in _path_points:
		best = minf(best, p.distance_to(q))
	return best


# --- Town --------------------------------------------------------------------

func _build_town() -> void:
	var plaza := CylinderMesh.new()
	plaza.top_radius = 11.0
	plaza.bottom_radius = 11.0
	plaza.height = 0.3
	plaza.radial_segments = 32
	_add_shape(plaza, STONE, Vector3(0, 0.15, 0))

	var basin := CylinderMesh.new()
	basin.top_radius = 1.8
	basin.bottom_radius = 1.8
	basin.height = 0.7
	_add_shape(basin, STONE, Vector3(0, 0.65, 0))
	var water := CylinderMesh.new()
	water.top_radius = 1.5
	water.bottom_radius = 1.5
	water.height = 0.1
	_add_shape(water, WATER, Vector3(0, 1.0, 0), 0.0, false)

	# Town hall on the north side, where the great map is kept.
	_add_building(Vector2(0, -17), 0.0, Vector3(10, 7, 7), PLASTER, ROOF)
	var spire := CylinderMesh.new()
	spire.top_radius = 0.0
	spire.bottom_radius = 1.4
	spire.height = 4.0
	_add_shape(spire, ROOF, ground_point(0, -17) + Vector3(0, 13.5, 0))

	# Houses around the square, leaving gaps for the path (south) and the town hall (north).
	for angle_deg: float in [40.0, 75.0, 110.0, 145.0, -40.0, -75.0, -110.0, -145.0]:
		var a := deg_to_rad(angle_deg)
		var spot := Vector2(sin(a), cos(a)) * 17.0
		var size := Vector3(_rng.randf_range(4.5, 6.0), _rng.randf_range(3.5, 5.0), _rng.randf_range(4.0, 5.5))
		_add_building(spot, a, size, PLASTER, ROOF)


## Box walls with a triangular roof, standing on the ground.
func _add_building(spot: Vector2, rot_y: float, size: Vector3, wall_color: Color, roof_color: Color) -> void:
	var base := ground_point(spot.x, spot.y)
	var walls := BoxMesh.new()
	walls.size = size
	_add_shape(walls, wall_color, base + Vector3(0, size.y * 0.5, 0), rot_y)
	var roof := PrismMesh.new()
	var roof_height := size.y * 0.6
	roof.size = Vector3(size.x + 0.6, roof_height, size.z + 0.6)
	_add_shape(roof, roof_color, base + Vector3(0, size.y + roof_height * 0.5, 0), rot_y)


# --- Farm --------------------------------------------------------------------

func _build_farm() -> void:
	_add_building(FARM_CENTER + Vector2(4, -2), 0.3, Vector3(8, 5, 6), BARN, WOOD)
	_add_building(FARM_CENTER + Vector2(-6, -6), -0.2, Vector3(5, 3.5, 4.5), PLASTER, ROOF)

	var field_colors: Array[Color] = [WHEAT, CROPS, WHEAT]
	for i: int in 3:
		var field := BoxMesh.new()
		field.size = Vector3(7, 0.3, 11)
		var spot := FARM_CENTER + Vector2(-9 + i * 8.5, 10)
		_add_shape(field, field_colors[i], ground_point(spot.x, spot.y) + Vector3(0, 0.15, 0), 0.0, false)

	# Windmill.
	var mill_spot := FARM_CENTER + Vector2(12, -9)
	var mill_base := ground_point(mill_spot.x, mill_spot.y)
	var tower := CylinderMesh.new()
	tower.top_radius = 1.2
	tower.bottom_radius = 1.9
	tower.height = 8.0
	_add_shape(tower, PLASTER, mill_base + Vector3(0, 4, 0))
	var cap := CylinderMesh.new()
	cap.top_radius = 0.0
	cap.bottom_radius = 1.6
	cap.height = 1.8
	_add_shape(cap, WOOD, mill_base + Vector3(0, 8.9, 0))
	for blade_angle: float in [0.0, PI * 0.5]:
		var blade := BoxMesh.new()
		blade.size = Vector3(0.6, 9.0, 0.15)
		var mi := _add_shape(blade, WOOD, mill_base + Vector3(0, 7.5, 1.6))
		mi.rotation = Vector3(0, 0, blade_angle + PI * 0.25)


# --- Watchtower on a hill (a future tangent puzzle) ---------------------------

func _build_tower() -> void:
	var base := ground_point(TOWER_SPOT.x, TOWER_SPOT.y)
	var tower := CylinderMesh.new()
	tower.top_radius = 1.4
	tower.bottom_radius = 1.8
	tower.height = 12.0
	_add_shape(tower, STONE, base + Vector3(0, 6, 0))
	var roof := CylinderMesh.new()
	roof.top_radius = 0.0
	roof.bottom_radius = 2.3
	roof.height = 3.0
	_add_shape(roof, ROOF, base + Vector3(0, 13.5, 0))


# --- Trees -------------------------------------------------------------------

func _build_trees() -> void:
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.22
	trunk.bottom_radius = 0.3
	trunk.height = 1.6
	var round_top := SphereMesh.new()
	round_top.radius = 1.5
	round_top.height = 3.0
	var pine_top := CylinderMesh.new()
	pine_top.top_radius = 0.0
	pine_top.bottom_radius = 1.4
	pine_top.height = 3.4

	var placed := 0
	var tries := 0
	while placed < 90 and tries < 2000:
		tries += 1
		var spot := Vector2(_rng.randf_range(-HALF + 3, HALF - 3), _rng.randf_range(-HALF + 3, HALF - 3))
		if spot.distance_to(TOWN_CENTER) < 26.0 or spot.distance_to(FARM_CENTER) < 22.0:
			continue
		if spot.distance_to(TOWER_SPOT) < 5.0 or _distance_to_path(spot) < 4.0:
			continue
		var base := ground_point(spot.x, spot.y)
		_add_shape(trunk, WOOD, base + Vector3(0, 0.8, 0))
		if _rng.randf() < 0.5:
			_add_shape(round_top, LEAVES, base + Vector3(0, 2.8, 0))
		else:
			_add_shape(pine_top, PINE, base + Vector3(0, 3.2, 0))
		placed += 1


# --- Villagers: people are always visible, even in the blank world ------------

func _build_villagers() -> void:
	var spots: Array[Vector2] = [Vector2(4, 3), Vector2(-5, 2), Vector2(2, -6), FARM_CENTER + Vector2(-2, 3)]
	var colors: Array[Color] = [Color(0.2, 0.4, 0.85), Color(0.85, 0.45, 0.1), Color(0.55, 0.25, 0.7), Color(0.1, 0.6, 0.55)]
	var body := CapsuleMesh.new()
	body.radius = 0.35
	body.height = 1.7
	for i: int in spots.size():
		var mat := StandardMaterial3D.new()
		mat.albedo_color = colors[i]
		var person := MeshInstance3D.new()
		person.mesh = body
		person.material_override = mat
		person.position = ground_point(spots[i].x, spots[i].y) + Vector3(0, 0.85 + (0.3 if spots[i].length() < 12.0 else 0.0), 0)
		add_child(person)


## Adds one reveal-aware shape. Shapes must not be scaled (the outline relies on true size).
func _add_shape(mesh: Mesh, color: Color, pos: Vector3, rot_y: float = 0.0, outlined: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = RevealMaterials.surface(color, outlined)
	mi.position = pos
	mi.rotation.y = rot_y
	add_child(mi)
	return mi
