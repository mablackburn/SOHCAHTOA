class_name RevealMaterials
extends RefCounted
## Makes materials for world geometry that react to the mapping reveal, and keeps all of
## them up to date with the survey network. Use these instead of StandardMaterial3D for
## anything that should start as blank paper. People and the player's own tools don't use
## them — they are always visible.

# MAX_POINTS, MAX_LINKS and MAX_TRIANGLES must match the array sizes in reveal_common.gdshaderinc.
const MAX_POINTS: int = 64
const MAX_LINKS: int = 256
const MAX_TRIANGLES: int = 256
## Every station the survey can hold, pulled-up stakes included. The shaders never see these.
const MAX_STATIONS: int = 1024
const SURFACE_SHADER: Shader = preload("res://scripts/mapping/reveal_surface.gdshader")
const OUTLINE_SHADER: Shader = preload("res://scripts/mapping/reveal_outline.gdshader")

static var _materials: Array[ShaderMaterial] = []
static var _cache: Dictionary = {}
static var _outline: ShaderMaterial = null
static var _network: Dictionary = {}


## A plain object surface, optionally with an ink outline. Shared per color.
static func surface(color: Color, outlined: bool = true) -> ShaderMaterial:
	var key := "%s|%s" % [color.to_html(), outlined]
	if _cache.has(key):
		return _cache[key]
	var mat := _new_material(SURFACE_SHADER)
	mat.set_shader_parameter(&"albedo", color)
	if outlined:
		mat.next_pass = _get_outline()
	_cache[key] = mat
	return mat


## The sea. Nobody can survey water, so it comes back past the edge of the land that's mapped: set "shows_past"
## (metres) as the map grows.
static func sea(color: Color) -> ShaderMaterial:
	var mat := _new_material(SURFACE_SHADER)
	mat.set_shader_parameter(&"albedo", color)
	return mat


## Ground: rock color on steep slopes, sand where the mesh is coloured red, and contour lines when sketched
## (if unlocked).
static func terrain(color: Color, steep_color: Color, sand_color: Color) -> ShaderMaterial:
	var mat := _new_material(SURFACE_SHADER)
	mat.set_shader_parameter(&"albedo", color)
	mat.set_shader_parameter(&"albedo_steep", steep_color)
	mat.set_shader_parameter(&"steep_blend", 1.0)
	mat.set_shader_parameter(&"albedo_sand", sand_color)
	mat.set_shader_parameter(&"sand_blend", 1.0)
	mat.set_shader_parameter(&"contour_lines", true)
	return mat


## Paths and roads: stay faintly visible in the sketched band.
static func path(color: Color) -> ShaderMaterial:
	var mat := _new_material(SURFACE_SHADER)
	mat.set_shader_parameter(&"albedo", color)
	mat.set_shader_parameter(&"sketch_tint", 0.3)
	return mat


## Sends the survey network to every reveal material. Called by the SurveyMap autoload.
## points: (x, z, core radius, ±reach scale). links: (ax, az, bx, bz) with link_scales ±.
## triangles: (ax, az, bx, bz) with triangle_extra (cx, cz, ±1, 0).
## Negative = not connected to the town. Extra entries past the MAX_* limits are dropped.
static func set_network(points: PackedVector4Array, links: PackedVector4Array, link_scales: PackedFloat32Array,
		triangles: PackedVector4Array, triangle_extra: PackedVector4Array) -> void:
	var link_info := PackedVector4Array()
	for scale: float in link_scales:
		link_info.append(Vector4(scale, 0, 0, 0))
	_network = {
		&"net_points": _fit(points, MAX_POINTS),
		&"net_point_count": mini(points.size(), MAX_POINTS),
		&"net_links": _fit(links, MAX_LINKS),
		&"net_link_info": _fit(link_info, MAX_LINKS),
		&"net_link_count": mini(links.size(), MAX_LINKS),
		&"net_tris": _fit(triangles, MAX_TRIANGLES),
		&"net_tri_extra": _fit(triangle_extra, MAX_TRIANGLES),
		&"net_tri_count": mini(triangles.size(), MAX_TRIANGLES),
	}
	for mat: ShaderMaterial in _materials:
		_apply_network(mat)


static func _fit(values: PackedVector4Array, size: int) -> PackedVector4Array:
	var result := values.duplicate()
	result.resize(size)
	return result


static func _get_outline() -> ShaderMaterial:
	if _outline == null:
		_outline = _new_material(OUTLINE_SHADER)
	return _outline


static func _new_material(shader: Shader) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	_materials.append(mat)
	_apply_network(mat)
	return mat


static func _apply_network(mat: ShaderMaterial) -> void:
	for param: StringName in _network:
		mat.set_shader_parameter(param, _network[param])
