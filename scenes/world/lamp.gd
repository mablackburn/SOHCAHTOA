class_name Lamp
extends Interactable
## A lamp that lights itself at dusk, once the land it stands on is mapped (DESIGN.md, "Day and night").
## Light only works on mapped land: blank paper takes none, and a lamp out in it stays dark.
## Two kinds:
## - over one of Grandfather's survey stones: three slim legs with the lamp hung exactly over the stone's
##   point. There's no post, so an instrument can stand on the stone and look out between the legs. They're
##   in the way of a sighting only where they're really in front of it (SIGHT_LAYER), and never of the
##   chain or of walking.
## - by a road or in a village: a plain post with an arm.
## By a lit one the player can rest until morning.

## The player wants to rest here until morning.
signal rest_wanted

## Things that light what's near them: lights(at) says whether they light that place now.
const LIGHTS: StringName = &"lights"
## The physics layer for what's in the way of seeing but of nothing else: the fourth, value 8.
const SIGHT_LAYER: int = 8
const WOOD := Color(0.42, 0.29, 0.17)
const IRON := Color(0.3, 0.28, 0.27)
const BRASS := Color(0.78, 0.6, 0.25)
const FLAME := Color(1.0, 0.74, 0.38)
const TOP: float = 2.75
const FEET_APART: float = 0.85
const LEG_RADIUS: float = 0.022
const POST_HEIGHT: float = 2.9
const ARM: float = 0.5
## How bright the flame itself is drawn.
const GLOW: float = 2.2
## Land this close to what's mapped still shows a little (the soft edge), so a lamp there lights.
const EDGE: float = 1.5
## It comes on at this much of a night.
const COMES_ON_AT: float = 0.12

## The survey stone it stands over (SurveyMap.landmark_spots), or -1 for an ordinary lamp.
var spot: int = -1

## Set by the scene: func() -> bool, whether it's a time to rest and the player's hands are free.
var can_rest: Callable

var _level: float = 0.0  # 0 dark to 1 fully lit
var _mapped: bool = false
var _frame := Node3D.new()  # all but the flame
var _flame := MeshInstance3D.new()
var _flame_paint := StandardMaterial3D.new()
var _light := OmniLight3D.new()
var _flicker: float = randf() * 100.0


## Over a stone. `gap_toward`: a direction to leave clear of legs, to the stone it's paired with.
func stand_over(stone: int, gap_toward: Vector3) -> void:
	spot = stone
	_frame.add_to_group(WhiteFog.FADES)
	var facing := atan2(gap_toward.x, gap_toward.z)
	var body := StaticBody3D.new()
	body.collision_layer = SIGHT_LAYER
	body.collision_mask = 0
	_frame.add_child(body)
	for k: int in 3:
		var turn := facing + PI / 3.0 + TAU * k / 3.0
		var foot := Vector3(sin(turn), 0, cos(turn)) * FEET_APART + Vector3(0, -0.15, 0)
		var head := Vector3(sin(turn), 0, cos(turn)) * 0.04 + Vector3(0, TOP, 0)
		var place := Transform3D(Basis(Quaternion(Vector3.UP, (head - foot).normalized())), (foot + head) * 0.5)
		var leg := _rod(LEG_RADIUS, foot.distance_to(head), _plain(WOOD), place.origin)
		leg.basis = place.basis
		var shape := CylinderShape3D.new()
		shape.radius = LEG_RADIUS
		shape.height = foot.distance_to(head)
		var node := CollisionShape3D.new()
		node.shape = shape
		node.transform = place
		body.add_child(node)
	_rod(0.06, 0.05, _plain(BRASS), Vector3(0, TOP, 0))
	_hang_lamp(Vector3(0, TOP - 0.12, 0), _plain(IRON), _plain(BRASS))


## On a post by a road. `over`: the way its arm reaches.
func stand_alone(over: Vector3) -> void:
	var iron := RevealMaterials.surface(IRON, false)
	_rod(0.05, POST_HEIGHT, RevealMaterials.surface(WOOD, false), Vector3(0, POST_HEIGHT * 0.5 - 0.1, 0))
	var reach := Vector3(over.x, 0, over.z).normalized() * ARM
	var arm := _rod(0.025, ARM + 0.1, RevealMaterials.surface(WOOD, false), Vector3(0, POST_HEIGHT - 0.25, 0) + reach * 0.5)
	arm.basis = Basis(Quaternion(Vector3.UP, reach.normalized()))
	_hang_lamp(Vector3(0, POST_HEIGHT - 0.3, 0) + reach, iron, RevealMaterials.surface(BRASS, false))
	var shape := CylinderShape3D.new()
	shape.radius = 0.08
	shape.height = POST_HEIGHT
	var node := CollisionShape3D.new()
	node.shape = shape
	node.position.y = POST_HEIGHT * 0.5
	var body := StaticBody3D.new()
	body.add_child(node)
	add_child(body)


func _ready() -> void:
	add_to_group(LIGHTS)
	add_child(_frame)
	add_child(_flame)
	add_child(_light)
	_light.light_color = Color(1.0, 0.78, 0.5)
	_light.light_specular = 0.2
	_light.omni_attenuation = 0.9
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = 90.0
	_light.distance_fade_length = 30.0
	SurveyMap.changed.connect(_look_at_land)
	_look_at_land()
	_show_level()


func _look_at_land() -> void:
	_mapped = SurveyMap.distance_from_shown_land(global_position) <= EDGE
	_frame.visible = spot < 0 or SurveyMap.is_landmark_shown(spot)


func _process(delta: float) -> void:
	var wanted := 1.0 if _mapped and DayNight.darkness_now > COMES_ON_AT else 0.0
	if _level == wanted and wanted == 0.0:
		return
	_level = move_toward(_level, wanted, delta * 0.8)
	_flicker += delta
	_show_level()


func _show_level() -> void:
	var s := SurveyMap.settings
	_flame.visible = _level > 0.01
	_light.visible = _level > 0.01
	_light.omni_range = s.lamp_reach * 1.35  # it dies away before its full range
	_light.light_energy = _level * s.lamp_light * (1.0 + 0.04 * sin(_flicker * 7.0) + 0.03 * sin(_flicker * 11.7))
	_flame_paint.emission_energy_multiplier = _level * GLOW


func is_lit() -> bool:
	return _level > 0.5


## Whether its light falls on a place.
func lights(at: Vector3) -> bool:
	return is_lit() and SurveyMath.ground_distance(at, global_position) <= SurveyMap.settings.lamp_reach


func can_interact(from: Vector3) -> bool:
	return is_lit() and can_rest.is_valid() and distance_to(from) <= reach and can_rest.call()


func prompt() -> String:
	return "Rest here until morning"


func interact() -> void:
	rest_wanted.emit()


## The lantern: a cap, a base and two hoops, with the flame between.
func _hang_lamp(at: Vector3, iron: Material, brass: Material) -> void:
	_rod(0.006, 0.14, iron, at + Vector3(0, -0.02, 0))
	var cap := CylinderMesh.new()
	cap.top_radius = 0.02
	cap.bottom_radius = 0.11
	cap.height = 0.07
	cap.radial_segments = 8
	_part(cap, brass, at + Vector3(0, -0.12, 0))
	_rod(0.08, 0.025, brass, at + Vector3(0, -0.38, 0))
	for k: int in 4:
		var turn := TAU * k / 4.0
		_rod(0.005, 0.24, iron, at + Vector3(sin(turn) * 0.072, -0.265, cos(turn) * 0.072))
	var drop := SphereMesh.new()
	drop.radius = 0.045
	drop.height = 0.15
	drop.radial_segments = 10
	drop.rings = 6
	_flame.mesh = drop
	_flame.position = at + Vector3(0, -0.27, 0)
	_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flame_paint.albedo_color = Color.BLACK
	_flame_paint.emission_enabled = true
	_flame_paint.emission = FLAME
	_flame.material_override = _flame_paint
	_light.position = _flame.position


func _rod(radius: float, length: float, paint: Material, at: Vector3) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 8
	mesh.rings = 1
	return _part(mesh, paint, at)


func _part(mesh: Mesh, paint: Material, at: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = paint
	part.position = at
	_frame.add_child(part)
	return part


func _plain(colour: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = colour
	return paint
