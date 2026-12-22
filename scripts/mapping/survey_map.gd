extends Node
## Autoload "SurveyMap": the island's survey network — the stations that have been set up,
## the links and triangles between them, and which tools the player has. Whenever it
## changes, it sends the network to the reveal shaders and emits `changed`.

signal changed
signal heat_map_changed(on: bool)
signal height_tool_changed(on: bool)

const DEFAULTS_PATH: String = "res://config/reveal_defaults.tres"

var settings: RevealSettings
## Station positions in world space.
var positions := PackedVector3Array()
## Permanent stations (the town square's surviving map) can't be removed; each covers a
## circle of settings.town_radius.
var permanent: Array[bool] = []
var links: Array[Vector2i] = []
## Pairs close enough to link but too steep for the player's current tools.
var steep_pairs: Array[Vector2i] = []
var triangles: Array[Vector3i] = []
## Whether each station links back (directly or through others) to a permanent station.
## Unconnected stations can only sketch; they can't bring back color.
var connected: Array[bool] = []
## Tool unlock: with a height tool, links work on any slope and contour lines appear.
var height_tool: bool = false
## Testing tool: show coverage as a heat map instead of the normal look.
var heat_map: bool = false


func _ready() -> void:
	if ResourceLoader.exists(DEFAULTS_PATH):
		settings = load(DEFAULTS_PATH) as RevealSettings
	if settings == null:
		settings = RevealSettings.new()
	settings.apply_shader_globals()
	RenderingServer.global_shader_parameter_set(&"reveal_show_contours", height_tool)
	_rebuild()


func station_count() -> int:
	return positions.size()


## Returns false if the station limit is reached.
func add_station(position: Vector3, is_permanent: bool = false) -> bool:
	if positions.size() >= RevealMaterials.MAX_STATIONS:
		return false
	positions.append(position)
	permanent.append(is_permanent)
	_rebuild()
	return true


func remove_station(index: int) -> void:
	if index < 0 or index >= positions.size() or permanent[index]:
		return
	positions.remove_at(index)
	permanent.remove_at(index)
	_rebuild()


## Removes the player's stations, keeping permanent ones.
func clear_player_stations() -> void:
	for i: int in range(positions.size() - 1, -1, -1):
		if not permanent[i]:
			positions.remove_at(i)
			permanent.remove_at(i)
	_rebuild()


## Removes every station, permanent ones included.
func reset() -> void:
	positions.clear()
	permanent.clear()
	_rebuild()


## Index of the nearest station within max_distance (across the ground), or -1.
func nearest_station(position: Vector3, max_distance: float) -> int:
	var best := -1
	var best_distance := max_distance
	for i: int in positions.size():
		var d := SurveyMath.ground_distance(position, positions[i])
		if d <= best_distance:
			best = i
			best_distance = d
	return best


func set_height_tool(on: bool) -> void:
	height_tool = on
	RenderingServer.global_shader_parameter_set(&"reveal_show_contours", on)
	height_tool_changed.emit(on)
	_rebuild()


func set_heat_map(on: bool) -> void:
	heat_map = on
	RenderingServer.global_shader_parameter_set(&"reveal_debug_view", 1 if on else 0)
	heat_map_changed.emit(on)


## Call after changing any value in `settings`.
func settings_changed() -> void:
	settings.apply_shader_globals()
	_rebuild()


## Saves the current settings as the game's defaults. Only works when running from
## the editor (exported games can't write into the project).
func save_defaults() -> Error:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DEFAULTS_PATH.get_base_dir()))
	return ResourceSaver.save(settings, DEFAULTS_PATH)


func _rebuild() -> void:
	var max_slope := INF if height_tool else settings.max_slope_without_height_tool
	links = SurveyMath.find_links(positions, settings.link_range, max_slope)
	if height_tool:
		steep_pairs.clear()
	else:
		steep_pairs = SurveyMath.find_steep_pairs(positions, settings.link_range, max_slope)
	triangles = SurveyMath.find_triangles(positions.size(), links)
	connected = SurveyMath.connected_to_roots(positions.size(), links, permanent)
	_send_to_shaders()
	changed.emit()


## Packs the network for the shaders. Negative values mark parts not connected to the town.
func _send_to_shaders() -> void:
	var points := PackedVector4Array()
	for i: int in positions.size():
		var p := positions[i]
		var town_side := 1.0 if connected[i] else -1.0
		if permanent[i]:
			points.append(Vector4(p.x, p.z, settings.town_radius, town_side))
		else:
			points.append(Vector4(p.x, p.z, 0.0, maxf(settings.station_reach_scale, 0.001) * town_side))

	var link_ends := PackedVector4Array()
	var link_scales := PackedFloat32Array()
	for link: Vector2i in links:
		var a := positions[link.x]
		var b := positions[link.y]
		link_ends.append(Vector4(a.x, a.z, b.x, b.z))
		link_scales.append(maxf(settings.link_reach_scale, 0.001) * (1.0 if connected[link.x] else -1.0))

	var tri_ab := PackedVector4Array()
	var tri_extra := PackedVector4Array()
	for tri: Vector3i in triangles:
		var a := positions[tri.x]
		var b := positions[tri.y]
		var c := positions[tri.z]
		tri_ab.append(Vector4(a.x, a.z, b.x, b.z))
		tri_extra.append(Vector4(c.x, c.z, 1.0 if connected[tri.x] else -1.0, 0.0))

	RevealMaterials.set_network(points, link_ends, link_scales, tri_ab, tri_extra)
