class_name Talker
extends Interactable
## Someone to talk to. interact() is what they say when the player comes up to them (always the
## most useful thing for now); after that the player picks from options(), and choose() answers.
## Whatever they say goes out through `said`; Conversation shows it and runs the choices.
## People also call things out this way without being talked to.

signal said(text: String)

@export var speaker_name: String = ""

## Whether the player is in a conversation with them (set by Conversation), so they stand still.
var in_conversation: bool = false


func prompt() -> String:
	return "Talk to %s" % speaker_name.replace("The ", "the ")


## What the player can ask now, as [id, words] pairs. Empty: they only say their piece.
## Conversation adds the goodbye.
func options() -> Array[Array]:
	return []


## The player asked one of options(). Say the answer.
func choose(_id: StringName) -> void:
	pass
