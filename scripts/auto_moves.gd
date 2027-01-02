class_name AutoMoves
extends Node
## Testing only: walks the player and turns the camera by itself, over and over if asked, so settings can be
## changed while it happens (the bar at the top of the tuning window).
## It goes through the same walking and camera as playing does; only the controls are left out. The player is
## put back where they were at the end, and the saved game keeps them there meanwhile (Player.led).

signal changed

enum Look { STILL, BEHIND, ROUND, SIDE_TO_SIDE, UP_AND_DOWN }

const MOVES: Dictionary = {
	&"round": {"name": "Camera: all the way round", "look": Look.ROUND},
	&"side": {"name": "Camera: side to side", "look": Look.SIDE_TO_SIDE},
	&"up_down": {"name": "Camera: up and down", "look": Look.UP_AND_DOWN},
	&"walk": {"name": "Walk away and back", "look": Look.STILL},
	&"run": {"name": "Run, stop and run back", "look": Look.STILL, "fast": true, "pause": 0.8},
	&"circle": {"name": "Walk in a circle, camera following", "look": Look.BEHIND},
	&"wall": {"name": "By a house: camera all the way round", "look": Look.ROUND, "at": "wall"},
	&"house": {"name": "Round a house, camera following", "look": Look.BEHIND, "at": "house"},
	&"house_still": {"name": "Round a house, camera not turning", "look": Look.STILL, "at": "house"},
	&"house_run": {"name": "Run round a house, camera following", "look": Look.BEHIND, "at": "house", "fast": true},
	&"trees": {"name": "Between trees, camera following", "look": Look.BEHIND, "at": "trees"},
}
## How far out from a house's corners to walk, and from its wall to stand.
const ROUND_HOUSE: float = 1.3
const FROM_WALL: float = 1.2
const TREE_ROOM: float = 2.4
## Blocked for this long, it goes on to the next place.
const STUCK_SECONDS: float = 0.5
const SIDE_DEGREES: float = 60.0
const UP_DEGREES: float = 25.0

var player: Player
var rig: CameraRig
## Whether the player is free to be walked about: func() -> bool. Set by the scene.
var can_start: Callable

var loop: bool = true
## Degrees per second.
var turn_speed: float = 90.0
var running: StringName = &""

var _time: float = 0.0
var _points := PackedVector2Array()
var _next: int = 0
var _pausing: float = 0.0
var _stuck: float = 0.0
var _home_yaw: float = 0.0
var _home_pitch: float = 0.0
var _home_facing: float = 0.0


func is_running() -> bool:
	return running != &""


## Start one. False if the player is busy (the chain is hooked, talking, looking through something).
func start(move: StringName) -> bool:
	stop()
	if not can_start.call():
		return false
	running = move
	player.led_from = player.global_position
	player.led = true
	_home_yaw = rig.yaw_degrees
	_home_pitch = rig.pitch_degrees
	_home_facing = atan2(player.facing().x, player.facing().z)
	_points = _route(MOVES[move].get("at", ""))
	_time = 0.0
	_next = 0
	_pausing = 0.0
	_stuck = 0.0
	if MOVES[move].has("at"):
		_put(_points[0])
		_next = 1 % _points.size()
		if MOVES[move]["look"] == Look.BEHIND:
			rig.yaw_degrees = _behind(_points[_next] - _points[0])
		rig.snap_to_follow()
	changed.emit()
	return true


func stop() -> void:
	if not is_running():
		return
	var was_moved := not _points.is_empty()
	running = &""
	player.led = false
	player.led_way = Vector3.ZERO
	rig.yaw_degrees = _home_yaw
	rig.pitch_degrees = _home_pitch
	if was_moved:
		player.place(player.led_from)
		player.face(_home_facing)
		rig.snap_to_follow()
	changed.emit()


func _physics_process(delta: float) -> void:
	if not is_running():
		return
	if not can_start.call():
		stop()
		return
	var move: Dictionary = MOVES[running]
	player.led_fast = move.get("fast", false)
	player.led_way = Vector3.ZERO
	if _points.size() < 2:
		return
	_pausing -= delta
	if _pausing > 0.0:
		return
	var here := Vector2(player.global_position.x, player.global_position.z)
	var to := _points[_next] - here
	_stuck = _stuck + delta if Vector2(player.velocity.x, player.velocity.z).length() < 0.3 else 0.0
	if to.length() < 0.35 or _stuck > STUCK_SECONDS:
		_stuck = 0.0
		_pausing = move.get("pause", 0.0)
		_next += 1
		if _next >= _points.size():
			_next = 0
		elif _next != 1:
			return
		if _next == 1 and not loop:
			stop.call_deferred()
		return
	player.led_way = Vector3(to.x, 0.0, to.y).normalized()


func _process(delta: float) -> void:
	if not is_running():
		return
	_time += delta
	# Turned a little at a time, so the mouse can still turn it too.
	match MOVES[running]["look"] as Look:
		Look.BEHIND:
			if player.led_way != Vector3.ZERO:
				var off := wrapf(_behind(Vector2(player.led_way.x, player.led_way.z)) - rig.yaw_degrees, -180.0, 180.0)
				_turn(clampf(off, -turn_speed * delta, turn_speed * delta), 0.0)
		Look.ROUND:
			_turn(turn_speed * delta, 0.0)
			_over_after(360.0 / turn_speed)
		Look.SIDE_TO_SIDE:
			var rate := turn_speed / SIDE_DEGREES
			_turn(cos(_time * rate) * turn_speed * delta, 0.0)
			_over_after(TAU / rate)
		Look.UP_AND_DOWN:
			var rate := turn_speed / UP_DEGREES * 0.5
			_turn(0.0, cos(_time * rate) * UP_DEGREES * rate * delta)
			_over_after(TAU / rate)


func _turn(yaw: float, pitch: float) -> void:
	rig.yaw_degrees = wrapf(rig.yaw_degrees + yaw, -180.0, 180.0)
	rig.pitch_degrees = clampf(rig.pitch_degrees + pitch, rig.min_pitch_degrees, rig.max_pitch_degrees)


func _over_after(seconds: float) -> void:
	if _time < seconds:
		return
	_time -= seconds
	if not loop:
		stop()


## The camera's yaw to be behind someone going this way.
func _behind(way: Vector2) -> float:
	return rad_to_deg(atan2(-way.x, -way.y))


func _put(at: Vector2) -> void:
	player.place(SurveyMap.on_ground(Vector3(at.x, 0.0, at.y), 0.0) + Vector3(0, 0.15, 0))


# --- Where to go ------------------------------------------------------------------------

func _route(at: String) -> PackedVector2Array:
	var here := Vector2(player.global_position.x, player.global_position.z)
	match at:
		"wall":
			var house := _nearest("building", here)
			var middle := _middle(house)
			var side := (house[0] + house[1]) * 0.5
			return [side + (side - middle).normalized() * FROM_WALL]
		"house":
			var house := _nearest("building", here)
			var middle := _middle(house)
			var ring := PackedVector2Array()
			for corner: Vector2 in house:
				ring.append(corner + (corner - middle).normalized() * ROUND_HOUSE * sqrt(2.0))
			return ring
		"trees":
			return _between_trees(here)
	var ahead := Vector2(rig.flat_forward().x, rig.flat_forward().z)
	var across := Vector2(rig.flat_right().x, rig.flat_right().z)
	match running:
		&"walk":
			return [here, here + ahead * 7.0]
		&"run":
			return [here, here + across * 10.0]
		&"circle":
			var ring := PackedVector2Array()
			for i: int in 12:
				var angle := TAU * i / 12.0
				ring.append(here + across * 3.5 * (1.0 - cos(angle)) + ahead * 3.5 * sin(angle))
			return ring
	return []


func _middle(points: PackedVector2Array) -> Vector2:
	var sum := Vector2.ZERO
	for p: Vector2 in points:
		sum += p
	return sum / points.size()


func _nearest(kind: String, here: Vector2) -> PackedVector2Array:
	var best := PackedVector2Array()
	for f: Dictionary in SurveyMap.features:
		if f["kind"] == kind and (best.is_empty() or _middle(f["points"]).distance_to(here) < _middle(best).distance_to(here)):
			best = f["points"]
	return best


## Out past the nearest few trees, going by one side and then the other, and back.
func _between_trees(here: Vector2) -> PackedVector2Array:
	var left: Array[Vector2] = []
	for f: Dictionary in SurveyMap.features:
		if f["kind"] == "tree":
			left.append(f["points"][0])
	var trees: Array[Vector2] = []
	var at := here
	while trees.size() < 5 and not left.is_empty():
		var near := left[0]
		for tree: Vector2 in left:
			if tree.distance_squared_to(at) < near.distance_squared_to(at):
				near = tree
		left.erase(near)
		trees.append(near)
		at = near
	var way := PackedVector2Array()
	for i: int in trees.size():
		var along := (trees[mini(i + 1, trees.size() - 1)] - trees[maxi(i - 1, 0)]).normalized()
		way.append(trees[i] + along.orthogonal() * (TREE_ROOM if i % 2 == 0 else -TREE_ROOM))
	for i: int in range(way.size() - 2, 0, -1):
		way.append(way[i])
	return way
