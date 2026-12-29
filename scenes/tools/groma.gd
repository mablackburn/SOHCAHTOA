class_name Groma
extends Node3D
## The farmer's groma: a flat cross on a pole with a weighted string hanging from each arm. It
## measures no distance and no angle. It gives a straight line and an exact right angle, as far
## as the eye can see, so it reaches places the chain can't (across the river).
##
## How it works, like a real one:
## - Stand it at a stake, or on open ground (a stake goes in where it stands once something has
##   been sighted from there).
## - Turn it until the near and far strings line up on a stake, and set the cross.
## - Now it stays put while the player looks round it, along any of its four arms. Whatever sits
##   behind both strings of an arm is straight on from that stake, straight behind, or square
##   to the line. Shuffling moves it along the line it was set to, until something does.
## - "Use" writes that down. The strings hang straight down, so slopes don't matter.
## There's no scope: the player judges by eye, past the strings. Nothing here says whether a
## sighting is right; the land coming back does (and Grandfather explains).

signal prompt_changed(text: String)
signal opened
## The stake it stands over, or -1 for none. It would fill the view, so it's hidden meanwhile.
signal stands_over(station: int)
signal closed
## Something was sighted, or was meant to be. For Grandfather, not for the screen.
signal sight_taken(fault: SurveyMath.GromaFault)

enum State { AWAY, IN_HAND, LINING_UP, SET }

const VIEW_FOV: float = 40.0
const EASE_TIME: float = 0.4
const EYE_HEIGHT: float = SurveyMap.MARK_HEIGHT
## The eye stays this far behind the middle of the cross and circles round it.
const EYE_DISTANCE: float = 0.9
const ARM_LENGTH: float = 0.45
const ARM_HEIGHT: float = 1.8
const STRING_BOTTOM: float = 1.12
const MAX_PITCH_DEGREES: float = 35.0
## Something this close to an arm (degrees) is what the player means to sight.
const PICK_DEGREES: float = 3.0
const WOOD := Color(0.5, 0.34, 0.19)
const STRING := Color(0.13, 0.1, 0.08)
const LEAD := Color(0.3, 0.31, 0.34)

## Degrees per pixel of mouse movement: finer while lining up than while looking round.
@export var aim_sensitivity: float = 0.05
@export var look_sensitivity: float = 0.1
## Degrees per second at full stick (gentler near the middle).
@export var aim_stick_speed: float = 40.0
@export var look_stick_speed: float = 80.0
@export var shuffle_speed: float = 0.7
## How far it can be shuffled from where it was first stood.
@export var shuffle_range: float = 6.0
## How far off the player can make out a stake or a marker pole.
@export var eye_range: float = 80.0

## Set by the scene.
var player: Player
var rig: CameraRig
## Ground height at (x, z).
var ground_height: Callable

## Whether it's in the player's hands (taken out of the backpack).
var active: bool = false:
	set(value):
		if value == active:
			return
		active = value
		if not value and is_open():
			close()
		_state = State.IN_HAND if value else State.AWAY
		visible = value
		_update_prompt()

var _state: State = State.AWAY
var _stand := Vector3.ZERO  # on the ground, under the middle of the cross
var _first_stand := Vector3.ZERO
var _station: int = -1  # the stake it stands at, or -1 while it stands on open ground
var _yaw: float = 0.0  # radians, where the player looks
var _pitch: float = 0.0  # degrees
var _cross_yaw: float = 0.0  # radians
## What the cross was set on: {"station", "spot", "at"} (see _sightable), or empty.
var _reference: Dictionary = {}
var _ease: float = 1.0
var _start := Transform3D.IDENTITY
var _prompt: String = ""
var _noted_left: float = 0.0  # seconds left to show that something was written down
var _drove_stake: bool = false  # whether that also put a stake in where it stands

@onready var _camera: Camera3D = $Camera
@onready var _cross: Node3D = $Cross


func _ready() -> void:
	visible = false
	_build_cross()


func is_open() -> bool:
	return _state == State.LINING_UP or _state == State.SET


## The "use tool" button while it's in hand: stand it here and look past the strings.
func use() -> void:
	if _state != State.IN_HAND or not _can_stand_here():
		return
	_station = SurveyMap.nearest_station(player.global_position, MeasuringChain.STAKE_PICK_RADIUS)
	_stand = SurveyMap.positions[_station] if _station >= 0 else _on_ground(player.global_position)
	_first_stand = _stand
	var ahead := rig.flat_forward()
	_yaw = atan2(-ahead.x, -ahead.z)
	_pitch = 0.0
	_cross_yaw = _yaw
	_reference = {}
	_ease = 0.0
	_start = rig.camera.global_transform
	_state = State.LINING_UP
	player.can_move = false
	player.visible = false
	_place()
	_camera.make_current()
	opened.emit()
	stands_over.emit(_station)
	_update_prompt()


## Step back from it, keeping it in hand.
func close() -> void:
	if not is_open():
		return
	_state = State.IN_HAND
	_noted_left = 0.0
	if _station < 0:
		player.global_position = _stand + Vector3(0, 0.05, 0)
	player.visible = true
	player.can_move = true
	rig.camera.make_current()
	closed.emit()
	stands_over.emit(-1)
	_update_prompt()


## Look round, in degrees (positive = right and up). Until it's set, the cross turns too.
func look(turn: float, tilt: float) -> void:
	_yaw = wrapf(_yaw - deg_to_rad(turn), -PI, PI)
	_pitch = clampf(_pitch + tilt, -MAX_PITCH_DEGREES, MAX_PITCH_DEGREES)
	if _state == State.LINING_UP:
		_cross_yaw = _yaw


## Set the cross, or, once it's set, write down what the strings show along the arm the player
## is looking along.
func take_sight() -> void:
	if _ease < 1.0:
		return
	if _state == State.LINING_UP:
		var ahead := _near_arm(0, {})
		_reference = ahead[0] if not ahead.is_empty() else {}
		_state = State.SET
		_update_prompt()
	elif _state == State.SET:
		_sight_along(_arm_in_view())


## Shuffle by up to `distance` metres. While lining up: any way (x = right, y = back). Once
## set: only along the line the cross is set to, so it stays lined up.
func shuffle(direction: Vector2, distance: float) -> void:
	if _station >= 0 or direction == Vector2.ZERO:
		return
	var right := Vector3(cos(_yaw), 0, -sin(_yaw))
	var step := (right * direction.x - _forward(_yaw) * direction.y) * distance
	if _state == State.SET:
		var line := _forward(_cross_yaw)
		step = line * step.dot(line)
	var to := _on_ground(_stand + step)
	if step.length() < 0.00001 or SurveyMath.ground_distance(to, _first_stand) > shuffle_range:
		return
	# Walls, trees and the water's edge stop it, as they stop the player.
	var up := Vector3(0, 0.9, 0)
	var query := PhysicsRayQueryParameters3D.create(_stand + up, to + up + step.normalized() * 0.4, player.collision_mask)
	if get_world_3d().direct_space_state.intersect_ray(query).is_empty():
		_stand = to


func _physics_process(delta: float) -> void:
	if is_open():
		shuffle(Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back"), shuffle_speed * delta)
	elif _state == State.IN_HAND:
		_update_prompt()


func _process(delta: float) -> void:
	if _state == State.AWAY:
		return
	if is_open():
		_ease = minf(_ease + delta / EASE_TIME, 1.0)
		var stick := Input.get_vector(&"camera_left", &"camera_right", &"camera_up", &"camera_down")
		stick *= stick.length() * (aim_stick_speed if _state == State.LINING_UP else look_stick_speed) * delta
		look(stick.x, -stick.y * _vertical_sign())
		if _noted_left > 0.0:
			_noted_left -= delta
			if _noted_left <= 0.0:
				_update_prompt()
	_place()


func _unhandled_input(event: InputEvent) -> void:
	if not is_open():
		return
	var motion := event as InputEventMouseMotion
	if motion != null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var speed := aim_sensitivity if _state == State.LINING_UP else look_sensitivity
		look(motion.screen_relative.x * speed, -motion.screen_relative.y * speed * _vertical_sign())
		return
	# With the cursor free, a click belongs to the game (it captures the mouse again).
	if event is InputEventMouseButton and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event.is_action_pressed(&"tool_use"):
		take_sight()
	elif event.is_action_pressed(&"tool_sight"):
		if _state == State.SET:
			_state = State.LINING_UP
			_cross_yaw = _yaw
			_update_prompt()
		else:
			close()
	elif event.is_action_pressed(&"tool_toggle"):
		close()
	elif not event.is_action_pressed(&"pull_stake"):  # the stake under it stays put
		return
	get_viewport().set_input_as_handled()


func _vertical_sign() -> float:
	return -1.0 if rig.invert_y else 1.0


func _can_stand_here() -> bool:
	return SurveyMap.stakes_in_hand() > 0 or SurveyMap.nearest_station(player.global_position, MeasuringChain.STAKE_PICK_RADIUS) >= 0


func _on_ground(at: Vector3) -> Vector3:
	return Vector3(at.x, float(ground_height.call(at.x, at.z)), at.z)


static func _forward(yaw: float) -> Vector3:
	return Vector3(-sin(yaw), 0.0, -cos(yaw))


## Which arm the player is looking along: right angles round from the way it was set, the way
## SurveyMath.sighting_error counts them (0 ahead, 1 right, 2 behind, 3 left).
func _arm_in_view() -> int:
	return posmod(roundi(wrapf(_cross_yaw - _yaw, -PI, PI) / (PI * 0.5)), 4)


## Everything that could be sighted from here: {"station": index or -1, "spot": landmark or -1,
## "at": its foot}. Only what's in range and not hidden behind something.
func _sightable() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for i: int in SurveyMap.station_count():
		if not SurveyMap.pulled[i] and not SurveyMap.landmark[i] and i != _station:
			found.append({"station": i, "spot": -1, "at": SurveyMap.positions[i]})
	for k: int in SurveyMap.landmark_spots.size():
		found.append({"station": -1, "spot": k, "at": SurveyMap.landmark_spots[k]})
	return found.filter(_can_see)


func _can_see(thing: Dictionary) -> bool:
	var at: Vector3 = thing["at"]
	var distance := SurveyMath.ground_distance(at, _stand)
	if distance > eye_range or distance < 0.5:
		return false
	var up := Vector3(0, EYE_HEIGHT, 0)
	var query := PhysicsRayQueryParameters3D.create(_stand + up, at + up, 1)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## What's near one of the arms, nearest to it first, leaving out `skip`.
func _near_arm(turns: int, skip: Dictionary) -> Array[Dictionary]:
	var near: Array[Dictionary] = _sightable().filter(func(thing: Dictionary) -> bool:
		return absf(_off_arm(thing, turns)) <= deg_to_rad(PICK_DEGREES) and (skip.is_empty() or thing["at"] != skip["at"]))
	near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return absf(_off_arm(a, turns)) < absf(_off_arm(b, turns)))
	return near


## How far to the side of an arm something is, in radians.
func _off_arm(thing: Dictionary, turns: int) -> float:
	return SurveyMath.sighting_error(_stand, _stand + _forward(_cross_yaw), thing["at"], turns)


func _sight_along(turns: int) -> void:
	if _reference.is_empty():
		sight_taken.emit(SurveyMath.GromaFault.NOT_SET)
		return
	var near := _near_arm(turns, _reference)
	if near.is_empty():
		sight_taken.emit(SurveyMath.GromaFault.MISSED)
		return
	var tolerance := deg_to_rad(SurveyMap.settings.sight_tolerance_degrees)
	# Everything truly in line gets written down; if nothing is, what the player settled for.
	var in_line: Array[Dictionary] = near.filter(func(thing: Dictionary) -> bool:
		return absf(SurveyMath.sighting_error(_stand, _reference["at"], thing["at"], turns)) <= tolerance)
	var fault := SurveyMath.GromaFault.NONE
	if in_line.is_empty():
		in_line = [near[0]]
		var set_badly := absf(_off_arm(_reference, 0)) > tolerance
		fault = SurveyMath.GromaFault.NOT_SET if set_badly else SurveyMath.GromaFault.OFF_LINE

	_drove_stake = _station < 0
	if _station < 0:
		_station = SurveyMap.add_station(_stand)
		stands_over.emit(_station)
	if _station < 0:
		return
	var reference := _station_of(_reference)
	for thing: Dictionary in in_line:
		var target := _station_of(thing)
		if reference < 0 or target < 0:
			return
		SurveyMap.record_sighting(_station, reference, target, turns)
	_noted_left = 1.5
	_update_prompt()
	sight_taken.emit(fault)


func _station_of(thing: Dictionary) -> int:
	return thing["station"] if thing["station"] >= 0 else SurveyMap.station_for_landmark(thing["spot"])


## Put the cross where it stands (or in the player's hand) and the eye behind it.
func _place() -> void:
	if not is_open():
		var hand := player.global_position + player.facing() * 0.6 + player.facing().cross(Vector3.UP) * 0.5
		_cross.global_transform = Transform3D(Basis(Vector3.UP, atan2(player.facing().x, player.facing().z)), hand + Vector3(0, 0.15, 0))
		return
	_cross.global_transform = Transform3D(Basis(Vector3.UP, _cross_yaw), _stand)
	var eye := _stand + Vector3(0, EYE_HEIGHT, 0) - _forward(_yaw) * EYE_DISTANCE
	var view := Transform3D(Basis.from_euler(Vector3(deg_to_rad(_pitch), _yaw, 0.0)), eye)
	var t := smoothstep(0.0, 1.0, _ease)
	_camera.global_transform = _start.interpolate_with(view, t)
	_camera.fov = lerpf(rig.camera.fov, VIEW_FOV, t)


## The cross, its four strings with lead weights, and the pole. As on a real one the pole
## stands to one side, so the middle of the cross is clear to look through.
func _build_cross() -> void:
	for turned: bool in [false, true]:
		var arm := BoxMesh.new()
		arm.size = Vector3(0.03, 0.02, ARM_LENGTH * 2.0 + 0.04)
		var part := _add_part(arm, WOOD, Vector3(0, ARM_HEIGHT, 0))
		part.rotation.y = PI * 0.5 if turned else 0.0
	for i: int in 4:
		var out := Vector3(0, 0, ARM_LENGTH).rotated(Vector3.UP, i * PI * 0.5)
		var string := CylinderMesh.new()
		string.top_radius = 0.001
		string.bottom_radius = 0.001
		string.height = ARM_HEIGHT - STRING_BOTTOM
		string.radial_segments = 5
		_add_part(string, STRING, out + Vector3(0, (ARM_HEIGHT + STRING_BOTTOM) * 0.5, 0))
		var weight := CylinderMesh.new()
		weight.top_radius = 0.012
		weight.bottom_radius = 0.0
		weight.height = 0.05
		_add_part(weight, LEAD, out + Vector3(0, STRING_BOTTOM - 0.025, 0))
	var aside := Vector3(0.36, 0, -0.36)  # beyond the cross, from the eye
	var pole := CylinderMesh.new()
	pole.top_radius = 0.016
	pole.bottom_radius = 0.02
	pole.height = ARM_HEIGHT + 0.06
	_add_part(pole, WOOD, aside + Vector3(0, pole.height * 0.5, 0))
	var bracket := BoxMesh.new()
	bracket.size = Vector3(0.02, 0.02, aside.length())
	var held := _add_part(bracket, WOOD, aside * 0.5 + Vector3(0, ARM_HEIGHT + 0.03, 0))
	held.rotation.y = -PI * 0.25


func _add_part(mesh: Mesh, colour: Color, at: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	part.material_override = material
	part.position = at
	_cross.add_child(part)
	return part


## What the buttons do. Never whether a sighting is any good.
func _update_prompt() -> void:
	var text := ""
	var can_shuffle := _station < 0
	match _state:
		State.IN_HAND:
			if player != null:
				var at_stake := SurveyMap.nearest_station(player.global_position, MeasuringChain.STAKE_PICK_RADIUS) >= 0
				text = "[E / A]  Stand the groma %s" % ("at this stake" if at_stake else "here (sighting from it drives a stake)")
				if not _can_stand_here():
					text = "No stakes left in your bag"
		State.LINING_UP:
			text = "[E / A]  Set the cross"
			if can_shuffle:
				text += "      [WASD / left stick]  Shuffle"
			text += "      [R / LB]  Step back"
		State.SET:
			text = "[E / A]  Sight along the strings"
			if can_shuffle:
				text += " and drive a stake here"
				text += "      [WASD / left stick]  Shuffle along the line"
			text += "      [R / LB]  Turn the cross again"
			if _noted_left > 0.0:
				var noted := "Written in the field book"
				if _drove_stake:
					noted += ", and a stake driven where the groma stands"
				text = noted + "\n" + text
	if text != _prompt:
		_prompt = text
		prompt_changed.emit(text)
