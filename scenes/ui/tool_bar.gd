extends CanvasLayer
## The small on-screen prompt (part of the game, not a testing tool): just what the
## "use" button would do right now. It never tells the player whether they're doing
## it right. Plus a controls reminder in the corner.

var _prompt: Label
var _help: Label
var _notice: Label
var _chain_prompt: String = ""
var _staff_prompt: String = ""
var _bag_prompt: String = ""
var _interaction: String = ""
var _scope_prompt: String = ""  # while it's raised, the only one


## Call once with the tools and the stake bag.
func setup(chain: MeasuringChain, bag: StakeBag, staff: SightingStaff, scope: Scope) -> void:
	scope.prompt_changed.connect(func(text: String) -> void:
		_scope_prompt = text
		_show_prompts())
	staff.prompt_changed.connect(func(text: String) -> void:
		_staff_prompt = text
		_show_prompts())
	chain.prompt_changed.connect(func(text: String) -> void:
		_chain_prompt = text
		_show_prompts())
	bag.prompt_changed.connect(func(text: String) -> void:
		_bag_prompt = text
		_show_prompts())


## A tool was found that there's no room for in the pack.
func show_sent_home(tool: StringName) -> void:
	_notify("No room in your pack. The %s has gone to the chest by Grandfather, in the square." % ToolKit.name_of(tool).to_lower())


## The player wants to use a tool they left behind.
func show_left_home(tool: StringName) -> void:
	_notify("Your %s is in the chest by Grandfather, in the square." % ToolKit.name_of(tool).to_lower())


func _notify(text: String) -> void:
	_notice.text = text
	_notice.visible = true
	get_tree().create_timer(8.0).timeout.connect(func() -> void:
		if _notice.text == text:
			_notice.visible = false)


## What the "use" button would do with a person or thing in reach ("" for nothing). It
## takes the button over from the chain.
func show_interaction(text: String) -> void:
	if text != _interaction:
		_interaction = text
		_show_prompts()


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

	_notice = Label.new()
	_notice.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_notice.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_notice.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_notice.offset_bottom = -150.0
	_notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notice.visible = false
	_style(_notice, 18)
	add_child(_notice)

	_help = Label.new()
	_help.text = "Move: WASD / left stick   •   Camera: mouse / right stick   •   Sprint: Shift / click left stick   •   Slowly: Ctrl / RB\nTab / View button: map, journal   •   I / D-pad up: backpack   •   Q / Y: next tool   •   G / X: pull up a stake   •   T / D-pad right: torch%s   •   Esc / Menu: game menu"
	var all_help := _help.text
	var show_help := func(has_scope: bool) -> void: _help.text = all_help % ("   •   V / D-pad down: scope" if has_scope else "")
	show_help.call(SurveyMap.scope)
	SurveyMap.scope_changed.connect(show_help)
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


func _show_prompts() -> void:
	if not _scope_prompt.is_empty():
		_prompt.text = _scope_prompt
		return
	var lines: PackedStringArray = []
	var tool_prompt := _chain_prompt if _staff_prompt.is_empty() else _staff_prompt
	var use_prompt := tool_prompt if _interaction.is_empty() else "[E / A]  %s" % _interaction
	for text: String in [use_prompt, _bag_prompt]:
		if not text.is_empty():
			lines.append(text)
	_prompt.text = "\n".join(lines)
