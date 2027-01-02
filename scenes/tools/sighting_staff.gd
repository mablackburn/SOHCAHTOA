class_name SightingStaff
extends Node3D
## The farmer's alidade, on the tripod: a straight bar with an upright slit at the near end and an
## upright thread at the far one. (In the code it's still "the staff", from when it stood on a pole, as it is
## in saved games.) It measures no distance and no angle. It shows whether things are in one straight line, as far
## as the eye can see, so it reaches much further than the chain.
##
## Stand it at a stake, or on open ground, and look along it. Shuffle until two things sit on
## the thread together, one behind the other, and "use" writes the line down (driving a stake
## where the staff stands, if there's none). With the scope in the pack as well, it sees twice as far
## (power()). Either way the player judges by eye. Nothing
## here says whether a sighting is right; the land coming back does (and Grandfather explains).

signal prompt_changed(text: String)
signal opened
## The stake it stands over, or -1 for none. It would fill the view, so it's hidden meanwhile.
signal stands_over(station: int)
signal closed
## Something was sighted, or was meant to be. For Grandfather, not for the screen.
signal sight_taken(fault: SurveyMath.SightFault)

enum State { AWAY, IN_HAND, LOOKING }

const VIEW_FOV: float = 40.0
const EASE_TIME: float = 0.4
## Looking a little down on a stake's top, so the bar never hides it.
const EYE_HEIGHT: float = 1.3
## The eye is this far behind the middle, and the slit and the thread this far each side of it.
const EYE_DISTANCE: float = 0.9
const BAR_HALF: float = 0.45
const BAR_HEIGHT: float = 1.02
const VANE_TOP: float = 1.6
const SLIT_WIDTH: float = 0.026
const FRAME_WIDTH: float = 0.044
const MAX_PITCH_DEGREES: float = 35.0
## Something this close to the thread (degrees) is what the player means to sight.
const PICK_DEGREES: float = 1.5
const WOOD := Color(0.5, 0.34, 0.19)
## Where it's carried, folded: its foot, in the player figure's space, with the right hand round it.
const CARRIED_AT := Vector3(-0.3, 0.12, 0.3)
const CARRYING_HAND := Vector3(-0.3, 0.98, 0.3)
const THREAD := Color(0.13, 0.1, 0.08)
## The thread at night, to show against dark land.
const NIGHT_THREAD := Color(0.72, 0.74, 0.78)
const BRASS := Color(0.72, 0.56, 0.26)

## Degrees per pixel of mouse movement.
@export var aim_sensitivity: float = 0.05
## Degrees per second at full stick (gentler near the middle).
@export var aim_stick_speed: float = 40.0
## How far it can be shuffled from where it was first stood.
@export var shuffle_range: float = 6.0
## How far off the player can make out a stake or a stone by day (sees_to() for now). Near it they fade (shows()), so that
## nothing looks sharp that can't be sighted. Grandfather names this distance.
@export var eye_range: float = 80.0

## Set by the scene.
var player: Player
var rig: CameraRig
## Ground height at (x, z).
var ground_height: Callable
var torch: Torch
var kit: ToolKit

## Whether it's in the player's hands (taken out of the backpack).
var active: bool = false:
	set(value):
		if value == active:
			return
		active = value
		if not value and is_open():
			close()
		_state = State.IN_HAND if value else State.AWAY
		if player != null:
			player.careful = value
			player.hold_tool(CARRYING_HAND if value else Vector3.ZERO)
			player.pack.has_tripod = not value
		visible = value
		_update_prompt()

## Strapped back on the pack for a moment while the player looks at something else (Journal).
var aside: bool = false:
	set(value):
		aside = value
		visible = active and not value
		if active:
			player.hold_tool(Vector3.ZERO if value else CARRYING_HAND)
			player.pack.has_tripod = value

var _state: State = State.AWAY
var _tripod := Tripod.new()
var _thread: StandardMaterial3D
var _clear_eye := CameraAttributesPractical.new()  # without the far blur
var _stand := Vector3.ZERO  # on the ground, under its middle
var _first_stand := Vector3.ZERO
var _station: int = -1  # the stake it stands at, or -1 while it stands on open ground
var _yaw: float = 0.0  # radians, where the player looks
var _pitch: float = 0.0  # degrees
var _ease: float = 1.0
var _start := Transform3D.IDENTITY
var _prompt: String = ""
var _noted_left: float = 0.0  # seconds left to show that something was written down
var _drove_stake: bool = false  # whether that also put a stake in where it stands

@onready var _camera: Camera3D = $Camera
@onready var _staff: Node3D = $Staff


func _ready() -> void:
	visible = false
	_build()


func is_open() -> bool:
	return _state == State.LOOKING


## The "use tool" button while it's in hand: stand it here and look along it.
func use() -> void:
	if _state != State.IN_HAND or not _can_stand_here():
		return
	_station = SurveyMap.nearest_station(player.global_position, MeasuringChain.STAKE_PICK_RADIUS)
	_stand = SurveyMap.positions[_station] if _station >= 0 else _on_ground(player.global_position)
	_first_stand = _stand
	var ahead := rig.flat_forward()
	_yaw = atan2(-ahead.x, -ahead.z)
	_pitch = 0.0
	_ease = 0.0
	_start = rig.camera.global_transform
	_state = State.LOOKING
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
		player.place(_stand + Vector3(0, 0.05, 0))
	player.visible = true
	player.can_move = true
	rig.camera.make_current()
	closed.emit()
	stands_over.emit(-1)
	_update_prompt()


## Look round, in degrees (positive = right and up). The staff turns with the player.
func look(turn: float, tilt: float) -> void:
	_yaw = wrapf(_yaw - deg_to_rad(turn), -PI, PI)
	_pitch = clampf(_pitch + tilt, -MAX_PITCH_DEGREES, MAX_PITCH_DEGREES)


## Shuffle by up to `distance` metres (x = right, y = back).
func shuffle(direction: Vector2, distance: float) -> void:
	if _station >= 0 or direction == Vector2.ZERO:
		return
	var right := Vector3(cos(_yaw), 0, -sin(_yaw))
	var step := (right * direction.x - _forward(_yaw) * direction.y) * distance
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
		var step := SurveyMap.settings.staff_shuffle_speed * delta
		if Input.is_action_pressed(&"walk_slowly"):
			step /= 3.0
		shuffle(Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back"), step)
	elif _state == State.IN_HAND:
		_update_prompt()


func _process(delta: float) -> void:
	if _state == State.AWAY:
		return
	if is_open():
		_ease = minf(_ease + delta / EASE_TIME, 1.0)
		_thread.albedo_color = THREAD.lerp(NIGHT_THREAD, DayNight.darkness_now)
		var stick := Input.get_vector(&"camera_left", &"camera_right", &"camera_up", &"camera_down")
		stick *= stick.length() * aim_stick_speed * delta / power()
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
		var by := motion.screen_relative * aim_sensitivity / power()
		look(by.x, -by.y * _vertical_sign())
		return
	# With the cursor free, a click belongs to the game (it captures the mouse again).
	if event is InputEventMouseButton and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event.is_action_pressed(&"tool_use"):
		take_sight()
	elif event.is_action_pressed(&"tool_sight") or event.is_action_pressed(&"tool_toggle"):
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


## Where it stands now, which shuffling moves while the player stays put.
func stand() -> Vector3:
	return _stand


## How many times closer things are through it: settings.scope_reach with the scope in the pack too, else 1.
## All distances for making things out are then that much shorter (SurveyMath.brought_closer).
func power() -> float:
	if kit != null and kit.carries(&"scope") and kit.carries(&"staff"):
		return maxf(SurveyMap.settings.scope_reach, 1.0)
	return 1.0


## How far off a stake or a stone in this place can be made out now by eye. At night that takes a lamp by it, or the
## player's torch, which its painted band throws back.
func sees_to(at: Vector3) -> float:
	var dark := DayNight.darkness_now
	if dark <= 0.0:
		return eye_range
	var by_light := torch.burning() if torch != null else 0.0
	for lamp: Node in get_tree().get_nodes_in_group(Lamp.LIGHTS):
		if (lamp as Lamp).lights(at):
			by_light = 1.0
			break
	var s := SurveyMap.settings
	return SurveyMath.seeing_range(dark, by_light, eye_range, s.night_sight, s.chain_length)


## How well the player can make a stake or a stone out from `eye` by its distance, 0..1: only just at
## sees_to(). The same whether they look along the staff or just walk about (WhiteFog).
func shows(at: Vector3, eye: Vector3) -> float:
	var far := sees_to(at)
	return 1.0 - smoothstep(far * 0.85, far * 1.04, SurveyMath.ground_distance(at, eye))


## Everything that could be sighted from here: {"station": index or -1, "spot": landmark or -1,
## "at": its foot}. Only what's in `reach` by eye, which power() multiplies (0 = as far as can be made out
## now), and not hidden behind something.
func _sightable(reach: float = 0.0) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for i: int in SurveyMap.station_count():
		if not SurveyMap.pulled[i] and not SurveyMap.landmark[i] and i != _station:
			found.append({"station": i, "spot": -1, "at": SurveyMap.positions[i]})
	for k: int in SurveyMap.landmark_spots.size():
		if SurveyMap.is_landmark_shown(k):
			found.append({"station": SurveyMap.existing_landmark_station(k), "spot": k, "at": SurveyMap.landmark_spots[k]})
	return found.filter(_can_see.bind(reach))


func _can_see(thing: Dictionary, reach: float) -> bool:
	var at: Vector3 = thing["at"]
	var distance := SurveyMath.ground_distance(at, _stand)
	if distance < 0.5 or distance / power() > (reach if reach > 0.0 else sees_to(at)):
		return false
	if SurveyMap.seen_through_white(at, SurveyMath.brought_closer(at, _stand, power())) < 0.1:
		return false
	var query := PhysicsRayQueryParameters3D.create(_stand + Vector3(0, EYE_HEIGHT, 0), at + Vector3(0, SurveyMap.MARK_HEIGHT, 0), 1 | Lamp.SIGHT_LAYER)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Write down the line along the staff: everything on the thread that's truly in one line with where
## it stands. If nothing is, what the player settled for.
func take_sight() -> void:
	if _ease < 1.0 or not is_open():
		return
	var ahead := _stand + _forward(_yaw)
	var near: Array[Dictionary] = _sightable().filter(func(thing: Dictionary) -> bool:
		return _off_line(ahead, thing) <= deg_to_rad(PICK_DEGREES))
	near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return SurveyMath.ground_distance(_stand, a["at"]) < SurveyMath.ground_distance(_stand, b["at"]))
	if near.size() < 2:
		# Would it have been two, but for the dark or the distance?
		var why := SurveyMath.SightFault.MISSED
		if _count_on_thread(ahead, eye_range) >= 2:
			why = SurveyMath.SightFault.DARK
		elif _count_on_thread(ahead, eye_range * 2.0) >= 2:
			why = SurveyMath.SightFault.TOO_FAR
		sight_taken.emit(why)
		return
	var tolerance := deg_to_rad(SurveyMap.settings.sight_tolerance_degrees)
	var fault := SurveyMath.SightFault.OFF_LINE
	var reference := near[0]
	var in_line: Array[Dictionary] = [near[1]]
	for i: int in near.size() - 1:
		var beyond: Array[Dictionary] = near.slice(i + 1).filter(func(thing: Dictionary) -> bool:
			return _off_line(near[i]["at"], thing) <= tolerance)
		if beyond.is_empty():
			continue
		# With several things in line, a known one is what the player is sighting past.
		var known: bool = near[i]["station"] >= 0 and SurveyMap.fixed[near[i]["station"]]
		if fault != SurveyMath.SightFault.NONE or known:
			reference = near[i]
			in_line = beyond
			fault = SurveyMath.SightFault.NONE
		if known:
			break

	_drove_stake = _station < 0
	if _station < 0:
		_station = SurveyMap.add_station(_stand)
		stands_over.emit(_station)
	var from := _station_of(reference)
	for thing: Dictionary in in_line:
		var target := _station_of(thing)
		if _station < 0 or from < 0 or target < 0:
			return
		SurveyMap.record_sighting(_station, from, target, 0)
	_noted_left = 1.5
	_update_prompt()
	sight_taken.emit(fault)


func _count_on_thread(ahead: Vector3, reach: float) -> int:
	return _sightable(reach).filter(func(thing: Dictionary) -> bool:
		return _off_line(ahead, thing) <= deg_to_rad(PICK_DEGREES)).size()


## How far to the side of the line from here through `through` something is, in radians.
func _off_line(through: Vector3, thing: Dictionary) -> float:
	return absf(SurveyMath.sighting_error(_stand, through, thing["at"], 0))


func _station_of(thing: Dictionary) -> int:
	return thing["station"] if thing["station"] >= 0 else SurveyMap.station_for_landmark(thing["spot"])


## Put the staff where it stands (or in the player's hand) and the eye behind it.
func _place() -> void:
	if not is_open():
		var turned := player.figure_basis()
		_staff.global_transform = Transform3D(turned * Basis(Vector3.UP, PI), player.get_global_transform_interpolated().origin + turned * CARRIED_AT)
		_tripod.fold()
		return
	_staff.global_transform = Transform3D(Basis(Vector3.UP, _yaw), _stand)
	_tripod.stand(_yaw, ground_height)
	var eye := _stand + Vector3(0, EYE_HEIGHT, 0) - _forward(_yaw) * EYE_DISTANCE
	var view := Transform3D(Basis.from_euler(Vector3(deg_to_rad(_pitch), _yaw, 0.0)), eye)
	var t := smoothstep(0.0, 1.0, _ease)
	_camera.global_transform = _start.interpolate_with(view, t)
	# With the scope, what's twice as far off looks as big as it would without, and isn't blurred.
	_camera.fov = lerpf(rig.camera.fov, SurveyMath.magnified_fov(VIEW_FOV, power()), t)
	_camera.attributes = _clear_eye if power() > 1.0 else null


## The tripod and bar, the slit (two brass strips) at the near end, and the frame with its thread at
## the far one. The gap in the slit is just wide enough to see the whole frame through.
func _build() -> void:
	_tripod.position = Vector3(0, BAR_HEIGHT - 0.02, 0)
	_staff.add_child(_tripod)
	var bar := BoxMesh.new()
	bar.size = Vector3(0.05, 0.02, BAR_HALF * 2.0 + 0.04)
	_add_part(bar, WOOD, Vector3(0, BAR_HEIGHT, 0))
	var middle := (BAR_HEIGHT + VANE_TOP) * 0.5
	var strip := BoxMesh.new()
	strip.size = Vector3(0.012, VANE_TOP - BAR_HEIGHT, 0.004)
	var side := BoxMesh.new()
	side.size = Vector3(0.005, VANE_TOP - BAR_HEIGHT, 0.004)
	for hand: float in [-1.0, 1.0]:
		_add_part(strip, BRASS, Vector3(hand * (SLIT_WIDTH + strip.size.x) * 0.5, middle, BAR_HALF))
		_add_part(side, BRASS, Vector3(hand * (FRAME_WIDTH + side.size.x) * 0.5, middle, -BAR_HALF))
	var cap := BoxMesh.new()
	cap.size = Vector3(SLIT_WIDTH + 0.024, 0.012, 0.004)
	_add_part(cap, BRASS, Vector3(0, VANE_TOP, BAR_HALF))
	cap = BoxMesh.new()
	cap.size = Vector3(FRAME_WIDTH + 0.01, 0.008, 0.004)
	_add_part(cap, BRASS, Vector3(0, VANE_TOP, -BAR_HALF))
	var thread := CylinderMesh.new()
	thread.top_radius = 0.0008
	thread.bottom_radius = 0.0008
	thread.height = VANE_TOP - BAR_HEIGHT
	thread.radial_segments = 5
	_thread = _add_part(thread, THREAD, Vector3(0, middle, -BAR_HALF)).material_override
	_thread.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


func _add_part(mesh: Mesh, colour: Color, at: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	part.material_override = material
	part.position = at
	_staff.add_child(part)
	return part


## What the buttons do. Never whether a sighting is any good.
func _update_prompt() -> void:
	var text := ""
	if _state == State.IN_HAND and player != null:
		var at_stake := SurveyMap.nearest_station(player.global_position, MeasuringChain.STAKE_PICK_RADIUS) >= 0
		text = "[E / A]  Stand the alidade %s" % ("at this stake" if at_stake else "here (sighting from it drives a stake)")
		if not _can_stand_here():
			text = "No stakes left in your bag"
	elif _state == State.LOOKING:
		text = "[E / A]  Write down the line"
		if _station < 0:
			text += " and drive a stake here      [WASD / left stick]  Shuffle (hold Ctrl for tiny steps)"
		text += "      [R / LB]  Step back"
		if _noted_left > 0.0:
			var noted := "Written in the field book"
			if _drove_stake:
				noted += ", and a stake driven where the alidade stands"
			text = noted + "\n" + text
	if text != _prompt:
		_prompt = text
		prompt_changed.emit(text)
