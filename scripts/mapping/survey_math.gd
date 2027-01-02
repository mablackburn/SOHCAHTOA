class_name SurveyMath
extends RefCounted
## Pure functions for surveying and mapping coverage.
## No nodes and no scene access, so everything here can be tested on its own.
##
## The rules follow real chain surveying (DESIGN.md, "Surveying with the measuring chain"):
## - A measurement is what the chain reads: its length along the path it actually lies on.
##   Bent round an obstacle, sagging (not pulled tight) or laid along a slope, it reads
##   long. A measurement is good only if the reading matches the true horizontal distance
##   within a small tolerance. The game never says so; bad readings just reveal nothing.
## - Known points: the town's surviving landmarks. A stake becomes fixed once good
##   measurements reach it from two fixed points at a decent angle (thin triangles pin a
##   point down badly, so surveyors avoid them).
## - Full color: inside triangles whose corners are all fixed and whose sides are all
##   known (good measurements, or two landmarks of the surviving map).
## - Faded: along good measurements connected back to the town. Sketched: further out,
##   and along good measurements not connected to the town.
## The reveal shader (reveal_common.gdshaderinc) does the coverage sums per pixel.

enum Band { FULL, FADED, SKETCHED, BLANK }
## What spoiled a reading (see reading_fault). AIM: the clinometer wasn't on the far mark.
## HUMP: the ground between the stakes bulges, so no single angle describes it.
## BLOCKED: something stood between the clinometer and the mark. (Saved games keep these as numbers, so
## new ones go at the end.)
enum ReadingFault { NONE, SLACK, BENT, SLOPE, AIM, HUMP, BLOCKED }
## What went wrong with the staff. MISSED: there weren't two things near the thread. OFF_LINE: there
## were, but not in one line. NARROW: the sightings are good, but the lines to that point cross too
## thinly to pin it down (this can come out only later, when a chain reading fixes one of the
## stands). TOO_FAR: there'd be two on the thread if the eye reached further.
## DARK: there would be by day. Saved games count them
## by number.
enum SightFault { NONE = 0, MISSED = 2, OFF_LINE = 3, NARROW = 4, TOO_FAR = 5, DARK = 6 }


## How far off a stake can be made out (metres). `darkness` 0 by day to 1 at night; `by_light` 0..1, how much of
## a lamp's or torch's light there is to see it by. Light never makes it further than by day.
static func seeing_range(darkness: float, by_light: float, day: float, lit: float, unlit: float) -> float:
	return lerpf(day, minf(lerpf(minf(unlit, lit), lit, by_light), day), darkness)


## Where the eye would have to be to make something out as well without a scope that brings it `power` times
## closer: that much nearer to it.
static func brought_closer(at: Vector3, eye: Vector3, power: float) -> Vector3:
	return at + (eye - at) / maxf(power, 1.0)


## The field of view (degrees, top to bottom) that makes things look `times` as big as in one of `fov`.
static func magnified_fov(fov: float, times: float) -> float:
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(fov) * 0.5) / maxf(times, 1.0)))


## In place of a sighted angle, when the clinometer wasn't used.
const NOT_SIGHTED: float = NAN


## Distance across the ground, ignoring height.
static func ground_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Rise over run between two points (0 = flat, 1 = 45°).
static func slope_between(a: Vector3, b: Vector3) -> float:
	var run := ground_distance(a, b)
	if run < 0.001:
		return 0.0
	return absf(a.y - b.y) / run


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


## What the chain reads, in metres (to the nearest 0.1 m, like reading its links).
## path: the points the chain lies along, end to end (bends included).
## pulled_tight: false adds the sag of a slack chain (sag_error metres).
static func chain_reading(path: PackedVector3Array, pulled_tight: bool, sag_error: float) -> float:
	return snappedf(chain_length_along(path, pulled_tight, sag_error), 0.1)


## The chain's real length along its path, before it's read off to the nearest 0.1 m.
## Whether a measurement is good is judged on this, so rounding never decides it.
static func chain_length_along(path: PackedVector3Array, pulled_tight: bool, sag_error: float) -> float:
	var length := 0.0
	for i: int in range(1, path.size()):
		length += path[i - 1].distance_to(path[i])
	if not pulled_tight:
		length += sag_error
	return length


## The angle (radians, up is positive) from one point to another, as a clinometer at
## `from` reads it when it's sighted on `to`.
static func elevation_angle(from: Vector3, to: Vector3) -> float:
	return atan2(to.y - from.y, ground_distance(from, to))


## The distance across the map, from a chain laid up a slope and the slope's angle:
## chain length x cos(angle). Without a sighting it's just the chain's length.
static func flat_distance(chain_length: float, sight_angle: float) -> float:
	return chain_length if is_nan(sight_angle) else chain_length * cos(sight_angle)


## Lay a tight chain over the ground: points along each straight stretch, lifted to at
## least `clearance` above the ground (ground: (x, z) -> height). So a hump or dip
## between the two ends adds length, as it does to a real chain.
static func drape_over_ground(path: PackedVector3Array, ground: Callable, clearance: float, step: float = 0.5) -> PackedVector3Array:
	if path.size() < 2 or not ground.is_valid():
		return path
	var result := PackedVector3Array([path[0]])
	for s: int in range(1, path.size()):
		var a := path[s - 1]
		var b := path[s]
		var steps := maxi(1, ceili(a.distance_to(b) / step))
		for k: int in range(1, steps + 1):
			var p := a.lerp(b, float(k) / steps)
			if k < steps:  # the ends stay where they are
				p.y = maxf(p.y, float(ground.call(p.x, p.z)) + clearance)
			result.append(p)
	return result


## How much a slack chain over-reads: grows with the length paid out.
static func sag_error(length: float) -> float:
	return 0.25 + 0.03 * length


## Whether a chain length is a good measurement of the distance between two ground
## points: no more than `tolerance_percent` of the distance off. Like real survey
## accuracy (e.g. "1 in 200"), it's a proportion, so short chains on a hill fail as
## surely as long ones. The steepest ground that still passes: max_chain_slope().
static func is_good_reading(length: float, a: Vector3, b: Vector3, tolerance_percent: float) -> bool:
	var d := ground_distance(a, b)
	return absf(length - d) <= d * tolerance_percent * 0.01 + 0.001


## Why a reading isn't a good measurement, for Grandfather to explain. Takes the same
## chain as chain_length_along, the clinometer's angle (or NOT_SIGHTED), and the two ground
## points it was measured between.
## - SLACK: pulling the chain tight would have been enough.
## - BENT: seen from above, the chain goes the long way round.
## - SLOPE: the ground climbs too much for a chain alone, and the clinometer wasn't used.
## - AIM: it was used, and the right angle would have given a good measurement.
## - HUMP: even the right angle wouldn't have; the ground bulges between the two points.
static func reading_fault(path: PackedVector3Array, pulled_tight: bool, sag_error: float, sight_angle: float, a: Vector3, b: Vector3, tolerance_percent: float) -> ReadingFault:
	if is_good_reading(flat_distance(chain_length_along(path, pulled_tight, sag_error), sight_angle), a, b, tolerance_percent):
		return ReadingFault.NONE
	var tight_length := chain_length_along(path, true, 0.0)
	if is_good_reading(flat_distance(tight_length, sight_angle), a, b, tolerance_percent):
		return ReadingFault.SLACK
	var seen_from_above := 0.0
	for i: int in range(1, path.size()):
		seen_from_above += ground_distance(path[i - 1], path[i])
	if not is_good_reading(seen_from_above, a, b, tolerance_percent):
		return ReadingFault.BENT
	if is_nan(sight_angle):
		return ReadingFault.HUMP if is_good_reading(a.distance_to(b), a, b, tolerance_percent) else ReadingFault.SLOPE
	if is_good_reading(flat_distance(tight_length, elevation_angle(a, b)), a, b, tolerance_percent):
		return ReadingFault.AIM
	return ReadingFault.HUMP


## What to blame when the mark couldn't be seen, so the angle was only a guess and doesn't count.
## as_sighted: the fault if the angle had counted; chain_alone: the fault without it, which is what was written down.
static func blocked_sight_fault(as_sighted: ReadingFault, chain_alone: ReadingFault, by_ground: bool) -> ReadingFault:
	if chain_alone == ReadingFault.NONE:
		return ReadingFault.NONE  # level enough that the chain didn't need the angle
	if as_sighted == ReadingFault.NONE or as_sighted == ReadingFault.AIM:
		return ReadingFault.HUMP if by_ground else ReadingFault.BLOCKED
	return as_sighted


## The steepest even slope (rise over run) a chain laid on the ground can still measure
## within tolerance_percent: along the slope it reads sqrt(1 + s²) times the distance.
static func max_chain_slope(tolerance_percent: float) -> float:
	var r := 1.0 + tolerance_percent * 0.01
	return sqrt(r * r - 1.0)


## The way from one point to another across the ground (x, z), as an angle in radians.
static func ground_bearing(from: Vector3, to: Vector3) -> float:
	return Vector2(to.x - from.x, to.z - from.z).angle()


## How far off a staff sighting is, in radians. Standing at `stand` with the cross lined up on
## `reference`, it says `target` is `quarter_turns` right angles round from there (0 = straight
## on, 2 = straight behind). 0 means exactly true.
static func sighting_error(stand: Vector3, reference: Vector3, target: Vector3, quarter_turns: int) -> float:
	return wrapf(ground_bearing(stand, target) - ground_bearing(stand, reference) - quarter_turns * PI * 0.5, -PI, PI)


## Which stations are fixed: known ones, plus any that two facts about fixed stations pin down.
## Every fact is a line on the map that the station must be somewhere along:
## - a good chain reading: a circle round the other station;
## - a good staff sighting (stand, reference, target, quarter turns): a straight line, or, for
##   a stand with its two sighted points at a right angle, the circle through both of them.
## Where two of those cross at min_angle or more, there the station is. It doesn't matter which
## tools they came from. Repeats, so newly fixed stations can fix others.
static func fixed_stations(positions: PackedVector3Array, known: Array[bool], good: Array[Vector2i], min_angle_degrees: float, sightings: Array[Vector4i] = []) -> Array[bool]:
	var count := positions.size()
	var fixed: Array[bool] = known.duplicate()
	var neighbours: Array[PackedInt32Array] = []
	neighbours.resize(count)
	for i: int in count:
		neighbours[i] = PackedInt32Array()
	for pair: Vector2i in good:
		neighbours[pair.x].append(pair.y)
		neighbours[pair.y].append(pair.x)
	var min_crossing := sin(deg_to_rad(min_angle_degrees)) - 0.000001
	var changed := true
	while changed:
		changed = false
		for i: int in count:
			if fixed[i]:
				continue
			var p := Vector2(positions[i].x, positions[i].z)
			# For each fact, the direction square to its line where it passes through the station.
			var across: Array[Vector2] = []
			for j: int in neighbours[i]:
				if fixed[j]:
					across.append((Vector2(positions[j].x, positions[j].z) - p).normalized())
			for s: Vector4i in sightings:
				var square := _across_sighting(positions, fixed, s, i)
				if square != Vector2.ZERO:
					across.append(square)
			for a: int in across.size():
				for b: int in range(a + 1, across.size()):
					if absf(across[a].cross(across[b])) >= min_crossing:
						fixed[i] = true
			if fixed[i]:
				changed = true
	return fixed


## The direction square to the line a sighting puts station `i` on, or zero if it says nothing
## about it yet (another of its stations isn't fixed).
static func _across_sighting(positions: PackedVector3Array, fixed: Array[bool], sighting: Vector4i, i: int) -> Vector2:
	var others: Array[int] = []
	for station: int in [sighting.x, sighting.y, sighting.z]:
		if station != i:
			if not fixed[station]:
				return Vector2.ZERO
			others.append(station)
	if others.size() != 2:
		return Vector2.ZERO
	var a := Vector2(positions[others[0]].x, positions[others[0]].z)
	var b := Vector2(positions[others[1]].x, positions[others[1]].z)
	var p := Vector2(positions[i].x, positions[i].z)
	if i == sighting.x:
		# The stand: in line with both, or at the corner of a right angle between them.
		return (b - a).normalized().orthogonal() if sighting.w % 2 == 0 else (p - (a + b) * 0.5).normalized()
	var stand := Vector2(positions[sighting.x].x, positions[sighting.x].z)
	return (p - stand).normalized().orthogonal()


## Whether the good reading a-b closes a triangle that hangs from a single fixed corner: all
## three sides are right, but it could still swing round that corner, so it can't go on the
## map until one of its other corners is measured from a second fixed station.
static func closes_hanging_triangle(a: int, b: int, good: Array[Vector2i], fixed: Array[bool]) -> bool:
	if not good.has(Vector2i(mini(a, b), maxi(a, b))):
		return false
	for c: int in fixed.size():
		if c == a or c == b or int(fixed[a]) + int(fixed[b]) + int(fixed[c]) != 1:
			continue
		if good.has(Vector2i(mini(a, c), maxi(a, c))) and good.has(Vector2i(mini(b, c), maxi(b, c))):
			return true
	return false


## Every set of three stations joined pairwise by `edges` (pairs with x < y).
static func find_triangles(station_count: int, edges: Array[Vector2i]) -> Array[Vector3i]:
	var linked := {}
	for edge: Vector2i in edges:
		linked[edge] = true
	var result: Array[Vector3i] = []
	for edge: Vector2i in linked.keys():
		# edge.x < edge.y; look for a third station above edge.y so each triangle is found once.
		for k: int in range(edge.y + 1, station_count):
			if linked.has(Vector2i(edge.x, k)) and linked.has(Vector2i(edge.y, k)):
				result.append(Vector3i(edge.x, edge.y, k))
	result.sort()
	return result


## Triangles that bring back full color: all corners fixed, all three sides known
## (pairs with x < y). Cartographer mode, for now.
static func mapped_triangles(station_count: int, fixed: Array[bool], known_sides: Array[Vector2i]) -> Array[Vector3i]:
	var result: Array[Vector3i] = []
	for tri: Vector3i in find_triangles(station_count, known_sides):
		if fixed[tri.x] and fixed[tri.y] and fixed[tri.z]:
			result.append(tri)
	return result


## Explore mode: every shape closed all the way round by known sides between fixed points,
## with up to `max_sides` corners, cut into triangles for drawing. A four-sided patch whose
## diagonals are blocked by a house still fills; two sides meeting at a corner (an open
## shape) never do. Only "chordless" rings are used: a ring with a known side across it is
## already covered by the smaller rings that side makes. Rings whose sides cross are skipped.
static func enclosed_triangles(positions: PackedVector3Array, fixed: Array[bool], known_sides: Array[Vector2i], max_sides: int = 8) -> Array[Vector3i]:
	var count := positions.size()
	var neighbours: Array[PackedInt32Array] = []
	neighbours.resize(count)
	var linked := {}
	for side: Vector2i in known_sides:
		if side.x != side.y and fixed[side.x] and fixed[side.y]:
			neighbours[side.x].append(side.y)
			neighbours[side.y].append(side.x)
			linked[Vector2i(mini(side.x, side.y), maxi(side.x, side.y))] = true
	var rings: Array[PackedInt32Array] = []
	for start: int in count:
		if neighbours[start].size() >= 2:
			_grow_rings(PackedInt32Array([start]), neighbours, linked, max_sides, _steps_from(start, neighbours, max_sides / 2), rings)

	# Smallest shapes first, so a bigger ring round land that's already filled adds nothing.
	rings.sort_custom(func(a: PackedInt32Array, b: PackedInt32Array) -> bool: return a.size() < b.size())
	var found := {}
	var filled: Array[PackedVector2Array] = []
	for ring: PackedInt32Array in rings:
		var outline := PackedVector2Array()
		for station: int in ring:
			outline.append(Vector2(positions[station].x, positions[station].z))
		if not _is_simple_polygon(outline):
			continue
		var cut := Geometry2D.triangulate_polygon(outline)
		for t: int in range(0, cut.size(), 3):
			var tri := [ring[cut[t]], ring[cut[t + 1]], ring[cut[t + 2]]]
			tri.sort()
			var key := Vector3i(tri[0], tri[1], tri[2])
			var corners := PackedVector2Array([outline[cut[t]], outline[cut[t + 1]], outline[cut[t + 2]]])
			if found.has(key) or (ring.size() > 3 and _is_covered(corners, filled)):
				continue
			found[key] = true
			filled.append(corners)
	var result: Array[Vector3i] = []
	result.assign(found.keys())
	result.sort()
	return result


## Whether `shape` lies wholly under the triangles already there (to within a few cm²).
static func _is_covered(shape: PackedVector2Array, triangles: Array[PackedVector2Array]) -> bool:
	var left: Array[PackedVector2Array] = [shape]
	var box := Rect2(shape[0], Vector2.ZERO).expand(shape[1]).expand(shape[2])
	for tri: PackedVector2Array in triangles:
		if not box.intersects(Rect2(tri[0], Vector2.ZERO).expand(tri[1]).expand(tri[2])):
			continue
		var still: Array[PackedVector2Array] = []
		for piece: PackedVector2Array in left:
			for part: PackedVector2Array in Geometry2D.clip_polygons(piece, tri):
				if _outline_area(part) > 0.0005:
					still.append(part)
		left = still
		if left.is_empty():
			return true
	return false


static func _outline_area(outline: PackedVector2Array) -> float:
	var twice := 0.0
	for i: int in outline.size():
		twice += outline[i].cross(outline[(i + 1) % outline.size()])
	return absf(twice) * 0.5


## Area (square metres) covered by the union of `triangles` (each three (x, z) corners),
## counted on a grid of `cell`-metre squares inside `bounds`. Overlaps count once.
static func covered_area(triangles: Array[PackedVector2Array], bounds: Rect2, cell: float = 1.0) -> float:
	var marked := {}
	for tri: PackedVector2Array in triangles:
		var box := Rect2(tri[0], Vector2.ZERO).expand(tri[1]).expand(tri[2]).intersection(bounds)
		if box.size.x <= 0.0 or box.size.y <= 0.0:
			continue
		for xi: int in range(floori(box.position.x / cell), ceili(box.end.x / cell)):
			for zi: int in range(floori(box.position.y / cell), ceili(box.end.y / cell)):
				var key := Vector2i(xi, zi)
				if marked.has(key):
					continue
				var centre := Vector2((xi + 0.5) * cell, (zi + 0.5) * cell)
				if Geometry2D.point_is_inside_triangle(centre, tri[0], tri[1], tri[2]):
					marked[key] = true
	return marked.size() * cell * cell


## True if the (x, z) point lies inside any of `triangles` (each three (x, z) corners).
static func point_in_triangles(point: Vector2, triangles: Array[PackedVector2Array]) -> bool:
	for tri: PackedVector2Array in triangles:
		if Geometry2D.point_is_inside_triangle(point, tri[0], tri[1], tri[2]):
			return true
	return false


## The ground's colour from its surface normal's upward part, the way the terrain shader
## picks it (reveal_surface.gdshader): rock on steep slopes, grass elsewhere.
static func ground_colour(normal_up: float, grass: Color, rock: Color) -> Color:
	var steep := 1.0 - smoothstep(0.75, 0.9, normal_up)
	return grass.lerp(rock, steep)


## How far down from straight up the sky shows, as an elevation angle in radians:
## nothing at 0% (90°, straight up only), everything above the horizon at 100% (0°).
## At 50% the sky shows from straight up down to 45°.
static func sky_reveal_elevation(completion: float) -> float:
	return deg_to_rad(90.0) * (1.0 - clampf(completion, 0.0, 1.0))


## How many sides away each station is from `start`, up to `limit`, using only later stations.
static func _steps_from(start: int, neighbours: Array[PackedInt32Array], limit: int) -> Dictionary:
	var steps := {start: 0}
	var edge: Array[int] = [start]
	for step: int in range(1, limit + 1):
		var further: Array[int] = []
		for station: int in edge:
			for next: int in neighbours[station]:
				if next > start and not steps.has(next):
					steps[next] = step
					further.append(next)
		edge = further
	return steps


## Depth-first search for chordless rings that start at `path[0]`, the lowest station in
## the ring (so each ring is found once per direction; the direction check keeps one).
## steps_home (_steps_from the start) drops paths too long to get back in time. Without it, a
## big patch of ground takes seconds.
static func _grow_rings(path: PackedInt32Array, neighbours: Array[PackedInt32Array], linked: Dictionary, max_sides: int, steps_home: Dictionary, rings: Array[PackedInt32Array]) -> void:
	var start := path[0]
	var last := path[path.size() - 1]
	for next: int in neighbours[last]:
		if next <= start or path.has(next):
			continue
		if not steps_home.has(next) or path.size() + int(steps_home[next]) > max_sides:
			continue
		# A known side from `next` back to the middle of the path would cut the ring in two.
		var cuts := false
		for i: int in range(1, path.size() - 1):
			if linked.has(Vector2i(mini(next, path[i]), maxi(next, path[i]))):
				cuts = true
				break
		if cuts:
			continue
		var longer := path.duplicate()
		longer.append(next)
		var closes := longer.size() >= 3 and linked.has(Vector2i(start, next))
		if closes:
			if longer[1] < next:
				rings.append(longer)
		elif longer.size() < max_sides:
			_grow_rings(longer, neighbours, linked, max_sides, steps_home, rings)


## True if no two non-neighbouring sides of the outline cross.
static func _is_simple_polygon(outline: PackedVector2Array) -> bool:
	var n := outline.size()
	for i: int in n:
		for j: int in range(i + 2, n):
			if i == 0 and j == n - 1:
				continue
			var hit: Variant = Geometry2D.segment_intersects_segment(outline[i], outline[(i + 1) % n], outline[j], outline[(j + 1) % n])
			if hit != null:
				return false
	return true


## Links without any lost end. A stake is lost when it was pulled up before it was fixed:
## its place was never pinned down, so readings to it can't put anything on the map.
static func drop_lost_links(links: Array[Vector2i], pulled: Array[bool], fixed: Array[bool]) -> Array[Vector2i]:
	var kept: Array[Vector2i] = []
	for link: Vector2i in links:
		if (pulled[link.x] and not fixed[link.x]) or (pulled[link.y] and not fixed[link.y]):
			continue
		kept.append(link)
	return kept


## Stations in doubt: not fixed, and with a wrong reading to another standing stake. Nobody
## can say which end of a wrong reading is out of place, so nothing measured to a stake in
## doubt shows until that reading is taken again, or good ones fix the stake. Fixed stations
## are never in doubt: what's mapped stays mapped. A reading to a stake since pulled up is
## ignored, because it can't be taken again.
static func doubtful_stations(bad: Array[Vector2i], pulled: Array[bool], fixed: Array[bool]) -> Array[bool]:
	var doubtful: Array[bool] = []
	doubtful.resize(fixed.size())
	doubtful.fill(false)
	for pair: Vector2i in bad:
		if pulled[pair.x] or pulled[pair.y]:
			continue
		for station: int in [pair.x, pair.y]:
			if not fixed[station]:
				doubtful[station] = true
	return doubtful


## Links with neither end among the `hidden` stations.
static func drop_links_at(links: Array[Vector2i], hidden: Array[bool]) -> Array[Vector2i]:
	var kept: Array[Vector2i] = []
	for link: Vector2i in links:
		if not hidden[link.x] and not hidden[link.y]:
			kept.append(link)
	return kept


## Which stations can reach a root station (the town square) by following links.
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


## Where two circles cross (0, 1 or 2 points). Used to plot a stake on the player's map
## from two measured distances, the way a surveyor swings two compass arcs.
static func circle_intersections(c1: Vector2, r1: float, c2: Vector2, r2: float) -> PackedVector2Array:
	var result := PackedVector2Array()
	var d := c1.distance_to(c2)
	if d < 0.0001 or d > r1 + r2 or d < absf(r1 - r2):
		return result
	var a := (r1 * r1 - r2 * r2 + d * d) / (2.0 * d)
	var h := sqrt(maxf(r1 * r1 - a * a, 0.0))
	var mid := c1 + (c2 - c1) * (a / d)
	var perp := Vector2(-(c2.y - c1.y), c2.x - c1.x) / d
	result.append(mid + perp * h)
	if h > 0.0001:
		result.append(mid - perp * h)
	return result


## Where a straight line (through `point`, both ways along unit vector `dir`) crosses a circle.
static func line_circle_intersections(point: Vector2, dir: Vector2, centre: Vector2, radius: float) -> PackedVector2Array:
	var result := PackedVector2Array()
	var along := (centre - point).dot(dir)
	var nearest := point + dir * along
	var off := nearest.distance_to(centre)
	if off > radius:
		return result
	var half := sqrt(maxf(radius * radius - off * off, 0.0))
	result.append(nearest + dir * half)
	if half > 0.0001:
		result.append(nearest - dir * half)
	return result


## Distance from p to the segment a-b (2D).
static func distance_to_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))


## Signed distance from p to triangle abc (2D): negative inside, positive outside.
static func signed_distance_to_triangle(p: Vector2, a: Vector2, b: Vector2, c: Vector2) -> float:
	var d := minf(distance_to_segment(p, a, b), minf(distance_to_segment(p, b, c), distance_to_segment(p, c, a)))
	return -d if Geometry2D.point_is_inside_triangle(p, a, b, c) else d


## How far a point is from land the survey has reached: 0 inside a triangle, otherwise the
## distance to the nearest triangle or link. Distances to links are divided by `link_scale`,
## as in the reveal shader (reveal_effective_distances). INF if there's nothing mapped.
static func distance_from_survey(point: Vector2, triangles: Array[PackedVector2Array], links: Array[PackedVector2Array], link_scale: float) -> float:
	var best := INF
	for tri: PackedVector2Array in triangles:
		best = minf(best, maxf(signed_distance_to_triangle(point, tri[0], tri[1], tri[2]), 0.0))
	for link: PackedVector2Array in links:
		best = minf(best, distance_to_segment(point, link[0], link[1]) / maxf(link_scale, 0.001))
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
