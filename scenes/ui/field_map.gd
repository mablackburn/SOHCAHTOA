class_name FieldMap
extends Control
## The player's own map, drawn the way a surveyor plots a field book: only from what was
## recorded, never from the true world.
## - The founding triangle: the town square's three corner markers (△) and its sides,
##   once it has been drawn (Grandfather helps with that). Before then the page is blank.
## - A stake with a reading from one plotted point: a short compass arc at that distance,
##   swung roughly the way the stake lies (the surveyor knows which way they walked).
## - A stake with readings from two plotted points: drawn where the two arcs cross, using
##   the readings. Bad readings put it in the wrong place, or the arcs don't meet at all.
##   The short arcs stay on the page where they cross: a crisp X is a strong fix, arcs
##   that barely part are a weak one (nothing says so in words).
## - Every reading between two plotted points: a pencil line labelled with the reading.
## North is up.

const PAPER := Color(0.93, 0.89, 0.78)
const INK := Color(0.2, 0.16, 0.12)
const PENCIL := Color(0.3, 0.28, 0.26, 0.85)
const ARC_INK := Color(0.42, 0.24, 0.12, 0.9)  # compass arcs at crossings: brown pencil
const ARC_HALF_ANGLE: float = 0.35  # radians either side of the stake's rough bearing
const CROSSING_ARC_LENGTH: float = 22.0  # page pixels of arc either side of a plotted stake

## World (x, z) of each plotted station: station index -> Vector2.
var _plotted: Dictionary = {}
## Arcs to draw: [centre: Vector2, radius: float, bearing: float].
var _arcs: Array[Array] = []


func _ready() -> void:
	SurveyMap.changed.connect(refresh)
	resized.connect(queue_redraw)
	refresh()


## Work out what the field book lets us plot, then redraw.
func refresh() -> void:
	_plotted.clear()
	_arcs.clear()
	if not SurveyMap.founding_drawn:
		queue_redraw()
		return
	for i: int in SurveyMap.station_count():
		if SurveyMap.permanent[i]:
			_plotted[i] = _xz(i)

	var progress := true
	while progress:
		progress = false
		for i: int in SurveyMap.station_count():
			if _plotted.has(i):
				continue
			var readings := _readings_to_plotted(i)
			if readings.size() < 2:
				continue
			_plotted[i] = _plot_from_two(i, readings[0], readings[1])
			progress = true

	for i: int in SurveyMap.station_count():
		if _plotted.has(i):
			continue
		for r: Array in _readings_to_plotted(i):
			var centre: Vector2 = _plotted[r[0]]
			var bearing := (_xz(i) - centre).angle()
			_arcs.append([centre, r[1], bearing])
	queue_redraw()


func _xz(station: int) -> Vector2:
	var p := SurveyMap.positions[station]
	return Vector2(p.x, p.z)


## [[other station, reading], ...] for readings from `station` to plotted stations.
func _readings_to_plotted(station: int) -> Array[Array]:
	var result: Array[Array] = []
	for m: Dictionary in SurveyMap.measurements:
		var other := -1
		if m["a"] == station:
			other = m["b"]
		elif m["b"] == station:
			other = m["a"]
		if other >= 0 and _plotted.has(other):
			result.append([other, m["reading"]])
	return result


func _plot_from_two(station: int, r1: Array, r2: Array) -> Vector2:
	var c1: Vector2 = _plotted[r1[0]]
	var c2: Vector2 = _plotted[r2[0]]
	var hits := SurveyMath.circle_intersections(c1, r1[1], c2, r2[1])
	var truth := _xz(station)
	if hits.is_empty():
		# The arcs don't meet: plot between them, where they come closest.
		var d := c1.distance_to(c2)
		var along := clampf((d + float(r1[1]) - float(r2[1])) * 0.5, 0.0, d)
		return c1 + (c2 - c1).normalized() * along
	if hits.size() == 1 or hits[0].distance_to(truth) <= hits[1].distance_to(truth):
		return hits[0]
	return hits[1]


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	var font := get_theme_default_font()

	if _plotted.is_empty():
		return  # a blank page until the founding triangle is drawn

	# Fit everything plotted on the page.
	var bounds := Rect2(_plotted.values()[0], Vector2.ZERO)
	for p: Vector2 in _plotted.values():
		bounds = bounds.expand(p)
	for arc: Array in _arcs:
		bounds = bounds.expand(arc[0] + Vector2.from_angle(arc[2]) * float(arc[1]))
	bounds = bounds.grow(12.0)
	var scale := minf(size.x / bounds.size.x, size.y / bounds.size.y)
	var origin := size * 0.5 - bounds.get_center() * scale
	var to_page := func(world: Vector2) -> Vector2: return origin + world * scale

	# The founding triangle: the town square. Its sides are known by heart in town.
	var corners: Array[int] = []
	for i: int in SurveyMap.station_count():
		if SurveyMap.permanent[i]:
			corners.append(i)
	if corners.size() == 3:
		var page := PackedVector2Array()
		for i: int in corners:
			page.append(to_page.call(_xz(i)))
		draw_colored_polygon(page, Color(0.78, 0.72, 0.58, 0.6))
		for k: int in 3:
			var a := page[k]
			var b := page[(k + 1) % 3]
			draw_line(a, b, INK, 2.5, true)
			var side := _xz(corners[k]).distance_to(_xz(corners[(k + 1) % 3]))
			_draw_label_along(font, a, b, "%.0f m" % side)
		_draw_right_angle_marks(page)
		var middle := (page[0] + page[1] + page[2]) / 3.0
		var title := "The Founding Triangle"
		var width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		draw_string(font, middle + Vector2(-width * 0.5, 5), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, INK)

	# Readings between plotted points (the founding triangle's sides are already drawn).
	for m: Dictionary in SurveyMap.measurements:
		if SurveyMap.permanent[m["a"]] and SurveyMap.permanent[m["b"]]:
			continue
		if _plotted.has(m["a"]) and _plotted.has(m["b"]):
			var a: Vector2 = to_page.call(_plotted[m["a"]])
			var b: Vector2 = to_page.call(_plotted[m["b"]])
			draw_line(a, b, PENCIL, 1.5, true)
			_draw_label_along(font, a, b, "%.1f m" % m["reading"])

	# Where a plotted stake's arcs cross: a short compass arc from every plotted point it was
	# read from, as left on a real plot. A strong fix shows a crisp X; a weak one (the points
	# nearly in line from the stake) shows arcs that barely part; bad readings leave a gap.
	for i: int in _plotted.keys():
		if SurveyMap.permanent[i]:
			continue
		var plotted: Vector2 = _plotted[i]
		for r: Array in _readings_to_plotted(i):
			var from: Vector2 = _plotted[r[0]]
			var radius := float(r[1]) * scale
			if radius < 1.0:
				continue
			var bearing := (plotted - from).angle()
			var half := CROSSING_ARC_LENGTH / radius
			draw_arc(to_page.call(from), radius, bearing - half, bearing + half, 12, ARC_INK, 1.4, true)

	# Arcs for stakes with only one reading from a plotted point.
	for arc: Array in _arcs:
		var centre: Vector2 = to_page.call(arc[0])
		var bearing: float = arc[2]
		draw_arc(centre, float(arc[1]) * scale, bearing - ARC_HALF_ANGLE, bearing + ARC_HALF_ANGLE, 24, PENCIL, 1.5, true)
		var tip := centre + Vector2.from_angle(bearing + ARC_HALF_ANGLE) * float(arc[1]) * scale
		draw_string(font, tip + Vector2(4, 0), "%.1f m" % arc[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, PENCIL)

	# Station symbols.
	for i: int in _plotted.keys():
		var p: Vector2 = to_page.call(_plotted[i])
		if SurveyMap.permanent[i]:
			var tri := PackedVector2Array([p + Vector2(0, -8), p + Vector2(7, 5), p + Vector2(-7, 5), p + Vector2(0, -8)])
			draw_polyline(tri, INK, 2.0, true)
		else:
			draw_arc(p, 5.0, 0.0, TAU, 16, INK, 1.5, true)
			draw_circle(p, 1.5, INK)

	_draw_compass_and_scale(font, scale)


## The little square surveyors draw in a right-angled corner.
func _draw_right_angle_marks(page: PackedVector2Array) -> void:
	for k: int in 3:
		var corner := page[k]
		var to_a := page[(k + 1) % 3] - corner
		var to_b := page[(k + 2) % 3] - corner
		if absf(to_a.normalized().dot(to_b.normalized())) < 0.02:
			var s := 10.0
			var p1 := corner + to_a.normalized() * s
			var p2 := corner + to_b.normalized() * s
			draw_polyline(PackedVector2Array([p1, p1 + to_b.normalized() * s, p2]), INK, 1.5, true)


## Text along a line, kept the right way up.
func _draw_label_along(font: Font, a: Vector2, b: Vector2, text: String) -> void:
	var angle := (b - a).angle()
	if angle > PI * 0.5 or angle < -PI * 0.5:
		angle += PI
	var mid := (a + b) * 0.5
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	draw_set_transform(mid, angle)
	draw_string(font, Vector2(-width * 0.5, -4), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK)
	draw_set_transform(Vector2.ZERO)


func _draw_compass_and_scale(font: Font, scale: float) -> void:
	var n := Vector2(size.x - 40, 50)
	draw_line(n + Vector2(0, 22), n + Vector2(0, -22), INK, 2.0, true)
	draw_colored_polygon(PackedVector2Array([n + Vector2(0, -26), n + Vector2(6, -12), n + Vector2(-6, -12)]), INK)
	draw_string(font, n + Vector2(-5, -32), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, INK)

	# A scale bar of 10 m steps.
	var step := 10.0 * scale
	var start := Vector2(24, size.y - 28)
	for k: int in 3:
		var a := start + Vector2(step * k, 0)
		if k < 2:
			draw_rect(Rect2(a, Vector2(step, 6)), INK if k % 2 == 0 else PAPER)
		draw_string(font, a + Vector2(-4, -6), "%d" % (k * 10), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, INK)
	draw_rect(Rect2(start, Vector2(step * 2.0, 6)), INK, false, 1.0)
	draw_string(font, start + Vector2(step * 2.0 + 8, 8), "metres", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, INK)
