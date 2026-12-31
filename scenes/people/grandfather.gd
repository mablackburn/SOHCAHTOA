class_name Grandfather
extends Talker
## The cartographer who made the great map, too ill to go surveying (DESIGN.md,
## "Grandfather"). He's the only one who ever says why a measurement went wrong:
## - While the player works near town, he calls out when a reading is spoiled, or when a
##   triangle of good readings is pinned at only one corner. The words show in a speech bubble on the side of the screen he's on (SpeechBubble).
## - Go and talk to him and he explains more, and says where the next tool is.
## The origin is at his feet. People are always visible, so he uses normal materials.

## He has drawn the player how to use the staff (once, the first visit with it).
signal drew_sketch

enum News { NONE, FIXING, HILLS }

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
## What he calls out about the staff, by SurveyMath.SightFault: the first time, then later.
const STAFF_REMARKS: Dictionary = {
	SurveyMath.SightFault.MISSED: [
		"A line wants two things on the thread, one behind the other! A stake you're sure of, and what you're after beyond it.",
		"Not two things on the thread. Keep shuffling."],
	SurveyMath.SightFault.OFF_LINE: [
		"Close, but they're not in line! The one should sit right behind the other, and both on the thread. Pull that stake up and try again from the right spot.",
		"Out of line again. Shuffle until the near one covers the far one."],
	SurveyMath.SightFault.NARROW: [
		"Good line! But your two lines run nearly the same way, so who can say where they cross? Go further to one side for the second one.",
		"Those lines are too close together again. Further to one side."],
}
## What he says instead about slopes once the player has the clinometer.
const SLOPE_WITH_TOOL: Array[String] = [
	"That's a slope, and you only read the chain! Look back with the clinometer, and the extra comes off.",
	"A slope again. Look back along it with the clinometer."]
## About his survey stones, whichever tools the player has.
const STONES: String = "Carved, with brass caps, like the ones in the square. The white has them now, so you won't see one until you're nearly on top of it. I set them in pairs when I made the great map: along the [b]west[/b] road, at the river, and on the way to the farm. Measure one in from two places you're sure of and it's yours for good. Then pull up all the stakes you like: you can start again from there."
const HILLS: String = "For hills you want my clinometer. It tells you how steep the ground is, so you can take the extra back off. I left it at my old hut, out [b]west[/b], over the river. The bridge is still there, whether you can see it or not. Mapping your way across is another matter: that river's wider than your chain."
## With the clinometer but not the farmer's staff.
const FARMER_HAS_STAFF: String = "If you want to see further than twenty metres, the farmer has a staff for it. Their farm's [b]southeast[/b] of the square, if you'll see them home."
const CHAIN: String = "That's only the old well chain, you know. It was made to drop straight down and find the water, which is what the brass tags are for. Nobody meant it for maps! But on flat ground it's honest, and it's what we have."
const FIXING: String = "One distance only tells you how far. Measure to the same stake from two places you're sure of, and there's just one spot it can be. Then you're sure of that one too."
const NEXT_TOOL: String = "Twenty metres at a time is slow going. The farmer has a staff that sees a straight line as far as you can. See them home first: their road runs [b]southeast[/b] from the square, flat all the way. The chain will get you there."
const TRY_RIVER: String = "Take that staff [b]west[/b], to the river. You don't have to cross a river to know where the other side is. From two places on this bank, find a straight line to the same pole. Where the lines cross, there it stands."
const WHOLE_ISLAND: String = "Now the hills are yours too. With that and the chain you could map this whole island, one leg at a time. Everything else you find just makes it quicker."
## What he says when there's nothing new.
const GREETINGS: Array[String] = ["Back again? Good. What is it you want to know?", "Sit a moment. How does the map look?", "Ah, my surveyor. What's the trouble?"]
## About each tool, a bit more each time.
const ABOUT_CHAIN: Array[String] = [
	CHAIN,
	"Pull it tight before you read it, and keep it clear of corners. A loose chain measures its own droop.",
	"It can't manage a hill by itself. Laid up a slope it measures the slope, and that's longer than the ground on a map."]
const ABOUT_STAFF: Array[String] = [
	"Look through the slit and shuffle until two things sit on the thread, the near one right in front of the far one. Then you're in line with both, however far off they are.",
	"Fix that bar to a drawing table and it has a grand name: an alidade. On a pole it's a farmer's stick, and just as true.",
	"One line and one chain length will place a stake too. You don't always need two of the same."]
const ABOUT_CLINOMETER: Array[String] = [
	"Pull the chain tight, stand the clinometer at your stake, and look back at the white band on the other one. Read the slope, take off the extra, and a hill's no worse than a field.",
	"Why's the band as high as the tripod? So your eye runs level with the ground, up the hill or down it. Look at the top of the stake instead and you've measured a steeper hill than the one you're on.",
	"What you measured up there before is still wrong, mind. Measure it again."]
const DRAW_AGAIN: String = "Here, have another look. Mind you don't lose it!"
const SKETCH: String = "There, that's the way of it. Keep the drawing, it's in your journal. Now take that staff [b]west[/b], to the river!"
const FOUND_TOOL: String = "You found my clinometer! It stands on its three legs at your stake. Look back along the chain to the white band on the other stake, and the string shows you the slope. Try it on any hill you like!"

## How far away (metres) the player can still hear him: the town, both
## banks of the river and his old hut.
@export var hearing_range: float = 150.0
## After the first time, he mentions the same mistake again only every this many times.
@export var remark_every: int = 3
## He turns to look at the player when they're this close.
@export var notice_range: float = 8.0
@export var turn_sharpness: float = 4.0

## Set by the scene.
var player: Node3D

var _fault_counts: Dictionary = {}  # SurveyMath.ReadingFault -> int
var _hanging_count: int = 0
var _staff_counts: Dictionary = {}  # SurveyMath.SightFault -> int
var _narrow_seen: Dictionary = {}  # SurveyMap.narrow_crossings() last time
var _news: News = News.NONE  # something that went wrong, to explain when they next come by
var _advised_for: int = -1  # the tools the player had when he last said where to go next
var _greeted: int = 0
var _told: Dictionary = {}  # what he has been asked about -> how many times
var _on_tools: bool = false  # the player is asking about their tools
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
			on_staff_sighted(SurveyMath.SightFault.NARROW)
			break
	_narrow_seen = narrow


## The most useful thing first: the drawing, then whatever last went wrong, then where to go next
## (once for each set of tools), then a greeting.
func interact() -> void:
	_on_tools = false
	if SurveyMap.staff and not _has_drawn:
		_has_drawn = true
		_advised_for = _tools_held()
		said.emit(SKETCH)
		drew_sketch.emit()
	elif _news != News.NONE:
		var hills := _news == News.HILLS
		_news = News.NONE
		if hills:
			choose(&"clinometer" if SurveyMap.height_tool else &"hills")
		else:
			choose(&"fixing")
	elif _advised_for != _tools_held():
		var first := _advised_for < 0 and _tools_held() == 0
		_advised_for = _tools_held()
		said.emit(CHAIN if first else _advice())
	else:
		said.emit(GREETINGS[_greeted % GREETINGS.size()])
		_greeted += 1


func options() -> Array[Array]:
	if _on_tools:
		var tools: Array[Array] = [[&"chain", "The chain."]]
		if SurveyMap.staff:
			tools.append([&"staff", "The sighting staff."])
			tools.append([&"drawing", "Can I see your drawing of it again?"])
		if SurveyMap.height_tool:
			tools.append([&"clinometer", "The clinometer."])
		else:
			tools.append([&"hills", "What would I need for hills?"])
		tools.append([&"back", "Something else."])
		return tools
	return [
		[&"next", "What should I do next?"],
		[&"fixing", "How do I place a stake on the map?"],
		[&"tools", "Tell me about my tools."],
		[&"stones", "What about your old stones?"],
	]


func choose(id: StringName) -> void:
	match id:
		&"next": said.emit(_advice())
		&"fixing": said.emit(FIXING)
		&"stones": said.emit(STONES)
		&"hills": said.emit(HILLS)
		&"chain": _tell(id, ABOUT_CHAIN)
		&"staff": _tell(id, ABOUT_STAFF)
		&"clinometer": _tell(id, ABOUT_CLINOMETER)
		&"drawing":
			said.emit(DRAW_AGAIN)
			drew_sketch.emit()
		&"tools":
			_on_tools = true
			said.emit("Which one?")
		&"back":
			_on_tools = false
			said.emit("Ask away.")


func _tell(id: StringName, lines: Array[String]) -> void:
	var times: int = _told.get(id, 0)
	_told[id] = times + 1
	said.emit(lines[times % lines.size()])


func _tools_held() -> int:
	return int(SurveyMap.staff) + 2 * int(SurveyMap.height_tool)


## Where he'd go next, with the tools the player has. Only ever a suggestion.
func _advice() -> String:
	if SurveyMap.height_tool:
		return WHOLE_ISLAND if SurveyMap.staff else FARMER_HAS_STAFF
	return TRY_RIVER if SurveyMap.staff else NEXT_TOOL

## The player has just taken a reading. `fault`: what spoiled the reading, if anything.
func on_reading_taken(fault: SurveyMath.ReadingFault) -> void:
	if fault == SurveyMath.ReadingFault.NONE or not _in_earshot():
		return
	if fault == SurveyMath.ReadingFault.SLOPE:
		_news = News.HILLS  # so a visit gives the answer straight away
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
	_news = News.FIXING  # a visit explains why
	_remark(HANGING_TRIANGLE, _hanging_count)
	_hanging_count += 1


## The player has just sighted along the staff. `fault`: what went wrong, if anything.
func on_staff_sighted(fault: SurveyMath.SightFault) -> void:
	if fault == SurveyMath.SightFault.NONE or not _in_earshot():
		return
	var count: int = _staff_counts.get(fault, 0)
	_staff_counts[fault] = count + 1
	_remark(STAFF_REMARKS[fault], count)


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
	return {"faults": _fault_counts, "hanging": _hanging_count, "staff_faults": _staff_counts, "narrow": _narrow_seen,
			"news": _news, "advised_for": _advised_for, "told": _told, "has_drawn": _has_drawn}


## Before the survey is loaded, so he doesn't remark on narrow crossings he has already seen.
func load_state(state: Dictionary) -> void:
	_fault_counts = state.get("faults", {})
	_hanging_count = state.get("hanging", 0)
	_staff_counts = state.get("staff_faults", state.get("groma_faults", {}))
	_narrow_seen = state.get("narrow", {})
	_news = state.get("news", News.NONE)
	_advised_for = state.get("advised_for", -1)
	_told = state.get("told", {})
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
