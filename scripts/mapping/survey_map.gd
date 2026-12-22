extends Node
## Autoload "SurveyMap": the island's survey network — the stations that have been set up
## and the links between them. Whenever it changes, it sends station data to the reveal
## shaders and emits `changed`.

signal changed
signal heat_map_changed(on: bool)

const DEFAULTS_PATH: String = "res://config/reveal_defaults.tres"

var settings: RevealSettings
## Station positions in world space.
var positions := PackedVector3Array()
## Permanent stations (the town square's surviving map) can't be removed and use
## settings.town_strength.
var permanent: Array[bool] = []
var links: Array[Vector2i] = []
var strengths := PackedFloat32Array()
## Whether each station links back (directly or through others) to a permanent station.
## Unconnected stations can only sketch; they can't bring back color.
var connected: Array[bool] = []
## Testing tool: show mapping confidence as a heat map instead of the normal look.
var heat_map: bool = false


func _ready() -> void:
	if ResourceLoader.exists(DEFAULTS_PATH):
		settings = load(DEFAULTS_PATH) as RevealSettings
	if settings == null:
		settings = RevealSettings.new()
	settings.apply_shader_globals()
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
	links = SurveyMath.find_links(positions, settings.link_range)
	var counts := SurveyMath.link_counts(positions.size(), links)
	connected = SurveyMath.connected_to_roots(positions.size(), links, permanent)
	strengths.resize(positions.size())
	var packed := PackedVector4Array()
	for i: int in positions.size():
		if permanent[i]:
			strengths[i] = settings.town_strength
		else:
			strengths[i] = SurveyMath.station_strength(
					counts[i], settings.base_strength, settings.strength_per_link, settings.max_strength)
		var p := positions[i]
		# The shaders read a negative strength as "not connected: sketch only".
		var shader_strength := maxf(strengths[i], 0.001) * (1.0 if connected[i] else -1.0)
		packed.append(Vector4(p.x, p.y, p.z, shader_strength))
	RevealMaterials.set_stations(packed)
	changed.emit()
