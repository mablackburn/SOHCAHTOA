class_name CameraRig
extends Node3D
## Three-quarter camera looking down at a point on the ground (this node's position).
## Touch first: one-finger drag pans, two-finger pinch zooms, a quick tap emits `tapped`.
## The mouse works too (it is turned into touches by Project Settings); the scroll wheel
## zooms as an optional extra for desktop testing.
## Taps and drags that start on a Control in the "ui_blocker" group are ignored.

signal tapped(screen_position: Vector2)

@export var yaw_degrees: float = 45.0
@export var pitch_degrees: float = 55.0
@export var distance: float = 110.0
@export var min_distance: float = 10.0
@export var max_distance: float = 380.0
## How far from the island's centre the camera can be panned.
@export var bounds: float = 200.0
## A touch that moves less than this many pixels counts as a tap.
@export var tap_slop_pixels: float = 12.0

@onready var camera: Camera3D = $Camera3D

var _touches: Dictionary = {}  # touch index -> current screen position
var _gesture_moved: float = 0.0
var _gesture_multi: bool = false
var _gesture_blocked: bool = false
var _pinch_start_distance: float = 0.0
var _pinch_start_zoom: float = 0.0


func _ready() -> void:
	_update_camera()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_on_touch(event as InputEventScreenTouch)
	elif event is InputEventScreenDrag:
		_on_drag(event as InputEventScreenDrag)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_set_distance(distance * 0.9)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_set_distance(distance * 1.1)


func _on_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		if _touches.is_empty():
			_gesture_moved = 0.0
			_gesture_multi = false
			_gesture_blocked = _is_over_ui(event.position)
		_touches[event.index] = event.position
		if _touches.size() >= 2:
			_gesture_multi = true
			_start_pinch()
	else:
		_touches.erase(event.index)
		if _touches.is_empty():
			if not _gesture_blocked and not _gesture_multi and _gesture_moved < tap_slop_pixels:
				tapped.emit(event.position)
		elif _touches.size() >= 2:
			_start_pinch()


func _on_drag(event: InputEventScreenDrag) -> void:
	if _gesture_blocked or not _touches.has(event.index):
		return
	_touches[event.index] = event.position
	_gesture_moved += event.relative.length()
	if _touches.size() >= 2:
		var d := _pinch_distance()
		if d > 1.0 and _pinch_start_distance > 1.0:
			_set_distance(_pinch_start_zoom * _pinch_start_distance / d)
	elif not _gesture_multi and _gesture_moved >= tap_slop_pixels:
		_pan(event.relative)


func _start_pinch() -> void:
	_pinch_start_distance = _pinch_distance()
	_pinch_start_zoom = distance


func _pinch_distance() -> float:
	var points: Array = _touches.values()
	if points.size() < 2:
		return 0.0
	return (points[0] as Vector2).distance_to(points[1] as Vector2)


## Moves the camera so the ground follows the finger.
func _pan(screen_delta: Vector2) -> void:
	var view_height := get_viewport().get_visible_rect().size.y
	var world_per_pixel := 2.0 * distance * tan(deg_to_rad(camera.fov) * 0.5) / view_height
	var right := camera.global_basis.x
	right.y = 0.0
	right = right.normalized()
	var forward := -camera.global_basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var foreshortening := 1.0 / sin(deg_to_rad(pitch_degrees))
	position += (-right * screen_delta.x + forward * screen_delta.y * foreshortening) * world_per_pixel
	position.x = clampf(position.x, -bounds, bounds)
	position.z = clampf(position.z, -bounds, bounds)
	_update_camera()


func _set_distance(value: float) -> void:
	distance = clampf(value, min_distance, max_distance)
	_update_camera()


func _update_camera() -> void:
	var yaw := deg_to_rad(yaw_degrees)
	var pitch := deg_to_rad(pitch_degrees)
	var offset := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * distance
	camera.global_position = global_position + offset
	camera.look_at(global_position, Vector3.UP)


func _is_over_ui(screen_position: Vector2) -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"ui_blocker"):
		var control := node as Control
		if control != null and control.is_visible_in_tree() and control.get_global_rect().has_point(screen_position):
			return true
	return false
