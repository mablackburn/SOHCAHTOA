class_name SurveyMath
extends RefCounted
## Pure functions for the survey network and mapping confidence.
## No nodes and no scene access, so everything here can be tested on its own.
##
## How confidence works (see DESIGN.md, "Levels of finished"):
## - Each survey station has a strength. More links to other stations = stronger.
## - A point's "effective distance" is its ground distance to a station divided by
##   that station's strength, using whichever station gives the smallest result.
## - The effective distance picks the band: Full, Faded, Sketched or Blank.
## The reveal shader (reveal_common.gdshaderinc) does the same sum per pixel.

enum Band { FULL, FADED, SKETCHED, BLANK }


## Distance across the ground, ignoring height.
static func ground_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Every pair of stations within link_range of each other (across the ground) is linked.
## Each link is Vector2i(lower index, higher index).
static func find_links(positions: PackedVector3Array, link_range: float) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for i: int in positions.size():
		for j: int in range(i + 1, positions.size()):
			if ground_distance(positions[i], positions[j]) <= link_range:
				result.append(Vector2i(i, j))
	return result


## How many links each station has.
static func link_counts(station_count: int, links: Array[Vector2i]) -> PackedInt32Array:
	var counts := PackedInt32Array()
	counts.resize(station_count)
	counts.fill(0)
	for link: Vector2i in links:
		counts[link.x] += 1
		counts[link.y] += 1
	return counts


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


## A station's strength: a base amount plus a bonus per link, capped at max_strength.
static func station_strength(link_count: int, base: float, per_link: float, max_strength: float) -> float:
	return minf(base + per_link * link_count, max_strength)


## Ground distance to the "closest-feeling" station, scaled down by station strength.
## Returns INF when there are no stations.
static func effective_distance(point: Vector3, positions: PackedVector3Array, strengths: PackedFloat32Array) -> float:
	var best := INF
	for i: int in positions.size():
		best = minf(best, ground_distance(point, positions[i]) / maxf(strengths[i], 0.001))
	return best


## Which band an effective distance falls in (ignoring the soft blend between bands).
static func band_at(eff_distance: float, full_reach: float, faded_reach: float, sketch_reach: float) -> Band:
	if eff_distance <= full_reach:
		return Band.FULL
	if eff_distance <= faded_reach:
		return Band.FADED
	if eff_distance <= sketch_reach:
		return Band.SKETCHED
	return Band.BLANK
