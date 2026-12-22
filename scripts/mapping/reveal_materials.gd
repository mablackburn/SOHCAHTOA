class_name RevealMaterials
extends RefCounted
## Makes materials for world geometry that react to the mapping reveal, and keeps all of
## them up to date with the survey stations. Use these instead of StandardMaterial3D for
## anything that should start as blank paper. People and the player's own tools don't use
## them — they are always visible.

const MAX_STATIONS: int = 64  # Must match the stations[] array size in reveal_common.gdshaderinc.
const SURFACE_SHADER: Shader = preload("res://scripts/mapping/reveal_surface.gdshader")
const OUTLINE_SHADER: Shader = preload("res://scripts/mapping/reveal_outline.gdshader")

static var _materials: Array[ShaderMaterial] = []
static var _cache: Dictionary = {}
static var _outline: ShaderMaterial = null
static var _stations := PackedVector4Array()
static var _station_count: int = 0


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


## Ground: rock color on steep slopes and contour lines when sketched.
static func terrain(color: Color, steep_color: Color) -> ShaderMaterial:
	var mat := _new_material(SURFACE_SHADER)
	mat.set_shader_parameter(&"albedo", color)
	mat.set_shader_parameter(&"albedo_steep", steep_color)
	mat.set_shader_parameter(&"steep_blend", 1.0)
	mat.set_shader_parameter(&"contour_lines", true)
	return mat


## Paths and roads: stay faintly visible in the sketched band.
static func path(color: Color) -> ShaderMaterial:
	var mat := _new_material(SURFACE_SHADER)
	mat.set_shader_parameter(&"albedo", color)
	mat.set_shader_parameter(&"sketch_tint", 0.3)
	return mat


## Each Vector4 is (x, y, z, strength). Called by the SurveyMap autoload.
static func set_stations(stations: PackedVector4Array) -> void:
	_station_count = mini(stations.size(), MAX_STATIONS)
	_stations = stations
	_stations.resize(MAX_STATIONS)
	for mat: ShaderMaterial in _materials:
		_apply_stations(mat)


static func _get_outline() -> ShaderMaterial:
	if _outline == null:
		_outline = _new_material(OUTLINE_SHADER)
	return _outline


static func _new_material(shader: Shader) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	_materials.append(mat)
	_apply_stations(mat)
	return mat


static func _apply_stations(mat: ShaderMaterial) -> void:
	if _stations.size() != MAX_STATIONS:
		_stations.resize(MAX_STATIONS)
	mat.set_shader_parameter(&"stations", _stations)
	mat.set_shader_parameter(&"station_count", _station_count)
