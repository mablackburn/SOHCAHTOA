class_name Farmer
extends Interactable
## The farmer stranded in town. Islanders are frightened of the blank world and only travel
## where they can see the way (DESIGN.md, "The islanders won't"), so the farmer waits in the
## square until the whole road home is visible, then walks it. If part of it disappears
## again on the way, they stop until it's back.
## Home again, they hand over the groma they square their fields with, which is what the player
## needs to measure across the river.
## The origin is at the farmer's feet. People are always visible, so this uses normal
## materials.

signal set_off
signal arrived
signal said(text: String)

enum State { WAITING, WALKING, HOME }

const HOME_AGAIN: String = "Home! I thought I'd never see it again. Come here a moment, I've something for you."
const GIFT: String = "Take my groma! I square my fields with it. Line two strings up on a stake, and the other two point dead square to it, as far as you can see. No use to me until the hamlet can buy my wheat, and the bridge is down."
const AFTER_GIFT: Array[String] = [
	"Straight lines and square corners, that's all it knows. It won't tell you how far.",
	"The hamlet folk are stuck across the river. Last I saw, they were stood on the bank waving poles about."]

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
var _next_line: int = 0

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


func can_interact(from: Vector3) -> bool:
	return state == State.HOME and super(from)


func prompt() -> String:
	return "Talk to the farmer"


func interact() -> void:
	if not SurveyMap.groma:
		SurveyMap.set_groma(true)
		said.emit(GIFT)
		return
	said.emit(AFTER_GIFT[_next_line])
	_next_line = (_next_line + 1) % AFTER_GIFT.size()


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
			if not SurveyMap.groma:
				said.emit(HOME_AGAIN)
			break
	_stand_at(here)


func _stand_at(point: Vector2) -> void:
	global_position = Vector3(point.x, float(_height_at.call(point)), point.y)
