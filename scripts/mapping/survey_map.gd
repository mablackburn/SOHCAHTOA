extends Node
## Autoload "SurveyMap": the island's survey network — the stations that have been set up,
## the links and triangles between them, and which tools the player has. Whenever it
## changes, it sends the network to the reveal shaders and emits `changed`.

signal changed
signal heat_map_changed(on: bool)
signal height_tool_changed(on: bool)

const DEFAULTS_PATH: String = "res://config/reveal_defaults.tres"

var settings: RevealSettings
## Station positions in world space (at ground level).
var positions := PackedVector3Array()
## Permanent stations belong to the town square's surviving map and can't be removed.
var permanent: Array[bool] = []
## The town core station covers a fully mapped circle of settings.town_radius.
var town_core: Array[bool] = []
var links: Array[Vector2i] = []
## Nearest-neighbour pairs that couldn't be measured, and why.
var too_steep: Array[Vector2i] = []
var blocked: Array[Vector2i] = []
var triangles: Array[Vector3i] = []
## Whether each station links back (directly or through others) to a permanent station.
## Unconnected stations can only sketch; they can't bring back color.
var connected: Array[bool] = []
## Tool unlock: with a height tool, links work on any slope and contour lines appear.
var height_tool: bool = false
## Testing tool: show coverage as a heat map instead of the normal look.
var heat_map: bool = false
## Testing tool: tapping the ground places or removes stations instead of walking.
var tap_places_stations: bool = false
## Checks line of sight between two ground positions: (a: Vector3, b: Vector3) -> bool.
## Set by the scene that owns the physics world. Empty = always clear.
var line_of_sight: Callable = Callable()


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
func add_station(position: Vector3, is_permanent: bool = false, is_town_core: bool = false) -> bool:
	if positions.size() >= RevealMaterials.MAX_STATIONS:
		return false
	positions.append(position)
	permanent.append(is_permanent)
	town_core.append(is_town_core)
	_rebuild()
	return true


func remove_station(index: int) -> void:
	if index < 0 or index >= positions.size() or permanent[index]:
		return
	positions.remove_at(index)
	permanent.remove_at(index)
	town_core.remove_at(index)
	_rebuild()


## Removes the player's stations, keeping permanent ones.
func clear_player_stations() -> void:
	for i: int in range(positions.size() - 1, -1, -1):
		if not permanent[i]:
			positions.remove_at(i)
			permanent.remove_at(i)
			town_core.remove_at(i)
	_rebuild()


## Removes every station, permanent ones included.
func reset() -> void:
	positions.clear()
	permanent.clear()
	town_core.clear()
	_rebuild()


## Index of the nearest station within max_distance (across the ground), or -1.
func nearest_station(position: Vector3, max_distance: float) -> int:
	var nearest := SurveyMath.nearest_stations(positions, position, max_distance, 1)
	return nearest[0] if not nearest.is_empty() else -1


## What would happen if a station were placed at `point`: for each of its nearest
## stations within the chain's length, a Dictionary {index, distance, result: Measure}.
func preview_station(point: Vector3) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for i: int in SurveyMath.nearest_stations(positions, point, settings.chain_length, settings.links_per_station):
		result.append({
			"index": i,
			"distance": SurveyMath.ground_distance(point, positions[i]),
			"result": SurveyMath.measure(point, positions[i], _max_slope(), line_of_sight),
		})
	return result


func set_height_tool(on: bool) -> void:
	height_tool = on
	RenderingServer.global_shader_parameter_set(&"reveal_show_contours", on)
	height_tool_changed.emit(on)
	_rebuild()


func set_heat_map(on: bool) -> void:
	heat_map = on
	RenderingServer.global_shader_parameter_set(&"reveal_debug_view", 1 if on else 0)
	heat_map_changed.emit(on)


## Call after changing any value in `settings`, or after the world changes shape.
func settings_changed() -> void:
	settings.apply_shader_globals()
	_rebuild()


## Saves the current settings as the game's defaults. Only works when running from
## the editor (exported games can't write into the project).
func save_defaults() -> Error:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DEFAULTS_PATH.get_base_dir()))
	return ResourceSaver.save(settings, DEFAULTS_PATH)


func _max_slope() -> float:
	return INF if height_tool else settings.max_slope_without_height_tool


func _rebuild() -> void:
	var evaluated := SurveyMath.evaluate_links(
			positions, settings.chain_length, _max_slope(), settings.links_per_station, line_of_sight)
	links = evaluated.links
	too_steep = evaluated.too_steep
	blocked = evaluated.blocked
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
		if town_core[i]:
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
