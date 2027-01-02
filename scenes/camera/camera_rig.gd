class_name CameraRig
extends Node3D
## Third-person orbit camera. It follows `follow` and circles around it,
## rotated freely (left/right and up/down) by the right stick or the mouse,
## independent of which way the player is walking.
## Turning and following are both eased, so small movements of the hand don't jerk the view.
## How much, the camera's distance and its speed are in the tuning panel's Camera tab
## (RevealSettings).
## Mouse look only works while the cursor is captured (the game handles that).
## The camera comes in when a wall, tree or hill would come between it and the player: it looks a little to
## each side, so it starts before they're in the way, and it starts and stops gently (CameraMath).

## The node to follow (the player). The camera looks at a point `target_height` above it.
@export var follow: Node3D
@export var target_height: float = 1.5

@export_group("Orbit")
## Horizontal angle around the player, in degrees. 0 = camera to the south, looking north.
## This is where the player has asked to look; the view eases round to it.
@export var yaw_degrees: float = 0.0
## Vertical angle, in degrees. Positive = above the player looking down.
@export var pitch_degrees: float = 20.0
## How far the camera can tilt up (negative = looking up). Far enough to see straight up,
## where the sky first comes back as the map is completed.
@export var min_pitch_degrees: float = -65.0
@export var max_pitch_degrees: float = 80.0
## Tilting up past this, the camera stops moving round and just looks up.
@export var look_up_from_degrees: float = -10.0
## Only used while zooming is allowed (settings.camera_zoom); otherwise settings.camera_distance.
@export var distance: float = 7.0
@export var min_distance: float = 2.5
## Far enough to look over your survey from above.
@export var max_distance: float = 60.0
## Each zoom step changes the distance by this fraction.
@export var zoom_step: float = 0.15

@export_group("Sensitivity")
@export var invert_y: bool = false

@export_group("Collision")
## Physics layers that block the camera (1 = world).
@export_flags_3d_physics var collision_mask: int = 1
## The closest it ever comes.
@export var closest: float = 0.5

## Rays to each side, looking for what's about to be in the way.
const LOOKS: int = 12

@onready var camera: Camera3D = $Camera3D

## Where the view has got to, easing after yaw_degrees and pitch_degrees.
var _shown_yaw: float = 0.0
var _shown_pitch: float = 0.0
var _shown_distance: float = 0.0
var _closing: float = 0.0  # how fast it's moving in or out
var _room: float = 0.0  # where it's moving to
var _clear_for: float = 0.0


func _ready() -> void:
	snap_to_follow()


func _process(delta: float) -> void:
	# Right stick (or anything else bound to the camera actions). Gentler near the middle.
	var stick := Input.get_vector(&"camera_left", &"camera_right", &"camera_up", &"camera_down")
	stick *= stick.length() * SurveyMap.settings.camera_stick_speed * delta
	_turn(stick.x, stick.y)

	var turned := _eased(SurveyMap.settings.camera_smoothing, delta)
	_shown_yaw = rad_to_deg(lerp_angle(deg_to_rad(_shown_yaw), deg_to_rad(yaw_degrees), turned))
	_shown_pitch = lerpf(_shown_pitch, pitch_degrees, turned)
	if follow != null:
		position = position.lerp(follow.get_global_transform_interpolated().origin, _eased(SurveyMap.settings.camera_follow_smoothing, delta))
	_update_camera(delta)


## How much of the way to go this frame, to have gone most of it after `seconds`.
static func _eased(seconds: float, delta: float) -> float:
	return 1.0 - exp(-2.0 * delta / seconds) if seconds > 0.001 else 1.0


func _unhandled_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sensitivity := SurveyMap.settings.camera_mouse_sensitivity
		_turn(motion.screen_relative.x * sensitivity, motion.screen_relative.y * sensitivity)
	elif event is InputEventJoypadButton and not event.is_action(&"camera_recenter"):
		pass  # the D-pad zooms only the map; out here it opens the pack
	elif event.is_action_pressed(&"camera_zoom_in") and SurveyMap.settings.camera_zoom:
		distance = clampf(distance * (1.0 - zoom_step), min_distance, max_distance)
	elif event.is_action_pressed(&"camera_zoom_out") and SurveyMap.settings.camera_zoom:
		distance = clampf(distance * (1.0 + zoom_step), min_distance, max_distance)
	elif event.is_action_pressed(&"camera_recenter"):
		recenter_behind(follow)


## Jump straight to the followed node and the asked-for angle (no easing), e.g. at the start.
func snap_to_follow() -> void:
	if follow != null:
		position = follow.global_position
	_shown_yaw = yaw_degrees
	_shown_pitch = pitch_degrees
	_shown_distance = _wanted_distance()
	_clear_for = 0.0
	_update_camera(0.0)


## For SaveGame. Loaded after the player.
func save_state() -> Dictionary:
	return {"yaw": yaw_degrees, "pitch": pitch_degrees, "distance": distance}


func load_state(state: Dictionary) -> void:
	yaw_degrees = state.get("yaw", yaw_degrees)
	pitch_degrees = clampf(state.get("pitch", pitch_degrees), min_pitch_degrees, max_pitch_degrees)
	distance = clampf(state.get("distance", distance), min_distance, max_distance)
	snap_to_follow()


## Swing the camera round behind a node, looking the way it faces (+Z of its "Body" child,
## or of itself if it has none).
func recenter_behind(node: Node3D) -> void:
	if node == null:
		return
	var body := node.get_node_or_null(^"Body") as Node3D
	var facing := (body if body != null else node).global_basis.z
	yaw_degrees = rad_to_deg(atan2(-facing.x, -facing.z))


## The camera's flat forward and right directions as seen now, for camera-relative movement.
func flat_forward() -> Vector3:
	return Vector3(-sin(deg_to_rad(_shown_yaw)), 0.0, -cos(deg_to_rad(_shown_yaw)))


func flat_right() -> Vector3:
	return Vector3(cos(deg_to_rad(_shown_yaw)), 0.0, -sin(deg_to_rad(_shown_yaw)))


func _wanted_distance() -> float:
	return distance if SurveyMap.settings.camera_zoom else SurveyMap.settings.camera_distance


func _turn(yaw_change: float, pitch_change: float) -> void:
	yaw_degrees = wrapf(yaw_degrees - yaw_change, -180.0, 180.0)
	var vertical := -pitch_change if invert_y else pitch_change
	pitch_degrees = clampf(pitch_degrees + vertical, min_pitch_degrees, max_pitch_degrees)


func _update_camera(delta: float) -> void:
	var yaw := deg_to_rad(_shown_yaw)
	var pitch := deg_to_rad(_shown_pitch)
	# Looking up past `look_up_from_degrees`: the camera stays put behind the player and only
	# tilts its view up (otherwise it would dig into the ground and end up inside the player).
	var place_pitch := maxf(pitch, deg_to_rad(look_up_from_degrees))
	var direction := Vector3(sin(yaw) * cos(place_pitch), sin(place_pitch), cos(yaw) * cos(place_pitch))
	var pivot := global_position + Vector3(0, target_height, 0)

	_move_in_or_out(pivot, direction, delta)

	camera.global_position = pivot + direction * _shown_distance
	var view := -Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	camera.look_at(camera.global_position + view, Vector3.UP)


func _move_in_or_out(pivot: Vector3, direction: Vector3, delta: float) -> void:
	var s := SurveyMap.settings
	var wanted := _wanted_distance()
	var straight := _room_along(pivot, direction, wanted)
	var room := straight
	for i: int in range(1, LOOKS + 1):
		var off := s.camera_look_ahead * i / (LOOKS + 1)
		if off <= 0.0:
			break
		for side: float in [-1.0, 1.0]:
			var beside := _room_along(pivot, direction.rotated(Vector3.UP, deg_to_rad(off * side)), wanted)
			room = minf(room, CameraMath.room_beside(wanted, beside, off, s.camera_look_ahead))
	if delta == 0.0:
		_shown_distance = room
		_room = room
		_closing = 0.0
		return
	# In at once; out only when it has been clear for a moment.
	_clear_for = 0.0 if room < _room - 0.05 else _clear_for + delta
	if room < _room or _clear_for >= s.camera_wait_out:
		_room = room
	var seconds := s.camera_come_in if _room < _shown_distance else s.camera_go_out
	if _shown_distance > straight:
		seconds = minf(seconds, s.camera_get_clear)
	var moved := CameraMath.glide(_shown_distance, _closing, _room, seconds, delta)
	_shown_distance = maxf(moved.x, closest)
	_closing = moved.y


## How far the camera could go this way before it ran into something.
func _room_along(pivot: Vector3, direction: Vector3, wanted: float) -> float:
	if not is_inside_tree():
		return wanted
	var gap := SurveyMap.settings.camera_gap
	var query := PhysicsRayQueryParameters3D.create(pivot, pivot + direction * (wanted + gap), collision_mask)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return wanted if hit.is_empty() else clampf(pivot.distance_to(hit["position"]) - gap, closest, wanted)
