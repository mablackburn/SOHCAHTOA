class_name GameMenu
extends CanvasLayer
## The title page (continue, new game, quit) and the menu Esc or Start opens while playing
## (resume, tuning, save and quit). Both pause the game and lie over the world, so the title page
## shows the island as the player left it.
## Built in code, like the journal. The scene makes one and calls setup().

signal opened
## Back to playing, with the mouse for the camera again.
signal closed

enum Page { NONE, TITLE, CONFIRM, PAUSE, TUNING }

const PAPER := HandDrawnPage.PAPER
const INK := HandDrawnPage.INK

var page: Page = Page.NONE

var _save: SaveGame
## The testing-only tuning panel; null in released builds.
var _tuning: RevealTuningPanel
var _has_game: bool = false  # a game to go on with: loaded, or being played
var _shade := ColorRect.new()
var _holder := CenterContainer.new()
var _list := VBoxContainer.new()


func setup(save: SaveGame, tuning: RevealTuningPanel) -> void:
	_save = save
	_tuning = tuning
	if _tuning != null:
		_tuning.closed.connect(close)


func _ready() -> void:
	layer = 50  # over the journal, under the tuning panel
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.color = Color(0.1, 0.08, 0.06, 0.45)
	add_child(_shade)
	_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_holder)
	var sheet := PanelContainer.new()
	var paper := _box(PAPER, 2)
	paper.set_content_margin_all(36)
	paper.shadow_color = Color(0, 0, 0, 0.3)
	paper.shadow_size = 12
	sheet.add_theme_stylebox_override("panel", paper)
	_holder.add_child(sheet)
	_list.add_theme_constant_override("separation", 12)
	_list.custom_minimum_size.x = 380
	sheet.add_child(_list)


func is_open() -> bool:
	return page != Page.NONE


## The page the game starts on. has_game: there's a saved game to go on with.
func open_title(has_game: bool) -> void:
	_has_game = has_game
	_show(Page.TITLE)


func open_pause() -> void:
	_has_game = true
	_show(Page.PAUSE)


## The tuning window, with the game running so changes can be seen from anywhere.
func open_tuning() -> void:
	if _tuning == null:
		return
	page = Page.TUNING
	visible = false
	get_tree().paused = false
	_tuning.open()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	opened.emit()


## Back to the game.
func close() -> void:
	if page == Page.NONE:
		return
	page = Page.NONE
	visible = false
	if _tuning != null:
		_tuning.visible = false
	get_tree().paused = false
	_save.begin()
	closed.emit()


func _show(new_page: Page) -> void:
	page = new_page
	for child: Node in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	match page:
		Page.TITLE:
			_add_text("SOHCAHTOA", 48)
			if _has_game:
				_add_button("Continue", close)
			_add_button("New game", _new_game)
			if _tuning != null and FileAccess.file_exists(SaveGame.MAPPED_GAME):
				_add_button("Farm and river mapped (testing)", _save.start_from.bind(SaveGame.MAPPED_GAME))
			_add_button("Quit", _quit)
		Page.CONFIRM:
			_add_text("Start again from the beginning?", 24)
			_add_text("The game you have now is set aside.", 16)
			_add_button("Keep my game", open_title.bind(true))
			_add_button("Start again", _save.start_over)
		Page.PAUSE:
			_add_text("Paused", 32)
			_add_button("Resume", close)
			if _tuning != null:
				_add_button("Tuning (testing only)", open_tuning)
			_add_button("Save and go to title", _save_then.bind(open_title.bind(true)))
			_add_button("Save and quit", _quit)
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for child: Node in _list.get_children():
		if child is Button:
			(child as Button).grab_focus()  # so a controller or the arrow keys work at once
			break
	opened.emit()


func _new_game() -> void:
	if _has_game:
		_show(Page.CONFIRM)
	else:
		close()  # the world behind is a new game already


func _save_then(next: Callable) -> void:
	_save.save_now()
	next.call()


func _quit() -> void:
	_save.save_now()
	get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	# free_cursor is Esc or Start; ui_cancel is Esc or B, and only means something in a menu.
	var menu_button := event.is_action_pressed(&"free_cursor")
	if not menu_button and not (visible and event.is_action_pressed(&"ui_cancel")):
		return
	match page:
		Page.NONE:
			if get_tree().paused:
				return  # the journal is open, and has its own way out
			open_pause()
		Page.PAUSE:
			close()
		Page.CONFIRM:
			open_title(true)
		Page.TUNING:
			if get_tree().paused:
				return  # the journal is open over it
			# Clicking the world takes the mouse for the camera; the first Esc gives it back.
			if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			else:
				close()
	get_viewport().set_input_as_handled()


func _add_text(text: String, size: int) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", INK)
	_list.add_child(label)


func _add_button(text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 48
	button.add_theme_font_size_override("font_size", 20)
	for state: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, INK)
	button.add_theme_stylebox_override("normal", _box(PAPER.darkened(0.04), 1))
	button.add_theme_stylebox_override("hover", _box(PAPER.darkened(0.12), 1))
	button.add_theme_stylebox_override("pressed", _box(PAPER.darkened(0.2), 1))
	var focus := _box(Color.TRANSPARENT, 3)  # a heavy ink frame, not just a colour
	focus.draw_center = false
	button.add_theme_stylebox_override("focus", focus)
	button.pressed.connect(action)
	_list.add_child(button)


func _box(colour: Color, border: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	box.border_color = INK
	box.set_border_width_all(border)
	box.set_corner_radius_all(3)
	return box
