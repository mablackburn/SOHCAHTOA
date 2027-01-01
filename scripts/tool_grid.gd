class_name ToolGrid
extends RefCounted
## Storage made of squares, each tool taking up a block of them: the player's pack, the chest at
## Grandfather's, and later the buggy and the airship. Only the rules, with nothing drawn, so it can be
## tested by itself. (0, 0) is the top left square.

## Columns and rows.
var size := Vector2i(3, 3)
## How many squares a tool takes up, lying the way it's drawn: func(tool: StringName) -> Vector2i.
var size_of: Callable
## Whether it gets more rows when something doesn't fit, so that it always has room.
var grows: bool = false
## tool -> {"at": Vector2i (its top left square), "turned": bool (on its side)}
var places: Dictionary = {}


func _init(columns_rows: Vector2i, tool_size: Callable, can_grow: bool = false) -> void:
	size = columns_rows
	size_of = tool_size
	grows = can_grow


func has(tool: StringName) -> bool:
	return places.has(tool)


func tools() -> Array[StringName]:
	var list: Array[StringName] = []
	list.assign(places.keys())
	return list


## The squares a tool takes up, turned or not.
func block(tool: StringName, turned: bool) -> Vector2i:
	var squares: Vector2i = size_of.call(tool)
	return Vector2i(squares.y, squares.x) if turned else squares


## The squares a tool that's in here covers.
func area(tool: StringName) -> Rect2i:
	return Rect2i(places[tool]["at"], block(tool, places[tool]["turned"]))


## The tool on a square, or &"" for none.
func tool_at(square: Vector2i) -> StringName:
	for tool: StringName in places:
		if area(tool).has_point(square):
			return tool
	return &""


## The tools that would be in the way of putting one here.
func in_the_way(tool: StringName, at: Vector2i, turned: bool) -> Array[StringName]:
	var wanted := Rect2i(at, block(tool, turned))
	var list: Array[StringName] = []
	for other: StringName in places:
		if other != tool and area(other).intersects(wanted):
			list.append(other)
	return list


func is_inside(tool: StringName, at: Vector2i, turned: bool) -> bool:
	return Rect2i(Vector2i.ZERO, size).encloses(Rect2i(at, block(tool, turned)))


func can_place(tool: StringName, at: Vector2i, turned: bool) -> bool:
	return is_inside(tool, at, turned) and in_the_way(tool, at, turned).is_empty()


## Put a tool on these squares. False, and nothing changes, if it can't go there.
func place(tool: StringName, at: Vector2i, turned: bool) -> bool:
	if not can_place(tool, at, turned):
		return false
	places[tool] = {"at": at, "turned": turned}
	return true


func remove(tool: StringName) -> void:
	places.erase(tool)


## Put a tool wherever there's room: first without touching the others, then by shifting them round.
## False, and nothing changes, if it can't be done at all.
func add(tool: StringName) -> bool:
	if has(tool) or _add_as_it_is(tool) or _add_by_shifting(tool):
		return true
	if not grows:
		return false
	size = size.max(Vector2i(block(tool, false).x, size.y + block(tool, false).y))
	return _add_as_it_is(tool)


func _add_as_it_is(tool: StringName) -> bool:
	for turned: bool in [false, true]:
		for y: int in size.y:
			for x: int in size.x:
				if place(tool, Vector2i(x, y), turned):
					return true
	return false


func _add_by_shifting(tool: StringName) -> bool:
	var squares := 0
	var all := tools()
	all.append(tool)
	for each: StringName in all:
		squares += block(each, false).x * block(each, false).y
	if grows or squares > size.x * size.y:
		return false  # not worth trying
	# The biggest first, as they have the fewest places to go.
	all.sort_custom(func(a: StringName, b: StringName) -> bool:
		return block(a, false).x * block(a, false).y > block(b, false).x * block(b, false).y)
	var before := places
	places = {}
	if _fit_all(all, 0):
		return true
	places = before
	return false


## Try every place for each in turn, going back a step whenever the rest won't fit.
func _fit_all(all: Array[StringName], next: int) -> bool:
	if next >= all.size():
		return true
	for turned: bool in [false, true]:
		for y: int in size.y:
			for x: int in size.x:
				if place(all[next], Vector2i(x, y), turned):
					if _fit_all(all, next + 1):
						return true
					remove(all[next])
	return false


## For SaveGame.
func save_state() -> Dictionary:
	return places.duplicate(true)
