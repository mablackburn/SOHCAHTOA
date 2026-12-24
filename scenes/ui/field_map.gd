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
## - Explore mode only: buildings, walls, hedges, trees, paths and the river inside mapped
##   land, and the player's own position. (In Cartographer mode they'll have to be surveyed.)
## North is up. Zoom with the mouse wheel or D-pad; move with a drag, WASD or the left stick;
## middle click or R3 resets the view.

const PAPER := Color(0.93, 0.89, 0.78)
const INK := Color(0.2, 0.16, 0.12)
const PENCIL := Color(0.3, 0.28, 0.26, 0.85)
const ARC_INK := Color(0.42, 0.24, 0.12, 0.9)  # compass arcs at crossings: brown pencil
const ARC_HALF_ANGLE: float = 0.35  # radians either side of the stake's rough bearing
## Grass, if the world gives no ground colours (softened like any land on the map).
const LAND := Color(0.45, 0.68, 0.32)
## The town square's stone, softened like a coloured plot.
const SQUARE := Color(0.84, 0.8, 0.7)
const MIN_ZOOM: float = 0.1
const MAX_ZOOM: float = 12.0
const PAN_SPEED: float = 700.0  # page pixels per second at full stick
const ZOOM_SPEED: float = 2.0  # doublings per second while a zoom button is held

## Feature styles: [fill, outline]. Muted map colours; shapes differ too, not just colour.
const FEATURE_STYLE := {
	"building": [Color(0.34, 0.34, 0.35), Color(0.16, 0.16, 0.17)],
	"field": [Color(0.86, 0.79, 0.5, 0.55), Color(0.55, 0.47, 0.3)],
	"wall": [Color(0.38, 0.34, 0.3), Color(0.38, 0.34, 0.3)],
	"hedge": [Color(0.3, 0.45, 0.28), Color(0.3, 0.45, 0.28)],
	"tree": [Color(0.48, 0.62, 0.4, 0.6), Color(0.28, 0.4, 0.24)],
	"round": [Color(0.75, 0.72, 0.66, 0.9), Color(0.2, 0.16, 0.12)],
	"path": [Color(0.78, 0.64, 0.42, 0.85), Color(0.78, 0.64, 0.42, 0.85)],
	"river": [Color(0.5, 0.64, 0.78, 0.8), Color(0.5, 0.64, 0.78, 0.8)],
}

## The player, for the Explore mode "you are here" mark. Set by the journal.
var player: Node3D

## World (x, z) of each plotted station: station index -> Vector2.
var _plotted: Dictionary = {}
## Arcs to draw: [centre: Vector2, radius: float, bearing: float].
var _arcs: Array[Array] = []
## Explore mode: real features inside mapped land. Shapes: {"kind", "points", "radius"};
## path and river pieces are two-point lines.
var _shown_features: Array[Dictionary] = []
## Mapped land, coloured like the ground underneath (grass, rock), in world (x, z) units.
var _land_mesh: ArrayMesh

var _zoom: float = 1.0
var _pan := Vector2.ZERO  # page pixels
var _dragging: bool = false
var _zoom_in_held: bool = false
var _zoom_out_held: bool = false


func _ready() -> void:
	clip_contents = true
	focus_mode = Control.FOCUS_ALL
	SurveyMap.changed.connect(refresh)
	resized.connect(queue_redraw)
	refresh()


## Work out what the field book lets us plot, then redraw.
func refresh() -> void:
	_plotted.clear()
	_arcs.clear()
	_shown_features.clear()
	_build_land()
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

	if not SurveyMap.cartographer_mode:
		_find_shown_features()
	queue_redraw()


## Mapped land as a mesh of small triangles, each corner coloured like the real ground
## there (softened toward the paper), so rocky hillsides show on the map.
func _build_land() -> void:
	_land_mesh = null
	if SurveyMap.triangle_outlines.is_empty():
		return
	var s := SurveyMap.settings
	var cell := maxf(s.map_land_detail, 0.25)
	var colour_cache := {}
	var colour_of := func(p: Vector2) -> Color:
		var key := Vector2i(roundi(p.x * 20.0), roundi(p.y * 20.0))
		if not colour_cache.has(key):
			var ground := LAND
			if SurveyMap.ground_colour_at.is_valid():
				ground = SurveyMap.ground_colour_at.call(p.x, p.y)
			colour_cache[key] = ground.lerp(PAPER, s.map_land_softness)
		return colour_cache[key]
	var verts := PackedVector2Array()
	var colours := PackedColorArray()
	for outline: PackedVector2Array in SurveyMap.triangle_outlines:
		var a := outline[0]
		var u := outline[1] - a
		var v := outline[2] - a
		var longest := maxf(u.length(), maxf(v.length(), (outline[2] - outline[1]).length()))
		var n := clampi(ceili(longest / cell), 1, 64)
		var at := func(i: int, j: int) -> Vector2: return a + u * (float(i) / n) + v * (float(j) / n)
		for i: int in n:
			for j: int in n - i:
				var small: Array[Vector2] = [at.call(i, j), at.call(i + 1, j), at.call(i, j + 1)]
				if i + j + 1 < n:
					small.append_array([at.call(i + 1, j), at.call(i + 1, j + 1), at.call(i, j + 1)])
				for p: Vector2 in small:
					verts.append(p)
					colours.append(colour_of.call(p))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = colours
	_land_mesh = ArrayMesh.new()
	_land_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


## Explore mode: what's really on the island, wherever the land is mapped.
func _find_shown_features() -> void:
	for f: Dictionary in SurveyMap.features:
		var points: PackedVector2Array = f["points"]
		var kind: String = f["kind"]
		if kind == "path" or kind == "river":
			for k: int in points.size() - 1:
				if SurveyMap.is_mapped((points[k] + points[k + 1]) * 0.5):
					_shown_features.append({"kind": kind, "points": PackedVector2Array([points[k], points[k + 1]]), "radius": f["radius"]})
			continue
		var middle := Vector2.ZERO
		for p: Vector2 in points:
			middle += p
		middle /= points.size()
		if SurveyMap.is_mapped(middle):
			_shown_features.append(f)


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


func _shows_player() -> bool:
	return player != null and not SurveyMap.cartographer_mode and not _plotted.is_empty()


func _player_xz() -> Vector2:
	return Vector2(player.global_position.x, player.global_position.z)


# --- Zoom and pan ----------------------------------------------------------------

func reset_view() -> void:
	_zoom = 1.0
	_pan = Vector2.ZERO
	queue_redraw()


## Zoom by `factor`, keeping the point under `page_point` where it is.
func _zoom_at(page_point: Vector2, factor: float) -> void:
	var new_zoom := clampf(_zoom * factor, MIN_ZOOM, MAX_ZOOM)
	var c := page_point - size * 0.5
	_pan = c - (c - _pan) * (new_zoom / _zoom)
	_zoom = new_zoom
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null:
		if button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_at(button.position, 1.15)
		elif button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_at(button.position, 1.0 / 1.15)
		elif button.button_index == MOUSE_BUTTON_LEFT:
			_dragging = button.pressed
			grab_focus()
		elif button.pressed and button.button_index == MOUSE_BUTTON_MIDDLE:
			reset_view()
		accept_event()
		return
	var motion := event as InputEventMouseMotion
	if motion != null and _dragging:
		_pan += motion.relative
		queue_redraw()
		accept_event()
		return
	if event is InputEventJoypadButton:
		if event.is_action(&"camera_zoom_in"):
			_zoom_in_held = event.is_pressed()
		elif event.is_action(&"camera_zoom_out"):
			_zoom_out_held = event.is_pressed()
		elif event.is_action_pressed(&"camera_recenter"):
			reset_view()
	# Keep the stick, D-pad and arrow keys for the map instead of moving the focus away.
	for action: StringName in [&"ui_left", &"ui_right", &"ui_up", &"ui_down", &"ui_focus_next", &"ui_focus_prev"]:
		if event.is_action(action):
			accept_event()
			return


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		_dragging = false
		_zoom_in_held = false
		_zoom_out_held = false
		return
	var stick := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	if stick != Vector2.ZERO:
		_pan -= stick * PAN_SPEED * delta
		queue_redraw()
	if _zoom_in_held != _zoom_out_held:
		var direction := 1.0 if _zoom_in_held else -1.0
		_zoom_at(size * 0.5, pow(2.0, direction * ZOOM_SPEED * delta))


# --- Drawing -----------------------------------------------------------------------

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	var font := get_theme_default_font()

	if _plotted.is_empty():
		return  # a blank page until the founding triangle is drawn

	# Fit everything plotted on the page, then apply the player's zoom and pan.
	var bounds := Rect2(_plotted.values()[0], Vector2.ZERO)
	for p: Vector2 in _plotted.values():
		bounds = bounds.expand(p)
	for arc: Array in _arcs:
		bounds = bounds.expand(arc[0] + Vector2.from_angle(arc[2]) * float(arc[1]))
	if _shows_player():
		bounds = bounds.expand(_player_xz())
	bounds = bounds.grow(12.0)
	var scale := minf(size.x / bounds.size.x, size.y / bounds.size.y) * _zoom
	var centre := bounds.get_center()
	var origin := size * 0.5 + _pan - centre * scale
	var to_page := func(world: Vector2) -> Vector2: return origin + world * scale

	var s := SurveyMap.settings
	var label_size := s.map_label_size

	# Mapped land (full color in the world) in a softer version of the ground's colour.
	if _land_mesh != null:
		draw_set_transform(origin, 0.0, Vector2(scale, scale))
		draw_mesh(_land_mesh, null)
		draw_set_transform(Vector2.ZERO)

	# The founding triangle: the town square (stone). Its sides are known by heart in town.
	var corners: Array[int] = []
	for i: int in SurveyMap.station_count():
		if SurveyMap.permanent[i]:
			corners.append(i)
	var page := PackedVector2Array()
	for i: int in corners:
		page.append(to_page.call(_xz(i)))
	if corners.size() == 3:
		draw_colored_polygon(page, SQUARE)

	_draw_features(to_page, scale)

	if corners.size() == 3:
		for k: int in 3:
			var a := page[k]
			var b := page[(k + 1) % 3]
			draw_line(a, b, INK, s.map_ink_width, true)
			var side := _xz(corners[k]).distance_to(_xz(corners[(k + 1) % 3]))
			_draw_label_along(font, a, b, "%.0f m" % side, label_size)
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
			draw_line(a, b, PENCIL, s.map_pencil_width, true)
			_draw_label_along(font, a, b, "%.1f m" % m["reading"], label_size)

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
			var half := s.map_crossing_arc_length / radius
			if half > 0.0:
				draw_arc(to_page.call(from), radius, bearing - half, bearing + half, 12, ARC_INK, s.map_crossing_arc_width, true)

	# Arcs for stakes with only one reading from a plotted point.
	for arc: Array in _arcs:
		var arc_centre: Vector2 = to_page.call(arc[0])
		var bearing: float = arc[2]
		var arc_radius := float(arc[1]) * scale
		draw_arc(arc_centre, arc_radius, bearing - ARC_HALF_ANGLE, bearing + ARC_HALF_ANGLE, 32, PENCIL, s.map_pencil_width, true)
		var tip := arc_centre + Vector2.from_angle(bearing + ARC_HALF_ANGLE) * arc_radius
		draw_string(font, tip + Vector2(4, 0), "%.1f m" % arc[1], HORIZONTAL_ALIGNMENT_LEFT, -1, label_size, PENCIL)

	# Station symbols.
	var mark := s.map_station_size
	for i: int in _plotted.keys():
		var p: Vector2 = to_page.call(_plotted[i])
		if SurveyMap.permanent[i]:
			var k := mark / 5.0
			var tri := PackedVector2Array([p + Vector2(0, -8) * k, p + Vector2(7, 5) * k, p + Vector2(-7, 5) * k, p + Vector2(0, -8) * k])
			draw_polyline(tri, INK, 2.0, true)
		else:
			draw_arc(p, mark, 0.0, TAU, 16, INK, 1.5, true)
			draw_circle(p, maxf(mark * 0.3, 1.0), INK)

	if _shows_player():
		_draw_player_mark(to_page.call(_player_xz()), s.map_player_size)

	_draw_compass_and_scale(font, scale)


## Explore mode: the real buildings, walls, trees, paths and river inside mapped land.
func _draw_features(to_page: Callable, scale: float) -> void:
	var opacity := SurveyMap.settings.map_object_opacity
	if opacity <= 0.0:
		return
	# Flat things first (river, paths, fields), then things that stand up.
	for pass_kinds: Array in [["river", "path", "field"], ["wall", "hedge", "tree", "round", "building"]]:
		for f: Dictionary in _shown_features:
			var kind: String = f["kind"]
			if not pass_kinds.has(kind):
				continue
			var base_style: Array = FEATURE_STYLE[kind]
			var style: Array = []
			for colour: Color in base_style:
				style.append(Color(colour, colour.a * opacity))
			var points: PackedVector2Array = f["points"]
			var radius: float = f["radius"]
			match kind:
				"river", "path", "wall", "hedge":
					var a: Vector2 = to_page.call(points[0])
					var b: Vector2 = to_page.call(points[1])
					var width := maxf(radius * 2.0 * scale, 1.5)
					draw_line(a, b, style[0], width, true)
					if kind == "river" or kind == "path":
						# Round the joins between pieces.
						draw_circle(a, width * 0.5, style[0])
						draw_circle(b, width * 0.5, style[0])
				"tree", "round":
					var c: Vector2 = to_page.call(points[0])
					var r := maxf(radius * scale, 2.0)
					draw_circle(c, r, style[0])
					draw_arc(c, r, 0.0, TAU, 20, style[1], 1.0, true)
				"building", "field":
					var page := PackedVector2Array()
					for p: Vector2 in points:
						page.append(to_page.call(p))
					draw_colored_polygon(page, style[0])
					page.append(page[0])
					draw_polyline(page, style[1], 1.2, true)


## "You are here": a filled arrow pointing the way the player faces, inside a ring.
func _draw_player_mark(at: Vector2, length: float) -> void:
	var facing := Vector2(0, -1)
	if player.has_method(&"facing"):
		var f: Vector3 = player.call(&"facing")
		if Vector2(f.x, f.z).length() > 0.01:
			facing = Vector2(f.x, f.z).normalized()
	var side := Vector2(-facing.y, facing.x)
	var k := length / 10.0
	var tip := at + facing * 10.0 * k
	var arrow := PackedVector2Array([tip, at + (-facing * 6.0 + side * 7.0) * k, at - facing * 2.0 * k, at + (-facing * 6.0 - side * 7.0) * k])
	draw_circle(at, 12.0 * k, Color(1, 1, 1, 0.6))
	draw_colored_polygon(arrow, Color(0.75, 0.16, 0.1))
	arrow.append(arrow[0])
	draw_polyline(arrow, INK, 1.5, true)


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
func _draw_label_along(font: Font, a: Vector2, b: Vector2, text: String, font_size: int) -> void:
	var angle := (b - a).angle()
	if angle > PI * 0.5 or angle < -PI * 0.5:
		angle += PI
	var mid := (a + b) * 0.5
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_set_transform(mid, angle)
	draw_string(font, Vector2(-width * 0.5, -4), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, INK)
	draw_set_transform(Vector2.ZERO)


func _draw_compass_and_scale(font: Font, scale: float) -> void:
	var n := Vector2(size.x - 40, 50)
	draw_line(n + Vector2(0, 22), n + Vector2(0, -22), INK, 2.0, true)
	draw_colored_polygon(PackedVector2Array([n + Vector2(0, -26), n + Vector2(6, -12), n + Vector2(-6, -12)]), INK)
	draw_string(font, n + Vector2(-5, -32), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, INK)

	# A scale bar of two steps, each a round number of metres about 100 page pixels long.
	var metres := 1.0
	for nice: float in [1.0, 2.0, 5.0, 10.0, 20.0, 50.0, 100.0, 200.0]:
		metres = nice
		if nice * scale >= 80.0:
			break
	var step := metres * scale
	var start := Vector2(24, size.y - 28)
	for k: int in 3:
		var a := start + Vector2(step * k, 0)
		if k < 2:
			draw_rect(Rect2(a, Vector2(step, 6)), INK if k % 2 == 0 else PAPER)
		draw_string(font, a + Vector2(-4, -6), "%d" % roundi(k * metres), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, INK)
	draw_rect(Rect2(start, Vector2(step * 2.0, 6)), INK, false, 1.0)
	draw_string(font, start + Vector2(step * 2.0 + 8, 8), "metres", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, INK)
