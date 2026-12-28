class_name Interactable
extends Node3D
## Something the player can walk up to and use with the "use" button: a person to talk to,
## a tool to pick up. Extend it and fill in prompt() and interact(). The scene finds these
## through the "interactable" group, and shows the prompt of the nearest one in reach.

const GROUP: StringName = &"interactable"

## How close (across the ground) the player has to be.
@export var reach: float = 2.5


func _enter_tree() -> void:
	add_to_group(GROUP)


func distance_to(point: Vector3) -> float:
	return SurveyMath.ground_distance(global_position, point)


## Whether the player, standing at `from`, can use this now.
func can_interact(from: Vector3) -> bool:
	return distance_to(from) <= reach


## What the button would do, e.g. "Talk to Grandfather".
func prompt() -> String:
	return ""


func interact() -> void:
	pass
