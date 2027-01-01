class_name PersonFigure
extends Node3D
## A person's animated body (a stand-in mannequin; assets/models/people/LICENSE.txt).
## Stands, walks or jogs to match how fast it's really carried over the ground, so whatever
## moves the person needn't know about animation. Between a walk and a jog it blends the two
## in step with each other, so the feet keep up at any speed. Someone moving sideways or backwards
## (a player who always faces with the camera) turns their legs that way, or walks backwards.
## Things worn go under a child called OnHead, placed as if the person stood upright; they
## then follow the head.

## One full cycle (two steps) of each animation: how long it takes and how far it goes.
const WALK_SECONDS := 1.3333
const WALK_METRES := 1.29
const JOG_SECONDS := 0.9333
const JOG_METRES := 5.45  # measured at the planted foot

@export var colour := Color(0.95, 0.55, 0.15)
## How far the body turns toward the way it's going when that isn't the way it faces.
@export var max_turn_degrees: float = 55.0
## Up to this speed (metres per second) standing blends into walking.
@export var walking_from: float = 0.5
## A direction (in the world) to face instead, for someone busy with something there. Zero = none.
## It turns only the figure, never what it stands for.
var turn_to := Vector3.ZERO

var _tree: AnimationTree
var _last_at := Vector3.ZERO
var _speed: float = 0.0
var _turned: float = 0.0  # radians, eased


func _ready() -> void:
	_last_at = global_position
	_paint()
	_put_on_head()
	_build_tree()


func _physics_process(delta: float) -> void:
	var moved := global_position - _last_at
	_last_at = global_position
	var speed_now := Vector2(moved.x, moved.z).length() / delta
	if speed_now > 20.0:
		return  # put somewhere else, not walking
	_speed = lerpf(_speed, speed_now, 1.0 - exp(-15.0 * delta))
	var backwards := _turn_toward(moved, delta)
	var jog := jog_share(_speed)
	var seconds := lerpf(WALK_SECONDS, JOG_SECONDS, jog)
	# How much faster than its own pace the blended cycle has to run.
	var pace := maxf(_speed, 0.3) * seconds / lerpf(WALK_METRES, JOG_METRES, jog)
	if backwards:
		pace = -pace
	_tree.set(&"parameters/walk_pace/scale", pace * WALK_SECONDS / seconds)
	_tree.set(&"parameters/jog_pace/scale", pace * JOG_SECONDS / seconds)
	_tree.set(&"parameters/gait/blend_amount", jog)
	_tree.set(&"parameters/moving/blend_amount", clampf(_speed / walking_from, 0.0, 1.0))


## Turn part way toward where the person is really going. True if that's behind them.
func _turn_toward(moved: Vector3, delta: float) -> bool:
	var facing := (get_parent() as Node3D).global_basis.z
	if turn_to != Vector3.ZERO:
		_turned = lerp_angle(_turned, atan2(turn_to.x, turn_to.z) - atan2(facing.x, facing.z), 1.0 - exp(-9.0 * delta))
		rotation.y = _turned
		return false
	var angle := 0.0
	if _speed > 0.3 and Vector2(moved.x, moved.z).length() > 0.0001:
		angle = wrapf(atan2(moved.x, moved.z) - atan2(facing.x, facing.z), -PI, PI)
	var backwards := absf(angle) > deg_to_rad(100.0)
	if backwards:
		angle -= signf(angle) * PI
	var limit := deg_to_rad(max_turn_degrees)
	_turned = lerp_angle(_turned, clampf(angle, -limit, limit), 1.0 - exp(-10.0 * delta))
	rotation.y = _turned
	return backwards


## How much of the jog to mix into the walk for a speed (0 = walk, 1 = jog), so that the
## blended stride covers the ground at that speed.
static func jog_share(speed: float) -> float:
	return clampf((speed * WALK_SECONDS - WALK_METRES)
			/ ((JOG_METRES - WALK_METRES) + speed * (WALK_SECONDS - JOG_SECONDS)), 0.0, 1.0)


func _paint() -> void:
	var body := $Model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	for surface: int in body.mesh.get_surface_count():
		var paint := StandardMaterial3D.new()
		paint.albedo_color = colour if surface == 0 else colour.darkened(0.35)
		body.set_surface_override_material(surface, paint)


func skeleton() -> Skeleton3D:
	return $Model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D


func _put_on_head() -> void:
	var worn := get_node_or_null(^"OnHead") as Node3D
	if worn != null:
		wear(worn, "Head")


## Put something on that then moves with one of the bones. It must already be a child of this, placed as if
## the person stood upright.
func wear(worn: Node3D, bone: String) -> void:
	var bones := skeleton()
	var holder := BoneAttachment3D.new()
	holder.bone_name = bone
	bones.add_child(holder)
	var upright := bones.get_bone_global_rest(bones.find_bone(bone))
	var place := (bones.global_transform * upright).affine_inverse() * worn.global_transform
	worn.reparent(holder, false)
	worn.transform = place


func _build_tree() -> void:
	var blend := AnimationNodeBlendTree.new()
	for clip: StringName in [&"Idle", &"Walk", &"Jog_Fwd"]:
		var node := AnimationNodeAnimation.new()
		node.animation = clip
		blend.add_node(clip, node)
	blend.add_node(&"walk_pace", AnimationNodeTimeScale.new())
	blend.add_node(&"jog_pace", AnimationNodeTimeScale.new())
	for mix: StringName in [&"gait", &"moving"]:
		var node := AnimationNodeBlend2.new()
		node.sync = true  # the one not showing keeps time, so they stay in step
		blend.add_node(mix, node)
	blend.connect_node(&"walk_pace", 0, &"Walk")
	blend.connect_node(&"jog_pace", 0, &"Jog_Fwd")
	blend.connect_node(&"gait", 0, &"walk_pace")
	blend.connect_node(&"gait", 1, &"jog_pace")
	blend.connect_node(&"moving", 0, &"Idle")
	blend.connect_node(&"moving", 1, &"gait")
	blend.connect_node(&"output", 0, &"moving")
	_tree = AnimationTree.new()
	_tree.tree_root = blend
	$Model.add_child(_tree)
	_tree.anim_player = _tree.get_path_to($Model/AnimationPlayer)
	_tree.active = true
