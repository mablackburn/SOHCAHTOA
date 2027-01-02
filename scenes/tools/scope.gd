class_name Scope
extends Node3D
## Grandfather's scope: a little telescope, held in the hand (DESIGN.md, "The scope"). One button raises it
## to the player's eye and lowers it again, whatever else they're doing, as long as it's in the pack.
## It brings things closer (settings.scope_zoom), and through it stakes and people can be made out
## settings.scope_reach times as far off as by eye. It measures nothing. With the alidade in the pack as
## well, that sees as far as this does (SightingStaff.power()).

signal opened
signal closed
signal prompt_changed(text: String)

const EASE_TIME: float = 0.3
const EYE_HEIGHT: float = 1.6
const MAX_DOWN_DEGREES: float = 60.0
const MAX_UP_DEGREES: float = 75.0
## The round view, as a share of the screen's height, and where its edge comes in from.
const VIEW_RADIUS: float = 0.47
const WIDE_RADIUS: float = 1.3

## Set by the scene.
var player: Player
var rig: CameraRig
var kit: ToolKit
## Whether the player's eyes and hands are free for it: func() -> bool.
var can_open: Callable

var _open: bool = false
var _yaw: float = 0.0  # radians
var _tilt: float = 0.0  # degrees, up is positive
var _ease: float = 0.0
var _start := Transform3D.IDENTITY
var _camera := Camera3D.new()
var _sheet := CanvasLayer.new()
var _tube := ShaderMaterial.new()


func _ready() -> void:
	_camera.near = 0.05
	_camera.far = 1500.0
	_camera.attributes = CameraAttributesPractical.new()  # without the far blur
	add_child(_camera)
	_tube.shader = preload("res://scenes/tools/scope_view.gdshader")
	var rect := ColorRect.new()
	rect.material = _tube
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.layer = 0  # under the prompts, the speech and the menus
	_sheet.visible = false
	_sheet.add_child(rect)
	add_child(_sheet)
	set_process(false)
	set_physics_process(false)
	kit.changed.connect(func() -> void:
		if not kit.carries(&"scope"):
			close())


func is_open() -> bool:
	return _open


## How many times closer things are now for making them out, 1 while it's down.
func power() -> float:
	return lerpf(1.0, SurveyMap.settings.scope_reach, smoothstep(0.0, 1.0, _ease)) if _open else 1.0


## Raise it to the eye, looking the way the camera does, level. The player stands still meanwhile.
func open() -> void:
	if _open or not kit.carries(&"scope") or not can_open.call():
		return
	_open = true
	var ahead := rig.flat_forward()
	_yaw = atan2(-ahead.x, -ahead.z)
	_tilt = 0.0
	_ease = 0.0
	_start = rig.camera.global_transform
	player.can_move = false
	player.visible = false
	_sheet.visible = true
	_place()
	_camera.make_current()
	set_process(true)
	set_physics_process(true)
	opened.emit()
	prompt_changed.emit("[V / D-pad down]  Lower the scope")


## Lower it. The player is left looking toward what they had in view.
func close() -> void:
	if not _open:
		return
	_open = false
	_sheet.visible = false
	set_process(false)
	set_physics_process(false)
	player.visible = true
	player.can_move = true
	rig.yaw_degrees = rad_to_deg(_yaw)
	rig.snap_to_follow()
	rig.camera.make_current()
	closed.emit()
	prompt_changed.emit("")


## Look round, in degrees (positive = right and up).
func look(turn: float, tilt: float) -> void:
	_yaw = wrapf(_yaw - deg_to_rad(turn), -PI, PI)
	_tilt = clampf(_tilt + tilt, -MAX_DOWN_DEGREES, MAX_UP_DEGREES)


## Every tick, as a hooked chain lets the player walk again each time.
func _physics_process(_delta: float) -> void:
	player.can_move = false


func _process(delta: float) -> void:
	_ease = minf(_ease + delta / EASE_TIME, 1.0)
	var stick := Input.get_vector(&"camera_left", &"camera_right", &"camera_up", &"camera_down")
	stick *= stick.length() * SurveyMap.settings.camera_stick_speed * _steadied() * delta
	look(stick.x, -stick.y * _vertical_sign())
	_place()


func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	var motion := event as InputEventMouseMotion
	if motion != null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var by := motion.screen_relative * SurveyMap.settings.camera_mouse_sensitivity * _steadied()
		look(by.x, -by.y * _vertical_sign())
		return
	# With the cursor free, a click belongs to the game (it captures the mouse again).
	if event is InputEventMouseButton and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event.is_action_pressed(&"look_far") or event.is_action_pressed(&"dismiss") or event.is_action_pressed(&"tool_sight") or event.is_action_pressed(&"tool_toggle"):
		close()
	elif not (event.is_action_pressed(&"pull_stake") or event.is_action_pressed(&"tool_use")):
		return  # those two wait until it's down
	get_viewport().set_input_as_handled()


func _vertical_sign() -> float:
	return -1.0 if rig.invert_y else 1.0


## Turning is slowed as much as the view is magnified, so aiming feels the same.
func _steadied() -> float:
	return _camera.fov / rig.camera.fov


func _place() -> void:
	var t := smoothstep(0.0, 1.0, _ease)
	var eye := player.get_global_transform_interpolated().origin + Vector3(0, EYE_HEIGHT, 0)
	var view := Transform3D(Basis.from_euler(Vector3(deg_to_rad(_tilt), _yaw, 0.0)), eye)
	_camera.global_transform = _start.interpolate_with(view, t)
	_camera.fov = lerpf(rig.camera.fov, SurveyMath.magnified_fov(rig.camera.fov, SurveyMap.settings.scope_zoom), t)
	_tube.set_shader_parameter(&"radius", lerpf(WIDE_RADIUS, VIEW_RADIUS, t))
	_tube.set_shader_parameter(&"light", lerpf(1.0, 0.3, DayNight.darkness_now))
