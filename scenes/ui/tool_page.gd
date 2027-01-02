class_name ToolPage
extends HandDrawnPage
## A tool's page in the journal: Grandfather's drawing of how it's used (up to four small pictures,
## each with a line in his words), and under it what the player has learned about it. Before he has
## drawn it there's only a picture of the tool itself.
## Each tool extends this. Laid out on a sheet of SHEET size, scaled to fit the page.

const SHEET := Vector2(1280, 625)
const PANEL := Vector2(256, 290)
const PANEL_TOP: float = 68.0
const COLUMN: float = 290.0
const NOTES_TOP: float = 534.0
const CAPTION_SIZE: int = 18

const RED := Color(0.72, 0.16, 0.12)
const WOOD := Color(0.45, 0.3, 0.17)
const SIGHT := Color(0.42, 0.24, 0.12)
const BRASS := Color(0.72, 0.56, 0.26)
const FAINT := Color(0.2, 0.16, 0.12, 0.45)

## Set by the journal.
var drawn: bool = false
var notes: Array[String] = []


## The tool's name, the drawing's own heading, and a line for each picture. For each tool to fill in.
func tool_name() -> String:
	return ""


func heading() -> String:
	return ""


func captions() -> Array[String]:
	return []


## Draw one of the pictures, in an area of PANEL size.
func _draw_picture(_i: int) -> void:
	pass


## Draw the tool itself, about 200 either way round the middle (0, 0).
func _draw_tool() -> void:
	pass


func _ready() -> void:
	clip_contents = true
	focus_mode = Control.FOCUS_ALL
	_add_paper()


func _draw() -> void:
	var zoom := minf(size.x / SHEET.x, size.y / SHEET.y)
	var corner := (size - SHEET * zoom) * 0.5
	var sheet := func(at: Vector2) -> void: draw_set_transform(corner + at * zoom, 0.0, Vector2(zoom, zoom))
	var font := get_theme_default_font()
	sheet.call(Vector2.ZERO)
	var title := heading() if drawn else tool_name()
	draw_string(font, Vector2(0, 42), title, HORIZONTAL_ALIGNMENT_CENTER, SHEET.x, 26, INK)
	var half := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x * 0.5 + 12.0
	_hand_line(Vector2(SHEET.x * 0.5 - half, 54), Vector2(SHEET.x * 0.5 + half, 54), Vector2(3, 1), INK, 1.6, 6.0)
	if drawn:
		var lines := captions()
		var gap := (SHEET.x - COLUMN * lines.size()) / (lines.size() + 1)
		for i: int in lines.size():
			var left := gap + i * (COLUMN + gap)
			sheet.call(Vector2(left + (COLUMN - PANEL.x) * 0.5, PANEL_TOP))
			_draw_picture(i)
			sheet.call(Vector2(left, PANEL_TOP))
			draw_multiline_string(font, Vector2(0, PANEL.y + 24), lines[i], HORIZONTAL_ALIGNMENT_LEFT, COLUMN, CAPTION_SIZE, -1, INK)
	else:
		sheet.call(Vector2(SHEET.x * 0.5, 280))
		_draw_tool()
	sheet.call(Vector2.ZERO)
	if notes.is_empty():
		draw_string(font, Vector2(0, NOTES_TOP), "Nothing written here yet. Grandfather would know more.", HORIZONTAL_ALIGNMENT_CENTER, SHEET.x, CAPTION_SIZE, Color(INK, 0.7))
		return
	_hand_line(Vector2(30, NOTES_TOP - 22), Vector2(SHEET.x - 30, NOTES_TOP - 22), Vector2(7, 3), FAINT, 1.2)
	for i: int in notes.size():
		# Down the left side first, then the right.
		var rows := 3
		var at := Vector2(40 + (i / rows) * 620, NOTES_TOP + 4 + (i % rows) * 28)
		_hand_line(at + Vector2(0, -6), at + Vector2(10, -6), at, SIGHT, 2.2)
		draw_string(font, at + Vector2(20, 0), notes[i], HORIZONTAL_ALIGNMENT_LEFT, 590, CAPTION_SIZE, INK)


# --- Things the drawings share --------------------------------------------------------

## A stake from above.
func _draw_stake(at: Vector2) -> void:
	draw_circle(at, 6.5, PAPER)
	draw_circle(at, 4.5, RED)
	_hand_arc(at, 6.5, 0.0, TAU, at, INK, 1.8)


## A stake from the side, its foot at `foot`: a red rod with a white band, a brass cap and the red point on top.
func _draw_post(foot: Vector2, height: float = 56.0) -> void:
	draw_rect(Rect2(foot - Vector2(4, height), Vector2(8, height)), RED)
	draw_rect(Rect2(foot - Vector2(4, height - 5), Vector2(8, 9)), Color.WHITE)
	var top := foot - Vector2(0, height)
	draw_rect(Rect2(top - Vector2(6, 2), Vector2(12, 4)), BRASS)
	draw_colored_polygon(PackedVector2Array([top + Vector2(-3, -2), top + Vector2(-1, -15), top + Vector2(1, -15), top + Vector2(3, -2)]), RED)


## Where a chain hooks over such a stake's point, and the middle of its white band.
func _hook(foot: Vector2) -> Vector2:
	return foot - Vector2(0, 62)


func _band(foot: Vector2) -> Vector2:
	return foot - Vector2(0, 46.5)


## Small loops along a line, for the chain.
func _draw_chain(from: Vector2, to: Vector2) -> void:
	_draw_chain_along(PackedVector2Array([from, to]))


func _draw_chain_along(points: PackedVector2Array) -> void:
	for i: int in points.size() - 1:
		var links := maxi(roundi(points[i].distance_to(points[i + 1]) / 8.0), 1)
		for k: int in links:
			draw_arc(points[i].lerp(points[i + 1], (k + 0.5) / links), 3.4, 0.0, TAU, 12, INK, 1.4, true)


func _dashed(from: Vector2, to: Vector2) -> void:
	draw_dashed_line(from, to, SIGHT, 2.0, 8.0, true, true)


## Ground seen from the side, as a line with grass under it.
func _draw_ground(points: PackedVector2Array) -> void:
	for i: int in points.size() - 1:
		_hand_line(points[i], points[i + 1], points[i], INK, 1.8)
		var along := points[i + 1] - points[i]
		for k: int in int(along.length() / 16.0):
			var at := points[i] + along.normalized() * (k * 16.0 + 8.0)
			draw_line(at + Vector2(0, 3), at + Vector2(-5, 9), FAINT, 1.2, true)


func _write(at: Vector2, text: String) -> void:
	draw_string(get_theme_default_font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(INK, 0.8))


## A tick or a cross: the shape says it, not the colour.
func _draw_mark(at: Vector2, good: bool) -> void:
	if good:
		draw_polyline(PackedVector2Array([at + Vector2(-10, 0), at + Vector2(-3, 8), at + Vector2(12, -11)]), INK, 3.6, true)
	else:
		draw_line(at + Vector2(-8, -8), at + Vector2(8, 8), INK, 3.2, true)
		draw_line(at + Vector2(-8, 8), at + Vector2(8, -8), INK, 3.2, true)
