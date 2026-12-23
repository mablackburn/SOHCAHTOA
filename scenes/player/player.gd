class_name Player
extends CharacterBody3D
## Stand-in player: a floating capsule.
## Walks with the left stick or WASD, relative to the camera: pushing forward walks away
## from the camera. Turns smoothly to face where it's going.
## Its origin is at its feet. People are always visible, so it uses a normal material.

@export var speed: float = 6.0
## How quickly it reaches full speed and stops (metres per second, per second).
@export var acceleration: float = 40.0
## How quickly it turns to face its direction of travel (higher = snappier).
@export var turn_sharpness: float = 12.0
@export var gravity: float = 20.0
## How high the capsule floats and bobs.
@export var float_height: float = 1.25
@export var bob_amount: float = 0.12

## The camera whose view movement is relative to. Set by the scene.
var view: CameraRig
## False while something else (a menu, a cutscene) has control.
var can_move: bool = true

@onready var _body: Node3D = $Body

var _bob_time: float = 0.0


## Turn to face a direction at once. Yaw in radians; 0 faces +Z (south), PI faces north.
func face(yaw: float) -> void:
	_body.rotation.y = yaw


func _physics_process(delta: float) -> void:
	var stick := Vector2.ZERO
	if can_move:
		stick = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	var wish := Vector3(stick.x, 0.0, stick.y)
	if view != null:
		wish = view.flat_right() * stick.x - view.flat_forward() * stick.y

	var target := wish * speed  # analog sticks give partial speed
	var horizontal := Vector3(velocity.x, 0.0, velocity.z).move_toward(target, acceleration * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= gravity * delta
	move_and_slide()

	if wish.length() > 0.1:
		var target_yaw := atan2(wish.x, wish.z)
		_body.rotation.y = lerp_angle(_body.rotation.y, target_yaw, 1.0 - exp(-turn_sharpness * delta))

	_bob_time += delta
	_body.position.y = float_height + sin(_bob_time * 2.5) * bob_amount
