class_name HandDrawnPage
extends Control
## A sheet of old paper to draw on by hand: the paper itself, and lines that wander a little
## like a person's. The map page and Grandfather's sketch are both drawn on one.
## Wobbles are seeded from the points given, so a drawing never shimmers between frames.

const PAPER := Color(0.93, 0.89, 0.78)
const INK := Color(0.2, 0.16, 0.12)

var _paper: ColorRect


## The paper, drawn behind everything on the page. Call once, from _ready().
func _add_paper() -> void:
	_paper = ColorRect.new()
	_paper.name = "Paper"
	_paper.show_behind_parent = true
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var paper_material := ShaderMaterial.new()
	paper_material.shader = preload("res://scenes/ui/map_paper.gdshader")
	_paper.material = paper_material
	add_child(_paper)
	resized.connect(_on_resized)
	_update_paper()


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

## A steady number in [0, 1) from a point, for wobbles that never change between frames.
static func _hash(p: Vector2) -> float:
	return fposmod(sin(p.dot(Vector2(12.9898, 78.233))) * 43758.5453, 1.0)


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
