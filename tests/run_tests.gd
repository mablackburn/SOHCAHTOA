extends SceneTree
## Automated checks for the math. Run from the project folder:
##   & "<console exe>" --headless --path . --script res://tests/run_tests.gd
## Exits with code 0 if everything passes, 1 if anything fails.

const Survey := preload("res://scripts/mapping/survey_math.gd")

var _failures: int = 0
var _checks: int = 0


func _init() -> void:
	_test_distances()
	_test_chain_readings()
	_test_fixing()
	_test_staff()
	_test_circles()
	_test_triangles()
	_test_connectivity()
	_test_bands()
	_test_distance_from_survey()
	_test_haze()
	_test_elbows()
	_test_tool_grid()
	_test_camera()
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _test_day() -> void:
	_check(is_equal_approx(DayMath.later(8.0, 60.0, 12.0, 2.0, 4.0), 9.0), "twelve hours of daylight in twelve minutes: one an hour")
	_check(is_equal_approx(DayMath.later(18.0, 120.0, 12.0, 2.0, 4.0), 20.0), "...and on into the sunset at its own pace")
	_check(absf(DayMath.later(8.0, 20.0 * 60.0, 12.0, 2.0, 4.0) - 8.0) < 0.001, "a whole day and night comes back to the same hour")
	_check(DayMath.later(23.0, 90.0, 12.0, 2.0, 4.0) < 5.0, "the night runs on past midnight")
	_check(DayMath.darkness(12.0) == 0.0 and DayMath.darkness(0.0) == 1.0 and is_equal_approx(DayMath.darkness(20.0), 0.5) and is_equal_approx(DayMath.darkness(6.0), 0.5), "light by day, dark by night, halfway as the sun crosses the horizon")
	for hour: float in [6.0, 20.0]:
		_check(absf(DayMath.light_direction(hour, 60.0).y) < 0.001, "the sun or the moon is on the horizon at %d" % int(hour))
	_check(DayMath.light_direction(8.0, 60.0).x > 0.0 and DayMath.light_direction(18.0, 60.0).x < 0.0, "it comes up in the east and goes down in the west")
	_check(absf(rad_to_deg(asin(DayMath.light_direction(13.0, 60.0).y)) - 60.0) < 0.01 and DayMath.light_direction(13.0, 60.0).z > 0.0, "highest in the south, as high as it's told")
	_check(DayMath.light_direction(1.0, 60.0).y > 0.8, "the moon is high in the middle of the night")
	_check(DayMath.as_clock(13.25) == "13:15", "the time in hours and minutes")


func _test_camera() -> void:
	_check(is_equal_approx(CameraMath.room_beside(6.0, 2.0, 0.0, 25.0), 2.0), "something straight behind stops the camera in full")
	_check(is_equal_approx(CameraMath.room_beside(6.0, 2.0, 25.0, 25.0), 6.0), "something at the edge of its look doesn't yet")
	var halfway := CameraMath.room_beside(6.0, 2.0, 12.5, 25.0)
	_check(halfway > 2.0 and halfway < 6.0, "in between, it's already coming in")
	_check(is_equal_approx(CameraMath.room_beside(6.0, 9.0, 0.0, 25.0), 6.0), "something further off than the camera doesn't matter")
	_check(CameraMath.glide(6.0, 0.0, 2.0, 0.0, 0.01).x == 2.0, "no time to take: there at once")
	var first := CameraMath.glide(6.0, 0.0, 2.0, 0.5, 1.0 / 60.0)
	_check(6.0 - first.x < 0.1, "it starts gently")
	var coarse := Vector2(6.0, 0.0)
	var fine := coarse
	for i: int in 15:
		coarse = CameraMath.glide(coarse.x, coarse.y, 2.0, 0.5, 1.0 / 30.0)
	for i: int in 60:
		fine = CameraMath.glide(fine.x, fine.y, 2.0, 0.5, 1.0 / 120.0)
	_check(absf(coarse.x - fine.x) < 0.001, "the same move at 30 and 120 frames a second")
	_check(fine.x > 2.0 and fine.x < 2.5, "most of the way after the time it's given, and never past")


func _test_page_light() -> void:
	_check(DayMath.page_light(0.0, 1.0, 0.4, 0.9, 0.6).is_equal_approx(Color.WHITE), "by day a page is plain, torch or not")
	var moon := DayMath.page_light(1.0, 0.0, 0.4, 0.9, 0.6)
	var flame := DayMath.page_light(1.0, 1.0, 0.4, 0.9, 0.6)
	_check(moon.get_luminance() < 0.45 and moon.b > moon.r, "by moonlight it's dark and bluish")
	_check(flame.get_luminance() > moon.get_luminance() and flame.r > flame.b, "by the torch it's brighter and warm")
	_check(DayMath.page_light(1.0, 1.0, 0.8, 0.3, 0.0).get_luminance() >= 0.75, "a torch never makes it darker")


func _test_seeing_range() -> void:
	_check(is_equal_approx(SurveyMath.seeing_range(0.0, 0.0, 80.0, 50.0, 20.0), 80.0), "by day, stakes show out to 80 m")
	_check(is_equal_approx(SurveyMath.seeing_range(1.0, 1.0, 80.0, 50.0, 20.0), 50.0), "at night by a light, out to 50 m")
	_check(is_equal_approx(SurveyMath.seeing_range(1.0, 0.0, 80.0, 50.0, 20.0), 20.0), "at night without one, a chain's length")
	_check(SurveyMath.seeing_range(0.5, 0.0, 80.0, 50.0, 20.0) < 80.0, "at dusk, less than by day")
	_check(is_equal_approx(SurveyMath.seeing_range(1.0, 1.0, 40.0, 50.0, 20.0), 40.0), "a light never beats daylight")
	var near := SurveyMath.brought_closer(Vector3(160, 2, 0), Vector3.ZERO, 2.0)
	_check(near.is_equal_approx(Vector3(80, 1, 0)), "a scope of 2 makes 160 m count as 80 m")
	_check(SurveyMath.brought_closer(Vector3(160, 2, 0), Vector3(5, 0, 0), 1.0).is_equal_approx(Vector3(5, 0, 0)), "no scope leaves the eye where it is")
	var half := tan(deg_to_rad(SurveyMath.magnified_fov(40.0, 2.0)) * 0.5)
	_check(is_equal_approx(half * 2.0, tan(deg_to_rad(20.0))), "twice as big shows half as much")


func _check(condition: bool, description: String) -> void:
	_checks += 1
	if condition:
		print("  ok   ", description)
	else:
		_failures += 1
		printerr("  FAIL ", description)


func _test_haze() -> void:
	var s := RevealSettings.new()
	s.haze_start = 30.0
	s.haze_end = 200.0
	s.haze_strength = 0.6
	s.haze_when_mapped = 0.1
	_check(s.haze_at(30.0, 0.0) == 0.0, "nothing near is hazy")
	_check(is_equal_approx(s.haze_at(500.0, 0.0), 0.6), "far off, the haze is at full strength before anything is mapped")
	_check(is_equal_approx(s.haze_now(0.5), 0.35), "half the island mapped clears half of it")
	_check(is_equal_approx(s.haze_now(1.0), 0.1), "the finished island keeps only a little")
	s.haze_strength = 0.0
	_check(s.haze_now(1.0) == 0.0, "mapping never adds haze")


func _test_tool_grid() -> void:
	var sizes := {&"bar": Vector2i(3, 1), &"square": Vector2i(2, 2), &"other_bar": Vector2i(3, 1), &"other_square": Vector2i(2, 2)}
	var grid := ToolGrid.new(Vector2i(3, 3), func(tool: StringName) -> Vector2i: return sizes[tool])
	_check(grid.place(&"bar", Vector2i(0, 1), false) and grid.tool_at(Vector2i(2, 1)) == &"bar", "a tool covers all its squares")
	_check(not grid.place(&"square", Vector2i(0, 0), false) and not grid.has(&"square"), "two tools can't share a square")
	_check(not grid.can_place(&"bar", Vector2i(1, 0), false), "a tool can't stick out of the pack")
	_check(grid.can_place(&"bar", Vector2i(0, 0), true) and grid.block(&"bar", true) == Vector2i(1, 3), "turned on its side it fits the other way, over where it was")
	_check(grid.in_the_way(&"square", Vector2i(0, 0), false) == ([&"bar"] as Array[StringName]), "what's in the way is known")
	_check(grid.add(&"square") and grid.has(&"bar"), "things are shifted round when that makes room")
	var before := grid.save_state()
	_check(not grid.add(&"other_square") and grid.save_state() == before, "two squares and a bar won't go in three by three, and nothing moves")
	grid.remove(&"square")
	_check(grid.add(&"other_bar") and not grid.add(&"square"), "two bars leave no room for a square")
	var chest := ToolGrid.new(Vector2i(2, 1), func(tool: StringName) -> Vector2i: return sizes[tool], true)
	_check(chest.add(&"bar") and chest.add(&"square") and chest.add(&"other_bar") and chest.add(&"other_square"), "the chest grows, so it always has room")


func _test_elbows() -> void:
	var shoulder := Vector3(0.2, 1.4, 0)
	var hand := Vector3(0.25, 1.0, 0.25)
	var elbow := ArmPose.elbow_for(shoulder, hand, Vector3(0, -1, -1), 0.27, 0.26)
	_check(is_equal_approx(elbow.distance_to(shoulder), 0.27) and absf(elbow.distance_to(hand) - 0.26) < 0.0001,
			"a bent arm keeps its bones' lengths")
	_check(elbow.z < shoulder.lerp(hand, 0.5).z, "...and bends to the side asked for")
	var far := ArmPose.elbow_for(shoulder, shoulder + Vector3(0, 0, 3), Vector3(0, -1, 0), 0.27, 0.26)
	_check(is_equal_approx(far.distance_to(shoulder), 0.27) and far.z > 0.25, "out of reach, the arm goes nearly straight")


func _test_distances() -> void:
	_check(is_equal_approx(Survey.ground_distance(Vector3(0, 0, 0), Vector3(3, 50, 4)), 5.0),
			"ground distance ignores height (3-4-5 triangle)")
	_check(is_equal_approx(Survey.slope_between(Vector3(0, 0, 0), Vector3(10, 2, 0)), 0.2),
			"slope is rise over run (2 up in 10 across = 0.2)")
	_check(is_equal_approx(Survey.distance_to_segment(Vector2(5, 3), Vector2(0, 0), Vector2(10, 0)), 3.0),
			"distance to the middle of a segment")
	_check(is_equal_approx(Survey.distance_to_segment(Vector2(13, 4), Vector2(0, 0), Vector2(10, 0)), 5.0),
			"distance past the end of a segment is to the end point")
	var a := Vector2(0, 0)
	var b := Vector2(10, 0)
	var c := Vector2(0, 10)
	_check(Survey.signed_distance_to_triangle(Vector2(2, 2), a, b, c) < 0.0, "inside a triangle is negative")
	_check(is_equal_approx(Survey.signed_distance_to_triangle(Vector2(5, -4), a, b, c), 4.0),
			"outside a triangle is the distance to its nearest edge")


func _test_chain_readings() -> void:
	var a := Vector3(0, 0, 0)
	var b := Vector3(12, 0, 0)
	var straight := PackedVector3Array([a, b])
	var tol := 0.5  # percent of the distance
	_check(is_equal_approx(Survey.chain_reading(straight, true, 0.5), 12.0), "a straight, tight chain reads the true distance")
	_check(Survey.is_good_reading(Survey.chain_length_along(straight, true, 0.5), a, b, tol), "...and that is a good measurement")

	var slack := Survey.chain_length_along(straight, false, Survey.sag_error(12.0))
	_check(slack > 12.0 and not Survey.is_good_reading(slack, a, b, tol), "a slack chain reads long: not a good measurement")

	# Bent round a tree at (6, 0, 2): the chain's path is longer than the straight line.
	var bent := Survey.chain_length_along(PackedVector3Array([a, Vector3(6, 0, 2), b]), true, 0.5)
	_check(not Survey.is_good_reading(bent, a, b, tol), "a chain kinked round an obstacle reads long: not good")

	# 20 m across, 6 m up: along the slope it reads ~20.9 m.
	var low := Vector3(0, 0, 0)
	var high := Vector3(20, 6, 0)
	var on_slope := Survey.chain_length_along(PackedVector3Array([low, high]), true, 0.5)
	_check(not Survey.is_good_reading(on_slope, low, high, tol), "a chain laid along a steep slope reads long: not good")
	var hill_angle := Survey.elevation_angle(low, high)
	_check(is_equal_approx(rad_to_deg(Survey.elevation_angle(Vector3.ZERO, Vector3(10, 10, 0))), 45.0), "10 up in 10 across is a 45 degree angle")
	_check(is_equal_approx(Survey.elevation_angle(high, low), -hill_angle), "looking down the hill gives the same angle, downward")
	_check(is_equal_approx(Survey.flat_distance(on_slope, hill_angle), 20.0), "chain length x cos(slope angle) is the distance on the map")
	_check(is_equal_approx(Survey.flat_distance(on_slope, -hill_angle), 20.0), "...from the top of the hill too")
	_check(Survey.flat_distance(12.0, Survey.NOT_SIGHTED) == 12.0, "without a sighting, the chain's length is used as it is")
	var gentle := Survey.chain_length_along(PackedVector3Array([low, Vector3(20, 1, 0)]), true, 0.5)
	_check(Survey.is_good_reading(gentle, low, Vector3(20, 1, 0), tol), "a gentle (5%) slope is within tolerance")
	var short_steep := Survey.chain_length_along(PackedVector3Array([low, Vector3(5, 1, 0)]), true, 0.5)
	_check(not Survey.is_good_reading(short_steep, low, Vector3(5, 1, 0), tol), "a short chain on a 20% slope is not good either")
	_check(absf(Survey.max_chain_slope(0.5) - 0.1) < 0.002, "0.5% tolerance allows about a 10% slope")

	# What Grandfather says went wrong.
	var sag := Survey.sag_error(12.0)
	var none := Survey.NOT_SIGHTED
	var bent_path := PackedVector3Array([a, Vector3(6, 0, 2), b])
	var hill_path := PackedVector3Array([low, high])
	_check(Survey.reading_fault(straight, true, sag, none, a, b, tol) == Survey.ReadingFault.NONE, "a good reading has no fault")
	_check(Survey.reading_fault(straight, false, sag, none, a, b, tol) == Survey.ReadingFault.SLACK, "a loose chain on flat ground: slack")
	_check(Survey.reading_fault(bent_path, true, sag, none, a, b, tol) == Survey.ReadingFault.BENT, "a chain round a tree: bent")
	_check(Survey.reading_fault(hill_path, true, sag, none, low, high, tol) == Survey.ReadingFault.SLOPE, "a tight chain up a hill: slope")
	_check(Survey.reading_fault(hill_path, false, sag, none, low, high, tol) == Survey.ReadingFault.SLOPE, "a loose chain up a hill: still the slope, since tightening wouldn't help")
	_check(Survey.reading_fault(hill_path, true, sag, hill_angle, low, high, tol) == Survey.ReadingFault.NONE, "with the slope sighted the hill is no fault")
	_check(Survey.reading_fault(hill_path, false, sag, hill_angle, low, high, tol) == Survey.ReadingFault.SLACK, "slope sighted but the chain loose: slack")
	_check(Survey.reading_fault(hill_path, true, sag, hill_angle + deg_to_rad(3.0), low, high, tol) == Survey.ReadingFault.AIM, "sighted 3 degrees off the mark: aim")
	_check(Survey.reading_fault(hill_path, true, sag, hill_angle + deg_to_rad(0.3), low, high, tol) == Survey.ReadingFault.NONE, "a third of a degree off is close enough on a 30% slope")
	var bent_up := PackedVector3Array([low, Vector3(10, 3, 4), high])
	_check(Survey.reading_fault(bent_up, true, sag, hill_angle, low, high, tol) == Survey.ReadingFault.BENT, "slope sighted but the chain caught on something: bent")
	_check(Survey.blocked_sight_fault(Survey.ReadingFault.NONE, Survey.ReadingFault.SLOPE, false) == Survey.ReadingFault.BLOCKED, "the right angle guessed through a tree: blocked")
	_check(Survey.blocked_sight_fault(Survey.ReadingFault.AIM, Survey.ReadingFault.SLOPE, false) == Survey.ReadingFault.BLOCKED, "a wrong guess through a tree: blocked, not aim")
	_check(Survey.blocked_sight_fault(Survey.ReadingFault.NONE, Survey.ReadingFault.SLOPE, true) == Survey.ReadingFault.HUMP, "the ground itself in the way: hump")
	_check(Survey.blocked_sight_fault(Survey.ReadingFault.NONE, Survey.ReadingFault.NONE, false) == Survey.ReadingFault.NONE, "blocked on level ground: the chain is right by itself")
	_check(Survey.blocked_sight_fault(Survey.ReadingFault.SLACK, Survey.ReadingFault.SLOPE, false) == Survey.ReadingFault.SLACK, "blocked with a loose chain: the chain comes first")
	# A mark at the same height on both stakes keeps the sight line parallel to the slope.
	var mark := Vector3(0, 1.5, 0)
	_check(is_equal_approx(Survey.elevation_angle(low + mark, high + mark), hill_angle), "equal mark heights: the sighted angle is the slope's angle")

	# Flat ends, a 2 m hump in the middle: laid over the ground, the chain reads long.
	var hump := func(x: float, _z: float) -> float: return 2.0 * maxf(0.0, 1.0 - absf(x - 10.0) / 5.0)
	var over_hump := Survey.drape_over_ground(PackedVector3Array([Vector3(0, 0.5, 0), Vector3(20, 0.5, 0)]), hump, 0.3)
	_check(not Survey.is_good_reading(Survey.chain_length_along(over_hump, true, 0.5), Vector3.ZERO, Vector3(20, 0, 0), tol),
			"a chain laid over a hump between flat ends reads long: not good")
	_check(Survey.reading_fault(over_hump, true, sag, Survey.NOT_SIGHTED, Vector3.ZERO, Vector3(20, 0, 0), tol) == Survey.ReadingFault.HUMP, "...and Grandfather blames the hump, not a slope")
	_check(Survey.reading_fault(over_hump, true, sag, 0.0, Vector3.ZERO, Vector3(20, 0, 0), tol) == Survey.ReadingFault.HUMP, "...sighting it well doesn't help")
	var flat := Survey.drape_over_ground(PackedVector3Array([Vector3(0, 1, 0), Vector3(20, 1, 0)]), func(_x: float, _z: float) -> float: return 0.0, 0.3)
	_check(is_equal_approx(Survey.chain_length_along(flat, true, 0.5), 20.0), "on flat ground, laying it on the ground changes nothing")


func _test_fixing() -> void:
	# Landmarks 0 and 1, 20 m apart. Stake 2 off to the side; stake 3 in line with both.
	var positions := PackedVector3Array([Vector3(0, 0, 0), Vector3(20, 0, 0), Vector3(10, 0, 12), Vector3(30, 0, 0)])
	var known: Array[bool] = [true, true, false, false]
	var one: Array[Vector2i] = [Vector2i(0, 2)]
	_check(not Survey.fixed_stations(positions, known, one, 20.0)[2], "one measurement doesn't fix a stake")
	var two: Array[Vector2i] = [Vector2i(0, 2), Vector2i(1, 2)]
	var fixed := Survey.fixed_stations(positions, known, two, 20.0)
	_check(fixed[2], "measurements from two known points fix a stake")
	var in_line: Array[Vector2i] = [Vector2i(0, 3), Vector2i(1, 3)]
	_check(not Survey.fixed_stations(positions, known, in_line, 20.0)[3], "two known points in line with the stake don't fix it (no angle)")
	# Stake 3 measured from fixed stake 2 and landmark 1: fixed in a second round.
	var chained: Array[Vector2i] = [Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 3), Vector2i(1, 3)]
	positions[3] = Vector3(28, 0, 14)
	_check(Survey.fixed_stations(positions, known, chained, 20.0)[3], "a fixed stake can help fix the next one")

	var sides: Array[Vector2i] = [Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 2)]
	var mapped := Survey.mapped_triangles(4, fixed, sides)
	_check(mapped.size() == 1 and mapped[0] == Vector3i(0, 1, 2), "a triangle of fixed points with known sides is mapped")

	# Grandfather's "swing like a gate": triangle 0-1-2 by how many corners are fixed.
	var one_corner: Array[bool] = [true, false, false, false]
	var two_corners: Array[bool] = [true, true, false, false]
	var no_corner: Array[bool] = [false, false, false, false]
	_check(Survey.closes_hanging_triangle(2, 1, sides, one_corner), "closing a triangle with one fixed corner: it hangs")
	_check(not Survey.closes_hanging_triangle(1, 2, two, one_corner), "...not while a side is missing")
	_check(not Survey.closes_hanging_triangle(1, 2, sides, two_corners), "...not with two corners fixed")
	_check(not Survey.closes_hanging_triangle(1, 2, sides, no_corner), "...not with none fixed: there's nothing to hang from")
	var unfixed: Array[bool] = [true, true, false, false]
	_check(Survey.mapped_triangles(4, unfixed, sides).is_empty(), "a triangle with an unfixed corner is not mapped")

	_test_enclosed()


## The staff: straight lines and right angles pin points down along with chain readings.
func _test_staff() -> void:
	# Bank stakes 0 and 1 are known; 2 is a pole across the river, 30 m off, square to 0-1 at 0.
	var p := PackedVector3Array([Vector3(0, 0, 0), Vector3(12, 0, 0), Vector3(0, 4, -30), Vector3(5, 0, 0), Vector3(14, 0, 5)])
	var known: Array[bool] = [true, true, false, false, true]
	var none: Array[Vector2i] = []
	_check(is_zero_approx(Survey.sighting_error(p[0], p[1], p[2], 3)), "the pole is a quarter turn left of the bank line, whatever its height")
	_check(is_equal_approx(absf(Survey.sighting_error(p[0], p[1], p[2], 0)), PI * 0.5), "...and a right angle away from straight on")
	_check(is_zero_approx(Survey.sighting_error(p[3], p[0], p[1], 2)), "a stake between two others has them straight ahead and straight behind")
	var one: Array[Vector4i] = [Vector4i(0, 1, 2, 3)]
	_check(not Survey.fixed_stations(p, known, none, 20.0, one)[2], "one sighting doesn't fix the pole")
	var twice: Array[Vector4i] = [Vector4i(0, 1, 2, 3), Vector4i(0, 4, 2, 0)]
	_check(not Survey.fixed_stations(p, known, none, 20.0, twice)[2], "two sightings from the same stand are the same line")
	var crossing: Array[Vector4i] = [Vector4i(0, 1, 2, 3), Vector4i(1, 4, 2, 2)]
	_check(Survey.fixed_stations(p, known, none, 20.0, crossing)[2], "sightings from two stands cross at the pole and fix it")
	_check(not Survey.fixed_stations(p, known, none, 30.0, crossing)[2], "...unless they cross too thinly")
	var chained: Array[Vector2i] = [Vector2i(0, 3)]
	var in_line: Array[Vector4i] = [Vector4i(3, 0, 1, 2)]
	_check(Survey.fixed_stations(p, known, chained, 20.0, in_line)[3], "standing in line with two stakes, one chain reading fixes the stand")
	_check(not Survey.fixed_stations(p, known, chained, 20.0)[3], "...the chain reading alone doesn't")
	# A stand seeing 0 and 1 at a right angle is on the circle through both.
	p[3] = Vector3(6, 0, 6)
	var square: Array[Vector4i] = [Vector4i(3, 0, 1, 3)]
	_check(is_zero_approx(Survey.sighting_error(p[3], p[0], p[1], 1)), "0 and 1 are square to each other from (6, 6)")
	_check(Survey.fixed_stations(p, known, chained, 20.0, square)[3], "a right angle between two stakes and one reading fixes the stand")
	var hits := Survey.line_circle_intersections(Vector2(0, 3), Vector2.RIGHT, Vector2.ZERO, 5.0)
	_check(hits.size() == 2 and is_equal_approx(absf(hits[0].x), 4.0), "a line crosses a circle where 3-4-5 says")
	_check(Survey.line_circle_intersections(Vector2(0, 6), Vector2.RIGHT, Vector2.ZERO, 5.0).is_empty(), "...or misses it")


## Explore mode: shapes closed all the way round by measured sides fill in; open ones don't.
func _test_enclosed() -> void:
	var square := PackedVector3Array([Vector3(0, 0, 0), Vector3(10, 0, 0), Vector3(10, 0, 10), Vector3(0, 0, 10)])
	var all_fixed: Array[bool] = [true, true, true, true]
	# A house blocks both diagonals of the patch: only its four sides are measured.
	var ring: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 3), Vector2i(0, 3)]
	_check(Survey.mapped_triangles(4, all_fixed, ring).is_empty(), "every-side rule: a patch without a diagonal isn't mapped")
	_check(Survey.enclosed_triangles(square, all_fixed, ring).size() == 2, "Explore: a closed four-sided patch fills (as two triangles)")
	var some_unfixed: Array[bool] = [true, true, false, true]
	_check(Survey.enclosed_triangles(square, some_unfixed, ring).is_empty(), "Explore: an unfixed corner leaves the patch blank")
	# Two sides meeting at a corner, like a stake measured to one founding corner whose
	# founding side is known: open, so nothing fills.
	var fan: Array[Vector2i] = [Vector2i(0, 1), Vector2i(0, 3)]
	_check(Survey.enclosed_triangles(square, all_fixed, fan).is_empty(), "Explore: two sides meeting at a corner don't fill")
	# With a measured diagonal, the two small triangles are used, not the outer ring too.
	var with_diagonal: Array[Vector2i] = ring.duplicate()
	with_diagonal.append(Vector2i(0, 2))
	_check(Survey.enclosed_triangles(square, all_fixed, with_diagonal).size() == 2, "Explore: a measured diagonal gives just its two triangles")
	# A bow tie (sides crossing) isn't a shape anyone can fill.
	var bow_tie: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 3), Vector2i(2, 3), Vector2i(0, 2)]
	_check(Survey.enclosed_triangles(square, all_fixed, bow_tie).is_empty(), "Explore: a ring whose sides cross doesn't fill")
	# A five-sided ring fills too.
	var pentagon := PackedVector3Array([Vector3(0, 0, 0), Vector3(10, 0, 0), Vector3(14, 0, 8), Vector3(5, 0, 14), Vector3(-4, 0, 8)])
	var five_ring: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 3), Vector2i(3, 4), Vector2i(0, 4)]
	var five_fixed: Array[bool] = [true, true, true, true, true]
	_check(Survey.enclosed_triangles(pentagon, five_fixed, five_ring).size() == 3, "Explore: a closed five-sided shape fills (as three triangles)")
	# Four small squares round a middle stake: the outer ring of eight adds nothing.
	var grid := PackedVector3Array()
	var grid_fixed: Array[bool] = []
	var grid_sides: Array[Vector2i] = []
	for i: int in 9:
		grid.append(Vector3(i % 3, 0, i / 3) * 10.0)
		grid_fixed.append(true)
		if i % 3 < 2:
			grid_sides.append(Vector2i(i, i + 1))
		if i < 6:
			grid_sides.append(Vector2i(i, i + 3))
	_check(Survey.enclosed_triangles(grid, grid_fixed, grid_sides).size() == 8, "Explore: a ring round land that's already filled adds nothing")
	_test_completion()
	_test_day()
	_test_seeing_range()
	_test_page_light()


## Map completion: covered area, and how much sky it opens.
func _test_completion() -> void:
	var founding := PackedVector2Array([Vector2(-12, -8), Vector2(20, -8), Vector2(-12, 16)])
	var island := Rect2(-200, -200, 400, 400)
	var one: Array[PackedVector2Array] = [founding]
	var area := Survey.covered_area(one, island)
	_check(absf(area - 384.0) < 20.0, "the founding triangle covers about 384 m² (got %.0f)" % area)
	var twice: Array[PackedVector2Array] = [founding, founding]
	_check(Survey.covered_area(twice, island) == area, "overlapping triangles count once")
	var outside: Array[PackedVector2Array] = [PackedVector2Array([Vector2(300, 300), Vector2(320, 300), Vector2(300, 320)])]
	_check(Survey.covered_area(outside, island) == 0.0, "land off the island doesn't count")
	_check(Survey.point_in_triangles(Vector2(-4, 0), one) and not Survey.point_in_triangles(Vector2(30, 30), one), "points inside and outside mapped land")
	_check(is_equal_approx(rad_to_deg(Survey.sky_reveal_elevation(0.5)), 45.0), "50% complete opens the sky down to 45°")
	_check(is_equal_approx(rad_to_deg(Survey.sky_reveal_elevation(0.0)), 90.0), "0% complete: only straight up")
	_check(is_equal_approx(Survey.sky_reveal_elevation(1.0), 0.0), "100% complete: sky down to the horizon")
	_check(Survey.ground_colour(1.0, Color.GREEN, Color.GRAY) == Color.GREEN, "flat ground is grass on the map")
	_check(Survey.ground_colour(0.6, Color.GREEN, Color.GRAY) == Color.GRAY, "steep ground is rock on the map")


func _test_circles() -> void:
	var hits := Survey.circle_intersections(Vector2(0, 0), 5.0, Vector2(8, 0), 5.0)
	_check(hits.size() == 2 and is_equal_approx(hits[0].x, 4.0) and is_equal_approx(absf(hits[0].y), 3.0),
			"two arcs cross where a 3-4-5 triangle says they should")
	_check(Survey.circle_intersections(Vector2(0, 0), 2.0, Vector2(10, 0), 2.0).is_empty(), "arcs too short to meet don't cross")


func _test_triangles() -> void:
	# Square 0-1-2-3 with one diagonal 0-2: two triangles.
	var links: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 3), Vector2i(0, 3), Vector2i(0, 2)]
	var tris := Survey.find_triangles(4, links)
	_check(tris.size() == 2 and tris.has(Vector3i(0, 1, 2)) and tris.has(Vector3i(0, 2, 3)),
			"three mutually linked stations make a triangle")
	var chain: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 2)]
	_check(Survey.find_triangles(3, chain).is_empty(), "a chain without a closing link has no triangle")


func _test_connectivity() -> void:
	# Chain 0-1-2 with 0 as the town root; 3-4 linked to each other but not to the town.
	var chain: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 2), Vector2i(3, 4)]
	var roots: Array[bool] = [true, false, false, false, false]
	var expected: Array[bool] = [true, true, true, false, false]
	_check(Survey.connected_to_roots(5, chain, roots) == expected,
			"stations linked back to the town are connected; a separate cluster is not")
	var no_roots: Array[bool] = [false, false, false, false, false]
	_check(not Survey.connected_to_roots(5, chain, no_roots).has(true), "with no town station, nothing is connected")

	# Stakes 1 and 2 pulled up; 1 was fixed first, 2 wasn't.
	var pulled: Array[bool] = [false, true, true, false, false]
	var fixed: Array[bool] = [true, true, false, false, false]
	var kept := Survey.drop_lost_links(chain, pulled, fixed)
	_check(kept.has(Vector2i(0, 1)) and not kept.has(Vector2i(1, 2)) and kept.has(Vector2i(3, 4)),
			"a stake pulled before it was fixed loses its links; a fixed one keeps them")

	# Triangle 0-1-2 hanging off fixed stake 0, with side 1-2 measured wrong.
	var sides: Array[Vector2i] = [Vector2i(0, 1), Vector2i(0, 2)]
	var wrong: Array[Vector2i] = [Vector2i(1, 2)]
	var standing: Array[bool] = [false, false, false]
	var only_first: Array[bool] = [true, false, false]
	var doubtful := Survey.doubtful_stations(wrong, standing, only_first)
	_check(doubtful == ([false, true, true] as Array[bool]), "a wrong reading puts both its unfixed stakes in doubt")
	_check(Survey.drop_links_at(sides, doubtful).is_empty(), "...so the good readings to them show nothing either")
	var from_fixed: Array[Vector2i] = [Vector2i(0, 2)]
	_check(Survey.doubtful_stations(from_fixed, standing, only_first) == ([false, false, true] as Array[bool]), "a fixed stake is never in doubt; the new one is")
	var second_pulled: Array[bool] = [false, false, true]
	_check(not Survey.doubtful_stations(wrong, second_pulled, only_first).has(true), "pulling up the far stake clears the doubt, since it can't be measured again")


## What decides whether islanders can see the way.
func _test_distance_from_survey() -> void:
	var tris: Array[PackedVector2Array] = [PackedVector2Array([Vector2(0, 0), Vector2(10, 0), Vector2(0, 10)])]
	var links: Array[PackedVector2Array] = [PackedVector2Array([Vector2(20, 0), Vector2(40, 0)])]
	var none: Array[PackedVector2Array] = []
	_check(Survey.distance_from_survey(Vector2(2, 2), tris, links, 0.5) == 0.0, "inside a mapped triangle is no distance from the survey")
	_check(is_equal_approx(Survey.distance_from_survey(Vector2(5, -4), tris, links, 0.5), 4.0), "beside a triangle: the distance to its edge")
	_check(is_equal_approx(Survey.distance_from_survey(Vector2(30, 2), tris, links, 0.5), 4.0), "beside a link: its distance over the link's reach scale")
	_check(Survey.distance_from_survey(Vector2(0, 0), none, none, 1.0) == INF, "with nothing surveyed, everywhere is out of reach")


func _test_bands() -> void:
	_check(Survey.band_at(0.0, 1.0, 3.0, 6.0) == Survey.Band.FULL, "inside a triangle (distance 0) is FULL")
	_check(Survey.band_at(2.0, 1.0, 3.0, 6.0) == Survey.Band.FADED, "inside faded reach is FADED")
	_check(Survey.band_at(5.0, 1.0, 3.0, 6.0) == Survey.Band.SKETCHED, "inside sketch reach is SKETCHED")
	_check(Survey.band_at(9.0, 1.0, 3.0, 6.0) == Survey.Band.BLANK, "beyond everything is BLANK")
