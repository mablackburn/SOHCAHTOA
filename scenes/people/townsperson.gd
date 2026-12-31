class_name Townsperson
extends Talker
## Someone who lives on the island, with a little to say. What they start with depends on whether
## the land they stand on has been brought back yet. Their body is still a plain capsule; the
## origin is at their feet. Made in code by the world (setup).

var _in_white: Array = []
var _once_mapped: Array = []
var _answers: Array = []
var _next_line: int = 0
var _was_mapped: bool = false


## `words`: {name, white: [lines], mapped: [lines], answers: [[question, answer], ...]}.
func setup(words: Dictionary, colour: Color) -> void:
	speaker_name = words["name"]
	_in_white = words["white"]
	_once_mapped = words["mapped"]
	_answers = words.get("answers", [])
	var shape := CapsuleMesh.new()
	shape.radius = 0.35
	shape.height = 1.7
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	var body := MeshInstance3D.new()
	body.name = "Body"
	body.mesh = shape
	body.material_override = material
	body.position.y = 0.85
	add_child(body)


func interact() -> void:
	var mapped := SurveyMap.distance_from_shown_land(global_position) <= 0.0
	if mapped != _was_mapped:
		_was_mapped = mapped
		_next_line = 0
	var lines := _once_mapped if mapped else _in_white
	said.emit(lines[_next_line % lines.size()])
	_next_line += 1


func options() -> Array[Array]:
	var list: Array[Array] = []
	for i: int in _answers.size():
		list.append([StringName(str(i)), _answers[i][0]])
	return list


func choose(id: StringName) -> void:
	said.emit(_answers[int(String(id))][1])
