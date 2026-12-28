class_name ClinometerSight
extends Node3D
## Grandfather's clinometer in use: it stands on a tripod at one stake, and the player looks
## through it (first person) at the painted band on the stake the chain is hooked to.
##
## - The tripod is exactly as tall as the band (SurveyMap.MARK_HEIGHT), so the line of sight
##   runs parallel to the slope and its angle is the slope's angle.
## - Tilt with the camera controls until the cross-wires sit on the band. The weighted
##   string always hangs straight down, so it swings along the brass scale as you tilt.
## - "Use" takes the reading; "sight" or "take out the chain" steps back without one.
## It takes whatever angle it's pointed at and never says whether that's right.

signal opened
signal closed
## The player took a reading. angle: radians, up is positive.
signal sighted(angle: float)

const VIEW_FOV: float = 25.0
## How long the view takes to move in behind the instrument, seconds.
const EASE_TIME: float = 0.4
const MAX_TILT_DEGREES: float = 40.0
## How far the view can turn to either side of the line between the stakes.
const MAX_TURN_DEGREES: float = 20.0
const SCALE_RADIUS: float = 0.085
const TRIPOD_SPREAD: float = 0.5
const BRASS := Color(0.8, 0.62, 0.27)
const INK := Color(0.13, 0.1, 0.08)
const WOOD := Color(0.5, 0.34, 0.19)

## Finer than the walking camera, for careful aiming. Degrees per pixel of mouse movement.
@export var mouse_sensitivity: float = 0.04
## Degrees per second at full stick (gentler near the middle).
@export var stick_speed: float = 25.0
## How quickly the weighted string settles (higher = quicker).
@export var string_sharpness: float = 9.0

## The walking camera, to start the view from and to share its "invert" choice. Set by the scene.
var rig: CameraRig

var _open: bool = false
var _tilt: float = 0.0  # degrees, up is positive
var _turn: float = 0.0  # degrees either side of the line between the stakes
var _line_yaw: float = 0.0  # radians
var _ease: float = 0.0
var _start := Transform3D.IDENTITY
var _string_angle: float = 0.0
var _legs: Array[MeshInstance3D] = []
var _tube := MeshInstance3D.new()

@onready var _camera: Camera3D = $Camera
@onready var _instrument: Node3D = $Camera/Instrument
@onready var _scale: Node3D = $Camera/Instrument/Scale
@onready var _string: Node3D = $Camera/Instrument/Scale/String
@onready var _tripod: Node3D = $Tripod


func _ready() -> void:
	visible = false
	set_process(false)
	_build_instrument()


func is_open() -> bool:
	return _open


## Stand the clinometer at `eye` and look towards `target` (level at first: finding the tilt is
## the player's job). ground: (x, z) -> height, for the tripod's feet.
func open(eye: Vector3, target: Vector3, ground: Callable) -> void:
	if _open:
		return
	_open = true
	global_position = eye
	var to_target := target - eye
	_line_yaw = atan2(-to_target.x, -to_target.z)
	_tilt = 0.0
	_turn = 0.0
	_string_angle = 0.0
	_ease = 0.0
	_start = rig.camera.global_transform
	_stand_tripod(ground)
	_instrument.visible = false
	visible = true
	_place_camera()
	_camera.make_current()
	set_process(true)
	opened.emit()


## Step back from the instrument.
func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	set_process(false)
	rig.camera.make_current()
	closed.emit()


## Read the angle the instrument is pointed at now, and step back.
func take_reading() -> void:
	if not _open or _ease < 1.0:
		return
	var angle := deg_to_rad(_tilt)
	close()
	sighted.emit(angle)


## Point the instrument, in degrees (positive = right and up).
func aim(turn_change: float, tilt_change: float) -> void:
	_turn = clampf(_turn + turn_change, -MAX_TURN_DEGREES, MAX_TURN_DEGREES)
	_tilt = clampf(_tilt + tilt_change, -MAX_TILT_DEGREES, MAX_TILT_DEGREES)


func _process(delta: float) -> void:
	_ease = minf(_ease + delta / EASE_TIME, 1.0)
	_instrument.visible = _ease >= 1.0
	var stick := Input.get_vector(&"camera_left", &"camera_right", &"camera_up", &"camera_down")
	stick *= stick.length() * stick_speed * delta
	aim(stick.x, -stick.y * _vertical_sign())
	_string_angle = lerpf(_string_angle, _tilt, 1.0 - exp(-string_sharpness * delta))
	_string.rotation.z = deg_to_rad(_string_angle)
	_place_camera()


func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	var motion := event as InputEventMouseMotion
	if motion != null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		aim(motion.screen_relative.x * mouse_sensitivity, -motion.screen_relative.y * mouse_sensitivity * _vertical_sign())
		return
	# With the cursor free, a click belongs to the game (it captures the mouse again).
	if event is InputEventMouseButton and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event.is_action_pressed(&"tool_use"):
		take_reading()
	elif event.is_action_pressed(&"tool_sight") or event.is_action_pressed(&"tool_toggle"):
		close()
	elif not event.is_action_pressed(&"pull_stake"):  # the stake under the tripod stays put
		return
	get_viewport().set_input_as_handled()


func _vertical_sign() -> float:
	return -1.0 if rig.invert_y else 1.0


func _place_camera() -> void:
	var aimed := Basis.from_euler(Vector3(deg_to_rad(_tilt), _line_yaw - deg_to_rad(_turn), 0.0))
	var t := smoothstep(0.0, 1.0, _ease)
	_camera.global_transform = _start.interpolate_with(Transform3D(aimed, global_position), t)
	_camera.fov = lerpf(rig.camera.fov, VIEW_FOV, t)


## Three legs from just under the instrument down to the ground, wherever it is, and the
## sighting tube on top, pointing along the line between the stakes.
func _stand_tripod(ground: Callable) -> void:
	var top := Vector3(0, -0.06, 0)
	_tube.basis = Basis(Vector3.UP, _line_yaw) * Basis(Vector3.RIGHT, PI * 0.5)
	for i: int in _legs.size():
		var around := _line_yaw + TAU * (float(i) + 0.5) / _legs.size()
		var foot := Vector3(sin(around), 0.0, cos(around)) * TRIPOD_SPREAD
		foot.y = float(ground.call(global_position.x + foot.x, global_position.z + foot.z)) - global_position.y
		var leg := _legs[i]
		var along := top - foot
		leg.transform = Transform3D(Basis(Quaternion(Vector3.UP, along.normalized())).scaled_local(Vector3(1, along.length(), 1)), (top + foot) * 0.5)


## What's in front of the player's eye: a brass ring with cross-wires, and beside it the
## scale with its weighted string, turned to face the reader.
func _build_instrument() -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = WOOD
	for i: int in 3:
		var leg := MeshInstance3D.new()
		var leg_mesh := CylinderMesh.new()
		leg_mesh.top_radius = 0.02
		leg_mesh.bottom_radius = 0.015
		leg_mesh.height = 1.0
		leg_mesh.radial_segments = 6
		leg_mesh.material = wood
		leg.mesh = leg_mesh
		_tripod.add_child(leg)
		_legs.append(leg)
	var tube_mesh := CylinderMesh.new()
	tube_mesh.top_radius = 0.035
	tube_mesh.bottom_radius = 0.035
	tube_mesh.height = 0.3
	var brass := StandardMaterial3D.new()
	brass.albedo_color = BRASS
	tube_mesh.material = brass
	_tube.mesh = tube_mesh
	_tripod.add_child(_tube)

	var ring := TorusMesh.new()
	ring.inner_radius = 0.052
	ring.outer_radius = 0.058
	var ring_node := _add_part(_instrument, ring, BRASS, Vector3.ZERO)
	ring_node.rotation.x = PI * 0.5
	for size: Vector3 in [Vector3(0.106, 0.0006, 0.0006), Vector3(0.0006, 0.106, 0.0006)]:
		var wire := BoxMesh.new()
		wire.size = size
		_add_part(_instrument, wire, INK, Vector3.ZERO)

	_add_part(_scale, _scale_plate(), BRASS, Vector3.ZERO)
	for degrees: int in range(-40, 41, 5):
		var numbered := degrees % 10 == 0
		var down := Vector3(sin(deg_to_rad(degrees)), -cos(deg_to_rad(degrees)), 0.0)
		var tick := BoxMesh.new()
		tick.size = Vector3(0.0007, 0.009 if numbered else 0.005, 0.0004)
		var tick_node := _add_part(_scale, tick, INK, down * (SCALE_RADIUS - tick.size.y * 0.5) + Vector3(0, 0, 0.0006))
		tick_node.rotation.z = deg_to_rad(degrees)
		if numbered:
			var label := Label3D.new()
			label.text = str(absi(degrees))
			label.font_size = 48
			label.pixel_size = 0.00016
			label.outline_size = 0
			label.modulate = INK
			label.position = down * (SCALE_RADIUS - 0.015) + Vector3(0, 0, 0.0008)
			_scale.add_child(label)
	var line := BoxMesh.new()
	line.size = Vector3(0.0008, SCALE_RADIUS + 0.004, 0.0004)
	_add_part(_string, line, INK, Vector3(0, -line.size.y * 0.5, 0.0016))
	var weight := SphereMesh.new()
	weight.radius = 0.0045
	weight.height = 0.009
	_add_part(_string, weight, INK, Vector3(0, -line.size.y - 0.004, 0.002))


func _add_part(parent: Node3D, mesh: Mesh, colour: Color, at: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	# Drawn plainly so the scale reads the same in sun or shade.
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.position = at
	parent.add_child(part)
	return part


## A flat slice of a circle hanging below the string's pin.
func _scale_plate() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 24
	var half := deg_to_rad(MAX_TILT_DEGREES + 5.0)
	var radius := SCALE_RADIUS + 0.002
	for i: int in steps:
		var a := lerpf(-half, half, float(i) / steps)
		var b := lerpf(-half, half, float(i + 1) / steps)
		for corner: Vector3 in [Vector3(0, 0.004, 0), Vector3(sin(a), -cos(a), 0) * radius, Vector3(sin(b), -cos(b), 0) * radius]:
			st.add_vertex(corner)
	return st.commit()
