class_name MeasuringChain
extends Node3D
## The first surveying tool: a measuring chain (20 m by default, settings.chain_length).
## While it's in hand, a ring shows how far the chain reaches from the player, and lines
## show what a stake driven here would measure to: green = would link, red = too steep,
## orange = something blocks the line of sight.
## The player drives a stake where they stand, or pulls up a stake they're standing at.

signal preview_changed

## Standing this close to a stake counts as "at" it.
const STAKE_PICK_RADIUS: float = 1.5
const INSTRUMENT_HEIGHT: float = 1.5
const OK_COLOR := Color(0.15, 0.6, 0.25)
const STEEP_COLOR := Color(0.85, 0.25, 0.2)
const BLOCKED_COLOR := Color(0.95, 0.55, 0.1)
const RING_COLOR := Color(0.12, 0.16, 0.35)

var player: Player
## Ground height at (x, z), used to lay the ring on the ground: (x: float, z: float) -> float.
var ground_height: Callable
## Whether the chain is in the player's hand.
var active: bool = false:
	set(value):
		active = value
		visible = value
		preview_changed.emit()
## What a stake at the player's feet would measure to (see SurveyMap.preview_station).
var preview: Array[Dictionary] = []
## Index of the stake the player is standing at, or -1.
var stake_here: int = -1

var _mesh := ImmediateMesh.new()
var _lines := MeshInstance3D.new()
var _materials: Dictionary = {}  # Color -> StandardMaterial3D
var _labels: Array[Label3D] = []


func _ready() -> void:
	visible = false
	_lines.mesh = _mesh
	add_child(_lines)
	for i: int in 4:
		var label := Label3D.new()
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.fixed_size = true
		label.pixel_size = 0.0006
		label.font_size = 32
		label.outline_size = 10
		label.outline_modulate = Color(1, 1, 1)
		label.no_depth_test = true
		add_child(label)
		_labels.append(label)


func _process(_delta: float) -> void:
	if not active or player == null:
		return
	var feet := player.global_position
	preview = SurveyMap.preview_station(feet)
	stake_here = SurveyMap.nearest_station(feet, STAKE_PICK_RADIUS)
	_draw(feet)
	preview_changed.emit()


## Drive a stake where the player stands. Returns false if there's already one here.
func drive_stake() -> bool:
	if player == null or stake_here >= 0:
		return false
	return SurveyMap.add_station(player.global_position)


## Pull up the stake the player is standing at (not the town's landmarks).
func pull_up_stake() -> void:
	if stake_here >= 0 and not SurveyMap.permanent[stake_here]:
		SurveyMap.remove_station(stake_here)


## The "use tool" button: drive a stake, or pull up the one you're standing at.
func use() -> void:
	if not active:
		return
	if stake_here >= 0:
		pull_up_stake()
	else:
		drive_stake()


func _draw(feet: Vector3) -> void:
	_mesh.clear_surfaces()
	# The ring: how far the chain reaches.
	var reach := SurveyMap.settings.chain_length
	_mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, _material(RING_COLOR))
	for i: int in 73:
		var a := TAU * i / 72.0
		var x := feet.x + cos(a) * reach
		var z := feet.z + sin(a) * reach
		var y: float = ground_height.call(x, z) + 0.2 if ground_height.is_valid() else feet.y
		_mesh.surface_add_vertex(Vector3(x, y, z))
	_mesh.surface_end()

	for label: Label3D in _labels:
		label.visible = false
	var from := feet + Vector3(0, INSTRUMENT_HEIGHT, 0)
	for k: int in preview.size():
		var entry: Dictionary = preview[k]
		var color := OK_COLOR
		var text := "%d m" % roundi(entry["distance"])
		match entry["result"]:
			SurveyMath.Measure.TOO_STEEP:
				color = STEEP_COLOR
				text = "too steep"
			SurveyMath.Measure.BLOCKED:
				color = BLOCKED_COLOR
				text = "blocked"
		var to: Vector3 = SurveyMap.positions[entry["index"]] + Vector3(0, 1.8, 0)
		_mesh.surface_begin(Mesh.PRIMITIVE_LINES, _material(color))
		_mesh.surface_add_vertex(from)
		_mesh.surface_add_vertex(to)
		_mesh.surface_end()
		if k < _labels.size():
			_labels[k].visible = true
			_labels[k].text = text
			_labels[k].modulate = color
			_labels[k].position = from.lerp(to, 0.5)


func _material(color: Color) -> StandardMaterial3D:
	if not _materials.has(color):
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = color
		mat.no_depth_test = true
		_materials[color] = mat
	return _materials[color]
