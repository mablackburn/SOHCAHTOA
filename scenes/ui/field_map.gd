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
## - A groma sighting: a straight brown line from where it stood, with a small square there if
##   it was a right angle. A point with no two readings is plotted where its lines cross.
## - Every reading between two plotted points: a pencil line labelled with the reading.
## - Explore mode only: buildings, walls, hedges, trees, paths and the river inside mapped
##   land, and the player's own position. (In Cartographer mode they'll have to be surveyed.)
## North is up. Zoom with the mouse wheel or D-pad; move with a drag, WASD or the left stick;
## middle click or R3 resets the view.
##
## It's drawn to look made by hand, all in code (sizes in RevealSettings, "Map page"):
## paper from a shader (map_paper.gdshader), lines that wander slightly and overshoot
## their corners, a watercolour wash on mapped land that darkens where it dried at the
## edges, hachures (short downhill strokes) on steep ground, and scalloped tree symbols.
## Every wobble is seeded from world positions, so the drawing never shimmers.

const PAPER := Color(0.93, 0.89, 0.78)
const INK := Color(0.2, 0.16, 0.12)
const PENCIL := Color(0.3, 0.28, 0.26, 0.85)
const ARC_INK := Color(0.42, 0.24, 0.12, 0.9)  # compass arcs at crossings: brown pencil
const ARC_HALF_ANGLE: float = 0.35  # radians either side of the stake's rough bearing
## Grass, if the world gives no ground colours (softened like any land on the map).
const LAND := Color(0.45, 0.68, 0.32)
## The town square's stone, softened like a coloured plot.
const SQUARE := Color(0.84, 0.8, 0.7)
## Shadows: a cool, dark wash.
const SHADOW := Color(0.18, 0.2, 0.28)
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
## Groma lines to draw: [from: Vector2, to: Vector2, right angle's other side: Vector2 or null].
var _sight_lines: Array[Array] = []
## Explore mode: real features inside mapped land. Shapes: {"kind", "points", "radius"};
## path and river pieces are two-point lines.
var _shown_features: Array[Dictionary] = []
## Explore mode: the river's water inside mapped land, as outlines in world (x, z).
var _water: Array[PackedVector2Array] = []
## Mapped land, coloured like the ground underneath (grass, rock), in world (x, z) units.
var _land_mesh: ArrayMesh
## The outer edges of mapped land (world [a, b] pairs), where the watercolour dried darker.
var _land_edges: Array[PackedVector2Array] = []
## Hachures on steep mapped ground: world segment pairs, by strength (light, mid, strong).
var _hachures: Array[PackedVector2Array] = []
## Uneven watercolour, in world units.
var _wash_noise := FastNoiseLite.new()
var _paper: ColorRect

var _zoom: float = 1.0
var _pan := Vector2.ZERO  # page pixels
var _dragging: bool = false
var _zoom_in_held: bool = false
var _zoom_out_held: bool = false


func _ready() -> void:
	clip_contents = true
	focus_mode = Control.FOCUS_ALL
	_wash_noise.seed = 7
	_wash_noise.frequency = 0.05
	_wash_noise.fractal_octaves = 3
	# The paper, drawn behind everything on the page.
	_paper = ColorRect.new()
	_paper.name = "Paper"
	_paper.show_behind_parent = true
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var paper_material := ShaderMaterial.new()
	paper_material.shader = preload("res://scenes/ui/map_paper.gdshader")
	_paper.material = paper_material
	add_child(_paper)
	SurveyMap.changed.connect(refresh)
	resized.connect(_on_resized)
	refresh()


func _on_resized() -> void:
	_update_paper()
	queue_redraw()


func _update_paper() -> void:
	if _paper == null:
		return
	var m := _paper.material as ShaderMaterial
	var s := SurveyMap.settings
	m.set_shader_parameter(&"paper", PAPER)
	m.set_shader_parameter(&"grain", s.map_paper_grain)
	m.set_shader_parameter(&"age", s.map_paper_age)
	m.set_shader_parameter(&"page_size", size)


## Work out what the field book lets us plot, then redraw.
func refresh() -> void:
	_update_paper()
	_plotted.clear()
	_arcs.clear()
	_sight_lines.clear()
	_shown_features.clear()
	_water.clear()
	_build_land()
	if not SurveyMap.founding_drawn:
		queue_redraw()
		return
	for i: int in SurveyMap.station_count():
		# Explore mode: a fixed stake goes where its land is drawn. Plotting it from rounded
		# readings would drift, by metres after a long chain of stakes and a sight over the river.
		if SurveyMap.permanent[i] or (SurveyMap.fixed[i] and not SurveyMap.cartographer_mode):
			_plotted[i] = _xz(i)

	var progress := true
	while progress:
		progress = false
		for i: int in SurveyMap.station_count():
			if _plotted.has(i) or (SurveyMap.pulled[i] and not SurveyMap.fixed[i]):
				continue  # pulled up before it was fixed: lost, nothing to plot
			var crossing: Variant = _plot_from_lines(i)
			if crossing != null:
				_plotted[i] = crossing
				progress = true
				continue
			var readings := _readings_to_plotted(i)
			if readings.size() < 2:
				continue
			_plotted[i] = _plot_from_two(i, readings[0], readings[1])
			progress = true

	for i: int in SurveyMap.station_count():
		if _plotted.has(i) or SurveyMap.pulled[i]:
			continue  # a stake pulled up with only one reading is lost: no arc to swing from
		for r: Array in _readings_to_plotted(i):
			var centre: Vector2 = _plotted[r[0]]
			var bearing := (_xz(i) - centre).angle()
			_arcs.append([centre, r[1], bearing])

	_find_sight_lines()
	if not SurveyMap.cartographer_mode:
		_find_shown_features()
	queue_redraw()


## Mapped land as a mesh of small triangles, each corner coloured like the real ground
## there (softened toward the paper), so rocky hillsides show on the map.
func _build_land() -> void:
	_land_mesh = null
	_land_edges.clear()
	_hachures.clear()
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
			var colour := ground.lerp(PAPER, s.map_land_softness)
			# Hill shading: slopes turned away from the map's light are painted darker.
			if s.shadow_strength > 0.0 and SurveyMap.ground_height_at.is_valid():
				var h: Callable = SurveyMap.ground_height_at
				var normal := Vector3(float(h.call(p.x - 1.0, p.y)) - float(h.call(p.x + 1.0, p.y)), 2.0,
						float(h.call(p.x, p.y - 1.0)) - float(h.call(p.x, p.y + 1.0))).normalized()
				var sun := s.sun_direction()
				var shade := maxf(sun.y - normal.dot(sun), 0.0)  # 0 on flat ground
				colour = colour.lerp(SHADOW, minf(shade * 1.1, 0.6) * s.shadow_strength)
			# Watercolour never goes on evenly: a little more pigment here, less there.
			var blot := _wash_noise.get_noise_2d(p.x, p.y)
			colour = colour.lerp(PAPER, maxf(-blot, 0.0) * 0.6 * s.map_watercolour)
			colour = colour.darkened(maxf(blot, 0.0) * 0.25 * s.map_watercolour)
			colour_cache[key] = colour
		return colour_cache[key]
	_find_land_edges()
	_build_hachures()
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


## Edges of mapped triangles that no other mapped triangle shares: the outline of the wash.
func _find_land_edges() -> void:
	var count := {}
	var edge_of := {}
	for outline: PackedVector2Array in SurveyMap.triangle_outlines:
		for k: int in 3:
			var a := outline[k]
			var b := outline[(k + 1) % 3]
			var ka := Vector2i(roundi(a.x * 100.0), roundi(a.y * 100.0))
			var kb := Vector2i(roundi(b.x * 100.0), roundi(b.y * 100.0))
			var key := Vector4i(ka.x, ka.y, kb.x, kb.y) if (ka.x < kb.x or (ka.x == kb.x and ka.y < kb.y)) \
					else Vector4i(kb.x, kb.y, ka.x, ka.y)
			count[key] = int(count.get(key, 0)) + 1
			edge_of[key] = PackedVector2Array([a, b])
	for key: Variant in count:
		if count[key] == 1:
			_land_edges.append(edge_of[key])


## Hachures, the old way of showing hills: on mapped ground steeper than the chain can
## measure, short strokes running straight downhill, darker where it's steeper.
func _build_hachures() -> void:
	var s := SurveyMap.settings
	if s.map_hachures <= 0.0 or not SurveyMap.ground_height_at.is_valid():
		return
	var outlines := SurveyMap.triangle_outlines
	var bounds := Rect2(outlines[0][0], Vector2.ZERO)
	for tri: PackedVector2Array in outlines:
		for p: Vector2 in tri:
			bounds = bounds.expand(p)
	var spacing := s.map_hachure_spacing
	while (bounds.size.x / spacing) * (bounds.size.y / spacing) > 30000.0:
		spacing *= 1.25  # keep it quick on very large mapped areas
	for k: int in 3:
		_hachures.append(PackedVector2Array())
	var height: Callable = SurveyMap.ground_height_at
	var from_slope := SurveyMath.max_chain_slope(s.measure_tolerance_percent)
	var row := 0
	var y := bounds.position.y + spacing * 0.5
	while y < bounds.end.y:
		var x := bounds.position.x + spacing * (0.5 if row % 2 == 0 else 1.0)  # staggered rows
		while x < bounds.end.x:
			var jitter := Vector2(_hash(Vector2(x, y)), _hash(Vector2(y, x) + Vector2(3.3, 1.1))) - Vector2(0.5, 0.5)
			var p := Vector2(x, y) + jitter * spacing * 0.5
			x += spacing
			if not SurveyMath.point_in_triangles(p, outlines):
				continue
			var grad := Vector2(
					float(height.call(p.x + 1.0, p.y)) - float(height.call(p.x - 1.0, p.y)),
					float(height.call(p.x, p.y + 1.0)) - float(height.call(p.x, p.y - 1.0))) * 0.5
			var slope := grad.length()
			var strength := clampf((slope - from_slope) / 0.5, 0.0, 1.0) * s.map_hachures
			if strength < 0.05:
				continue
			var along := grad / slope * spacing * (0.3 + 0.2 * strength)
			_hachures[mini(int(strength * 3.0), 2)].append_array(PackedVector2Array([p - along, p + along]))
		y += spacing
		row += 1


## A steady number in [0, 1) from a point, for wobbles that never change between frames.
static func _hash(p: Vector2) -> float:
	return fposmod(sin(p.dot(Vector2(12.9898, 78.233))) * 43758.5453, 1.0)


## Explore mode: what's really on the island, wherever the land is mapped.
func _find_shown_features() -> void:
	for f: Dictionary in SurveyMap.features:
		var points: PackedVector2Array = f["points"]
		var kind: String = f["kind"]
		if kind == "river":
			_find_water(points, f["radius"])
			continue
		if kind == "path":
			# The mapped stretches of the line, each kept whole so it's drawn as one stroke.
			var stretch := PackedVector2Array()
			for k: int in points.size() - 1:
				if SurveyMap.is_mapped((points[k] + points[k + 1]) * 0.5):
					if stretch.is_empty():
						stretch.append(points[k])
					stretch.append(points[k + 1])
				elif not stretch.is_empty():
					_shown_features.append({"kind": kind, "points": stretch, "radius": f["radius"]})
					stretch = PackedVector2Array()
			if not stretch.is_empty():
				_shown_features.append({"kind": kind, "points": stretch, "radius": f["radius"]})
			continue
		var middle := Vector2.ZERO
		for p: Vector2 in points:
			middle += p
		middle /= points.size()
		if SurveyMap.is_mapped(middle):
			_shown_features.append(f)


## The river is far wider than a path, so it's cut to the edges of mapped land instead of being
## drawn as one stroke.
func _find_water(points: PackedVector2Array, half_width: float) -> void:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for k: int in points.size():
		var along := (points[mini(k + 1, points.size() - 1)] - points[maxi(k - 1, 0)]).normalized()
		left.append(points[k] + along.orthogonal() * half_width)
		right.append(points[k] - along.orthogonal() * half_width)
	right.reverse()
	left.append_array(right)
	for outline: PackedVector2Array in SurveyMap.triangle_outlines:
		_water.append_array(Geometry2D.intersect_polygons(left, outline))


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


## Where a sighted station's lines cross, going only by what was written down: the groma says
## exactly straight on or exactly square, so each sighting is a straight line (or, for a stand
## with a right angle between two points, the circle through both), and each reading a circle.
## Uses the pair that crosses most squarely. Null if it wasn't sighted or nothing crosses.
func _plot_from_lines(station: int) -> Variant:
	var lines: Array[Dictionary] = []
	for s: Dictionary in SurveyMap.sightings:
		var line := _sighted_line(s, station)
		if not line.is_empty():
			lines.append(line)
	if lines.is_empty():
		return null
	for r: Array in _readings_to_plotted(station):
		lines.append({"centre": _plotted[r[0]], "radius": float(r[1])})
	var truth := _xz(station)
	var best: Variant = null
	var best_crossing := 0.15  # nearly parallel: no telling where
	for i: int in lines.size():
		for j: int in range(i + 1, lines.size()):
			var nearest: Variant = null
			for p: Vector2 in _crossings(lines[i], lines[j]):
				if nearest == null or p.distance_to(truth) < (nearest as Vector2).distance_to(truth):
					nearest = p
			if nearest == null:
				continue
			var crossing := absf(_along(lines[i], nearest).cross(_along(lines[j], nearest)))
			if crossing > best_crossing:
				best_crossing = crossing
				best = nearest
	return best


## The line a sighting puts `station` on: {"point", "dir"} or {"centre", "radius"}. Empty if it
## isn't about this station, or its others aren't plotted.
func _sighted_line(s: Dictionary, station: int) -> Dictionary:
	var stand: int = s["stand"]
	var reference: int = s["reference"]
	var target: int = s["target"]
	var turn: float = int(s["turns"]) * PI * 0.5
	if station == target and _plotted.has(stand) and _plotted.has(reference):
		return {"point": _plotted[stand], "dir": (_plotted[reference] - _plotted[stand]).normalized().rotated(turn)}
	if station == reference and _plotted.has(stand) and _plotted.has(target):
		return {"point": _plotted[stand], "dir": (_plotted[target] - _plotted[stand]).normalized().rotated(-turn)}
	if station == stand and _plotted.has(reference) and _plotted.has(target):
		var a: Vector2 = _plotted[reference]
		var b: Vector2 = _plotted[target]
		if int(s["turns"]) % 2 == 0:
			return {"point": a, "dir": (b - a).normalized()}
		return {"centre": (a + b) * 0.5, "radius": a.distance_to(b) * 0.5}
	return {}


func _crossings(a: Dictionary, b: Dictionary) -> PackedVector2Array:
	if a.has("centre") and b.has("centre"):
		return SurveyMath.circle_intersections(a["centre"], a["radius"], b["centre"], b["radius"])
	if a.has("centre"):
		return SurveyMath.line_circle_intersections(b["point"], b["dir"], a["centre"], a["radius"])
	if b.has("centre"):
		return SurveyMath.line_circle_intersections(a["point"], a["dir"], b["centre"], b["radius"])
	var hit: Variant = Geometry2D.line_intersects_line(a["point"], a["dir"], b["point"], b["dir"])
	return PackedVector2Array([hit]) if hit != null else PackedVector2Array()


## Which way a line runs where it passes through p.
func _along(line: Dictionary, p: Vector2) -> Vector2:
	return line["dir"] if line.has("dir") else (p - (line["centre"] as Vector2)).normalized().orthogonal()


## What to draw for each sighting whose stand is plotted: to the target if that's plotted,
## otherwise a line running off that way.
func _find_sight_lines() -> void:
	for s: Dictionary in SurveyMap.sightings:
		if not _plotted.has(s["stand"]):
			continue
		var from: Vector2 = _plotted[s["stand"]]
		var square: Variant = null
		if int(s["turns"]) % 2 == 1 and _plotted.has(s["reference"]):
			square = _plotted[s["reference"]]
		if _plotted.has(s["target"]):
			_sight_lines.append([from, _plotted[s["target"]], square])
		elif _plotted.has(s["reference"]):
			var line := _sighted_line(s, s["target"])
			_sight_lines.append([from, from + (line["dir"] as Vector2) * 30.0, square])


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
	var font := get_theme_default_font()  # the paper is the Paper child, behind this

	if _plotted.is_empty():
		return  # a blank page until the founding triangle is drawn

	# Fit everything plotted on the page, then apply the player's zoom and pan.
	var bounds := Rect2(_plotted.values()[0], Vector2.ZERO)
	for p: Vector2 in _plotted.values():
		bounds = bounds.expand(p)
	for arc: Array in _arcs:
		bounds = bounds.expand(arc[0] + Vector2.from_angle(arc[2]) * float(arc[1]))
	for line: Array in _sight_lines:
		bounds = bounds.expand(line[1])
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
		# Hachures on steep ground (hairlines, so the page transform doesn't thicken them).
		var hachure_alpha: Array[float] = [0.3, 0.55, 0.8]
		for k: int in _hachures.size():
			if _hachures[k].size() >= 2:
				draw_multiline(_hachures[k], Color(0.36, 0.27, 0.18, hachure_alpha[k]), -1.0)
		draw_set_transform(Vector2.ZERO)
		# Watercolour dries darker at its edges.
		if s.map_watercolour > 0.0:
			for edge: PackedVector2Array in _land_edges:
				var middle := (edge[0] + edge[1]) * 0.5
				var ground := LAND
				if SurveyMap.ground_colour_at.is_valid():
					ground = SurveyMap.ground_colour_at.call(middle.x, middle.y)
				var rim := ground.lerp(PAPER, s.map_land_softness * 0.5).darkened(0.2)
				var a: Vector2 = to_page.call(edge[0])
				var b: Vector2 = to_page.call(edge[1])
				_hand_line(a, b, edge[0] + edge[1] * 0.5, Color(rim, 0.18 * s.map_watercolour), 7.0)
				_hand_line(a, b, edge[1] + edge[0] * 0.5, Color(rim, 0.5 * s.map_watercolour), 2.0)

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
			var seed := _xz(corners[k]) + _xz(corners[(k + 1) % 3]) * 0.61
			_hand_line(a, b, seed, INK, s.map_ink_width, 7.0)
			# A second, fainter pass, as when a pen goes back over a line.
			_hand_line(a, b, seed + Vector2(9.1, 2.7), Color(INK, 0.35), s.map_ink_width * 0.5, 3.0)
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
			_hand_line(a, b, _plotted[m["a"]] * 0.83 + _plotted[m["b"]], PENCIL, s.map_pencil_width, 3.0)
			_draw_label_along(font, a, b, "%.1f m" % m["reading"], label_size)

	# Groma sightings, with a little square where one was a right angle.
	for line: Array in _sight_lines:
		var from: Vector2 = to_page.call(line[0])
		var to: Vector2 = to_page.call(line[1])
		_hand_line(from, to, line[0] * 0.37 + line[1], ARC_INK, maxf(s.map_pencil_width, 1.0), 6.0)
		if line[2] != null:
			var k := 9.0
			var u := (to - from).normalized() * k
			var v := ((to_page.call(line[2]) as Vector2) - from).normalized() * k
			draw_polyline(PackedVector2Array([from + u, from + u + v, from + v]), ARC_INK, 1.2, true)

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
				_hand_arc(to_page.call(from), radius, bearing - half, bearing + half, from + plotted * 0.5, ARC_INK, s.map_crossing_arc_width)

	# Arcs for stakes with only one reading from a plotted point.
	for arc: Array in _arcs:
		var arc_centre: Vector2 = to_page.call(arc[0])
		var bearing: float = arc[2]
		var arc_radius := float(arc[1]) * scale
		_hand_arc(arc_centre, arc_radius, bearing - ARC_HALF_ANGLE, bearing + ARC_HALF_ANGLE, arc[0] + Vector2(arc[1], bearing),
				PENCIL, s.map_pencil_width)
		var tip := arc_centre + Vector2.from_angle(bearing + ARC_HALF_ANGLE) * arc_radius
		draw_string(font, tip + Vector2(4, 0), "%.1f m" % arc[1], HORIZONTAL_ALIGNMENT_LEFT, -1, label_size, PENCIL)

	# Station symbols.
	var mark := s.map_station_size
	for i: int in _plotted.keys():
		var p: Vector2 = to_page.call(_plotted[i])
		if SurveyMap.permanent[i]:
			var k := mark / 5.0
			var tri := PackedVector2Array([p + Vector2(0, -8) * k, p + Vector2(7, 5) * k, p + Vector2(-7, 5) * k])
			var world := _xz(i)
			_hand_outline(tri, PackedVector2Array([world, world + Vector2(1, 0), world + Vector2(0, 1)]), INK, 2.0, 1.5)
		else:
			var start := _hash(_xz(i)) * TAU
			_hand_arc(p, mark, start, start + TAU * 1.08, _xz(i), INK, 1.5)  # the pen laps its start
			draw_circle(p, maxf(mark * 0.3, 1.0), INK)

	if _shows_player():
		_draw_player_mark(to_page.call(_player_xz()), s.map_player_size)

	_draw_compass_and_scale(font, scale)


## Explore mode: the real buildings, walls, trees, paths and river inside mapped land.
func _draw_features(to_page: Callable, scale: float) -> void:
	var opacity := SurveyMap.settings.map_object_opacity
	if opacity <= 0.0:
		return
	var water: Color = FEATURE_STYLE["river"][0]
	for shape: PackedVector2Array in _water:
		var page := PackedVector2Array()
		for p: Vector2 in shape:
			page.append(to_page.call(p))
		draw_colored_polygon(page, Color(water, water.a * opacity))
	# Flat things first (paths, fields), then shadows, then things that stand up.
	for pass_kinds: Array in [["path", "field"], ["wall", "hedge", "tree", "round", "building"]]:
		if pass_kinds.has("building"):
			_draw_shadows(to_page, scale)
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
				"path", "wall", "hedge":
					var a: Vector2 = to_page.call(points[0])
					var b: Vector2 = to_page.call(points[1])
					var width := maxf(radius * 2.0 * scale, 1.5)
					var seed := points[0] * 0.7 + points[1]
					if kind == "path":
						# One stroke along the whole stretch; each piece wobbles between fixed ends.
						var line := PackedVector2Array()
						for k: int in points.size() - 1:
							var piece := _hand_points(to_page.call(points[k]), to_page.call(points[k + 1]), points[k] + points[k + 1] * 0.3)
							if k > 0:
								piece.remove_at(0)
							line.append_array(piece)
						draw_polyline(line, style[0], width, true)
					else:
						_hand_line(a, b, seed, style[0], width, 1.5)
				"tree":
					_draw_tree(to_page.call(points[0]), maxf(radius * scale, 2.0), points[0], style[0], style[1])
				"round":
					var c: Vector2 = to_page.call(points[0])
					var r := maxf(radius * scale, 2.0)
					draw_circle(c, r, style[0])
					var start := _hash(points[0]) * TAU
					_hand_arc(c, r, start, start + TAU * 1.06, points[0], style[1], 1.2)
				"building", "field":
					var page := PackedVector2Array()
					for p: Vector2 in points:
						page.append(to_page.call(p))
					draw_colored_polygon(page, style[0])
					_hand_outline(page, points, style[1], 1.3, 3.0 if kind == "building" else 0.0)


# --- Hand-drawn strokes ---------------------------------------------------------------

## Points along a line drawn by hand from a to b (page pixels): it wanders a little either
## side, bows slightly, and runs up to `overshoot` pixels past each end, as a pen does at a
## corner. `seed` (a world point) keeps the same wobble every frame.
func _hand_points(a: Vector2, b: Vector2, seed: Vector2, overshoot: float = 0.0) -> PackedVector2Array:
	var wobble := SurveyMap.settings.map_wobble
	var length := a.distance_to(b)
	if length < 0.5 or wobble <= 0.0 and overshoot <= 0.0:
		return PackedVector2Array([a, b])
	var dir := (b - a) / length
	var side := Vector2(-dir.y, dir.x)
	var start := a - dir * overshoot * (0.3 + 0.7 * _hash(seed))
	var end := b + dir * overshoot * (0.3 + 0.7 * _hash(seed + Vector2(3.1, 7.7)))
	var total := start.distance_to(end)
	var steps := clampi(ceili(total / 8.0), 2, 240)
	var phase1 := _hash(seed + Vector2(1.7, 9.2)) * TAU
	var phase2 := _hash(seed + Vector2(8.4, 0.6)) * TAU
	var bow := (_hash(seed + Vector2(5.3, 2.1)) - 0.5) * 2.0 * wobble * minf(total / 150.0, 1.5)
	var points := PackedVector2Array()
	for k: int in steps + 1:
		var u := float(k) / steps
		var t := u * total
		var middle := sin(PI * u)
		# Without overshoot the line meets its ends exactly (so pieces join up).
		var envelope := middle if overshoot <= 0.0 else 0.35 + 0.65 * middle
		var off := wobble * (0.6 * sin(t / 27.0 + phase1) + 0.35 * sin(t / 9.0 + phase2)) * envelope
		points.append(start.lerp(end, u) + side * (off + bow * middle))
	return points


## A hand-drawn line: wandering, overshooting, pressed a little harder in places.
func _hand_line(a: Vector2, b: Vector2, seed: Vector2, colour: Color, width: float, overshoot: float = 0.0) -> void:
	_hand_stroke(_hand_points(a, b, seed, overshoot), seed, colour, width)


## Draw a stroke whose ink varies a little along its length (pen pressure).
func _hand_stroke(points: PackedVector2Array, seed: Vector2, colour: Color, width: float) -> void:
	if points.size() < 2:
		return
	var colours := PackedColorArray()
	var phase := _hash(seed + Vector2(4.4, 4.4)) * TAU
	for k: int in points.size():
		var pressure := 0.78 + 0.22 * sin(float(k) * 0.45 + phase)
		colours.append(Color(colour, colour.a * pressure))
	draw_polyline_colors(points, colours, width, true)


## A hand-drawn arc, as swung with compasses whose point slipped a little.
func _hand_arc(centre: Vector2, radius: float, from: float, to: float, seed: Vector2, colour: Color, width: float) -> void:
	var wobble := SurveyMap.settings.map_wobble * 0.6
	var steps := clampi(ceili(absf(to - from) * radius / 6.0), 4, 64)
	var phase := _hash(seed) * TAU
	var points := PackedVector2Array()
	for k: int in steps + 1:
		var angle := lerpf(from, to, float(k) / steps)
		var r := radius + wobble * sin(angle * radius / 20.0 + phase)
		points.append(centre + Vector2.from_angle(angle) * r)
	_hand_stroke(points, seed, colour, width)


## A shape's outline drawn side by side by hand, corners crossing slightly.
func _hand_outline(page: PackedVector2Array, world: PackedVector2Array, colour: Color, width: float, overshoot: float) -> void:
	for k: int in page.size():
		var next := (k + 1) % page.size()
		_hand_line(page[k], page[next], world[k] * 1.31 + world[next] * 0.77, colour, width, overshoot)


## Shadows of everything that stands up, cast from the map's light (RevealSettings
## "Light and shadow" — the same light the world gets). Length = height ÷ tan(sun height).
func _draw_shadows(to_page: Callable, scale: float) -> void:
	var s := SurveyMap.settings
	if s.shadow_strength <= 0.0:
		return
	var sun := s.sun_direction()
	var away := -Vector2(sun.x, sun.z).normalized() / tan(deg_to_rad(s.sun_height))
	var colour := Color(SHADOW, 0.4 * s.shadow_strength * s.map_object_opacity)
	for f: Dictionary in _shown_features:
		var height: float = f.get("height", 0.0)
		if height <= 0.0:
			continue
		var points: PackedVector2Array = f["points"]
		var radius: float = f["radius"]
		var offset := away * height
		match String(f["kind"]):
			"tree", "round":
				# The crown (or top) casts a round shadow, joined to the foot by the trunk's.
				var foot: Vector2 = to_page.call(points[0])
				var top: Vector2 = to_page.call(points[0] + offset * 0.85)
				var r := maxf(radius * scale, 2.0)
				draw_circle(top, r, colour)
				if f["kind"] == "round":
					var side := (top - foot).orthogonal().normalized() * r
					if side != Vector2.ZERO:
						draw_colored_polygon(PackedVector2Array([foot + side, top + side, top - side, foot - side]), colour)
			"building", "wall", "hedge":
				var corners := PackedVector2Array()
				var outline := points
				if f["kind"] != "building":
					var along := (points[1] - points[0]).normalized().orthogonal() * radius
					outline = PackedVector2Array([points[0] + along, points[1] + along, points[1] - along, points[0] - along])
				for p: Vector2 in outline:
					corners.append(to_page.call(p))
					corners.append(to_page.call(p + offset))
				var hull := Geometry2D.convex_hull(corners)
				if hull.size() >= 4:
					hull.remove_at(hull.size() - 1)  # convex_hull repeats the first point
					draw_colored_polygon(hull, colour)


## The old map-maker's tree: a scalloped crown (its shadow comes from _draw_shadows).
func _draw_tree(c: Vector2, r: float, seed: Vector2, fill: Color, line: Color) -> void:
	if r < 3.0:
		draw_circle(c, r, fill)
		return
	var bumps := 5.0 + floorf(_hash(seed) * 4.0)
	var turn := _hash(seed + Vector2(2.2, 6.1)) * TAU
	var crown := PackedVector2Array()
	for k: int in 40:
		var angle := turn + TAU * k / 40.0
		var scallop := sqrt(absf(sin(angle * bumps * 0.5)))
		crown.append(c + Vector2.from_angle(angle) * r * (0.8 + 0.2 * scallop))
	draw_colored_polygon(crown, fill)
	crown.append(crown[0])
	_hand_stroke(crown, seed, line, 1.0)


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
	# A small compass rose: four points, each half inked and half left as paper.
	var n := Vector2(size.x - 48, 62)
	var long := 26.0
	var short := 6.0
	var seed := Vector2(91.0, 17.0)
	_hand_arc(n, 15.0, 0.3, 0.3 + TAU * 1.05, seed, Color(INK, 0.7), 1.0)
	for k: int in 4:
		var dir := Vector2.from_angle(-PI * 0.5 + PI * 0.5 * k)
		var side := Vector2(-dir.y, dir.x)
		var tip := n + dir * (long if k == 0 else long * 0.75)
		draw_colored_polygon(PackedVector2Array([n, tip, n + (dir + side) * short * 0.7]), INK)
		_hand_stroke(PackedVector2Array([n, n + (dir - side) * short * 0.7, tip, n + (dir + side) * short * 0.7]),
				seed + dir, INK, 1.0)
	draw_string(font, n + Vector2(-5, -long - 6), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, INK)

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
