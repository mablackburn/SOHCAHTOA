class_name ToolKit
extends Node
## Which tools the player has with them, and which are at Grandfather's (DESIGN.md, "The backpack").
## Every tool goes on the same tripod, which comes with the first one found; `mounted` is the one on it
## now. Stakes, tripod and chain have their own places on the pack and take up no room, so they aren't here.
##
## SurveyMap.staff and SurveyMap.height_tool say whether a tool has been found. A found tool goes in the pack
## if there's any way to fit it, and otherwise in the chest at Grandfather's. None is ever lost.
## The tool on the tripod keeps its squares in the pack.

signal changed
signal mounted_changed
## A tool has just been found that there was no room for, so it's in the chest.
signal sent_home(tool: StringName)

## Every tool there is. "size": the names of the settings for its columns and rows. Stand-ins do nothing:
## they're switched on in the tuning panel, to feel how tight the pack is with more tools than there are yet.
const TOOLS: Dictionary = {
	&"staff": {"name": "Alidade", "size": ["alidade_columns", "alidade_rows"], "stand_in": false},
	&"clinometer": {"name": "Clinometer", "size": ["clinometer_columns", "clinometer_rows"], "stand_in": false},
	&"groma": {"name": "Groma (stand-in)", "size": ["groma_columns", "groma_rows"], "stand_in": true},
	&"scope": {"name": "Scope (stand-in)", "size": ["scope_columns", "scope_rows"], "stand_in": true},
}
const CHEST_SIZE := Vector2i(5, 4)

var pack: ToolGrid
## The chest at Grandfather's.
var home: ToolGrid
## The tool on the tripod, always one that's in the pack; &"" for none.
var mounted: StringName = &""

## The one the player has in hand while moving things about (PackView): in neither, but not lost.
var held: StringName = &""

var _sizes: Array = []  # as last laid out, to notice when the tuning panel changes them
## Tools that only went home because the panel made things bigger; they come back when it makes them smaller.
var _squeezed_out: Array[StringName] = []
var _just_sent: Array[StringName] = []


func _init() -> void:
	name = "ToolKit"


func _ready() -> void:
	pack = ToolGrid.new(_pack_size(), size_of)
	home = ToolGrid.new(CHEST_SIZE, size_of, true)
	_sizes = _all_sizes()
	SurveyMap.staff_changed.connect(_set_found.bind(&"staff"))
	SurveyMap.height_tool_changed.connect(func(on: bool) -> void: _set_found(on, &"clinometer"))
	SurveyMap.changed.connect(_on_survey_changed)
	_set_found(SurveyMap.staff, &"staff")
	_set_found(SurveyMap.height_tool, &"clinometer")


static func size_of(tool: StringName) -> Vector2i:
	var settings := SurveyMap.settings
	return Vector2i(settings.get(TOOLS[tool]["size"][0]), settings.get(TOOLS[tool]["size"][1]))


static func name_of(tool: StringName) -> String:
	return TOOLS[tool]["name"] if TOOLS.has(tool) else ""


func owns(tool: StringName) -> bool:
	return pack.has(tool) or home.has(tool) or tool == held


## The tripod came with the first tool.
func has_tripod() -> bool:
	return not (pack.places.is_empty() and home.places.is_empty() and held == &"")


## Put a tool that's in the pack on the tripod.
func mount(tool: StringName) -> void:
	if pack.has(tool) and tool != mounted:
		mounted = tool
		mounted_changed.emit()
		changed.emit()


## Call when the player has moved tools about in `pack` or `home`.
func rearranged() -> void:
	_squeezed_out.clear()
	_settle()


## Testing only: have one of the stand-ins, or not.
func set_stand_in(tool: StringName, on: bool) -> void:
	_set_found(on, tool)


func _set_found(on: bool, tool: StringName) -> void:
	if on == owns(tool):
		return
	if on:
		if not pack.add(tool):
			home.add(tool)
			_just_sent.append(tool)
			_tell_sent.call_deferred()  # not if it turns out a saved game is being loaded
	else:
		pack.remove(tool)
		home.remove(tool)
		held = &"" if held == tool else held
	_settle()


func _tell_sent() -> void:
	for tool: StringName in _just_sent:
		if home.has(tool):
			sent_home.emit(tool)
	_just_sent.clear()


## The tripod always has something on it if there's anything in the pack for it.
func _settle() -> void:
	var before := mounted
	if not pack.has(mounted) and mounted != held or mounted == &"":
		mounted = pack.tools()[0] if not pack.places.is_empty() else &""
	if mounted != before:
		mounted_changed.emit()
	changed.emit()


static func _pack_size() -> Vector2i:
	return Vector2i(SurveyMap.settings.pack_columns, SurveyMap.settings.pack_rows)


static func _all_sizes() -> Array:
	var all: Array = [_pack_size()]
	for tool: StringName in TOOLS:
		all.append(size_of(tool))
	return all


func _on_survey_changed() -> void:
	if _all_sizes() != _sizes:
		_lay_out_again()


## The tuning panel has changed the size of the pack or of a tool: keep everything where it is if that still
## works, or find it another place.
func _lay_out_again() -> void:
	_sizes = _all_sizes()
	pack.size = _pack_size()
	for grid: ToolGrid in [pack, home]:
		var before := grid.places
		grid.places = {}
		var loose: Array[StringName] = []
		for tool: StringName in before:
			if not grid.place(tool, before[tool]["at"], before[tool]["turned"]):
				loose.append(tool)
		for tool: StringName in loose:
			if not grid.add(tool):
				home.add(tool)
				_squeezed_out.append(tool)
	for tool: StringName in _squeezed_out.duplicate():
		if home.has(tool) and pack.add(tool):
			home.remove(tool)
			_squeezed_out.erase(tool)
	_settle()


## For SaveGame. Loaded after the survey, which says what has been found.
func save_state() -> Dictionary:
	return {"pack": pack.save_state(), "home": home.save_state(), "mounted": mounted, "held": held}


## A game saved before there was a pack has nothing here: what was found is in the pack already, put there
## when the survey loaded.
func load_state(state: Dictionary) -> void:
	_just_sent.clear()
	if state.is_empty():
		return
	var found := pack.tools()
	found.append_array(home.tools())
	for grid: Dictionary in [state.get("pack", {}), state.get("home", {})]:
		for tool: StringName in grid:
			if TOOLS.has(tool) and TOOLS[tool]["stand_in"] and not tool in found:
				found.append(tool)
	var was_held: StringName = state.get("held", &"")
	if TOOLS.has(was_held) and TOOLS[was_held]["stand_in"] and not was_held in found:
		found.append(was_held)
	held = &""
	pack.places = {}
	home.places = {}
	_restore(pack, state.get("pack", {}), found)
	_restore(home, state.get("home", {}), found)
	for tool: StringName in found:
		if not owns(tool) and not pack.add(tool):
			home.add(tool)
	mounted = state.get("mounted", &"")
	_settle()
	mounted_changed.emit()


func _restore(grid: ToolGrid, saved: Dictionary, found: Array[StringName]) -> void:
	for tool: StringName in saved:
		if tool in found and not owns(tool):
			grid.place(tool, saved[tool]["at"], saved[tool]["turned"])
