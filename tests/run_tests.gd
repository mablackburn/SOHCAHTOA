extends SceneTree
## Automated checks for the math. Run from the project folder:
##   & "<console exe>" --headless --path . --script res://tests/run_tests.gd
## Exits with code 0 if everything passes, 1 if anything fails.

const Survey := preload("res://scripts/mapping/survey_math.gd")

var _failures: int = 0
var _checks: int = 0


func _init() -> void:
	_test_ground_distance()
	_test_links()
	_test_strength()
	_test_effective_distance()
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


func _test_ground_distance() -> void:
	_check(is_equal_approx(Survey.ground_distance(Vector3(0, 0, 0), Vector3(3, 50, 4)), 5.0),
			"ground distance ignores height (3-4-5 triangle)")


func _test_links() -> void:
	var positions := PackedVector3Array([Vector3(0, 0, 0), Vector3(10, 0, 0), Vector3(50, 0, 0)])
	var links := Survey.find_links(positions, 15.0)
	_check(links.size() == 1 and links[0] == Vector2i(0, 1), "only stations within range are linked")
	var counts := Survey.link_counts(positions.size(), links)
	_check(counts[0] == 1 and counts[1] == 1 and counts[2] == 0, "link counts per station")
	_check(Survey.find_links(PackedVector3Array(), 15.0).is_empty(), "no stations, no links")

	# Chain 0-1-2 with 0 as the town root; 3-4 linked to each other but not to the town.
	var chain: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 2), Vector2i(3, 4)]
	var roots: Array[bool] = [true, false, false, false, false]
	var connected := Survey.connected_to_roots(5, chain, roots)
	var expected: Array[bool] = [true, true, true, false, false]
	_check(connected == expected,
			"stations linked back to the town are connected; a separate cluster is not")
	var no_roots: Array[bool] = [false, false, false, false, false]
	_check(not Survey.connected_to_roots(5, chain, no_roots).has(true), "with no town station, nothing is connected")


func _test_strength() -> void:
	_check(is_equal_approx(Survey.station_strength(0, 0.6, 0.25, 2.0), 0.6), "unlinked station has base strength")
	_check(is_equal_approx(Survey.station_strength(2, 0.6, 0.25, 2.0), 1.1), "each link adds strength")
	_check(is_equal_approx(Survey.station_strength(20, 0.6, 0.25, 2.0), 2.0), "strength is capped")


func _test_effective_distance() -> void:
	var positions := PackedVector3Array([Vector3(0, 0, 0), Vector3(20, 0, 0)])
	var strengths := PackedFloat32Array([1.0, 2.0])
	_check(is_equal_approx(Survey.effective_distance(Vector3(4, 0, 0), positions, strengths), 4.0),
			"near a strength-1 station, effective distance = real distance")
	_check(is_equal_approx(Survey.effective_distance(Vector3(14, 0, 0), positions, strengths), 3.0),
			"a stronger station 'feels' closer (6 m / strength 2 = 3)")
	_check(Survey.effective_distance(Vector3.ZERO, PackedVector3Array(), PackedFloat32Array()) == INF,
			"no stations means infinitely far")


func _test_bands() -> void:
	_check(Survey.band_at(3.0, 6.0, 12.0, 20.0) == Survey.Band.FULL, "inside full reach is FULL")
	_check(Survey.band_at(10.0, 6.0, 12.0, 20.0) == Survey.Band.FADED, "inside faded reach is FADED")
	_check(Survey.band_at(15.0, 6.0, 12.0, 20.0) == Survey.Band.SKETCHED, "inside sketch reach is SKETCHED")
	_check(Survey.band_at(25.0, 6.0, 12.0, 20.0) == Survey.Band.BLANK, "beyond everything is BLANK")
