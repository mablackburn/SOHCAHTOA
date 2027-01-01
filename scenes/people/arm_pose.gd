class_name ArmPose
extends SkeletonModifier3D
## Puts a person's hands where they're holding something, after the walking animation has moved them,
## and leans them back when they pull. Add it under the person's Skeleton3D. Only the look changes:
## nothing that's measured may depend on where a hand is.
## Places are in the figure's own space: +Z ahead, +X to the person's left, feet at 0.

enum Hand { LEFT, RIGHT }

## How much of the animation's own swing is left in a hand that holds something.
const SWING: float = 0.12
## From the wrist to what's in the fist.
const PALM: float = 0.085
const EASE_SPEED: float = 9.0
const BONES: Dictionary = {
	Hand.LEFT: [&"upperarm_l", &"lowerarm_l", &"hand_l"],
	Hand.RIGHT: [&"upperarm_r", &"lowerarm_r", &"hand_r"],
}

## The PersonFigure.
var figure: Node3D
## Radians the back leans away from what's being pulled.
var lean: float = 0.0
## Hands held quite still and moved quickly, for a book or a map that mustn't slip out of them.
var steady: bool = false

var _wanted: Dictionary = {}  # hand -> where it should be; missing = let it swing
var _at := {Hand.LEFT: Vector3.ZERO, Hand.RIGHT: Vector3.ZERO}
var _weight := {Hand.LEFT: 0.0, Hand.RIGHT: 0.0}
var _lean_now: float = 0.0


## Hold a hand at a place (in the figure's space).
func hold(hand: Hand, at: Vector3) -> void:
	_wanted[hand] = at


func let_go(hand: Hand) -> void:
	_wanted.erase(hand)


## The middle of a fist, in the world, as drawn this frame. Only right while the skeleton says it has just
## been updated (Skeleton3D.skeleton_updated).
func grip(hand: Hand) -> Vector3:
	var skeleton := get_skeleton()
	var wrist := skeleton.get_bone_global_pose(skeleton.find_bone(BONES[hand][2]))
	return skeleton.get_global_transform_interpolated() * (wrist.origin + wrist.basis.y.normalized() * PALM)


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null or figure == null:
		return
	var eased := 1.0 - exp(-EASE_SPEED * (3.0 if steady else 1.0) * delta)
	var to_skeleton := skeleton.global_transform.affine_inverse() * figure.global_transform
	_lean_now = lerpf(_lean_now, lean, eased)
	if absf(_lean_now) > 0.001:
		_turn_bone(skeleton, skeleton.find_bone(&"spine_01"), Quaternion((to_skeleton.basis * Vector3.LEFT).normalized(), _lean_now))
	for hand: Hand in BONES:
		if _wanted.has(hand):
			# From nothing it starts at the right place, and only the weight eases.
			_at[hand] = _wanted[hand] if _weight[hand] < 0.01 else (_at[hand] as Vector3).lerp(_wanted[hand], eased)
		_weight[hand] = lerpf(_weight[hand], (1.0 if steady else 1.0 - SWING) if _wanted.has(hand) else 0.0, eased)
		if _weight[hand] > 0.005:
			_reach(skeleton, hand, to_skeleton)


func _reach(skeleton: Skeleton3D, hand: Hand, to_skeleton: Transform3D) -> void:
	var bones: Array = BONES[hand]
	var upper := skeleton.find_bone(bones[0])
	var lower := skeleton.find_bone(bones[1])
	var shoulder := skeleton.get_bone_global_pose(upper).origin
	var elbow := skeleton.get_bone_global_pose(lower).origin
	var wrist := skeleton.get_bone_global_pose(skeleton.find_bone(bones[2])).origin
	var target := wrist.lerp(to_skeleton * (_at[hand] as Vector3), _weight[hand])
	# Elbows point down, back and a little out.
	var out := 0.45 if hand == Hand.LEFT else -0.45
	var elbow_side := (elbow - (shoulder + wrist) * 0.5).lerp(to_skeleton.basis * Vector3(out, -0.7, -0.6), _weight[hand])
	var upper_length := shoulder.distance_to(elbow)
	var lower_length := elbow.distance_to(wrist)
	var new_elbow := elbow_for(shoulder, target, elbow_side, upper_length, lower_length)
	_turn_bone(skeleton, upper, Quaternion((elbow - shoulder).normalized(), (new_elbow - shoulder).normalized()))
	# The rest of the arm came along with it.
	var fore := skeleton.get_bone_global_pose(skeleton.find_bone(bones[2])).origin - new_elbow
	_turn_bone(skeleton, lower, Quaternion(fore.normalized(), (target - new_elbow).normalized()))


## Turn a bone, and everything it carries, about its own joint.
func _turn_bone(skeleton: Skeleton3D, bone: int, turn: Quaternion) -> void:
	var pose := skeleton.get_bone_global_pose(bone)
	skeleton.set_bone_global_pose(bone, Transform3D(Basis(turn) * pose.basis, pose.origin))


## Where the elbow goes for the hand to be at `target`, bent toward `side`. Out of reach, the arm
## is as good as straight.
static func elbow_for(shoulder: Vector3, target: Vector3, side: Vector3, upper: float, lower: float) -> Vector3:
	var reach := target - shoulder
	var far := clampf(reach.length(), absf(upper - lower) + 0.01, (upper + lower) * 0.995)
	var along := reach.normalized() if reach.length() > 0.0001 else Vector3.DOWN
	var across := side - along * side.dot(along)
	if across.length() < 0.0001:
		across = along.cross(Vector3.RIGHT if absf(along.x) < 0.9 else Vector3.UP)
	var forward := (upper * upper + far * far - lower * lower) / (2.0 * far)
	return shoulder + along * forward + across.normalized() * sqrt(maxf(upper * upper - forward * forward, 0.0))