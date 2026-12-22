class_name SurveyMath
extends RefCounted
## Pure functions for the survey network and mapping coverage.
## No nodes and no scene access, so everything here can be tested on its own.
##
## How coverage works (see DESIGN.md, "Levels of finished"):
## - Each station tries to link to its nearest two stations within the measuring tool's
##   length. A link fails if something blocks the line of sight, or if the ground is too
##   steep for the player's tools. A failed link is not replaced by a farther station.
## - Any three stations all linked to each other form a triangle. Inside a triangle the
##   land is fully mapped.
## - Outside triangles, coverage fades over a short distance from triangle edges, single
##   links and lone stations. That distance ("effective distance") picks the band.
## - Only parts of the network connected to the town square can go past Sketched.
## The reveal shader (reveal_common.gdshaderinc) does the same sums per pixel.

enum Band { FULL, FADED, SKETCHED, BLANK }


## Distance across the ground, ignoring height.
static func ground_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Rise over run between two points (0 = flat, 1 = 45°).
static func slope_between(a: Vector3, b: Vector3) -> float:
	var run := ground_distance(a, b)
	if run < 0.001:
		return 0.0
	return absf(a.y - b.y) / run


## Which pairs of stations measured successfully, and which tried and failed (and why).
## Each pair is Vector2i(lower index, higher index).
class LinkResult:
	var links: Array[Vector2i] = []
	var too_steep: Array[Vector2i] = []
	var blocked: Array[Vector2i] = []


## How one attempted measurement went.
enum Measure { OK, TOO_STEEP, BLOCKED }


## Indices of up to `count` stations nearest to `point` (across the ground) within
## max_distance, nearest first. `skip` is excluded (use -1 to exclude nothing).
static func nearest_stations(positions: PackedVector3Array, point: Vector3, max_distance: float, count: int, skip: int = -1) -> PackedInt32Array:
	var candidates: Array[Vector2] = []  # (distance, index)
	for i: int in positions.size():
		if i == skip:
			continue
		var d := ground_distance(point, positions[i])
		if d <= max_distance:
			candidates.append(Vector2(d, i))
	candidates.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var result := PackedInt32Array()
	for k: int in mini(count, candidates.size()):
		result.append(int(candidates[k].y))
	return result


## Whether a measurement between a and b works with the current tools.
## can_see(a, b) -> bool checks line of sight; an empty Callable means always clear.
static func measure(a: Vector3, b: Vector3, max_slope: float, can_see: Callable = Callable()) -> Measure:
	if slope_between(a, b) > max_slope:
		return Measure.TOO_STEEP
	if can_see.is_valid() and not can_see.call(a, b):
		return Measure.BLOCKED
	return Measure.OK


## Each station tries its `neighbours` nearest stations within max_length.
static func evaluate_links(positions: PackedVector3Array, max_length: float, max_slope: float,
		neighbours: int = 2, can_see: Callable = Callable()) -> LinkResult:
	var tried := {}
	var result := LinkResult.new()
	for i: int in positions.size():
		for j: int in nearest_stations(positions, positions[i], max_length, neighbours, i):
			var pair := Vector2i(mini(i, j), maxi(i, j))
			if tried.has(pair):
				continue
			tried[pair] = true
			match measure(positions[pair.x], positions[pair.y], max_slope, can_see):
				Measure.OK:
					result.links.append(pair)
				Measure.TOO_STEEP:
					result.too_steep.append(pair)
				Measure.BLOCKED:
					result.blocked.append(pair)
	result.links.sort()
	result.too_steep.sort()
	result.blocked.sort()
	return result


## Every set of three stations that are all linked to each other.
static func find_triangles(station_count: int, links: Array[Vector2i]) -> Array[Vector3i]:
	var linked := {}
	for link: Vector2i in links:
		linked[link] = true
	var result: Array[Vector3i] = []
	for link: Vector2i in links:
		# link.x < link.y; look for a third station above link.y so each triangle is found once.
		for k: int in range(link.y + 1, station_count):
			if linked.has(Vector2i(link.x, k)) and linked.has(Vector2i(link.y, k)):
				result.append(Vector3i(link.x, link.y, k))
	return result


## Which stations can reach a root station (the town square) by following links.
## Only connected stations can bring color back; the rest can only sketch.
static func connected_to_roots(station_count: int, links: Array[Vector2i], is_root: Array[bool]) -> Array[bool]:
	var neighbours: Array[PackedInt32Array] = []
	neighbours.resize(station_count)
	for i: int in station_count:
		neighbours[i] = PackedInt32Array()
	for link: Vector2i in links:
		neighbours[link.x].append(link.y)
		neighbours[link.y].append(link.x)
	var connected: Array[bool] = []
	connected.resize(station_count)
	connected.fill(false)
	var queue: Array[int] = []
	for i: int in station_count:
		if is_root[i]:
			connected[i] = true
			queue.append(i)
	while not queue.is_empty():
		var current: int = queue.pop_back()
		for next: int in neighbours[current]:
			if not connected[next]:
				connected[next] = true
				queue.append(next)
	return connected


## Distance from p to the segment a-b (2D).
static func distance_to_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))


## Signed distance from p to triangle abc (2D): negative inside, positive outside.
static func signed_distance_to_triangle(p: Vector2, a: Vector2, b: Vector2, c: Vector2) -> float:
	var d := minf(distance_to_segment(p, a, b), minf(distance_to_segment(p, b, c), distance_to_segment(p, c, a)))
	return -d if Geometry2D.point_is_inside_triangle(p, a, b, c) else d


## Which band an effective distance falls in (ignoring the soft blend between bands).
static func band_at(eff_distance: float, full_reach: float, faded_reach: float, sketch_reach: float) -> Band:
	if eff_distance <= full_reach:
		return Band.FULL
	if eff_distance <= faded_reach:
		return Band.FADED
	if eff_distance <= sketch_reach:
		return Band.SKETCHED
	return Band.BLANK
