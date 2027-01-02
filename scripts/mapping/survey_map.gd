extends Node
## Autoload "SurveyMap": the island's survey — the stations (town landmarks and the
## player's stakes), the chain measurements taken between them (as recorded in the field
## book), and which tools the player has. Works out which stakes are fixed and which
## triangles are mapped (see SurveyMath), sends that to the reveal shaders, and emits
## `changed`.

signal changed
signal heat_map_changed(on: bool)
signal height_tool_changed(on: bool)
signal staff_changed(on: bool)
signal scope_changed(on: bool)
signal debug_truth_changed(on: bool)
signal founding_drawn_changed(on: bool)
signal cartographer_mode_changed(on: bool)

const DEFAULTS_PATH: String = "res://config/reveal_defaults.tres"
## Heights of the markers, from the ground to the brass cap. Stakes and pillars match, and each has the same
## red point standing on its cap.
const FOUNDING_MARKER_HEIGHT: float = 1.2
const STAKE_HEIGHT: float = FOUNDING_MARKER_HEIGHT
## The painted band on every marker, and the clinometer on its tripod, are both this high.
## Because they match, the line of sight runs parallel to the slope between two stakes.
const MARK_HEIGHT: float = 0.95
## Where the chain's ring hooks on: over the red point, just above the cap.
const HOOK_HEIGHT: float = FOUNDING_MARKER_HEIGHT + 0.05

var settings: RevealSettings
## Station positions in world space (at ground level).
var positions := PackedVector3Array()
## Permanent stations: the corners of the town's founding triangle. Once the triangle is
## drawn on the map they're known points, and they can never be removed.
var permanent: Array[bool] = []
## Stakes the player has pulled up to carry again: no marker, can't be hooked or read,
## but their recorded measurements still count.
var pulled: Array[bool] = []
## Stations that aren't the player's: something already standing there (a survey stone, or a
## marker pole held on the far bank). Never in the bag, never pulled up.
var landmark: Array[bool] = []
## Things to measure to besides stakes, registered by the world (foot of each, on the ground).
## One becomes a station the first time it's sighted or walked up to.
var landmark_spots := PackedVector3Array()
## Which of those are Grandfather's survey stones (drawn like the founding markers).
var landmark_is_stone: Array[bool] = []
## Stones that can't be found by walking up to them, only by mapping their land.
var landmark_needs_map: Array[bool] = []
## Landmarks that have been fixed once: spot -> true. They stay known for good, whatever is
## measured or pulled up later, so the player always has them to start from again.
var established: Dictionary = {}
## Survey stones the player has come across: spot -> true. The rest can't be seen (is_landmark_shown).
var found_stones: Dictionary = {}
## Whether the founding triangle has been drawn on the player's map (Grandfather helps
## with this at the start). Until then nothing is known and nothing is revealed.
var founding_drawn: bool = true
## Play mode (DESIGN.md, "Two ways to play"). Explore (false): any shape of fixed points closed
## all the way round by measured sides fills in. Cartographer (true): for now, only fully
## measured triangles; later the player will draw and rule lines on the map themselves.
var cartographer_mode: bool = false
## Chain measurements, one per pair of stations (re-measuring replaces the old one).
## Each: {"a": int, "b": int, "reading": float, "good": bool}. a < b.
var measurements: Array[Dictionary] = []
## Staff sightings, also in the field book. Each: {"stand": int, "reference": int, "target": int,
## "turns": int, "error": float, "good": bool}: from the stand, looking at the
## reference, the target is `turns` right angles round (0 = straight on, all the sighting staff
## does; games saved while there was a groma can have others). error: how far off
## that really is (radians; never shown to the player).
var sightings: Array[Dictionary] = []

## Worked out from the above:
## Pairs with a good measurement that shows (none to a lost stake or one in doubt: _rebuild).
var good_pairs: Array[Vector2i] = []
## Pairs seen in line by a good staff sighting that shows. They bring land back and count as
## known sides like measured pairs, but nobody knows how long they are.
var sighted_pairs: Array[Vector2i] = []
## Whether each station is fixed (known for certain).
var fixed: Array[bool] = []
## Whether each station is in doubt: not fixed, and with a wrong measurement or sighting to it.
var doubtful: Array[bool] = []
## Whether each station is tied back to the town by good measurements.
var connected: Array[bool] = []
## Triangles that are fully mapped.
var triangles: Array[Vector3i] = []
## The mapped triangles as (x, z) corners, for area and point tests.
var triangle_outlines: Array[PackedVector2Array] = []
## How much of the island is mapped (full color), 0..1. Opens the sky from straight up.
var completion: float = 0.0
## Testing only: when 0 or more, used instead of the real completion (for the sky).
var completion_override: float = -1.0

## The island's extent across the ground (x, z), set by the world. Completion is the mapped
## share of this.
var island_bounds := Rect2(-200, -200, 400, 400)
## How much land there is inside them (square metres), for completion; 0 = all of it.
var island_area: float = 0.0
## What's really on the island, for the Explore mode map: each {"kind": String,
## "points": PackedVector2Array (x, z)}. Kinds: building (footprint), field (footprint),
## wall (two ends), hedge (two ends), tree (one point), round (one point; "radius" key),
## path / river (centre line). Registered by the world; not cleared by reset().
var features: Array[Dictionary] = []
## The ground's real colour at an (x, z) point, for colouring mapped land on the map:
## func(x: float, z: float) -> Color. Set by the world; empty = plain grass green.
var ground_colour_at: Callable
## The ground's real height at an (x, z) point, for the map's hachures on steep ground:
## func(x: float, z: float) -> float. Set by the world; empty = no hachures.
var ground_height_at: Callable

## Tool unlock: with a height tool (the clinometer) the player can sight a slope's angle, so
## the chain can measure across it, and contours appear.
var height_tool: bool = false
## Tool unlock: the staff, for straight lines (SightingStaff).
var staff: bool = false
## Tool unlock: the scope, for seeing further (Scope).
var scope: bool = false
## Testing tool: show coverage as a heat map instead of the normal look.
var heat_map: bool = false
## Testing tool: show every measurement as a line (green = good, red = bad).
var debug_truth: bool = false
## Testing tool: the map page treats the whole island as mapped (the world and the sky
## don't change), to check how the map draws land and objects.
var debug_map_all: bool = false
## Testing tool: the world itself shows the whole island as mapped, to judge its looks from afar.
var debug_show_all: bool = false
## Testing tool: clicking the ground places or removes stations.
var tap_places_stations: bool = false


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


## Adds a station and returns its index, or -1 if the station limit is reached.
## A player's stake needs one in the bag (stakes_in_hand() > 0).
func add_station(position: Vector3, is_permanent: bool = false) -> int:
	if positions.size() >= RevealMaterials.MAX_STATIONS:
		return -1
	if not is_permanent and stakes_in_hand() <= 0:
		return -1
	positions.append(position)
	permanent.append(is_permanent)
	pulled.append(false)
	landmark.append(false)
	_rebuild()
	return positions.size() - 1


## Called by the world as it's built.
func clear_landmarks() -> void:
	landmark_spots.clear()
	landmark_is_stone.clear()
	landmark_needs_map.clear()


func add_landmark(at: Vector3, is_stone: bool, needs_map: bool = false) -> void:
	landmark_spots.append(at)
	landmark_is_stone.append(is_stone)
	landmark_needs_map.append(needs_map)


## Standing at a landmark makes it a station, so the chain can hook to it like a stake.
func meet_landmarks(near: Vector3, distance: float) -> void:
	for spot: int in landmark_spots.size():
		if SurveyMath.ground_distance(landmark_spots[spot], near) <= distance and is_landmark_shown(spot):
			station_for_landmark(spot)


## The station a landmark already is, or -1.
func existing_landmark_station(spot: int) -> int:
	for i: int in positions.size():
		if landmark[i] and positions[i] == landmark_spots[spot]:
			return i
	return -1


## Whether a landmark can be seen at all: a stone the player has found, or whose land has been brought
## back. The old marker poles are gone, but a game that had measured one keeps it.
func is_landmark_shown(spot: int) -> bool:
	return found_stones.has(spot) if landmark_is_stone[spot] else existing_landmark_station(spot) >= 0


## Coming close to a survey stone finds it, for good. So does mapping the land it stands on.
func find_stones(near: Vector3, distance: float) -> void:
	for spot: int in landmark_spots.size():
		if landmark_is_stone[spot] and not landmark_needs_map[spot] and not found_stones.has(spot) and SurveyMath.ground_distance(landmark_spots[spot], near) <= distance:
			found_stones[spot] = true
			changed.emit()


## How far (metres) a point is from land that shows: a mapped triangle, or a good measurement tied
## to the town. 0 on it.
func distance_from_shown_land(at: Vector3) -> float:
	var point := Vector2(at.x, at.z)
	if is_mapped(point):
		return 0.0
	var links: Array[PackedVector2Array] = []
	for pair: Vector2i in shown_pairs():
		if connected[pair.x]:
			links.append(PackedVector2Array([_flat(pair.x), _flat(pair.y)]))
	return SurveyMath.distance_from_survey(point, triangle_outlines, links, 1.0)


## How well something standing in the open shows from `eye`, 0..1. On land that shows, always. In the
## white, things sink into it with distance.
func seen_through_white(at: Vector3, eye: Vector3) -> float:
	return 1.0 if distance_from_shown_land(at) <= 0.0 else fades_to(at, eye)


## The same for something known to stand in the white.
func fades_to(at: Vector3, eye: Vector3) -> float:
	var far := settings.white_see_distance
	return 1.0 - smoothstep(far * 0.85, far, SurveyMath.ground_distance(at, eye))


## The station for a landmark spot, added the first time it's asked for. -1 if there's no room.
func station_for_landmark(spot: int) -> int:
	for i: int in positions.size():
		if landmark[i] and positions[i] == landmark_spots[spot]:
			return i
	if positions.size() >= RevealMaterials.MAX_STATIONS:
		return -1
	if landmark_is_stone[spot]:
		found_stones[spot] = true
	positions.append(landmark_spots[spot])
	permanent.append(false)
	pulled.append(false)
	landmark.append(true)
	_rebuild()
	return positions.size() - 1


## Whether this is one of the player's own stakes, standing in the ground.
func is_players_stake(station: int) -> bool:
	return not permanent[station] and not pulled[station] and not landmark[station]


## The player's stakes standing in the ground right now.
func stakes_in_ground() -> int:
	var count := 0
	for i: int in positions.size():
		if is_players_stake(i):
			count += 1
	return count


## Stakes left in the bag to drive.
func stakes_in_hand() -> int:
	return maxi(settings.stake_capacity - stakes_in_ground(), 0)


## Pull one of the player's stakes back up to carry it again. What was measured from it
## stays in the field book, but it can't be hooked or measured to again. If it wasn't fixed
## yet, it's lost: its readings stop revealing anything (see _rebuild).
func pull_up_stake(station: int) -> bool:
	if station < 0 or station >= positions.size() or not is_players_stake(station):
		return false
	pulled[station] = true
	_rebuild()
	return true


## The middle of the painted band on a station's marker: what the clinometer sights, and
## where the clinometer itself stands.
func mark_position(station: int) -> Vector3:
	return positions[station] + Vector3(0, MARK_HEIGHT, 0)


func clear_features() -> void:
	features.clear()


## height: how tall it stands (metres), for its shadow on the map page.
func add_feature(kind: String, points: PackedVector2Array, radius: float = 0.0, height: float = 0.0) -> void:
	features.append({"kind": kind, "points": points, "radius": radius, "height": height})


## True if the (x, z) point is inside mapped (full color) land.
func is_mapped(point: Vector2) -> bool:
	return SurveyMath.point_in_triangles(point, triangle_outlines)


## True if a person standing here could see the way: the land is at least faded in (halfway
## through the band's soft edge or better), so paths show. Matches what the shaders draw.
func is_visible_at(point: Vector2) -> bool:
	return _are_visible(PackedVector2Array([point]))


func _are_visible(points: PackedVector2Array) -> bool:
	var outlines: Array[PackedVector2Array] = []
	for tri: Vector3i in triangles:
		outlines.append(PackedVector2Array([_flat(tri.x), _flat(tri.y), _flat(tri.z)]))
	var links: Array[PackedVector2Array] = []
	for pair: Vector2i in shown_pairs():
		if connected[pair.x]:
			links.append(PackedVector2Array([_flat(pair.x), _flat(pair.y)]))
	var none: Array[PackedVector2Array] = []
	var edge := settings.softness * 0.5
	for point: Vector2 in points:
		if not SurveyMath.point_in_triangles(point, outlines) \
				and SurveyMath.distance_from_survey(point, outlines, links, settings.link_reach_scale) > settings.faded_reach + edge \
				and SurveyMath.distance_from_survey(point, outlines, none, 1.0) > settings.full_reach + edge:
			return false
	return true


## True if every point of a route can be seen. Islanders only travel where this is so.
func is_route_visible(route: PackedVector2Array) -> bool:
	return not route.is_empty() and _are_visible(route)


## Every pair that brings land back along the line between them: measured or sighted.
func shown_pairs() -> Array[Vector2i]:
	var pairs: Array[Vector2i] = good_pairs.duplicate()
	for pair: Vector2i in sighted_pairs:
		if not pairs.has(pair):
			pairs.append(pair)
	return pairs


## A station's place across the ground (x, z).
func _flat(station: int) -> Vector2:
	return Vector2(positions[station].x, positions[station].z)


## The completion the sky should show (the testing override, if set).
func sky_completion() -> float:
	return completion_override if completion_override >= 0.0 else completion


func set_completion_override(value: float) -> void:
	completion_override = value
	changed.emit()


func set_debug_map_all(on: bool) -> void:
	debug_map_all = on
	_rebuild()


func set_debug_show_all(on: bool) -> void:
	debug_show_all = on
	_rebuild()


## Whether the chain is always tight by itself, for how the game is being played.
func chain_keeps_tight() -> bool:
	return settings.explore_keeps_tight and not cartographer_mode


func set_cartographer_mode(on: bool) -> void:
	cartographer_mode = on
	cartographer_mode_changed.emit(on)
	_rebuild()


func set_founding_drawn(on: bool) -> void:
	founding_drawn = on
	founding_drawn_changed.emit(on)
	_rebuild()


func remove_station(index: int) -> void:
	if index < 0 or index >= positions.size() or permanent[index]:
		return
	positions.remove_at(index)
	permanent.remove_at(index)
	pulled.remove_at(index)
	landmark.remove_at(index)
	var kept_sightings: Array[Dictionary] = []
	for s: Dictionary in sightings:
		if index in [s["stand"], s["reference"], s["target"]]:
			continue
		for key: String in ["stand", "reference", "target"]:
			if s[key] > index:
				s[key] -= 1
		kept_sightings.append(s)
	sightings = kept_sightings
	var kept: Array[Dictionary] = []
	for m: Dictionary in measurements:
		if m["a"] == index or m["b"] == index:
			continue
		if m["a"] > index:
			m["a"] -= 1
		if m["b"] > index:
			m["b"] -= 1
		kept.append(m)
	measurements = kept
	_rebuild()


## Removes the player's stakes and all measurements, keeping the town's landmarks.
func clear_player_stations() -> void:
	established.clear()
	measurements.clear()
	sightings.clear()
	for i: int in range(positions.size() - 1, -1, -1):
		if not permanent[i]:
			positions.remove_at(i)
			permanent.remove_at(i)
			pulled.remove_at(i)
			landmark.remove_at(i)
	_rebuild()


## Removes every station, permanent ones included.
func reset() -> void:
	established.clear()
	positions.clear()
	permanent.clear()
	pulled.clear()
	landmark.clear()
	measurements.clear()
	sightings.clear()
	_rebuild()


## Back to how a new game begins: no tools found, and nothing surveyed.
func new_game() -> void:
	reset()
	found_stones.clear()
	set_height_tool(false)
	set_staff(false)
	set_scope(false)


## For SaveGame. Only what the player did: whether a reading is good is judged again on loading.
func save_state() -> Dictionary:
	var stations: Array[Dictionary] = []
	for i: int in positions.size():
		var at := positions[i]
		stations.append({"at": at, "above_ground": above_ground(at), "permanent": permanent[i], "pulled": pulled[i],
				"spot": landmark_spots.find(at) if landmark[i] else -1})
	var readings: Array[Dictionary] = []
	for m: Dictionary in measurements:
		readings.append({"a": m["a"], "b": m["b"], "reading": m["reading"], "length": m["length"]})
	var sights: Array[Dictionary] = []
	for s: Dictionary in sightings:
		sights.append({"stand": s["stand"], "reference": s["reference"], "target": s["target"], "turns": s["turns"]})
	return {"stations": stations, "measurements": readings, "sightings": sights, "height_tool": height_tool,
			"staff": staff, "scope": scope, "established": established.keys(), "found_stones": found_stones.keys(), "founding_drawn": founding_drawn, "cartographer_mode": cartographer_mode}


## Call once the world is there and the town's own corners are in. Those, and landmarks, stay
## where the world has them; the player's stakes stand on the ground as it is now.
func load_state(state: Dictionary) -> void:
	var town := PackedVector3Array()
	for i: int in positions.size():
		if permanent[i]:
			town.append(positions[i])
	positions.clear()
	permanent.clear()
	pulled.clear()
	landmark.clear()
	for station: Dictionary in state.get("stations", []):
		var at: Vector3 = station["at"]
		var spot: int = station.get("spot", -1)
		if station["permanent"] and positions.size() < town.size():
			at = town[positions.size()]
		elif spot >= 0 and spot < landmark_spots.size():
			at = landmark_spots[spot]
		else:
			at = on_ground(at, station.get("above_ground", 0.0))
		positions.append(at)
		permanent.append(station["permanent"])
		pulled.append(station["pulled"])
		landmark.append(spot >= 0)
	for i: int in range(positions.size(), town.size()):
		positions.append(town[i])
		permanent.append(true)
		pulled.append(false)
		landmark.append(false)
	established.clear()
	for spot: int in state.get("established", []):
		established[spot] = true
	found_stones.clear()
	for spot: int in state.get("found_stones", []):
		found_stones[spot] = true
	for i: int in positions.size():  # games saved while every stone could be seen
		var spot := landmark_spots.find(positions[i]) if landmark[i] else -1
		if spot >= 0 and landmark_is_stone[spot]:
			found_stones[spot] = true
	measurements.assign(state.get("measurements", []))
	sightings.assign(state.get("sightings", []))
	for s: Dictionary in sightings:
		s["error"] = SurveyMath.sighting_error(positions[s["stand"]], positions[s["reference"]], positions[s["target"]], s["turns"])
	_judge_all()
	founding_drawn = state.get("founding_drawn", founding_drawn)
	cartographer_mode = state.get("cartographer_mode", cartographer_mode)
	staff = state.get("staff", state.get("groma", false))  # what it was before
	founding_drawn_changed.emit(founding_drawn)
	cartographer_mode_changed.emit(cartographer_mode)
	staff_changed.emit(staff)
	scope = state.get("scope", false)
	scope_changed.emit(scope)
	set_height_tool(state.get("height_tool", false))  # rebuilds


func above_ground(at: Vector3) -> float:
	return at.y - float(ground_height_at.call(at.x, at.z)) if ground_height_at.is_valid() else 0.0


## A saved place, as high above the ground as it was, even if the ground has changed since.
func on_ground(at: Vector3, above: float) -> Vector3:
	return Vector3(at.x, float(ground_height_at.call(at.x, at.z)) + above, at.z) if ground_height_at.is_valid() else at


## Index of the nearest standing station (not pulled up) within max_distance (across the
## ground), or -1.
func nearest_station(position: Vector3, max_distance: float, skip: int = -1) -> int:
	var best := -1
	var best_distance := max_distance
	for i: int in positions.size():
		if i == skip or pulled[i]:
			continue
		var d := Vector2(positions[i].x - position.x, positions[i].z - position.z).length()
		if d <= best_distance:
			best = i
			best_distance = d
	return best


## Record a chain reading between two stations. Whether it's good is decided here, from
## the true positions, and never shown to the player.
## length: the measured distance before rounding (SurveyMath.chain_length_along, through
## flat_distance if the slope was sighted); the reading (to 0.1 m) is what goes in the
## field book. Leave it out to use the reading.
func record_measurement(a: int, b: int, reading: float, length: float = -1.0) -> void:
	if a == b or a < 0 or b < 0:
		return
	if length < 0.0:
		length = reading
	var lo := mini(a, b)
	var hi := maxi(a, b)
	var good := SurveyMath.is_good_reading(length, positions[lo], positions[hi], settings.measure_tolerance_percent)
	for m: Dictionary in measurements:
		if m["a"] == lo and m["b"] == hi:
			m["reading"] = reading
			m["length"] = length
			m["good"] = good
			_rebuild()
			return
	measurements.append({"a": lo, "b": hi, "reading": reading, "length": length, "good": good})
	_rebuild()


## Record a staff sighting (see `sightings`). Like a chain reading, it's judged only against the
## true positions: however the player got there, what counts is whether it's right.
func record_sighting(stand: int, reference: int, target: int, turns: int) -> void:
	var error := SurveyMath.sighting_error(positions[stand], positions[reference], positions[target], turns)
	var sighting := {"stand": stand, "reference": reference, "target": target, "turns": turns,
			"error": error, "good": _is_good_sighting(error)}
	for i: int in sightings.size():
		if sightings[i]["stand"] == stand and sightings[i]["reference"] == reference and sightings[i]["target"] == target:
			sightings[i] = sighting
			_rebuild()
			return
	sightings.append(sighting)
	_rebuild()


func _is_good_sighting(error: float) -> bool:
	return absf(rad_to_deg(error)) <= settings.sight_tolerance_degrees


## Stations sighted well from two or more fixed stands that still aren't fixed, because the
## lines cross too thinly: station -> how many stands.
func narrow_crossings() -> Dictionary:
	var stands := {}
	for s: Dictionary in sightings:
		var target: int = s["target"]
		if s["good"] and not fixed[target] and fixed[s["stand"]] and fixed[s["reference"]]:
			if not stands.has(target):
				stands[target] = {}
			stands[target][s["stand"]] = true
	var narrow := {}
	for target: int in stands:
		if stands[target].size() >= 2:
			narrow[target] = stands[target].size()
	return narrow


func set_staff(on: bool) -> void:
	staff = on
	staff_changed.emit(on)
	changed.emit()


func set_scope(on: bool) -> void:
	scope = on
	scope_changed.emit(on)
	changed.emit()


func set_height_tool(on: bool) -> void:
	height_tool = on
	RenderingServer.global_shader_parameter_set(&"reveal_show_contours", on)
	height_tool_changed.emit(on)
	_rebuild()


func set_heat_map(on: bool) -> void:
	heat_map = on
	RenderingServer.global_shader_parameter_set(&"reveal_debug_view", 1 if on else 0)
	heat_map_changed.emit(on)


func set_debug_truth(on: bool) -> void:
	debug_truth = on
	debug_truth_changed.emit(on)
	changed.emit()


## Call after changing any value in `settings`.
func settings_changed() -> void:
	settings.apply_shader_globals()
	_judge_all()
	_rebuild()


func _judge_all() -> void:
	for m: Dictionary in measurements:
		m["good"] = SurveyMath.is_good_reading(m["length"], positions[m["a"]], positions[m["b"]], settings.measure_tolerance_percent)
	for s: Dictionary in sightings:
		s["good"] = _is_good_sighting(s["error"])


## Saves the current settings as the game's defaults. Only works when running from
## the editor (exported games can't write into the project).
func save_defaults() -> Error:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DEFAULTS_PATH.get_base_dir()))
	return ResourceSaver.save(settings, DEFAULTS_PATH)


func _rebuild() -> void:
	var count := positions.size()
	good_pairs.clear()
	var bad_pairs: Array[Vector2i] = []
	for m: Dictionary in measurements:
		var pair := Vector2i(m["a"], m["b"])
		if m["good"]:
			good_pairs.append(pair)
		else:
			bad_pairs.append(pair)
	sighted_pairs.clear()
	var good_sightings: Array[Vector4i] = []
	for s: Dictionary in sightings:
		var to_target := Vector2i(mini(s["stand"], s["target"]), maxi(s["stand"], s["target"]))
		if s["good"]:
			good_sightings.append(Vector4i(s["stand"], s["reference"], s["target"], s["turns"]))
			sighted_pairs.append(to_target)
			sighted_pairs.append(Vector2i(mini(s["stand"], s["reference"]), maxi(s["stand"], s["reference"])))
			if s["turns"] == 0:
				# The rest of the same line, from the near thing to the far one. Without it, shapes
				# that use both ends double back on themselves and may never fill.
				sighted_pairs.append(Vector2i(mini(s["reference"], s["target"]), maxi(s["reference"], s["target"])))
		else:
			bad_pairs.append(to_target)
	# The founding corners are only known once the founding triangle is on the map.
	var known: Array[bool] = []
	for i: int in count:
		known.append(permanent[i] and founding_drawn)
	# Landmarks that were fixed before stay known, but (unlike the founding corners) the sides
	# between them still have to be measured.
	var sure: Array[bool] = known.duplicate()
	for i: int in count:
		if landmark[i] and founding_drawn and established.has(landmark_spots.find(positions[i])):
			sure[i] = true
	fixed = SurveyMath.fixed_stations(positions, sure, good_pairs, settings.min_fix_angle, good_sightings)
	for i: int in count:
		if landmark[i] and fixed[i]:
			established[landmark_spots.find(positions[i])] = true
	# A stake pulled up before it was fixed is lost: nobody can say where it stood, so the
	# readings to it reveal nothing. (Dropping them can't unfix anything: only fixed
	# stations fix others.) They stay in the field book, and come back if the stake is fixed
	# later from readings already taken.
	good_pairs = SurveyMath.drop_lost_links(good_pairs, pulled, fixed)
	# A wrong reading leaves the land round its stake blank, good readings to it included, so
	# the player sees at once that something's wrong. (Can't unfix anything, as above.)
	doubtful = SurveyMath.doubtful_stations(bad_pairs, pulled, fixed)
	good_pairs = SurveyMath.drop_links_at(good_pairs, doubtful)
	sighted_pairs = SurveyMath.drop_links_at(SurveyMath.drop_lost_links(sighted_pairs, pulled, fixed), doubtful)
	connected = SurveyMath.connected_to_roots(count, shown_pairs(), sure)

	# Known sides: good measurements and sightings, plus the founding triangle's own sides.
	var known_sides: Array[Vector2i] = shown_pairs()
	for i: int in count:
		for j: int in range(i + 1, count):
			if known[i] and known[j]:
				known_sides.append(Vector2i(i, j))
	if cartographer_mode:
		triangles = SurveyMath.mapped_triangles(count, fixed, known_sides)
	else:
		triangles = SurveyMath.enclosed_triangles(positions, fixed, known_sides)
	if triangles.size() > RevealMaterials.MAX_TRIANGLES:
		triangles.resize(RevealMaterials.MAX_TRIANGLES)
	triangle_outlines.clear()
	for tri: Vector3i in triangles:
		var outline := PackedVector2Array()
		for station: int in [tri.x, tri.y, tri.z]:
			outline.append(Vector2(positions[station].x, positions[station].z))
		triangle_outlines.append(outline)
	for spot: int in landmark_spots.size():
		if landmark_is_stone[spot] and not found_stones.has(spot) and is_mapped(Vector2(landmark_spots[spot].x, landmark_spots[spot].z)):
			found_stones[spot] = true
	var land := island_area if island_area > 0.0 else island_bounds.get_area()
	completion = minf(SurveyMath.covered_area(triangle_outlines, island_bounds) / land, 1.0) if land > 0.0 else 0.0
	if debug_map_all or debug_show_all:
		var b := island_bounds
		triangle_outlines.append(PackedVector2Array([b.position, Vector2(b.end.x, b.position.y), b.end]))
		triangle_outlines.append(PackedVector2Array([b.position, b.end, Vector2(b.position.x, b.end.y)]))
	_send_to_shaders()
	changed.emit()


## Packs the survey for the shaders.
## Points: none (stakes on their own reveal nothing; the town is its founding triangle).
## Links: good measurements and sightings, faded if tied to the town (+), sketch-only if not (-).
## Triangles: mapped triangles (the founding triangle among them), full color.
func _send_to_shaders() -> void:
	var points := PackedVector4Array()

	# The sides of mapped triangles add nothing the triangle doesn't already show (as long as a
	# link reaches no further than a triangle does), so they're left out to keep the shaders quick.
	var covered := {}
	if settings.link_reach_scale <= 1.0:
		for tri: Vector3i in triangles:
			for side: Vector2i in [Vector2i(tri.x, tri.y), Vector2i(tri.y, tri.z), Vector2i(tri.x, tri.z)]:
				covered[side] = true
	var link_ends := PackedVector4Array()
	var link_scales := PackedFloat32Array()
	for pair: Vector2i in shown_pairs():
		if covered.has(pair):
			continue
		if link_ends.size() >= RevealMaterials.MAX_LINKS:
			break
		var a := positions[pair.x]
		var b := positions[pair.y]
		link_ends.append(Vector4(a.x, a.z, b.x, b.z))
		link_scales.append(maxf(settings.link_reach_scale, 0.001) * (1.0 if connected[pair.x] else -1.0))

	var tri_ab := PackedVector4Array()
	var tri_extra := PackedVector4Array()
	for tri: Vector3i in triangles:
		var a := positions[tri.x]
		var b := positions[tri.y]
		var c := positions[tri.z]
		tri_ab.append(Vector4(a.x, a.z, b.x, b.z))
		tri_extra.append(Vector4(c.x, c.z, 1.0, 0.0))

	if debug_show_all:
		var b := island_bounds
		tri_ab = PackedVector4Array([Vector4(b.position.x, b.position.y, b.end.x, b.position.y), Vector4(b.position.x, b.position.y, b.end.x, b.end.y)])
		tri_extra = PackedVector4Array([Vector4(b.end.x, b.end.y, 1.0, 0.0), Vector4(b.position.x, b.end.y, 1.0, 0.0)])

	RevealMaterials.set_network(points, link_ends, link_scales, tri_ab, tri_extra)
