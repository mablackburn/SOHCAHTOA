class_name Farmer
extends Node3D
## The farmer stranded in town. Islanders are frightened of the blank world and only travel
## where they can see the way (DESIGN.md, "The islanders won't"), so the farmer waits in the
## square until the whole road home is visible, then walks it. If part of it disappears
## again on the way, they stop until it's back.
## The origin is at the farmer's feet. People are always visible, so this uses normal
## materials.

signal set_off
signal arrived

enum State { WAITING, WALKING, HOME }

@export var walk_speed: float = 2.5
## How quickly the farmer turns to face where they're going (higher = snappier).
@export var turn_sharpness: float = 6.0
## Seconds spent hopping for joy before setting off, and on getting home.
@export var hop_time: float = 1.2
@export var hop_height: float = 0.35
## How much the body bobs with each step.
@export var step_bob: float = 0.06

var state: State = State.WAITING

var _route := PackedVector2Array()
## The height to walk at: func(point: Vector2) -> float.
var _height_at: Callable
var _next: int = 1
var _hop_left: float = 0.0
var _walk_time: float = 0.0

@onready var _body: Node3D = $Body


## Stand at the start of `route` ((x, z) points, start to home), looking down the road.
func setup(route: PackedVector2Array, height_at: Callable) -> void:
	_route = route
	_height_at = height_at
	_stand_at(_route[0])
	var ahead := _route[1] - _route[0]
	_body.rotation.y = atan2(ahead.x, ahead.y)
	SurveyMap.changed.connect(_on_survey_changed)
	_on_survey_changed()


func _on_survey_changed() -> void:
	if state == State.HOME:
		return
	var can_go := SurveyMap.is_route_visible(_route)
	if can_go and state == State.WAITING:
		state = State.WALKING
		_hop_left = hop_time
		set_off.emit()
	elif not can_go:
		state = State.WAITING


func _process(delta: float) -> void:
	var lift := 0.0
	if _hop_left > 0.0:
		_hop_left = maxf(_hop_left - delta, 0.0)
		lift = absf(sin(_hop_left / hop_time * TAU)) * hop_height  # two hops
	elif state == State.WALKING:
		_walk(delta)
		_walk_time += delta
		lift = absf(sin(_walk_time * walk_speed * 2.0)) * step_bob
	_body.position.y = lift


func _walk(delta: float) -> void:
	var here := Vector2(global_position.x, global_position.z)
	var ahead := _route[_next] - here
	if ahead.length() > 0.01:
		_body.rotation.y = lerp_angle(_body.rotation.y, atan2(ahead.x, ahead.y), 1.0 - exp(-turn_sharpness * delta))
	var step := walk_speed * delta
	while step > 0.0:
		var gap := here.distance_to(_route[_next])
		if step < gap:
			here = here.move_toward(_route[_next], step)
			break
		here = _route[_next]
		step -= gap
		_next += 1
		if _next >= _route.size():
			state = State.HOME
			_hop_left = hop_time
			arrived.emit()
			break
	_stand_at(here)


func _stand_at(point: Vector2) -> void:
	global_position = Vector3(point.x, float(_height_at.call(point)), point.y)
