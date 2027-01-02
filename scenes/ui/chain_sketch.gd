class_name ChainSketch
extends ToolPage
## The chain's page: an honest way to measure with it.

const KNOWN_LEFT := Vector2(56, 232)
const KNOWN_RIGHT := Vector2(200, 232)
const NEW_STAKE := Vector2(128, 84)


func tool_name() -> String:
	return "The old well chain"


func heading() -> String:
	return "An honest measure with a well chain"


func captions() -> Array[String]:
	var first := "1.  Hook it to a stake you're sure of, and pull it tight before you read it. Hanging loose, it measures its own droop."
	if SurveyMap.chain_keeps_tight():
		first = "1.  Hook it over the red point of a stake you're sure of. Stakes and stones all have the same one, right over the middle."
	return [
		first,
		"2.  Keep it clear of corners. Bent round a house, it measures the way round, not the way across.",
		"3.  Measure to the new stake from a second one you're sure of. Now there's only one spot it can be.",
		"4.  Keep to flat ground. Laid up a hill it reads too long, for a map is measured on the level."]


func _draw_picture(i: int) -> void:
	match i:
		0:
			if SurveyMap.chain_keeps_tight():
				_draw_side(190.0, 0.0)
				for foot: float in [26.0, 230.0]:
					_hand_arc(_hook(Vector2(foot, 190)), 17.0, 0.0, TAU, Vector2(foot, 9), RED, 2.4)
			else:
				_draw_side(116.0, 26.0)
				_draw_side(262.0, 0.0)
		1: _draw_corners()
		2: _draw_two_measures()
		3: _draw_hill()


## Two stakes and the chain between them, hanging `droop` lower in the middle.
func _draw_side(ground: float, droop: float) -> void:
	_draw_ground(PackedVector2Array([Vector2(4, ground), Vector2(252, ground)]))
	var left := Vector2(26, ground)
	var right := Vector2(230, ground)
	var chain := PackedVector2Array()
	for k: int in 13:
		var u := k / 12.0
		chain.append(_hook(left).lerp(_hook(right), u) + Vector2(0, droop * 4.0 * u * (1.0 - u)))
	_draw_chain_along(chain)
	_draw_post(left)
	_draw_post(right)
	_draw_mark(Vector2(128, ground - 86), droop == 0.0)


## From above: the chain caught round a house, and a clear line past it.
func _draw_corners() -> void:
	_draw_house(Rect2(92, 46, 72, 60))
	_draw_chain_along(PackedVector2Array([Vector2(24, 96), Vector2(86, 40), Vector2(170, 40), Vector2(232, 96)]))
	_draw_house(Rect2(92, 204, 72, 60))
	_draw_chain(Vector2(24, 184), Vector2(232, 184))
	for stake: Vector2 in [Vector2(24, 96), Vector2(232, 96), Vector2(24, 184), Vector2(232, 184)]:
		_draw_stake(stake)
	_draw_mark(Vector2(128, 18), false)
	_draw_mark(Vector2(128, 162), true)


func _draw_house(walls: Rect2) -> void:
	draw_rect(walls, Color(WOOD, 0.35))
	var corners := PackedVector2Array([walls.position, Vector2(walls.end.x, walls.position.y), walls.end, Vector2(walls.position.x, walls.end.y)])
	for k: int in 4:
		_hand_line(corners[k], corners[(k + 1) % 4], corners[k], INK, 1.8, 3.0)
	_hand_line(Vector2(walls.position.x, walls.get_center().y), Vector2(walls.end.x, walls.get_center().y), walls.position, FAINT, 1.4)


func _draw_two_measures() -> void:
	_hand_line(KNOWN_LEFT, KNOWN_RIGHT, Vector2(4, 8), INK, 1.4)
	for known: Vector2 in [KNOWN_LEFT, KNOWN_RIGHT]:
		_draw_chain(known, NEW_STAKE)
		# Everywhere that far from this one.
		var angle := (NEW_STAKE - known).angle()
		_hand_arc(known, known.distance_to(NEW_STAKE), angle - 0.42, angle + 0.42, known, SIGHT, 1.8)
		_draw_stake(known)
	_draw_stake(NEW_STAKE)
	_hand_arc(NEW_STAKE, 17.0, 0.0, TAU, Vector2(9, 9), RED, 2.4)
	_write(Vector2(70, 262), "sure of these")


func _draw_hill() -> void:
	var low := Vector2(38, 212)
	var high := Vector2(214, 110)
	_draw_ground(PackedVector2Array([Vector2(4, 216), low, high, Vector2(252, 104)]))
	_draw_chain(_hook(low), _hook(high))
	_draw_post(low)
	_draw_post(high)
	_draw_mark(Vector2(104, 72), false)
	# What the map wants: straight across, on the level.
	for x: float in [low.x, high.x]:
		_dashed(Vector2(x, 226), Vector2(x, 250))
	_hand_line(Vector2(low.x, 250), Vector2(high.x, 250), Vector2(2, 5), SIGHT, 2.2)
	_write(Vector2(84, 272), "on the map")


## The chain in a coil, with its ring and the brass tags.
func _draw_tool() -> void:
	for ring: int in 4:
		var radius := 74.0 + ring * 13.0
		var links := roundi(radius * TAU / 15.0)
		for k: int in links:
			var angle := TAU * k / links + ring * 0.2
			var middle := Vector2.from_angle(angle) * radius
			var along := Vector2.from_angle(angle + PI * 0.5)
			var loop := PackedVector2Array()
			for j: int in 13:
				var round_it := TAU * j / 12.0
				loop.append(middle + along * cos(round_it) * 9.0 + along.orthogonal() * sin(round_it) * 4.0)
			draw_polyline(loop, INK, 1.6, true)
	_draw_chain_along(PackedVector2Array([Vector2(113, 20), Vector2(150, 70), Vector2(196, 84)]))
	draw_arc(Vector2(210, 88), 13.0, 0.0, TAU, 24, INK, 3.0, true)
	for angle: float in [0.9, 2.3, 4.0]:
		var at := Vector2.from_angle(angle) * 118.0
		draw_line(at, at + Vector2(0, 14), INK, 1.4, true)
		draw_rect(Rect2(at + Vector2(-7, 14), Vector2(14, 20)), BRASS)
		draw_rect(Rect2(at + Vector2(-7, 14), Vector2(14, 20)), INK, false, 1.4)
