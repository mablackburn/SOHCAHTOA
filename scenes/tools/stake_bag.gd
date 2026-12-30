class_name StakeBag
extends Node
## The player's bag of survey stakes. It holds settings.stake_capacity stakes; each one
## driven into the ground comes out of the bag (see SurveyMap.stakes_in_hand()).
## Standing at one of your own stakes, "pull stake" (G / X button) pulls it back up into
## the bag. What was measured from it stays in the field book, so the map stays, but it
## can't be hooked to or measured to again. Better equipment and transport will let the
## player carry more (DESIGN.md, "Stakes").

signal prompt_changed(text: String)

var player: Player
## The chain, so pulling up the stake it's hooked to unhooks it first.
var chain: MeasuringChain
## The staff, which stands at a stake that has to stay put while it's in use.
var staff: SightingStaff

var _prompt: String = ""


## The "pull stake" button.
func pull_up() -> void:
	var station := _own_stake_here()
	if station < 0:
		return
	if chain != null and chain.anchor == station:
		chain.unhook()
	SurveyMap.pull_up_stake(station)
	_update_prompt()


func _physics_process(_delta: float) -> void:
	_update_prompt()


## One of the player's stakes standing where they are, or -1 (founding markers never move).
func _own_stake_here() -> int:
	if player == null:
		return -1
	var here := SurveyMap.nearest_station(player.global_position, MeasuringChain.STAKE_PICK_RADIUS)
	if here < 0 or not SurveyMap.is_players_stake(here):
		return -1
	return here


func _update_prompt() -> void:
	var text := ""
	var busy := (chain != null and chain.is_sighting()) or (staff != null and staff.is_open())
	if _own_stake_here() >= 0 and not busy:
		text = "[G / X]  Pull up the stake"
	if text != _prompt:
		_prompt = text
		prompt_changed.emit(text)
