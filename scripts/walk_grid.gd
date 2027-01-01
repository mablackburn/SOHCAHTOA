class_name WalkGrid
extends RefCounted
## Finds the way on foot across a round piece of fairly flat ground, going round whatever is in
## the way (physics layer 1). Made once: build() looks at what's standing there, and nothing that's
## built later is noticed. All points are (x, z).

const CELL: float = 1.0
## The space a walker needs: this far to each side, between these heights above the ground.
const BODY_RADIUS: float = 0.4
const BODY_FROM: float = 0.4
const BODY_TO: float = 1.6
## How far to look for a free spot when asked for one that isn't.
const NEAREST_FREE: int = 5

var _grid := AStarGrid2D.new()


## `height_at`: func(x, z) -> float, the ground. `keep_off`: spots to go round besides what's solid.
func build(space: PhysicsDirectSpaceState3D, centre: Vector2, radius: float, height_at: Callable, keep_off: Array[Vector2] = []) -> void:
	var half := ceili(radius / CELL)
	_grid.region = Rect2i(-half, -half, half * 2 + 1, half * 2 + 1)
	_grid.cell_size = Vector2(CELL, CELL)
	_grid.offset = centre
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	var body := CylinderShape3D.new()
	body.radius = BODY_RADIUS
	body.height = BODY_TO - BODY_FROM
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.collision_mask = 1
	for x: int in range(-half, half + 1):
		for z: int in range(-half, half + 1):
			var cell := Vector2i(x, z)
			var at := _grid.get_point_position(cell)
			var taken := at.distance_to(centre) > radius
			if not taken:
				var middle: float = height_at.call(at.x, at.y) + (BODY_FROM + BODY_TO) * 0.5
				query.transform = Transform3D(Basis(), Vector3(at.x, middle, at.y))
				taken = not space.intersect_shape(query, 1).is_empty()
			_grid.set_point_solid(cell, taken)
	for spot: Vector2 in keep_off:
		if _grid.is_in_boundsv(_cell(spot)):
			_grid.set_point_solid(_cell(spot), true)


## The corners to walk through, ending at `to` or as near to it as can be walked. Empty if there's
## nowhere to stand near either end.
func route(from: Vector2, to: Vector2) -> PackedVector2Array:
	var start := _free_cell(from)
	var end := _free_cell(to)
	var corners := PackedVector2Array()
	if start == NONE or end == NONE:
		return corners
	var cells := _grid.get_point_path(start, end, true)
	if cells.is_empty():
		return corners
	if cells[-1] == _grid.get_point_position(end) and end == _cell(to):
		cells[-1] = to
	# Cut out every step that can be skipped by walking straight.
	var here := from
	var i := 0
	while i < cells.size():
		var furthest := i
		for k: int in range(cells.size() - 1, i, -1):
			if is_clear(here, cells[k]):
				furthest = k
				break
		here = cells[furthest]
		corners.append(here)
		i = furthest + 1
	return corners


## Whether someone could walk straight from one point to the other.
func is_clear(from: Vector2, to: Vector2) -> bool:
	var steps := maxi(ceili(from.distance_to(to) / (CELL * 0.25)), 1)
	for k: int in steps + 1:
		var cell := _cell(from.lerp(to, float(k) / steps))
		if not _grid.is_in_boundsv(cell) or _grid.is_point_solid(cell):
			return false
	return true


const NONE := Vector2i(-99999, -99999)


func _cell(at: Vector2) -> Vector2i:
	return Vector2i(((at - _grid.offset) / CELL).round())


func _free_cell(at: Vector2) -> Vector2i:
	var middle := _cell(at)
	var best := NONE
	var best_distance := INF
	for x: int in range(-NEAREST_FREE, NEAREST_FREE + 1):
		for z: int in range(-NEAREST_FREE, NEAREST_FREE + 1):
			var cell := middle + Vector2i(x, z)
			if not _grid.is_in_boundsv(cell) or _grid.is_point_solid(cell):
				continue
			var distance := _grid.get_point_position(cell).distance_to(at)
			if distance < best_distance:
				best = cell
				best_distance = distance
	return best
