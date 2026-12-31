class_name Player
extends CharacterBody3D
## The player, with a stand-in body (PersonFigure) that walks and jogs by itself.
## Walks with the left stick or WASD, relative to the camera: pushing forward walks away
## from the camera. Turns smoothly to face where it's going, or always faces where the camera looks
## (settings.face_with_camera). Hold "sprint" or "walk slowly" to change pace; on a controller,
## clicking the stick starts a sprint that lasts until the stick is let go. Speeds are in the tuning
## panel's Movement tab.
## Its origin is at its feet. People are always visible, so it uses a normal material.

## How quickly it reaches full speed and stops (metres per second, per second).
@export var acceleration: float = 28.0
## How quickly it turns to face its direction of travel (higher = snappier).
@export var turn_sharpness: float = 12.0
@export var gravity: float = 20.0

## The camera whose view movement is relative to. Set by the scene.
var view: CameraRig
## False while something else (a menu, a cutscene) has control.
var can_move: bool = true
## Whether the player is carrying something that needs careful steps (the sighting staff).
var careful: bool = false

@onready var _body: Node3D = $Body

var _leash_on: bool = false
var _leash_point := Vector3.ZERO
var _leash_radius: float = 0.0
var _sprint_latched: bool = false  # started by clicking the stick


## Turn to face a direction at once. Yaw in radians; 0 faces +Z (south), PI faces north.
func face(yaw: float) -> void:
	_body.rotation.y = yaw


## The way the player is facing (a unit vector; read x and z for the ground direction).
func facing() -> Vector3:
	return _body.global_basis.z


## For SaveGame.
func save_state() -> Dictionary:
	return {"at": global_position, "above_ground": SurveyMap.above_ground(global_position), "yaw": _body.rotation.y}


## Stays where the scene put them if something now stands in the saved place.
func load_state(state: Dictionary) -> void:
	if not state.has("at"):
		return
	var at := SurveyMap.on_ground(state["at"], maxf(state.get("above_ground", 0.0), 0.0)) + Vector3(0, 0.1, 0)
	face(state.get("yaw", PI))
	var collision := $Collision as CollisionShape3D
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = collision.shape
	query.transform = Transform3D(Basis(), at + Vector3(0, 0.3, 0)) * collision.transform
	query.collision_mask = collision_mask
	if get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
		place(at)


## Where the player holds things (the end of the chain).
func hand_position() -> Vector3:
	return global_position + Vector3(0, 0.9, 0) + _body.global_basis.z * 0.35


## Keep the player within `radius` metres (across the ground) of `point`, like the end of
## a chain hooked there. Call every frame the chain changes.
func set_leash(point: Vector3, radius: float) -> void:
	_leash_on = true
	_leash_point = point
	_leash_radius = maxf(radius, 0.0)


func clear_leash() -> void:
	_leash_on = false


func _apply_leash() -> void:
	if not _leash_on:
		return
	var offset := Vector2(global_position.x - _leash_point.x, global_position.z - _leash_point.z)
	var length := offset.length()
	if length <= _leash_radius or length < 0.001:
		return
	# Pulled back to the end of the chain, and stop moving outward.
	var dir := offset / length
	var held := Vector2(_leash_point.x, _leash_point.z) + dir * _leash_radius
	global_position.x = held.x
	global_position.z = held.y
	var outward := velocity.x * dir.x + velocity.z * dir.y
	if outward > 0.0:
		velocity.x -= dir.x * outward
		velocity.z -= dir.y * outward


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.is_action_pressed(&"sprint"):
		_sprint_latched = not _sprint_latched


## Put the player somewhere at once, without the picture sliding there.
func place(at: Vector3) -> void:
	global_position = at
	velocity = Vector3.ZERO
	reset_physics_interpolation()


## The speed for how the player is moving now, at full stick.
func pace() -> float:
	var s := SurveyMap.settings
	if Input.is_action_pressed(&"walk_slowly"):
		return s.slow_speed
	if _sprint_latched or Input.is_action_pressed(&"sprint"):
		return s.walk_speed if careful else s.sprint_speed
	return s.staff_carry_speed if careful else s.walk_speed


func _physics_process(delta: float) -> void:
	var stick := Vector2.ZERO
	if can_move:
		stick = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	var wish := Vector3(stick.x, 0.0, stick.y)
	if view != null:
		wish = view.flat_right() * stick.x - view.flat_forward() * stick.y

	if stick.length() < 0.3:
		_sprint_latched = false
	var target := wish * pace()  # analog sticks give partial speed
	var horizontal := Vector3(velocity.x, 0.0, velocity.z).move_toward(target, acceleration * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= gravity * delta
	move_and_slide()
	_apply_leash()

	var ahead := wish
	if SurveyMap.settings.face_with_camera and view != null and can_move:
		ahead = view.flat_forward()
	if ahead.length() > 0.1:
		var target_yaw := atan2(ahead.x, ahead.z)
		_body.rotation.y = lerp_angle(_body.rotation.y, target_yaw, 1.0 - exp(-turn_sharpness * delta))
