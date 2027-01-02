class_name ClinometerSketch
extends ToolPage
## The clinometer's page: measuring up and down hills.

const LOW := Vector2(38, 236)
const HIGH := Vector2(214, 134)


func tool_name() -> String:
	return "Grandfather's clinometer"


func heading() -> String:
	return "Taking the hill out of a hill"


func captions() -> Array[String]:
	var then := "and drive another." if SurveyMap.chain_keeps_tight() else "drive another, and pull the chain tight."
	return [
		"1.  Hook the chain to one stake, walk up (or down) the hill, " + then,
		"2.  Look back with the clinometer. It stands as high as the white band, so your eye runs level with the slope.",
		"3.  Put the cross-wires right on the white band. The string hangs straight down, and shows how steep it is.",
		"4.  A hump between them? Put a stake on top, and measure down each side."]


func _draw_picture(i: int) -> void:
	match i:
		0:
			_draw_slope()
			_draw_chain(_hook(LOW), _hook(HIGH))
			_draw_post(LOW)
			_draw_post(HIGH)
			_arrow(Vector2(92, 92), Vector2(150, 58))
		1:
			_draw_slope()
			_draw_post(LOW)
			_draw_tripod(HIGH)
			_dashed(_band(HIGH), _band(LOW))
			for foot: Vector2 in [LOW, HIGH]:
				var side := -22.0 if foot == LOW else 24.0
				_hand_line(foot + Vector2(side, -2), _band(foot) + Vector2(side, 0), foot, SIGHT, 2.0)
				for end: Vector2 in [foot + Vector2(side, -2), _band(foot) + Vector2(side, 0)]:
					draw_line(end - Vector2(5, 0), end + Vector2(5, 0), SIGHT, 2.0, true)
			_write(Vector2(92, 262), "same height")
		2: _draw_sight()
		3: _draw_hump()


func _draw_slope() -> void:
	_draw_ground(PackedVector2Array([Vector2(4, 240), LOW, HIGH, Vector2(252, 128)]))


func _arrow(from: Vector2, to: Vector2) -> void:
	_hand_line(from, to, from, SIGHT, 2.4)
	var back := (from - to).normalized() * 11.0
	for turn: float in [-0.6, 0.6]:
		draw_line(to, to + back.rotated(turn), SIGHT, 2.4, true)


## The clinometer on its legs, its eye as high as a stake's white band.
func _draw_tripod(foot: Vector2, grow: float = 1.0) -> void:
	var top := foot + Vector2(0, -46.5) * grow
	for leg: float in [-13.0, 2.0, 15.0]:
		draw_line(top, foot + Vector2(leg, 2.0) * grow, WOOD, 3.0 * grow, true)
	_draw_scale(top, 13.0 * grow, 0.0)


## The half-round scale, tipped by `tip` radians, with the string that always hangs straight down.
func _draw_scale(middle: Vector2, radius: float, tip: float) -> void:
	var plate := PackedVector2Array()
	for k: int in 25:
		plate.append(middle + Vector2.from_angle(tip + PI * k / 24.0) * radius)
	draw_colored_polygon(plate, BRASS)
	plate.append(plate[0])
	draw_polyline(plate, INK, 1.6, true)
	if radius > 30.0:
		for k: int in range(1, 18):
			var out := Vector2.from_angle(tip + PI * k / 18.0)
			var long := 0.78 if k % 3 == 0 else 0.88
			draw_line(middle + out * radius * long, middle + out * radius * 0.97, INK, 1.6, true)
	draw_line(middle, middle + Vector2(0, radius * 1.15), INK, 1.6, true)
	draw_circle(middle + Vector2(0, radius * 1.15), maxf(radius * 0.07, 2.0), INK)


## Through the sights: the cross-wires on the band, and the scale below.
func _draw_sight() -> void:
	var middle := Vector2(128, 82)
	var radius := 76.0
	draw_circle(middle, radius, Color(1, 1, 1, 0.35))
	draw_colored_polygon(PackedVector2Array([middle + Vector2(-6, -38), middle + Vector2(-2, -68), middle + Vector2(2, -68), middle + Vector2(6, -38)]), RED)
	draw_rect(Rect2(middle - Vector2(10, 40), Vector2(20, 5)), BRASS)
	draw_rect(Rect2(middle - Vector2(8, 35), Vector2(16, 95)), RED)
	draw_rect(Rect2(middle - Vector2(8, 9), Vector2(16, 18)), Color.WHITE)
	draw_line(middle - Vector2(radius, 0), middle + Vector2(radius, 0), INK, 1.8, true)
	draw_line(middle - Vector2(0, radius), middle + Vector2(0, radius), INK, 1.8, true)
	_hand_arc(middle, radius, 0.0, TAU, middle, INK, 4.0)
	_draw_scale(Vector2(128, 190), 72.0, deg_to_rad(18.0))


func _draw_hump() -> void:
	var ground := PackedVector2Array()
	for k: int in 11:
		var x := 4.0 + 24.8 * k
		ground.append(Vector2(x, 236.0 - 92.0 * pow(sin(PI * k / 10.0), 1.6)))
	_draw_ground(ground)
	var left := Vector2(30, 229)
	var right := Vector2(226, 229)
	var top := Vector2(128, 144)
	_draw_chain(_hook(left), _hook(top))
	_draw_chain(_hook(top), _hook(right))
	for foot: Vector2 in [left, right, top]:
		_draw_post(foot)
	_hand_arc(top - Vector2(0, 28), 40.0, 0.0, TAU, Vector2(9, 9), RED, 2.4)
	_draw_mark(Vector2(206, 110), true)


func _draw_tool() -> void:
	_draw_tripod(Vector2(0, 170), 6.0)
