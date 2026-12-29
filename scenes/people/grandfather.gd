class_name Grandfather
extends Interactable
## The cartographer who made the great map, too ill to go surveying (DESIGN.md,
## "Grandfather"). He's the only one who ever says why a measurement went wrong:
## - While the player works near town, he calls out when a reading is spoiled, or when a
##   triangle of good readings is pinned at only one corner. The words show in a speech bubble on the side of the screen he's on (SpeechBubble).
## - Go and talk to him and he explains more, and says where the next tool is.
## The origin is at his feet. People are always visible, so he uses normal materials.

signal said(text: String)
## He has drawn the player how to use the groma (once, the first visit with it).
signal drew_sketch

enum Topic { CHAIN, FIXING, NEXT_TOOL, STONES }

## What he calls out, by SurveyMath.ReadingFault: the first time, then later times.
const REMARKS: Dictionary = {
	SurveyMath.ReadingFault.SLACK: [
		"Your chain's hanging loose! It's measuring its own droop. Pull it tight, then read it.",
		"Loose again! Pull it tight before you read it."],
	SurveyMath.ReadingFault.BENT: [
		"It's caught round something! Now it measures the way round, not the way across.",
		"Bent again. Find a line with nothing in the way."],
	SurveyMath.ReadingFault.SLOPE: [
		"That's a hill you're on! A chain laid up a slope measures the slope, and that's longer than the ground on a map. Come and see me. I know what you need.",
		"Still the hill. That chain can't do it alone. Come and see me."],
	SurveyMath.ReadingFault.AIM: [
		"You weren't on the mark! Every stake has a white band, just as high as the tripod. Put the cross-wires right on it.",
		"Off the mark again. Cross-wires on the white band, then read it."],
	SurveyMath.ReadingFault.HUMP: [
		"There's a hump between your stakes! The chain went up and over it. Put a stake on top and measure each side.",
		"Another hump. Shorter legs, with a stake where the ground changes."],
}
## A triangle of good readings that hangs from one fixed stake: the first time, then later.
const HANGING_TRIANGLE: Array[String] = [
	"Good measuring! But that triangle's only pinned at one corner, so it could swing like a gate. Measure to it from another stake you're sure of.",
	"That one's swinging like a gate too. Pin a second corner from another stake you're sure of."]
## What he calls out about the groma, by SurveyMath.GromaFault: the first time, then later.
const GROMA_REMARKS: Dictionary = {
	SurveyMath.GromaFault.NOT_SET: [
		"Square to what? Line the strings up on a stake you know before you set the cross, or it's pointing at nothing.",
		"Your cross isn't on a stake again. Set it properly first."],
	SurveyMath.GromaFault.MISSED: [
		"There's nothing on your strings! Shuffle along your line until what you want slides in behind them.",
		"Nothing on the strings. Keep shuffling."],
	SurveyMath.GromaFault.OFF_LINE: [
		"Close, but not on the strings! Both of them, one behind the other, and the pole behind both. Pull that stake up and try again from the right spot.",
		"Off the strings again. Near and far string together, then the pole."],
	SurveyMath.GromaFault.NARROW: [
		"Good line! But your two lines run nearly the same way, so who can say where they cross? Go further along the bank for the second one.",
		"Those lines are too close together again. Further along the bank."],
}
## What he says instead about slopes once the player has the clinometer.
const SLOPE_WITH_TOOL: Array[String] = [
	"That's a slope, and you only read the chain! Look back with the clinometer, and the extra comes off.",
	"A slope again. Look back along it with the clinometer."]
## About his survey stones, whichever tools the player has.
const STONES: String = "Seen my old stones? Carved, with brass caps, like the ones in the square. I set them in pairs when I made the great map: along the [b]west[/b] road, at the river, and on the way to the farm. Measure one in from two places you're sure of and it's yours for good. Then pull up all the stakes you like: you can start again from there."
const TALK: Dictionary = {
	Topic.CHAIN: "That's only the old well chain, you know. It was made to drop straight down and find the water, which is what the brass tags are for. Nobody meant it for maps! But on flat ground it's honest, and it's what we have.",
	Topic.FIXING: "One distance only tells you how far. Measure to the same stake from two places you're sure of, and there's just one spot it can be. Then you're sure of that one too.",
	Topic.NEXT_TOOL: "For hills you want my clinometer. It tells you how steep the ground is, so you can take the extra back off. I left it at my old hut, along the [b]west[/b] road, before the land drops to the river. It's flat all the way. The chain will get you there.",
	Topic.STONES: STONES,
}
const TALK_WITH_TOOL: Array[String] = [
	"Now you can take on the hills. The farm road runs [b]southeast[/b] from the square. See the farmer home: they have a groma, and you'll need it for the river, out [b]west[/b]. No chain will reach across that.",
	STONES,
	"Pull the chain tight, stand the clinometer at your stake, and look back at the white band on the other one. Read the slope, take off the extra, and a hill's no worse than a field.",
	"Why's the band as high as the tripod? So your eye runs level with the ground, up the hill or down it. Look at the top of the stake instead and you've measured a steeper hill than the one you're on.",
	"What you measured up there before is still wrong, mind. Measure it again."]
const TALK_WITH_GROMA: Array[String] = [
	"Take that groma [b]west[/b], past my hut, to the river. You don't have to cross a river to know where the other side is. From two places on this bank, find a straight line to the same pole. Where the lines cross, there it stands.",
	STONES,
	"A groma knows two things: straight on, and dead square. Walk until two of your stakes and the pole are all in one line. Or walk until the pole is square to your line. Either will do.",
	"The Romans measured rivers lying down, so to speak. They paced out the same triangle on dry land, turned over, and measured that one instead.",
	"One line and one chain length will place a stake too. You don't always need two of the same."]
const SKETCH: String = "There, that's the way of it. Keep the drawing, it's in your journal. Now take that groma [b]west[/b], past my hut, to the river!"
const FOUND_TOOL: String = "You found my clinometer! It stands on its three legs at your stake. Look back along the chain to the white band on the other stake, and the string shows you the slope. Try it on the farm road, [b]southeast[/b] of the square!"

## How far away (metres) the player can still hear him: the town, the foot of the
## hills and the near bank of the river.
@export var hearing_range: float = 125.0
## After the first time, he mentions the same mistake again only every this many times.
@export var remark_every: int = 3
## He turns to look at the player when they're this close.
@export var notice_range: float = 8.0
@export var turn_sharpness: float = 4.0

## Set by the scene.
var player: Node3D

var _fault_counts: Dictionary = {}  # SurveyMath.ReadingFault -> int
var _hanging_count: int = 0
var _groma_counts: Dictionary = {}  # SurveyMath.GromaFault -> int
var _narrow_seen: Dictionary = {}  # SurveyMap.narrow_crossings() last time
var _next_topic: Topic = Topic.CHAIN
var _next_tool_topic: int = 0
var _next_groma_topic: int = 0
var _has_drawn: bool = false

@onready var _body: Node3D = $Body


func _ready() -> void:
	SurveyMap.changed.connect(_on_survey_changed)


## Speaks up when another good sighting still leaves a point's lines crossing too thinly. It
## can take a chain reading to show it, so this watches the whole survey.
func _on_survey_changed() -> void:
	var narrow := SurveyMap.narrow_crossings()
	for station: int in narrow:
		if narrow[station] > int(_narrow_seen.get(station, 0)):
			on_groma_sighted(SurveyMath.GromaFault.NARROW)
			break
	_narrow_seen = narrow


func prompt() -> String:
	return "Talk to Grandfather"


func interact() -> void:
	if SurveyMap.groma and not _has_drawn:
		_has_drawn = true
		said.emit(SKETCH)
		drew_sketch.emit()
		return
	if SurveyMap.groma:
		said.emit(TALK_WITH_GROMA[_next_groma_topic])
		_next_groma_topic = (_next_groma_topic + 1) % TALK_WITH_GROMA.size()
		return
	if SurveyMap.height_tool:
		said.emit(TALK_WITH_TOOL[_next_tool_topic])
		_next_tool_topic = (_next_tool_topic + 1) % TALK_WITH_TOOL.size()
		return
	said.emit(TALK[_next_topic])
	_next_topic = ((_next_topic + 1) % Topic.size()) as Topic


## The player has just taken a reading. `fault`: what spoiled the reading, if anything.
func on_reading_taken(fault: SurveyMath.ReadingFault) -> void:
	if fault == SurveyMath.ReadingFault.NONE or not _in_earshot():
		return
	if fault == SurveyMath.ReadingFault.SLOPE:
		_next_topic = Topic.NEXT_TOOL  # so a visit gives the answer straight away
	var count: int = _fault_counts.get(fault, 0)
	_fault_counts[fault] = count + 1
	var remarks: Array = REMARKS[fault]
	if fault == SurveyMath.ReadingFault.SLOPE and SurveyMap.height_tool:
		remarks = SLOPE_WITH_TOOL
	_remark(remarks, count)


## The player's last good reading closed a triangle, but only one of its corners is fixed.
func on_hanging_triangle_closed() -> void:
	if not _in_earshot():
		return
	_next_topic = Topic.FIXING  # a visit explains why
	_remark(HANGING_TRIANGLE, _hanging_count)
	_hanging_count += 1


## The player has just sighted along the groma. `fault`: what went wrong, if anything.
func on_groma_sighted(fault: SurveyMath.GromaFault) -> void:
	if fault == SurveyMath.GromaFault.NONE or not _in_earshot():
		return
	var count: int = _groma_counts.get(fault, 0)
	_groma_counts[fault] = count + 1
	_remark(GROMA_REMARKS[fault], count)


## Says the first remark the first time, then the second every `remark_every` times.
func _remark(remarks: Array, count: int) -> void:
	if count == 0:
		said.emit(remarks[0])
	elif count % remark_every == 0:
		said.emit(remarks[1])


func on_tool_found() -> void:
	_fault_counts.erase(SurveyMath.ReadingFault.SLOPE)  # he has something new to say about slopes
	if _in_earshot():
		said.emit(FOUND_TOOL)


## For SaveGame: what he has said and explained, so he carries on from there.
func save_state() -> Dictionary:
	return {"faults": _fault_counts, "hanging": _hanging_count, "groma_faults": _groma_counts, "narrow": _narrow_seen,
			"topic": _next_topic, "tool_topic": _next_tool_topic, "groma_topic": _next_groma_topic, "has_drawn": _has_drawn}


## Before the survey is loaded, so he doesn't remark on narrow crossings he has already seen.
func load_state(state: Dictionary) -> void:
	_fault_counts = state.get("faults", {})
	_hanging_count = state.get("hanging", 0)
	_groma_counts = state.get("groma_faults", {})
	_narrow_seen = state.get("narrow", {})
	_next_topic = (int(state.get("topic", 0)) % Topic.size()) as Topic
	_next_tool_topic = int(state.get("tool_topic", 0)) % TALK_WITH_TOOL.size()
	_next_groma_topic = int(state.get("groma_topic", 0)) % TALK_WITH_GROMA.size()
	_has_drawn = state.get("has_drawn", false)


func has_drawn_sketch() -> bool:
	return _has_drawn


func _in_earshot() -> bool:
	return player != null and distance_to(player.global_position) <= hearing_range


func _process(delta: float) -> void:
	if player == null or distance_to(player.global_position) > notice_range:
		return
	var to_player := player.global_position - global_position
	_body.rotation.y = lerp_angle(_body.rotation.y, atan2(to_player.x, to_player.z), 1.0 - exp(-turn_sharpness * delta))
