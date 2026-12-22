extends SceneTree
## Automated checks for the math. Run from the project folder:
##   & "<console exe>" --headless --path . --script res://tests/run_tests.gd
## Exits with code 0 if everything passes, 1 if anything fails.

const Survey := preload("res://scripts/mapping/survey_math.gd")

var _failures: int = 0
var _checks: int = 0


func _init() -> void:
	_test_distances()
	_test_links()
	_test_triangles()
	_test_connectivity()
	_test_bands()
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, description: String) -> void:
	_checks += 1
	if condition:
		print("  ok   ", description)
	else:
		_failures += 1
		printerr("  FAIL ", description)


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


func _test_links() -> void:
	var positions := PackedVector3Array([Vector3(0, 0, 0), Vector3(10, 0, 0), Vector3(50, 0, 0)])
	var links := Survey.find_links(positions, 15.0)
	_check(links.size() == 1 and links[0] == Vector2i(0, 1), "only stations within range are linked")
	_check(Survey.find_links(PackedVector3Array(), 15.0).is_empty(), "no stations, no links")

	var hill := PackedVector3Array([Vector3(0, 0, 0), Vector3(10, 5, 0)])
	_check(Survey.find_links(hill, 15.0, 0.1).is_empty(), "too steep to link without a height tool")
	_check(Survey.find_links(hill, 15.0).size() == 1, "links across slopes once slope is unlimited")
	var steep := Survey.find_steep_pairs(hill, 15.0, 0.1)
	_check(steep.size() == 1 and steep[0] == Vector2i(0, 1), "steep pairs are reported")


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


func _test_bands() -> void:
	_check(Survey.band_at(0.0, 1.0, 3.0, 6.0) == Survey.Band.FULL, "inside a triangle (distance 0) is FULL")
	_check(Survey.band_at(2.0, 1.0, 3.0, 6.0) == Survey.Band.FADED, "inside faded reach is FADED")
	_check(Survey.band_at(5.0, 1.0, 3.0, 6.0) == Survey.Band.SKETCHED, "inside sketch reach is SKETCHED")
	_check(Survey.band_at(9.0, 1.0, 3.0, 6.0) == Survey.Band.BLANK, "beyond everything is BLANK")
