class_name Grandfather
extends Talker
## The cartographer who made the great map, too ill to go surveying (DESIGN.md,
## "Grandfather"). He's the only one who ever says why a measurement went wrong:
## - While the player works near town, he calls out when a reading is spoiled, or when a
##   triangle of good readings is pinned at only one corner. The words show in a speech bubble on the side of the screen he's on (SpeechBubble).
## - Go and talk to him and he explains more, and says where the next tool is.
## - Asked along, he follows the player slowly round the town's valley, until he's sent home. He can't
##   leave the valley: he waits at its edge a while, then goes home by himself. Beside the player he
##   can also say how a stake stands.
## - He draws how each tool is used (drew), and what he has explained becomes the notes on its page
##   in the journal (notes()).
## The origin is at his feet. People are always visible, so he uses normal materials.

## He has just drawn how to use a tool (&"chain", &"staff" or &"clinometer"; once each).
signal drew(tool: StringName)
## The player will rest by him until morning.
signal rest_wanted

enum News { NONE, FIXING, HILLS }
enum Errand { AT_HOME, FOLLOWING, GOING_HOME }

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
	SurveyMath.ReadingFault.BLOCKED: [
		"There's something in the way! You can't sight what you can't see, and even a good guess is only a guess. Move your stake until the white band's in plain view.",
		"Something's in the way again. If you can't see the band, move the stake."],
}
## A triangle of good readings that hangs from one fixed stake: the first time, then later.
const HANGING_TRIANGLE: Array[String] = [
	"Good measuring! But that triangle's only pinned at one corner, so it could swing like a gate. Measure to it from another stake you're sure of.",
	"That one's swinging like a gate too. Pin a second corner from another stake you're sure of."]
## Instead of "come and see me", when he's already there.
const SLOPE_BESIDE: Array[String] = [
	"That's a hill you're on! A chain laid up a slope measures the slope, and that's longer than the ground on a map. Ask me about hills. I know what you need.",
	"Still the hill. That chain can't do it alone."]
## What he calls out about the alidade, by SurveyMath.SightFault: the first time, then later.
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
	SurveyMath.SightFault.TOO_FAR: [
		"That's too far for my eyes, and for yours! Eighty metres or so is as far as anyone can make out a stake. Go closer, or put another stake in between.",
		"Too far off again. Go closer, or put a stake in between."],
	SurveyMath.SightFault.DARK: [
		"It's there, but who could see it in this dark? Light your torch and the white band will shine back at you, fifty metres off. Or work toward a lamp.",
		"Too dark to see that one. Light your torch, or wait for morning."],
}
## What he says instead when it's too far off even with the scope.
const TOO_FAR_WITH_SCOPE: Array[String] = [
	"That's too far, even with the scope on the alidade! It doubles what your eyes can do, and there it ends. Go closer, or put another stake in between.",
	"Too far off again, scope or no scope. Put a stake in between."]
## What he says instead about slopes once the player has the clinometer.
const SLOPE_WITH_TOOL: Array[String] = [
	"That's a slope, and you only read the chain! Look back with the clinometer, and the extra comes off.",
	"A slope again. Look back along it with the clinometer."]
## About his survey stones, whichever tools the player has.
const STONES: String = "Carved, with brass caps, like the ones in the square. The white has them now, so you won't see one until you're nearly on top of it. I set them in pairs when I made the great map: along the [b]west[/b] road, at the river, and on the way to the farm. The two on the far bank are buried deep: you'll only see those once that land's on your map. Measure one in from two places you're sure of and it's yours for good. Then pull up all the stakes you like: you can start again from there."
const HILLS: String = "For hills you want my clinometer. It tells you how steep the ground is, so you can take the extra back off. I left it at my old hut, out [b]west[/b], over the river. The bridge is still there, whether you can see it or not. Mapping your way across is another matter. The river's wider than your chain, and there's nothing on the far side to measure to until you walk over and put it there."
## With the clinometer but not the farmer's alidade.
const FARMER_HAS_STAFF: String = "If you want to see further than twenty metres, the farmer has an alidade for it. Their farm's [b]southeast[/b] of the square, if you'll see them home."
const CHAIN: String = "That's only the old well chain, you know. It was made to drop straight down and find the water, which is what the brass tags are for. Nobody meant it for maps! But on flat ground it's honest, and it's what we have."
const FIXING: String = "One distance only tells you how far. Measure to the same stake from two places you're sure of, and there's just one spot it can be. Then you're sure of that one too."
const NEXT_TOOL: String = "Twenty metres at a time is slow going. The farmer has an alidade, and that sees a straight line as far as you can. See them home first: their road runs [b]southeast[/b] from the square, flat all the way. The chain will get you there."
const TRY_RIVER: String = "Take that alidade [b]west[/b], to the river. There's nothing on the far side to measure to, so you must put it there. Go boldly! Over the bridge, into the white, and drive a stake. Then come back, and find a straight line to it from two places on this bank. Where the lines cross, there it stands."
## Called out when the player first comes to the river, and when they've driven a stake over there.
const AT_RIVER: String = "That's the river! There's nothing over there to measure to, not until you put it there. So go boldly: walk [b]west[/b] over the bridge, right out into the white, and drive a stake. The bridge will hold you, seen or not."
const STAKED_FAR: String = "You did it! You walked where there's nothing to see, and now there's something. That's how every map begins. Come back to this bank and measure to that stake."
const ABOUT_RIVER: Array[String] = [
	"You can't measure to nothing. Somebody has to walk out there first and stand a stake in it. I was afraid every time, and I went every time.",
	"Once your stake's over there, you've two ways. Sight it with the alidade from two places on this bank. Or stake your way over the bridge, one short chain at a time."]
const WHOLE_ISLAND: String = "Now the hills are yours too. With that and the chain you could map this whole island, one leg at a time. Everything else you find just makes it quicker."
## What he says when there's nothing new.
const GREETINGS: Array[String] = ["I could do with a walk, if you'll go slowly. What is it you want to know?", "Back again? Good. What is it you want to know?", "Sit a moment. How does the map look?", "Ah, my surveyor. What's the trouble?"]
## About each tool, a bit more each time.
const ABOUT_CHAIN: Array[String] = [
	CHAIN,
	"Pull it tight before you read it, and keep it clear of corners. A loose chain measures its own droop.",
	"It can't manage a hill by itself. Laid up a slope it measures the slope, and that's longer than the ground on a map."]
## The same, when it's always tight (Explore mode).
const ABOUT_TIGHT_CHAIN: Array[String] = [
	CHAIN,
	"It hooks over the red point. Every stake and stone has the same one, right over its middle, so you're always measuring from middle to middle. Just keep it clear of corners: bent round one, it measures the way round.",
	"It can't manage a hill by itself. Laid up a slope it measures the slope, and that's longer than the ground on a map."]
const ABOUT_STAFF: Array[String] = [
	"Look through the slit and shuffle until two things sit on the thread, the near one right in front of the far one. Then you're in line with both, however far off they are.",
	"The grand ones lie on a drawing table, all brass. Yours has ploughed fields, and it's just as true.",
	"One line and one chain length will place a stake too. You don't always need two of the same."]
const ABOUT_CLINOMETER: Array[String] = [
	"Run the chain from one stake to the next, stand the clinometer at your end, and look back at the white band on the other one. Read the slope, take off the extra, and a hill's no worse than a field.",
	"Why's the band as high as the tripod? So your eye runs level with the ground, up the hill or down it. Look at the top of the stake instead and you've measured a steeper hill than the one you're on.",
	"What you measured up there before is still wrong, mind. Measure it again."]
const DRAWS_IT: String = " Here, I'll draw it for you."
const CLINOMETER_SKETCH: String = "So that's where I left it! Here, I've drawn you how it works. The drawing's in your journal."
## Walking along.
const COMING: String = "Me? Well, slowly, then. I'll keep to the valley, where it's flat. My chest won't have the hills. Say the word and I'll go home."
const SENT_HOME: String = "Right you are. I'll be in the square if you want me."
const AT_EDGE: Array[String] = [
	"This is as far as my legs go. I'll get my breath back here, then head home to the square. You go on. Be bold!",
	"My stop again. On you go!"]
## About the stake the player is standing at.
const STAKE_SURE: String = "You know just where that one is. Measure on from it, as far as you like."
const STAKE_WRONG: String = "Something you've written down about that one isn't so. Measure to it again, every line, and take your time."
const STAKE_ALONE: String = "Nothing measured to that one yet. It's only a stick in the ground until you do."
const STAKE_ADRIFT: String = "You've measured that one from stakes you're not sure of yourself. Start from ones you know, and work outward."
const STAKE_ONE: String = "You've tied that one to just one place you're sure of. It could be anywhere along that. Measure to it from another."
const STAKE_THIN: String = "Your measurements to that one all come from nearly the same side, so it can still slide about. Try from further round."
const SKETCH: String = "There, that's the way of it. Keep the drawing, it's in your journal. Now take that alidade [b]west[/b], to the river. And be bold: the first stake goes on the far side, out in the white!"
## The first time the torch goes dark out in the white.
const TORCH_DARK: String = "Don't fret about your torch! A flame can only light what's there, and there's nothing there until it's on your map. Step back and it'll burn again."
## Resting until morning.
const REST: String = "Sit down, then. I'll keep an eye on the night for you."
const MORNING: String = "Up you get! It's light again, and there's an island to find."
const FOUND_TOOL: String = "You found my clinometer! It stands on its three legs at your stake. Look back along the chain to the white band on the other stake, and the string shows you the slope. Try it on any hill you like!"

## How far away (metres) the player can still hear him: the town, both
## banks of the river and his old hut.
@export var hearing_range: float = 150.0
## After the first time, he mentions the same mistake again only every this many times.
@export var remark_every: int = 3
## He turns to look at the player when they're this close.
@export var notice_range: float = 8.0
@export var turn_sharpness: float = 4.0

## The player counts as being at a stake this close to it.
@export var stake_range: float = 4.0
## Seconds he waits at the edge of the valley before going home.
@export var patience: float = 90.0

## Set by the scene.
var player: Node3D
## func(at: Vector3) -> bool: on the far bank; on this one, by the bridge.
var is_over_river: Callable
var is_at_river: Callable
## func() -> bool: whether it's a time to rest until morning.
var can_rest: Callable
## func() -> bool: whether the alidade sees further because the scope is in the pack too.
var has_scope_on: Callable

var _fault_counts: Dictionary = {}  # SurveyMath.ReadingFault -> int
var _hanging_count: int = 0
var _staff_counts: Dictionary = {}  # SurveyMath.SightFault -> int
var _narrow_seen: Dictionary = {}  # SurveyMap.narrow_crossings() last time
var _news: News = News.NONE  # something that went wrong, to explain when they next come by
var _advised_for: int = -1  # the tools the player had when he last said where to go next
var _greeted: int = 0
var _told: Dictionary = {}  # what he has been asked about -> how many times
var _on_tools: bool = false  # the player is asking about their tools
var _drawn: Dictionary = {}  # tool -> true
var _seen_river: bool = false  # the player has been there
var _staked_far: bool = false  # and driven a stake on the far side
var _loaded_on: int = -1  # the frame a saved game was loaded: what's in it isn't news

var _errand: Errand = Errand.AT_HOME
var _valley_centre := Vector2.ZERO
var _valley_radius: float = 0.0
var _home := Vector2.ZERO
var _keep_off: Array[Vector2] = []
var _ground_at: Callable
var _footing_at: Callable
var _ways: WalkGrid  # made the first time he goes anywhere
var _route := PackedVector2Array()
var _plan_again_in: float = 0.0
var _walking: bool = false
var _waited: float = 0.0  # at the edge of the valley, with the player out of it
var _edge_count: int = 0

@onready var _body: Node3D = $Body


## Where he lives, and the valley he can walk in. `ground_at`: func(x, z), the bare ground;
## `footing_at`: func(x, z), what he stands on. `keep_off`: spots to walk round.
func settle(home: Vector2, centre: Vector2, radius: float, ground_at: Callable, footing_at: Callable, keep_off: Array[Vector2]) -> void:
	_home = home
	_valley_centre = centre
	_valley_radius = radius
	_ground_at = ground_at
	_footing_at = footing_at
	_keep_off = keep_off
	_stand_at(home)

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
	if not _staked_far and is_over_river.is_valid():
		for station: int in SurveyMap.station_count():
			if SurveyMap.is_players_stake(station) and is_over_river.call(SurveyMap.positions[station]):
				_staked_far = true
				_seen_river = true
				if _in_earshot() and Engine.get_process_frames() != _loaded_on:
					said.emit(STAKED_FAR)
				break


## The most useful thing first: the drawing, then whatever last went wrong, then where to go next
## (once for each set of tools), then a greeting.
func interact() -> void:
	_on_tools = false
	if SurveyMap.staff and not has_drawn(&"staff"):
		_advised_for = _tools_held()
		said.emit(SKETCH)
		_draw_tool(&"staff")
	elif SurveyMap.height_tool and not has_drawn(&"clinometer"):
		if _news == News.HILLS:
			_news = News.NONE  # the drawing answers it
		said.emit(CLINOMETER_SKETCH)
		_draw_tool(&"clinometer")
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
			tools.append([&"staff", "The alidade."])
		if SurveyMap.height_tool:
			tools.append([&"clinometer", "The clinometer."])
		else:
			tools.append([&"hills", "What would I need for hills?"])
		tools.append([&"back", "Something else."])
		return tools
	var list: Array[Array] = [
		[&"next", "What should I do next?"],
		[&"fixing", "How do I place a stake on the map?"],
		[&"tools", "Tell me about my tools."],
		[&"stones", "What about your old stones?"],
	]
	if _stake_by_player() >= 0:
		list.insert(1, [&"stake", "What do you make of this stake?"])
	if _seen_river:
		list.insert(1, [&"river", "How do I measure over the river?"])
	if can_rest.is_valid() and can_rest.call():
		list.append([&"rest", "Can I rest here until morning?"])
	if _errand == Errand.FOLLOWING:
		list.append([&"home", "You can go home now."])
	else:
		list.append([&"come", "Will you walk with me?"])
	return list


func choose(id: StringName) -> void:
	match id:
		&"next": said.emit(_advice())
		&"fixing": _tell(id, [FIXING])
		&"stake": said.emit(_about_stake(_stake_by_player()))
		&"come":
			_set_errand(Errand.FOLLOWING)
			_learn_the_ways()  # now, while the player stands still, as it takes a moment
			said.emit(COMING)
		&"home":
			_set_errand(Errand.GOING_HOME)
			said.emit(SENT_HOME)
		&"rest":
			said.emit(REST)
			rest_wanted.emit()
		&"stones": said.emit(STONES)
		&"hills": said.emit(HILLS)
		&"river": _tell(id, ABOUT_RIVER)
		&"chain": _tell(id, ABOUT_TIGHT_CHAIN if SurveyMap.chain_keeps_tight() else ABOUT_CHAIN)
		&"staff": _tell(id, ABOUT_STAFF)
		&"clinometer": _tell(id, ABOUT_CLINOMETER)
		&"tools":
			_on_tools = true
			said.emit("Which one?")
		&"back":
			_on_tools = false
			said.emit("Ask away.")


func _tell(id: StringName, lines: Array[String]) -> void:
	var times: int = _told.get(id, 0)
	_told[id] = times + 1
	var draws: bool = id in [&"chain", &"staff", &"clinometer"] and not has_drawn(id)
	said.emit(lines[times % lines.size()] + (DRAWS_IT if draws else ""))
	if draws:
		_draw_tool(id)


func _draw_tool(tool: StringName) -> void:
	_drawn[tool] = true
	drew.emit(tool)


## The stake or marker the player is at, if he's near enough to see it too, or -1.
func _stake_by_player() -> int:
	if player == null or distance_to(player.global_position) > notice_range:
		return -1
	return SurveyMap.nearest_station(player.global_position, stake_range)


## How a stake stands, from what's in the field book.
func _about_stake(station: int) -> String:
	if station < 0:
		return GREETINGS[0]
	if SurveyMap.fixed[station]:
		return STAKE_SURE
	if SurveyMap.doubtful[station]:
		return STAKE_WRONG
	var tied_to := {}  # station -> whether it's one the player is sure of
	for pair: Vector2i in SurveyMap.shown_pairs():
		if station in [pair.x, pair.y]:
			var other := pair.y if pair.x == station else pair.x
			tied_to[other] = SurveyMap.fixed[other]
	if tied_to.is_empty():
		return STAKE_ALONE
	match tied_to.values().count(true):
		0: return STAKE_ADRIFT
		1: return STAKE_ONE
	return STAKE_THIN


## What the player has learned from him about a tool, for its page in the journal: in their words,
## and only what he has really told them.
func notes(tool: StringName) -> Array[String]:
	var told: int = _told.get(tool, 0)
	var kept := SurveyMap.chain_keeps_tight()
	var list: Array[Array] = []  # [whether it has come up, the note]
	match tool:
		&"chain": list = [
			[told > 0 or _advised_for >= 0, "An old well chain. The brass tags are for counting how deep."],
			[kept and told > 1, "It hooks over the red point, right over a stake's middle."],
			[not kept and (_fault_counts.has(SurveyMath.ReadingFault.SLACK) or told > 1), "Pull it tight to read it. Loose, it measures its own droop."],
			[_fault_counts.has(SurveyMath.ReadingFault.BENT) or told > 1, "Keep it off corners. Bent, it measures the way round."],
			[_fault_counts.has(SurveyMath.ReadingFault.SLOPE) or told > 2, "Up a hill it measures the slope. Too long for a map."],
			[_told.has(&"fixing"), "Measure from two places I'm sure of: only one spot it can be."],
			[_hanging_count > 0, "A triangle pinned at one corner swings like a gate. Pin two."]]
		&"staff": list = [
			[_staff_counts.has(SurveyMath.SightFault.MISSED) or told > 0, "Two things on the thread, one behind the other."],
			[_staff_counts.has(SurveyMath.SightFault.OFF_LINE), "Shuffle until the near one covers the far one."],
			[_staff_counts.has(SurveyMath.SightFault.NARROW), "Go well to one side for the second line, so they cross clearly."],
			[_staff_counts.has(SurveyMath.SightFault.TOO_FAR), "Past eighty metres or so, a stake is too small to make out."],
			[_told.has(&"scope"), "With the scope in my pack, twice that."],
			[_staff_counts.has(SurveyMath.SightFault.DARK), "At night: light the torch, and the bands show fifty metres off."],
			[told > 1, "The grand ones are all brass. This one's just as true."],
			[told > 2, "One line and one chain length will place a stake too."]]
		&"clinometer": list = [
			[told > 0, "Read the slope, take off the extra, and a hill's like a field."],
			[_fault_counts.has(SurveyMath.ReadingFault.AIM) or told > 1, "Cross-wires right on the white band. It's as high as the tripod."],
			[_fault_counts.has(SurveyMath.ReadingFault.HUMP), "A hump between? Stake on top, then measure each side."],
			[_fault_counts.has(SurveyMath.ReadingFault.BLOCKED), "If I can't see the band, it's only a guess. Move the stake."],
			[told > 2, "Whatever I measured on hills without it is still wrong."]]
	var heard: Array[String] = []
	for entry: Array in list:
		if entry[0]:
			heard.append(entry[1])
	return heard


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
	elif fault == SurveyMath.ReadingFault.SLOPE and distance_to(player.global_position) <= notice_range * 1.5:
		remarks = SLOPE_BESIDE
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
	if fault == SurveyMath.SightFault.TOO_FAR and has_scope_on.is_valid() and has_scope_on.call():
		# The first time it's the scope, he says so, whatever he has said about plain eyes.
		_remark(TOO_FAR_WITH_SCOPE, _told.get(&"scope", 0))
		_told[&"scope"] = _told.get(&"scope", 0) + 1
		return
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


## The player's torch has gone dark because they've walked off the map. He explains it once.
func on_torch_dark() -> void:
	if _in_earshot() and not _told.has(&"torch"):
		_told[&"torch"] = 1
		said.emit(TORCH_DARK)


## For SaveGame: what he has said and explained, so he carries on from there.
func save_state() -> Dictionary:
	return {"faults": _fault_counts, "hanging": _hanging_count, "staff_faults": _staff_counts, "narrow": _narrow_seen,
			"news": _news, "advised_for": _advised_for, "told": _told, "drawn": _drawn,
			"seen_river": _seen_river, "staked_far": _staked_far,
			"errand": _errand, "at": Vector2(global_position.x, global_position.z), "edge": _edge_count, "greeted": _greeted}


## Before the survey is loaded, so he doesn't remark on narrow crossings he has already seen.
func load_state(state: Dictionary) -> void:
	_fault_counts = state.get("faults", {})
	_hanging_count = state.get("hanging", 0)
	_staff_counts = state.get("staff_faults", state.get("groma_faults", {}))
	_narrow_seen = state.get("narrow", {})
	_news = state.get("news", News.NONE)
	_advised_for = state.get("advised_for", -1)
	_told = state.get("told", {})
	# Saves from before there was a drawing for each tool only say whether he drew the staff.
	_drawn = state.get("drawn", {&"staff": true} if state.get("has_drawn", false) else {})
	_edge_count = state.get("edge", 0)
	_greeted = state.get("greeted", 0)
	_set_errand(state.get("errand", Errand.AT_HOME))
	_stand_at(_home if _errand == Errand.AT_HOME else state.get("at", _home))
	_seen_river = state.get("seen_river", false)
	_staked_far = state.get("staked_far", false)
	_loaded_on = Engine.get_process_frames()


func has_drawn(tool: StringName) -> bool:
	return _drawn.has(tool)


## Testing: as if he had drawn and explained everything.
func know_everything() -> void:
	for tool: StringName in [&"chain", &"staff", &"clinometer"]:
		_drawn[tool] = true
		_told[tool] = 3
	_told[&"fixing"] = 1
	_hanging_count = 1
	for fault: int in [SurveyMath.ReadingFault.SLACK, SurveyMath.ReadingFault.BENT, SurveyMath.ReadingFault.SLOPE, SurveyMath.ReadingFault.AIM, SurveyMath.ReadingFault.HUMP, SurveyMath.ReadingFault.BLOCKED]:
		_fault_counts[fault] = 1
	for fault: int in [SurveyMath.SightFault.MISSED, SurveyMath.SightFault.OFF_LINE, SurveyMath.SightFault.NARROW, SurveyMath.SightFault.TOO_FAR, SurveyMath.SightFault.DARK]:
		_staff_counts[fault] = 1


func is_following() -> bool:
	return _errand == Errand.FOLLOWING


func _in_earshot() -> bool:
	return player != null and distance_to(player.global_position) <= hearing_range


func _process(delta: float) -> void:
	if not _seen_river and player != null and is_at_river.is_valid() and is_at_river.call(player.global_position):
		_seen_river = true
		said.emit(AT_RIVER)
	if player == null:
		return
	_walking = false
	if in_conversation:
		pass
	elif _errand == Errand.FOLLOWING:
		_follow(delta)
	elif _errand == Errand.GOING_HOME and _walk_toward(_home, 0.05, delta):
		_set_errand(Errand.AT_HOME)
	if not _walking and distance_to(player.global_position) <= notice_range:
		var to_player := player.global_position - global_position
		_turn_to(Vector2(to_player.x, to_player.z), delta)


func _set_errand(errand: Errand) -> void:
	_errand = errand
	_route.clear()
	_plan_again_in = 0.0
	_waited = 0.0


## Keep a few steps behind the player, or wait at the edge of the valley while they're out of it.
func _follow(delta: float) -> void:
	var there := Vector2(player.global_position.x, player.global_position.z)
	var out := there - _valley_centre
	if out.length() <= _valley_radius:
		_waited = 0.0
		_walk_toward(there, SurveyMap.settings.grandfather_follows_at, delta)
		return
	if not _walk_toward(_valley_centre + out.limit_length(_valley_radius - 1.0), 1.0, delta):
		return
	if _waited == 0.0:
		if _edge_count == 0:
			said.emit(AT_EDGE[0])
		elif _edge_count % remark_every == 0:
			said.emit(AT_EDGE[1])
		_edge_count += 1
	_waited += delta
	if _waited > patience:
		_set_errand(Errand.GOING_HOME)


## One step of the way to `target`, stopping `short` of it. True once he's as near as he can get.
func _walk_toward(target: Vector2, short: float, delta: float) -> bool:
	var here := Vector2(global_position.x, global_position.z)
	# Having stopped, he lets the player get a step or two ahead before moving again.
	var near := short if not _route.is_empty() else short * 1.3
	if here.distance_to(target) <= near:
		_route.clear()
		return true
	_plan_again_in -= delta
	if _route.is_empty() or _plan_again_in <= 0.0:
		_learn_the_ways()
		_route = _ways.route(here, target)
		_plan_again_in = 0.4
	var step := SurveyMap.settings.grandfather_pace * delta
	while not _route.is_empty() and here.distance_to(_route[0]) <= step:
		step -= here.distance_to(_route[0])
		here = _route[0]
		_route.remove_at(0)
	if _route.is_empty():
		_stand_at(here, delta)
		return true  # nowhere nearer to go
	_walking = true
	_turn_to(_route[0] - here, delta)
	_stand_at(here.move_toward(_route[0], step), delta)
	return false


func _learn_the_ways() -> void:
	if _ways == null:
		_ways = WalkGrid.new()
		_ways.build(get_world_3d().direct_space_state, _valley_centre, _valley_radius, _ground_at, _keep_off)


func _turn_to(direction: Vector2, delta: float) -> void:
	_body.rotation.y = lerp_angle(_body.rotation.y, atan2(direction.x, direction.y), 1.0 - exp(-turn_sharpness * delta))


## With `delta`, his feet ease up and down kerbs.
func _stand_at(point: Vector2, delta: float = INF) -> void:
	var height: float = _footing_at.call(point.x, point.y)
	global_position = Vector3(point.x, lerpf(global_position.y, height, 1.0 - exp(-12.0 * delta)), point.y)
