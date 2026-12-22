class_name SurveyMath
extends RefCounted
## Pure functions for the survey network and mapping coverage.
## No nodes and no scene access, so everything here can be tested on its own.
##
## How coverage works (see DESIGN.md, "Levels of finished"):
## - Stations within range of each other are linked, unless the ground between them is too
##   steep for the player's tools.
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


## Pairs of stations within link_range whose slope is at most max_slope.
## Each link is Vector2i(lower index, higher index).
static func find_links(positions: PackedVector3Array, link_range: float, max_slope: float = INF) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for i: int in positions.size():
		for j: int in range(i + 1, positions.size()):
			if ground_distance(positions[i], positions[j]) <= link_range and slope_between(positions[i], positions[j]) <= max_slope:
				result.append(Vector2i(i, j))
	return result


## Pairs within link_range that can't be linked because the slope is too steep.
static func find_steep_pairs(positions: PackedVector3Array, link_range: float, max_slope: float) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for i: int in positions.size():
		for j: int in range(i + 1, positions.size()):
			if ground_distance(positions[i], positions[j]) <= link_range and slope_between(positions[i], positions[j]) > max_slope:
				result.append(Vector2i(i, j))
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
