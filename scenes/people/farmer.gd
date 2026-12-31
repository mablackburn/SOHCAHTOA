class_name Farmer
extends Talker
## The farmer stranded in town. Islanders are frightened of the blank world and only travel
## where they can see the way (DESIGN.md, "The islanders won't"), so the farmer waits in the
## square until the whole road home is visible, then walks it. If part of it disappears
## again on the way, they stop until it's back.
## Home again, they hand over the sighting staff they plough straight with, which reaches much
## further than the chain: across the river, for one.
## They can be talked to at any time, and always say which way the farm is.
## The origin is at the farmer's feet. People are always visible, so this uses normal
## materials.

signal set_off
signal arrived

enum State { WAITING, WALKING, HOME }

const WAITING_LINES: Array[String] = [
	"My farm's [b]southeast[/b] of town, and I can't see the road any more. I'm not walking off into all that white! Could you find me the way home?",
	"It's an easy road, [b]southeast[/b] and flat as a table. As soon as I can see the whole of it, I'm off!",
	"Ask Grandfather if you get stuck. He's the one who knows maps. I only know wheat."]
const WALKING_LINE: String = "I can see the road! Follow me, [b]southeast[/b] to the farm. I've something there for you."
const HOME_AGAIN: String = "Home! I thought I'd never see it again. Come and see me at the farm: I've something for you that sees further than any chain."
const GIFT: String = "Take my sighting staff! I plough straight by it. Look through the slit, and whatever sits on the thread is in one straight line with you, however far off. Show it to Grandfather, [b]northwest[/b] in the square: he'll draw you how it works. Then try it at the river, out [b]west[/b]."
const AFTER_GIFT: Array[String] = [
	"Straight lines, that's all it knows. It won't tell you how far.",
	"The hamlet folk are stuck across the river, out [b]west[/b]. The bridge is sound, but nobody will cross a bridge they can't see. Last I saw, they were stood on the bank waving poles about."]

@export var walk_speed: float = 2.5
## How quickly the farmer turns to face where they're going (higher = snappier).
@export var turn_sharpness: float = 6.0
## Seconds spent hopping for joy before setting off, and on getting home.
@export var hop_time: float = 1.2
@export var hop_height: float = 0.35

var state: State = State.WAITING

var _route := PackedVector2Array()
## The height to walk at: func(point: Vector2) -> float.
var _height_at: Callable
var _next: int = 1
var _hop_left: float = 0.0
var _lines: Array[String] = []  # what they're going through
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


func interact() -> void:
	if state == State.WALKING:
		said.emit(WALKING_LINE)
		return
	if state == State.WAITING:
		_say_next(WAITING_LINES)
		return
	if not SurveyMap.staff:
		SurveyMap.set_staff(true)
		said.emit(GIFT)
		return
	_say_next(AFTER_GIFT)


func options() -> Array[Array]:
	match state:
		State.WAITING:
			return [[&"way", "Which way is your farm?"], [&"help", "Who knows about maps here?"], [&"white", "What's it like, the white?"]]
		State.HOME:
			return [[&"staff", "How do you use the staff?"], [&"news", "Is anyone else stuck?"], [&"farm", "Is it good to be home?"]]
	return []  # on the road, with no time to stop


func choose(id: StringName) -> void:
	match id:
		&"way": said.emit(WAITING_LINES[1])
		&"help": said.emit(WAITING_LINES[2])
		&"white": said.emit("Like snow with no cold in it. You walk, and there's nothing to walk to. People say it closes in behind you.")
		&"staff": said.emit(AFTER_GIFT[0])
		&"news": said.emit(AFTER_GIFT[1])
		&"farm": said.emit("The wheat's still here! Every ear of it. Thank you, surveyor.")


## The next of lines, starting from the first whenever there's something new to say.
func _say_next(lines: Array[String]) -> void:
	if lines != _lines:
		_lines = lines
		_next_line = 0
	said.emit(lines[_next_line])
	_next_line = (_next_line + 1) % lines.size()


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


## For SaveGame.
func save_state() -> Dictionary:
	return {"state": state, "next": _next, "at": Vector2(global_position.x, global_position.z)}


func load_state(saved: Dictionary) -> void:
	state = saved.get("state", State.WAITING)
	_next = clampi(saved.get("next", 1), 1, _route.size() - 1)
	_hop_left = 0.0
	if state == State.HOME:
		_stand_at(_route[-1])
	elif _next > 1 or state == State.WALKING:
		_stand_at(saved.get("at", _route[0]))


func _process(delta: float) -> void:
	var lift := 0.0
	if _hop_left > 0.0:
		_hop_left = maxf(_hop_left - delta, 0.0)
		lift = absf(sin(_hop_left / hop_time * TAU)) * hop_height  # two hops
	elif state == State.WALKING:
		_walk(delta)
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
			if not SurveyMap.staff:
				said.emit(HOME_AGAIN)
			break
	_stand_at(here)


func _stand_at(point: Vector2) -> void:
	global_position = Vector3(point.x, float(_height_at.call(point)), point.y)
