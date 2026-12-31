class_name SpeechBubble
extends CanvasLayer
## What someone is saying. If they're in view the bubble hangs over their head; if not, it
## sits at the side of the screen they're on, its tail pointing toward them, and moves as
## the camera turns. Pausing (the journal) pauses it too.
## In a conversation the player's choices are listed under the words, and it stays until they've
## picked; otherwise it goes after a while, or when closed (Conversation). Text size and time are in
## the tuning panel's Talking tab.
## Lines can use [b]bold[/b]: for directions, so where to go next stands out.

const PAPER := Color(1.0, 0.98, 0.92)
const INK := Color(0.12, 0.1, 0.08)
const PICKED := Color(0.93, 0.85, 0.66)
## Width of the words, in letters' heights.
const TEXT_WIDTH: float = 18.0
## Space kept free at the screen's edges: the controls reminder is along the top, the
## button prompt along the bottom.
const MARGIN_SIDE: float = 36.0
const MARGIN_TOP: float = 84.0
const MARGIN_BOTTOM: float = 100.0
const TAIL_LENGTH: float = 26.0
const TAIL_HALF_WIDTH: float = 12.0
## Space between a speaker and a bubble beside them, on top of the tail.
const BESIDE_GAP: float = 40.0

var _speaker: Node3D
## How far above the speaker's feet the bubble's tail points.
var _head_height: float = 1.9
var _time_left: float = 0.0
var _tail_tip := Vector2.ZERO

var _tail := Control.new()
var _panel := PanelContainer.new()
var _name_label := Label.new()
var _text_label := RichTextLabel.new()
var _choice_list := VBoxContainer.new()
var _close_hint := Label.new()
var _offering: bool = false


func _ready() -> void:
	layer = 5
	visible = false
	_tail.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tail.draw.connect(_draw_tail)

	var box := StyleBoxFlat.new()
	box.bg_color = PAPER
	box.border_color = INK
	box.set_border_width_all(2)
	box.set_corner_radius_all(12)
	box.set_content_margin_all(10.0)
	_panel.add_theme_stylebox_override("panel", box)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	add_child(_tail)  # over the panel, so the tail covers the border where it joins

	var lines := VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(lines)
	_name_label.add_theme_color_override("font_color", INK)
	_text_label.add_theme_color_override("default_color", INK)
	for label: Control in [_name_label, _text_label, _choice_list, _close_hint]:
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lines.add_child(label)
	_name_label.add_theme_font_size_override("font_size", 13)
	_name_label.modulate.a = 0.7
	_close_hint.text = "[X / B]  Close"
	_close_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_close_hint.add_theme_font_size_override("font_size", 12)
	_close_hint.add_theme_color_override("font_color", INK)
	_close_hint.modulate.a = 0.6
	_choice_list.add_theme_constant_override("separation", 1)
	_text_label.bbcode_enabled = true
	_text_label.fit_content = true
	_text_label.scroll_active = false
	# The default bold is so heavy that its letters run together.
	var bold := FontVariation.new()
	bold.base_font = _text_label.get_theme_font("normal_font")
	bold.variation_embolden = 0.7
	bold.spacing_glyph = 1
	_text_label.add_theme_font_override("bold_font", bold)
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


## Show `text` as said by `speaker`, replacing anything still showing.
func say(speaker: Node3D, speaker_name: String, text: String) -> void:
	_speaker = speaker
	_name_label.text = speaker_name
	_text_label.text = text
	var s := SurveyMap.settings
	var size := int(s.speech_text_size)
	_text_label.add_theme_font_size_override("normal_font_size", size)
	_text_label.add_theme_font_size_override("bold_font_size", size)
	_text_label.custom_minimum_size.x = TEXT_WIDTH * size
	_time_left = s.speech_notice_seconds + s.speech_seconds_per_letter * _text_label.get_parsed_text().length()
	_offering = false
	_choice_list.visible = false
	_close_hint.visible = true
	visible = true
	_place()


## List what the player can say to it, with one picked. It stays up until the next say() or dismiss().
func offer(choices: PackedStringArray, picked: int) -> void:
	_offering = true
	for old: Node in _choice_list.get_children():
		_choice_list.remove_child(old)
		old.queue_free()
	for i: int in choices.size():
		var line := Label.new()
		line.text = ("\u203a  " if i == picked else "    ") + choices[i]
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_theme_font_size_override("font_size", int(SurveyMap.settings.speech_text_size) - 1)
		line.add_theme_color_override("font_color", INK)
		var back := StyleBoxFlat.new()
		back.bg_color = PICKED if i == picked else Color(PICKED, 0.0)
		back.set_corner_radius_all(5)
		back.content_margin_left = 6.0
		back.content_margin_right = 6.0
		line.add_theme_stylebox_override("normal", back)
		_choice_list.add_child(line)
	_choice_list.visible = true
	_close_hint.visible = false
	_place()


func dismiss() -> void:
	visible = false
	_offering = false


## Which way across the screen (right, down) someone out of view is. `local`: their place
## as the camera sees it (x right, z behind). Ahead is up the screen and behind is down,
## like a compass laid on it.
static func screen_direction(local: Vector3) -> Vector2:
	var flat := Vector2(local.x, local.z)
	return flat.normalized() if flat.length() > 0.001 else Vector2.DOWN


func _process(delta: float) -> void:
	if not visible:
		return
	if not _offering:
		_time_left -= delta
	if _time_left <= 0.0 or not is_instance_valid(_speaker):
		visible = false
		return
	_place()


func _place() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	_panel.reset_size()
	var screen := get_viewport().get_visible_rect().size
	var size := _panel.size
	var area := Rect2(MARGIN_SIDE, MARGIN_TOP, screen.x - MARGIN_SIDE * 2.0, screen.y - MARGIN_TOP - MARGIN_BOTTOM)
	var head := _speaker.global_position + Vector3(0, _head_height, 0)
	var corner: Vector2
	if camera.is_position_in_frustum(head):
		_tail_tip = camera.unproject_position(head)
		corner = _tail_tip - Vector2(size.x * 0.5, size.y + TAIL_LENGTH)
		if corner.y < area.position.y:
			# No room overhead: beside them instead, so it doesn't cover their face.
			_tail_tip = camera.unproject_position(head - Vector3(0, 0.6, 0))
			var gap := TAIL_LENGTH + BESIDE_GAP
			var fits_right := _tail_tip.x + gap + size.x <= area.end.x
			corner = _tail_tip + Vector2(gap if fits_right else -gap - size.x, -size.y * 0.5)
	else:
		var direction := screen_direction(camera.to_local(head))
		# From the middle of the screen, out to its edge that way.
		var reach := minf(area.size.x * 0.5 / maxf(absf(direction.x), 0.001), area.size.y * 0.5 / maxf(absf(direction.y), 0.001))
		_tail_tip = area.get_center() + direction * (reach + 1000.0)
		corner = area.get_center() + direction * reach - size * 0.5
	_panel.position = corner.clamp(area.position, area.end - size)
	_tail.queue_redraw()


## The tail: a wedge from the bubble's edge toward the speaker.
func _draw_tail() -> void:
	var rect := Rect2(_panel.position, _panel.size)
	if rect.grow(4.0).has_point(_tail_tip):
		return
	# Where a line from the bubble's middle toward the speaker leaves the bubble.
	var centre := rect.get_center()
	var to_tip := _tail_tip - centre
	var out := minf(rect.size.x * 0.5 / maxf(absf(to_tip.x), 0.001), rect.size.y * 0.5 / maxf(absf(to_tip.y), 0.001))
	var edge := centre + to_tip * out
	var leaves_by_side := rect.size.x * 0.5 / maxf(absf(to_tip.x), 0.001) < rect.size.y * 0.5 / maxf(absf(to_tip.y), 0.001)
	var inward := Vector2(-signf(to_tip.x), 0.0) if leaves_by_side else Vector2(0.0, -signf(to_tip.y))
	var along := Vector2(inward.y, inward.x)
	# Keep the tail's foot off the rounded corners.
	var room := rect.grow(-28.0)
	if leaves_by_side:
		edge.y = clampf(edge.y, room.position.y, maxf(room.end.y, room.position.y))
	else:
		edge.x = clampf(edge.x, room.position.x, maxf(room.end.x, room.position.x))
	var tip := edge + (_tail_tip - edge).limit_length(TAIL_LENGTH)
	var a := edge + along * TAIL_HALF_WIDTH
	var b := edge - along * TAIL_HALF_WIDTH
	_tail.draw_colored_polygon(PackedVector2Array([a + inward * 3.0, a, tip, b, b + inward * 3.0]), PAPER)
	_tail.draw_polyline(PackedVector2Array([a, tip, b]), INK, 2.0, true)
