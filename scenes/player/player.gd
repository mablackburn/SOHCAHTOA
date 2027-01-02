class_name Player
extends CharacterBody3D
## The player, with a stand-in body (PersonFigure) that walks and jogs by itself.
## Walks with the left stick or WASD, relative to the camera: pushing forward walks away
## from the camera. Turns smoothly to face where it's going, or always faces where the camera looks
## (settings.face_with_camera). Hold "sprint" or "walk slowly" to change pace; on a controller,
## clicking the stick starts a sprint that lasts until the stick is let go. Speeds are in the tuning
## panel's Movement tab.
## With the chain out, the hands hold it (hold_chain). The pack on their back is `pack` (Backpack).
## Its origin is at its feet. People are always visible, so it uses a normal material.

## The arms and hands have just been put where they're drawn this frame: grip() can be asked now.
signal posed

enum ChainHold { NONE, COIL, PAYING_OUT, PULLING }

## Where the hands go, in the figure's space (ArmPose), with the coil in the left hand. Mirrored when it's
## in the right.
const COIL_HAND := Vector3(0.25, 1.0, 0.27)
const PAYING_OUT_HAND := Vector3(-0.27, 0.93, 0.06)
const PULLING_FRONT_HAND := Vector3(-0.07, 1.06, 0.38)
const PULLING_BACK_HAND := Vector3(0.1, 1.0, 0.14)
## The coil changes hands once the chain comes this far from the coil's side (sine of the angle), so it isn't
## passed back and forth while the chain is straight ahead or behind.
const SWAP_HANDS_AT: float = 0.35
const PULLING_LEAN: float = 0.2
## Where the pack meets the back, in the figure's space.
const PACK_AT := Vector3(0, 1.27, -0.13)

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
## Testing: being walked about by AutoMoves instead of the controls, this way (in the world, 0..1), and
## where the saved game should say they are meanwhile.
var led: bool = false
var led_way := Vector3.ZERO
var led_fast: bool = false
var led_from := Vector3.ZERO

@onready var _body: Node3D = $Body
@onready var _figure: PersonFigure = $Body/Figure

## What's on their back.
var pack := Backpack.new()

var _arms := ArmPose.new()
var _coil_hand := ArmPose.Hand.LEFT
## Whether the hands are full, so the walking stick goes on the pack (Torch).
var _has_chain: bool = false
var _has_tool: bool = false

var _leash_on: bool = false
var _leash_point := Vector3.ZERO
var _leash_radius: float = 0.0
var _stood_at := Vector3.INF
var _sprint_latched: bool = false  # started by clicking the stick


func _ready() -> void:
	_arms.figure = _figure
	_figure.skeleton().add_child(_arms)
	_figure.skeleton().skeleton_updated.connect(posed.emit)
	pack.position = PACK_AT
	_figure.add_child(pack)
	_figure.wear(pack, "spine_03")
	_take_up_stick()


## Turn to face a direction at once. Yaw in radians; 0 faces +Z (south), PI faces north.
func face(yaw: float) -> void:
	_body.rotation.y = yaw


## The way the player is facing (a unit vector; read x and z for the ground direction).
func facing() -> Vector3:
	return _body.global_basis.z


## For SaveGame.
func save_state() -> Dictionary:
	# Where they last stood, so a game is never saved in the middle of a fall.
	var at := led_from if led else _stood_at if _stood_at.is_finite() else global_position
	return {"at": at, "above_ground": SurveyMap.above_ground(at), "yaw": _body.rotation.y}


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


## Where the chain counts as held, for its leash and for what it catches on. It stays put while the arms
## move, so how the chain looks never changes a reading. What's drawn goes to grip().
func hand_position() -> Vector3:
	return global_position + Vector3(0, 0.9, 0) + _body.global_basis.z * 0.35


## How the chain is being held, and where it runs to (in the world). Only for looks.
func hold_chain(how: ChainHold, to: Vector3 = Vector3.ZERO) -> void:
	var away := to - global_position
	away.y = 0.0
	_figure.turn_to = away.normalized() if how == ChainHold.PULLING else Vector3.ZERO
	_arms.lean = PULLING_LEAN if how == ChainHold.PULLING else 0.0
	var pull := (_figure.global_basis.inverse() * away).normalized()  # x: how far to the player's left
	if how == ChainHold.PAYING_OUT and absf(pull.x) > SWAP_HANDS_AT:
		# The hand on the chain's side pays it out, so it never runs through the player.
		_coil_hand = ArmPose.Hand.RIGHT if pull.x > 0.0 else ArmPose.Hand.LEFT
	var paying := chain_hand()
	var side := Vector3(1, 1, 1) if _coil_hand == ArmPose.Hand.LEFT else Vector3(-1, 1, 1)
	_has_chain = how != ChainHold.NONE
	match how:
		ChainHold.NONE:
			_arms.let_go(_coil_hand)
			_arms.let_go(paying)
			_take_up_stick()
		ChainHold.COIL:
			_arms.hold(_coil_hand, COIL_HAND * side)
			_arms.let_go(paying)
		ChainHold.PAYING_OUT:
			# This hand trails toward wherever the chain comes from.
			_arms.hold(_coil_hand, COIL_HAND * side)
			_arms.hold(paying, PAYING_OUT_HAND * side + Vector3(pull.x * 0.1, 0.0, pull.z * 0.2))
		ChainHold.PULLING:
			_arms.hold(_coil_hand, PULLING_BACK_HAND * side)
			_arms.hold(paying, PULLING_FRONT_HAND * side)


## Hold something upright in the right hand, at a place in the figure's space (zero = put it away).
func hold_tool(at: Vector3) -> void:
	_has_tool = at != Vector3.ZERO
	if at == Vector3.ZERO:
		_arms.let_go(ArmPose.Hand.RIGHT)
		_take_up_stick()
	else:
		_arms.hold(ArmPose.Hand.RIGHT, at)


## Hold a book or a map with both wrists at these places in the figure's space (HeldPages).
func hold_pages(left: Vector3, right: Vector3) -> void:
	_arms.steady = true
	_arms.hold(ArmPose.Hand.LEFT, left)
	_arms.hold(ArmPose.Hand.RIGHT, right)


func let_go_of_pages() -> void:
	if _arms.steady:
		_arms.steady = false
		_arms.let_go(ArmPose.Hand.LEFT)
		_arms.let_go(ArmPose.Hand.RIGHT)
		_take_up_stick()


## Whether the walking stick is in the right hand, not slung on the pack.
func carries_stick() -> bool:
	return not (_has_chain or _has_tool or _arms.steady)


func _take_up_stick() -> void:
	if carries_stick():
		_arms.hold(ArmPose.Hand.RIGHT, Torch.HAND)


## The hand the chain runs to, and the one with the rest of it in a coil.
func chain_hand() -> ArmPose.Hand:
	return ArmPose.Hand.RIGHT if _coil_hand == ArmPose.Hand.LEFT else ArmPose.Hand.LEFT


func coil_hand() -> ArmPose.Hand:
	return _coil_hand


## Where a hand really is, for drawing what it holds. Ask when `posed` says so.
func grip(hand: ArmPose.Hand) -> Vector3:
	return _arms.grip(hand)


## Which way the figure is turned, as drawn. It can differ from facing() while it's busy.
func figure_basis() -> Basis:
	return _figure.get_global_transform_interpolated().basis.orthonormalized()


## Where the figure is and which way it's turned, as drawn.
func figure_transform() -> Transform3D:
	return Transform3D(figure_basis(), _figure.get_global_transform_interpolated().origin)


## Stand still and face this way while looking at what they're carrying, though the game is paused (Journal).
func pose_to_look(way: Vector3) -> void:
	_figure.process_mode = Node.PROCESS_MODE_ALWAYS
	_figure.turn_to = way


func stop_looking() -> void:
	_figure.process_mode = Node.PROCESS_MODE_INHERIT
	_figure.turn_to = Vector3.ZERO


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
	_stood_at = at
	velocity = Vector3.ZERO
	reset_physics_interpolation()


## The speed for how the player is moving now, at full stick.
func pace() -> float:
	var s := SurveyMap.settings
	if led:
		return s.sprint_speed if led_fast else s.walk_speed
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
	if led:
		wish = led_way if can_move else Vector3.ZERO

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
	if is_on_floor():
		_stood_at = global_position

	var ahead := wish
	if SurveyMap.settings.face_with_camera and view != null and can_move:
		ahead = view.flat_forward()
	if ahead.length() > 0.1:
		var target_yaw := atan2(ahead.x, ahead.z)
		_body.rotation.y = lerp_angle(_body.rotation.y, target_yaw, 1.0 - exp(-turn_sharpness * delta))
