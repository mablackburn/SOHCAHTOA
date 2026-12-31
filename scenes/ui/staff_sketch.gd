class_name StaffSketch
extends HandDrawnPage
## Grandfather's drawing of how to measure across a river with the staff: four small pictures,
## each with a line in his words. The player keeps it as a page in the journal.
## Laid out on a sheet of SHEET size, scaled to fit whatever space the page gets.

const SHEET := Vector2(1160, 520)
const PANEL := Vector2(256, 290)
const PANEL_TOP: float = 78.0
const TITLE: String = "Measuring a river without getting your feet wet"
const CAPTIONS: Array[String] = [
	"1.  Be bold! Walk over the bridge, out into the white, and drive a stake on the far side.",
	"2.  Back here, stand the staff behind a stake you're sure of. Shuffle until the far one slides in behind it. Write it down: a stake goes in right where you stand.",
	"3.  Step back, and there's your new stake. Chain from it to both of your stakes by the water.",
	"4.  Now the same again behind the other stake, to the same far stake. Where the lines cross, there it stands!"]

const WATER := Color(0.45, 0.6, 0.72, 0.55)
const RED := Color(0.72, 0.16, 0.12)
const WOOD := Color(0.45, 0.3, 0.17)
const SIGHT := Color(0.42, 0.24, 0.12)
const BRASS := Color(0.72, 0.56, 0.26)
const FAINT := Color(0.2, 0.16, 0.12, 0.45)

## The plan views, in panel coordinates: the far bank at the top, ours at the bottom.
const FAR_STAKE := Vector2(128, 40)
const BRIDGE_X: float = 218.0
const RIVER_TOP: float = 66.0
const RIVER_BOTTOM: float = 158.0
const LEFT_STAKE := Vector2(76, 186)
const RIGHT_STAKE := Vector2(180, 186)


func _ready() -> void:
	clip_contents = true
	focus_mode = Control.FOCUS_ALL
	_add_paper()


## Where to stand: on the line from the far stake through a stake, behind it.
static func _behind(stake: Vector2) -> Vector2:
	return stake + (stake - FAR_STAKE) * 0.5


func _draw() -> void:
	var scale := minf(size.x / SHEET.x, size.y / SHEET.y)
	var corner := (size - SHEET * scale) * 0.5
	draw_set_transform(corner, 0.0, Vector2(scale, scale))
	var font := get_theme_default_font()
	draw_string(font, Vector2(0, 46), TITLE, HORIZONTAL_ALIGNMENT_CENTER, SHEET.x, 26, INK)
	_hand_line(Vector2(290, 58), Vector2(870, 58), Vector2(3, 1), INK, 1.6, 6.0)

	var gap := (SHEET.x - PANEL.x * 4.0) / 5.0
	for i: int in 4:
		var at := Vector2(gap + i * (PANEL.x + gap), PANEL_TOP)
		draw_set_transform(corner + at * scale, 0.0, Vector2(scale, scale))
		match i:
			0: _draw_going_over()
			1: _draw_through_the_slit()
			2: _draw_chaining()
			3: _draw_crossing()
		draw_multiline_string(font, Vector2(0, PANEL.y + 26), CAPTIONS[i], HORIZONTAL_ALIGNMENT_LEFT, PANEL.x, 18, -1, INK)
	draw_set_transform(Vector2.ZERO)


## Footprints from this bank, over the bridge, to where the stake goes.
func _draw_going_over() -> void:
	_draw_plan()
	_draw_stake(LEFT_STAKE)
	_draw_stake(RIGHT_STAKE)
	var way := PackedVector2Array([Vector2(196, 226), Vector2(BRIDGE_X, 176), Vector2(BRIDGE_X, 50), Vector2(150, 40)])
	for i: int in way.size() - 1:
		var along := (way[i + 1] - way[i]).normalized()
		var steps := int(way[i].distance_to(way[i + 1]) / 12.0)
		for k: int in steps:
			var foot := way[i] + along * (k * 12.0 + 6.0) + along.orthogonal() * (4.0 if k % 2 == 0 else -4.0)
			draw_line(foot - along * 3.0, foot + along * 3.0, INK, 3.4, true)
	_hand_arc(FAR_STAKE, 17.0, 0.0, TAU, Vector2(9, 9), RED, 2.4)


func _draw_chaining() -> void:
	_draw_plan()
	var stood := _behind(LEFT_STAKE)
	draw_string(get_theme_default_font(), stood + Vector2(14, 14), "new stake", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(INK, 0.8))
	_dashed(LEFT_STAKE, FAR_STAKE)
	for stake: Vector2 in [LEFT_STAKE, RIGHT_STAKE]:
		_draw_chain(stood, stake)
	for stake: Vector2 in [LEFT_STAKE, RIGHT_STAKE, stood]:
		_draw_stake(stake)


func _draw_crossing() -> void:
	_draw_plan()
	for stake: Vector2 in [LEFT_STAKE, RIGHT_STAKE]:
		var stood := _behind(stake)
		# On past the far stake, so they visibly cross.
		_hand_line(stood, FAR_STAKE + (FAR_STAKE - stood).normalized() * 20.0, stake, SIGHT, 2.0)
	_draw_stake(LEFT_STAKE)
	_draw_stake(RIGHT_STAKE)
	_draw_stake(_behind(LEFT_STAKE))
	_draw_staff_from_above(_behind(RIGHT_STAKE))
	_hand_arc(FAR_STAKE, 17.0, 0.0, TAU, Vector2(9, 9), RED, 2.4)


## The river from above, the stake on the far bank, the bridge, and the side already measured on ours.
func _draw_plan() -> void:
	var font := get_theme_default_font()
	draw_rect(Rect2(0, RIVER_TOP, PANEL.x, RIVER_BOTTOM - RIVER_TOP), WATER)
	for y: float in [RIVER_TOP, RIVER_BOTTOM]:
		_hand_line(Vector2(0, y), Vector2(PANEL.x, y), Vector2(y, 2), INK, 1.8)
	for k: int in 5:
		var at := Vector2(18 + k * 50, RIVER_TOP + 24 + (k * 37) % 52)
		_hand_line(at, at + Vector2(20, 0), at, FAINT, 1.2)
	_hand_line(LEFT_STAKE, RIGHT_STAKE, Vector2(4, 8), INK, 1.4)
	draw_rect(Rect2(BRIDGE_X - 11, RIVER_TOP - 5, 22, RIVER_BOTTOM - RIVER_TOP + 10), PAPER)
	for x: float in [BRIDGE_X - 11, BRIDGE_X + 11]:
		_hand_line(Vector2(x, RIVER_TOP - 5), Vector2(x, RIVER_BOTTOM + 5), Vector2(x, 3), WOOD, 2.4)
	_draw_stake(FAR_STAKE)
	draw_string(font, Vector2(4, RIVER_TOP - 12), "far side", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(INK, 0.8))
	draw_string(font, Vector2(4, RIVER_BOTTOM + 20), "our side", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(INK, 0.8))


func _draw_stake(at: Vector2) -> void:
	draw_circle(at, 6.5, PAPER)
	draw_circle(at, 4.5, RED)
	_hand_arc(at, 6.5, 0.0, TAU, at, INK, 1.8)


func _draw_staff_from_above(at: Vector2) -> void:
	var ahead := (FAR_STAKE - at).normalized() * 15.0
	draw_circle(at, 17.0, PAPER)
	draw_line(at - ahead, at + ahead, WOOD, 5.0, true)
	var across := ahead.orthogonal().normalized() * 6.0
	for end: Vector2 in [at - ahead, at + ahead]:
		draw_line(end - across, end + across, INK, 3.0, true)


## Small loops along a line, for the chain.
func _draw_chain(from: Vector2, to: Vector2) -> void:
	var links := maxi(roundi(from.distance_to(to) / 8.0), 2)
	for k: int in links:
		draw_arc(from.lerp(to, (k + 0.5) / links), 3.4, 0.0, TAU, 12, INK, 1.4, true)


func _dashed(from: Vector2, to: Vector2) -> void:
	draw_dashed_line(from, to, SIGHT, 2.0, 8.0, true, true)


## The stake on the far side, small with distance, foot at `foot`.
func _draw_far_stake(foot: Vector2) -> void:
	draw_rect(Rect2(foot - Vector2(3, 32), Vector2(6, 32)), RED)
	draw_rect(Rect2(foot - Vector2(3, 29), Vector2(6, 5)), Color.WHITE)


## What the player sees through the slit: the far stake off to one side, and then behind.
func _draw_through_the_slit() -> void:
	_draw_view(Vector2(0, 0), 26.0)
	_draw_view(Vector2(134, 0), 0.0)
	# Which way to move: away from the far stake's side, and the near one slides over to it.
	var from := Vector2(84, 256)
	var to := Vector2(38, 256)
	_hand_line(from, to, Vector2(6, 6), SIGHT, 2.4)
	for barb: Vector2 in [Vector2(9, -7), Vector2(9, 7)]:
		draw_line(to, to + barb, SIGHT, 2.4, true)
	_draw_mark(Vector2(61, 278), false)
	_draw_mark(Vector2(195, 266), true)


## One view, 122 wide. `off`: how far to the right of the thread the far stake is.
func _draw_view(corner: Vector2, off: float) -> void:
	var width := 122.0
	var bottom := 240.0
	var middle := corner.x + width * 0.5
	draw_rect(Rect2(corner.x, 104, width, 46), WATER)
	for y: float in [104.0, 150.0]:
		_hand_line(Vector2(corner.x, y), Vector2(corner.x + width, y), Vector2(corner.x, y), INK, 1.4)
	_draw_far_stake(Vector2(middle + off, 102))
	# The stake, nearer: a red rod with one white band.
	draw_rect(Rect2(middle - 5, 132, 10, 86), RED)
	draw_rect(Rect2(middle - 5, 139, 10, 12), Color.WHITE)
	# The slit's two brass strips, the thread between them, and the bar.
	for side: float in [-1.0, 1.0]:
		draw_rect(Rect2(middle + side * 38 - 5, 14, 10, 208), BRASS)
	draw_line(Vector2(middle, 14), Vector2(middle, 222), INK, 2.0, true)
	draw_rect(Rect2(middle - 43, 222, 86, 8), WOOD)
	var frame := PackedVector2Array([Vector2(corner.x, 0), Vector2(corner.x + width, 0), Vector2(corner.x + width, bottom), Vector2(corner.x, bottom)])
	for k: int in 4:
		_hand_line(frame[k], frame[(k + 1) % 4], frame[k] + Vector2(k, 1), INK, 1.6, 4.0)


## A tick or a cross: the shape says it, not the colour.
func _draw_mark(at: Vector2, good: bool) -> void:
	if good:
		draw_polyline(PackedVector2Array([at + Vector2(-10, 0), at + Vector2(-3, 8), at + Vector2(12, -11)]), INK, 3.6, true)
	else:
		draw_line(at + Vector2(-8, -8), at + Vector2(8, 8), INK, 3.2, true)
		draw_line(at + Vector2(-8, 8), at + Vector2(8, -8), INK, 3.2, true)
