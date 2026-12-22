class_name Player
extends CharacterBody3D
## Stand-in player: a floating capsule.
## It walks to a point you tap, or toward your finger while you hold it down.
## No pathfinding yet: it walks straight and slides along walls, and gives up if stuck.
## Its origin is at its feet. People are always visible, so it uses a normal material.

@export var speed: float = 6.0
@export var gravity: float = 20.0
## How high the capsule floats and bobs.
@export var float_height: float = 1.25
@export var bob_amount: float = 0.12

@onready var _body: Node3D = $Body

var _target := Vector3.ZERO
var _has_target: bool = false
var _stuck_time: float = 0.0
var _bob_time: float = 0.0


## Walk to this point (on the ground).
func move_to(point: Vector3) -> void:
	_target = point
	_has_target = true
	_stuck_time = 0.0


func stop() -> void:
	_has_target = false


func is_moving() -> bool:
	return _has_target


func _physics_process(delta: float) -> void:
	var horizontal := Vector3.ZERO
	if _has_target:
		var to_target := Vector3(_target.x - global_position.x, 0.0, _target.z - global_position.z)
		if to_target.length() < 0.3:
			_has_target = false
		else:
			horizontal = to_target.normalized() * speed
			_body.rotation.y = atan2(horizontal.x, horizontal.z)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= gravity * delta

	var before := global_position
	move_and_slide()

	# Give up if we're barely moving (pressed against a wall or a slope too steep).
	var moved := Vector2(global_position.x - before.x, global_position.z - before.z).length()
	if _has_target and moved < speed * delta * 0.2:
		_stuck_time += delta
		if _stuck_time > 0.4:
			_has_target = false
	else:
		_stuck_time = 0.0

	_bob_time += delta
	_body.position.y = float_height + sin(_bob_time * 2.5) * bob_amount
