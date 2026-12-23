extends CanvasLayer
## The small on-screen prompt (part of the game, not a testing tool): just what the
## "use" button would do right now. It never tells the player whether they're doing
## it right. Plus a controls reminder in the corner.

var _prompt: Label
var _help: Label


## Call once with the chain tool.
func setup(chain: MeasuringChain) -> void:
	chain.prompt_changed.connect(_on_prompt)


func _ready() -> void:
	_prompt = Label.new()
	_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_prompt.offset_bottom = -24.0
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style(_prompt, 20)
	add_child(_prompt)

	_help = Label.new()
	_help.text = "Move: WASD / left stick   •   Camera: mouse / right stick   •   Zoom: wheel / D-pad ↑↓\nTab / View button: map and backpack   •   Q / Y: take out or put away the chain   •   Esc frees the cursor"
	_help.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_help.offset_left = 12.0
	_help.offset_top = 10.0
	_help.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style(_help, 14)
	add_child(_help)


func _style(label: Label, size: int) -> void:
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color(0.12, 0.1, 0.08))
	label.add_theme_color_override("font_outline_color", Color(1, 0.98, 0.92))
	label.add_theme_constant_override("outline_size", 8)


func _on_prompt(text: String) -> void:
	_prompt.text = text
