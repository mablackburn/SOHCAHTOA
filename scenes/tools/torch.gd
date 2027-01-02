class_name Torch
extends Node3D
## The player's walking stick, which is also a torch (DESIGN.md, "Day and night"). It's always with them and
## takes no room in the pack: in the right hand when that's free, otherwise slung on the pack with its head
## above the shoulder, so it gives light either way. The "torch" button lights it and puts it out.
## Light belongs to the map: out on unmapped land it goes dark, and comes back by itself on land that shows.
## Its origin is where the hand goes.

## It has gone dark because there's no map where the player is.
signal went_dark

## The right hand, in the player figure's space.
const HAND := Vector3(-0.31, 0.98, 0.24)
const LENGTH: float = 1.5
const HAND_UP: float = 0.93  # from its foot to the hand
const RADIUS: float = 0.014
## Where its foot and head are while it's slung, from the middle of the pack's back.
const SLUNG_FOOT := Vector3(0.27, -0.72, -0.04)
const SLUNG_HEAD := Vector3(0.33, 0.76, -0.1)
const WOOD := Color(0.4, 0.27, 0.16)
const WRAP := Color(0.24, 0.2, 0.17)
const FLAME := Color(1.0, 0.68, 0.3)
const GLOW: float = 2.4

## Set by the scene.
var player: Player

## Whether the player wants it lit.
var lit: bool = false
var _level: float = 0.0  # 0 dark to 1 burning
var _on_map: bool = true
var _look_in: float = 0.0
var _flicker: float = 0.0
var _stick := Node3D.new()
var _flame := MeshInstance3D.new()
var _flame_paint := StandardMaterial3D.new()
var _light := OmniLight3D.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # it goes on burning while the player reads by it
	add_child(_stick)
	_rod(RADIUS, LENGTH, WOOD, Vector3(0, LENGTH * 0.5 - HAND_UP, 0))
	_rod(0.032, 0.13, WRAP, Vector3(0, LENGTH - HAND_UP - 0.03, 0))
	var drop := SphereMesh.new()
	drop.radius = 0.055
	drop.height = 0.22
	drop.radial_segments = 10
	drop.rings = 6
	_flame.mesh = drop
	_flame.position = Vector3(0, LENGTH - HAND_UP + 0.1, 0)
	_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flame_paint.albedo_color = Color.BLACK
	_flame_paint.emission_enabled = true
	_flame_paint.emission = FLAME
	_flame.material_override = _flame_paint
	_stick.add_child(_flame)
	_light.light_color = Color(1.0, 0.74, 0.46)
	_light.light_specular = 0.2
	_light.position = Vector3(0, LENGTH - HAND_UP + 0.25, 0)
	add_child(_light)
	player.posed.connect(_follow)
	_show_level()


func toggle() -> void:
	lit = not lit
	_look_in = 0.0


## How brightly it burns now, 0..1.
func burning() -> float:
	return _level


## For SaveGame.
func save_state() -> Dictionary:
	return {"lit": lit}


func load_state(state: Dictionary) -> void:
	lit = state.get("lit", false)


func _process(delta: float) -> void:
	_stick.visible = player.is_visible_in_tree()  # not while looking through a tool; the light stays
	if lit:
		_look_in -= delta
		if _look_in <= 0.0:
			_look_in = 0.25
			var on_map := SurveyMap.distance_from_shown_land(player.global_position) <= Lamp.EDGE
			if _on_map and not on_map and _level > 0.5:
				went_dark.emit()
			_on_map = on_map
	var wanted := 1.0 if lit and _on_map else 0.0
	if _level == wanted and wanted == 0.0:
		return
	_level = move_toward(_level, wanted, delta * 2.0)
	_flicker += delta
	_show_level()


func _show_level() -> void:
	var s := SurveyMap.settings
	var waver := 1.0 + 0.06 * sin(_flicker * 9.0) + 0.05 * sin(_flicker * 14.3)
	_flame.visible = _level > 0.01
	_flame.scale = Vector3(1.0, waver, 1.0) * maxf(_level, 0.01)
	_flame_paint.emission_energy_multiplier = _level * GLOW
	_light.visible = _level > 0.01
	_light.omni_range = s.torch_reach * 1.35
	# By day it's only a flame: it adds next to nothing to the sun.
	_light.light_energy = _level * s.torch_light * waver * lerpf(0.25, 1.0, DayNight.darkness_now)


## To the hand, or to the pack, as they're drawn this frame.
func _follow() -> void:
	if not player.is_inside_tree():
		return  # the scene is being put away
	if player.carries_stick():
		var turned := player.figure_basis()
		global_transform = Transform3D(turned * Basis(Vector3.RIGHT, 0.07), player.grip(ArmPose.Hand.RIGHT))
		return
	var pack := player.pack.get_global_transform_interpolated()
	var foot := pack * SLUNG_FOOT
	var up := (pack * SLUNG_HEAD - foot).normalized()
	global_transform = Transform3D(Basis(Quaternion(Vector3.UP, up)), foot + up * HAND_UP)


func _rod(radius: float, length: float, colour: Color, at: Vector3) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius * 0.85
	mesh.height = length
	mesh.radial_segments = 8
	mesh.rings = 1
	var paint := StandardMaterial3D.new()
	paint.albedo_color = colour
	mesh.material = paint
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = at
	_stick.add_child(part)
