class_name Conversation
extends Node
## Talking to someone: they say their piece, the player picks what to ask, they answer, until the
## player says goodbye or walks out of it with "dismiss". The player stands still meanwhile, and
## the buttons belong to the conversation. Up and down (move, D-pad, arrows or the wheel) pick, and
## the "use" button asks.
## Also passes on what people call out by themselves, which "dismiss" closes. Anything called out
## during a conversation waits until it's over.

signal started
signal ended

const GOODBYE: StringName = &"goodbye"

## Set by the scene.
var bubble: SpeechBubble
var player: Player

var _with: Talker
var _choices: Array[Array] = []
var _picked: int = 0
var _waiting: Array[Array] = []  # [who, text] called out meanwhile


## Hear everything this person says.
func listen_to(person: Talker) -> void:
	person.said.connect(_on_said.bind(person))


func is_active() -> bool:
	return _with != null


func start(person: Talker) -> void:
	_with = person
	person.in_conversation = true
	player.can_move = false
	started.emit()
	person.interact()
	_offer()


func end() -> void:
	if _with == null:
		return
	_with.in_conversation = false
	_with = null
	player.can_move = true
	bubble.dismiss()
	ended.emit()
	if not _waiting.is_empty():
		var next: Array = _waiting.pop_back()  # the latest is the one that matters
		_waiting.clear()
		bubble.say(next[0], next[0].speaker_name, next[1])


func _on_said(text: String, person: Talker) -> void:
	if _with != null and person != _with:
		_waiting.append([person, text])
	else:
		bubble.say(person, person.speaker_name, text)


## Show what can be asked now. Someone with nothing to be asked just says their piece.
func _offer() -> void:
	_choices = _with.options()
	if _choices.is_empty():
		_with.in_conversation = false
		_with = null
		player.can_move = true
		ended.emit()
		return
	_choices.append([GOODBYE, "Goodbye."])
	_picked = 0
	_show()


func _show() -> void:
	var words: PackedStringArray = []
	for choice: Array in _choices:
		words.append(choice[1])
	bubble.offer(words, _picked)


func _process(_delta: float) -> void:
	if _with == null:
		return
	# Polled, as a stick sends many events for one push.
	var step := 0
	if _just_pressed([&"move_back", &"ui_down", &"camera_zoom_out"]):
		step = 1
	elif _just_pressed([&"move_forward", &"ui_up", &"camera_zoom_in"]):
		step = -1
	if step != 0:
		_picked = posmod(_picked + step, _choices.size())
		_show()


func _just_pressed(actions: Array[StringName]) -> bool:
	return actions.any(func(action: StringName) -> bool: return Input.is_action_just_pressed(action))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"dismiss") and (is_active() or bubble.visible):
		if is_active():
			end()
		else:
			bubble.dismiss()
		get_viewport().set_input_as_handled()
		return
	if not is_active() or event is InputEventMouseMotion or event.is_action(&"free_cursor") or event.is_action(&"open_journal") or event.is_action(&"open_pack"):
		return
	if event is InputEventMouseButton and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return  # a click back into the game
	if event.is_action_pressed(&"tool_use"):
		var id: StringName = _choices[_picked][0]
		if id == GOODBYE:
			end()
		else:
			_with.choose(id)
			_offer()
	get_viewport().set_input_as_handled()  # no tools while talking
