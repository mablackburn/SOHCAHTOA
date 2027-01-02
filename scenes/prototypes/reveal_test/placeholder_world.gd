class_name PlaceholderWorld
extends Node3D
## Stand-in island for prototyping, about 470 m across, with the sea all round it: hills, a town square, a farm, a hamlet
## across a river, a watchtower, forests, hedgerows and stone walls that get in the way.
## Built from simple shapes in code so it can be thrown away once real levels exist.
## Everything solid has collision on physics layer 1, which blocks walking and survey
## lines of sight.

## Where the trees were first set out; nothing else built stands further out than this.
const SIZE: float = 400.0
const HALF: float = SIZE * 0.5
## The terrain goes on past the coast, under the water: this far each way.
const EXTENT: float = 270.0
const CELL: float = 2.0
const CELLS: int = 270
## The coast: a square with round corners, this far from the middle, that wanders in and out.
const COAST: float = 235.0
const COAST_CORNER: float = 110.0
const COAST_WANDERS: float = 18.0
## How far inland the land takes to rise to its own height, and the beach before that.
const COAST_RISE: float = 27.0
const BEACH: float = 7.0
const BEACH_HEIGHT: float = 0.6
const SEA_BED: float = 6.0  # how deep it gets
const TOWN_CENTER := Vector2(0.0, 0.0)
## The town's founding triangle: the corners of the triangular town square, each marked
## by a stone pillar. A 3-4-5 right triangle (24, 32 and 40 m), right angle at the first
## corner. The town's culture grows from it; every survey on the island starts from it.
const FOUNDING_CORNERS: Array[Vector2] = [Vector2(-12, -8), Vector2(20, -8), Vector2(-12, 16)]
const FARM_CENTER := Vector2(110.0, 115.0)
const HAMLET_CENTER := Vector2(-140.0, 70.0)
const TOWER_SPOT := Vector2(-60.0, -95.0)
## Plains: (center x, center z, radius, ramp). Gently rolling inside the radius, rising
## into hills over the ramp distance. The town's plain is wide so the measuring chain
## (which can't cross steep ground) has room to work.
const PLAINS: Array[Vector4] = [Vector4(0, 0, 60, 40), Vector4(110, 115, 24, 30), Vector4(-140, 70, 18, 30), Vector4(-98.64, 41, 36, 30)]
## How much the plains rise and fall. Low enough that the chain works all over them, so the
## hills are a clear limit rather than odd patches of the plain failing.
const PLAIN_RELIEF: float = 1.5
## Cores: (center x, center z, radius). Perfectly flat inside, for buildings, and for the land each
## side of the bridge.
const CORES: Array[Vector3] = [Vector3(0, 0, 26), Vector3(110, 115, 24), Vector3(-140, 70, 18), Vector3(-98.64, 41, 36)]
const RIVER: Array[Vector2] = [Vector2(-214, -195.2), Vector2(-200, -170), Vector2(-150, -80), Vector2(-95, -10), Vector2(-100, 60), Vector2(-80, 130), Vector2(-40, 200), Vector2(-18, 238.5)]
## From the middle of the river to the water's edge: wider across than the chain is long.
const RIVER_HALF_WIDTH: float = 12.5
## How far back from the water the banks take to rise to the land around.
const RIVER_BANK: float = 20.0
const RIVER_BED: float = -2.5
const WATER_LEVEL: float = -1.0
## Water stops people walking (there's no boat yet), but not a chain or a line of sight, so it
## has its own physics layer: the third, value 4.
const WATER_LAYER: int = 4
## The bridge to the hamlet: straight across the river, meeting the west road on each bank, level
## with the banks.
const BRIDGE_MIDDLE := Vector2(-98.64, 41.0)
const BRIDGE_ALONG := Vector2(-0.99746, -0.07125)
## From the middle of the bridge to where it meets the road.
const BRIDGE_HALF_LENGTH: float = 14.5
const FARM_PATH: Array[Vector2] = [Vector2(7, 8), Vector2(20, 25), Vector2(36, 42), Vector2(55, 55), Vector2(75, 76), Vector2(92, 96), Vector2(104, 108)]
## The roads run through flat valleys, so the chain alone can map them: no hills this far either
## side, rising to their full height over the ramp.
const VALLEY_HALF_WIDTH: float = 14.0
const VALLEY_RAMP: float = 30.0
## Where the farmer waits in the square, and how far short of the path's end (which runs up
## to the farmhouse wall) they stop.
const FARMER_WAITS_AT := Vector2(4, 3)
const FARMER_STOPS_SHORT: float = 8.0
## Grandfather sits out in front of the town hall. His old hut, with the clinometer on a
## table outside, is over the river, by the road to the hamlet. It's flat all the way: the river is
## what makes it hard to map a way there.
const GRANDFATHER_AT := Vector2(8, -6)
## The chest with the tools that don't fit in the pack, a few steps from him. It moves into his house once
## he has one.
const CHEST_AT := Vector2(12.5, -6.6)
## The valley the town is in, as far as the hills: how far he can walk.
const TOWN_VALLEY_RADIUS: float = 60.0
const HUT_SPOT := Vector2(-134, 49)
const CLINOMETER_AT := Vector2(-129, 49.5)
const GRANDFATHER_SCENE: PackedScene = preload("res://scenes/people/grandfather.tscn")
const CLINOMETER_SCENE: PackedScene = preload("res://scenes/tools/clinometer.tscn")
## Everyone else: where they stand, their colour and what they say (Townsperson.setup). Where a
## line sends the player somewhere, the direction is bold.
const FOLK: Array[Dictionary] = [
	{"at": Vector2(-5, 2), "colour": Color(0.85, 0.45, 0.1), "name": "The baker",
		"white": ["Good luck out there!"], "mapped": ["You're the one with the chain! Good luck with that map.", "Bread's in the oven. I can still find the oven, thank goodness."],
		"answers": [["What happened to the island?", "It faded, like a letter left in the sun. Only the square stayed, and that's because it's written in stone."], ["Any advice?", "Don't go far into the white without something to come home to. And eat first."]]},
	{"at": Vector2(2, -6), "colour": Color(0.55, 0.25, 0.7), "name": "The clockmaker",
		"white": ["Good luck, surveyor."], "mapped": ["Measure twice, that's what I say. Good luck, surveyor!", "The town hall kept the great map. Now it keeps a great blank sheet."],
		"answers": [["Who made the great map?", "Why, Grandfather did! Stones, chains and forty summers. Ask about it, but bring a chair."], ["Any advice?", "Three sides make a shape that can't wobble. Four can. I learned that from a stool."]]},
	{"at": FARM_CENTER + Vector2(-3, 4), "colour": Color(0.1, 0.6, 0.55), "name": "The farmhand",
		"white": ["Is somebody there? You walked here, through that? The farmer's stuck in town, [b]northwest[/b] of here. Good luck to you!"], "mapped": ["I can see the barn! I'd forgotten it was red. Good luck with the rest!"],
		"answers": [["Are you all right out here?", "There's plenty to eat. It's the not seeing that gets to you."]]},
	{"at": FARM_CENTER + Vector2(2, 8), "colour": Color(0.8, 0.2, 0.45), "name": "The shepherd",
		"white": ["White sheep, white hills. You can imagine my week. Good luck, friend."], "mapped": ["There's grass again, and something standing on it. Good luck up in the hills!"],
		"answers": [["What are the hills like?", "Steeper than they look. A rope laid over one never matches the map, my mother used to say."]]},
	{"at": HAMLET_CENTER + Vector2(2, 0), "colour": Color(0.3, 0.3, 0.8), "name": "The ferryman",
		"white": ["No boat, no river that I can see, and here you are. Good luck to you!"], "mapped": ["There's my river! Now all I want is a boat. Good luck, surveyor."],
		"answers": [["Where's your boat?", "Gone with everything else. It'll be somewhere, when there's a somewhere again."]]},
	{"at": HAMLET_CENTER + Vector2(-3, 2), "colour": Color(0.75, 0.6, 0.1), "name": "The weaver",
		"white": ["Did you come over the bridge? You're braver than any of us. Good luck!"], "mapped": ["Look at the colours! I'd nearly forgotten green. Good luck with the rest."],
		"answers": [["Is there an old hut near here?", "Grandfather's? Follow the road from the bridge and you'll come to it before you come to us."]]},
]
## Hamlet folk at the far end of the bridge, who won't cross what they can't see. Seen from this bank,
## they're the only sign that there's anything over there. BANK_FOLK_AT: how far along the bridge's
## line from its middle, and how far to its side (upstream is negative).
const BANK_FOLK: Array[Dictionary] = [
	{"name": "The fisher", "colour": Color(0.15, 0.5, 0.75),
		"white": ["You walked over! Through all that! Nobody's done that since the white came. Good luck, surveyor!"], "mapped": ["I can see the bridge! And the other side! Good luck, surveyor."],
		"answers": [["Why don't you cross?", "Over a bridge I can't see? Not me. Put it on your map and I'll dance across."], ["Can I put a stake here?", "Put it anywhere you like! It'll be the only thing standing on this side."]]},
	{"name": "The miller", "colour": Color(0.7, 0.3, 0.55),
		"white": ["Hello! Mind the water, it's there even when it isn't. Good luck!"], "mapped": ["Now that's a river. Good luck with your map!"],
		"answers": [["What's out this way?", "Grandfather's old hut, and then us, if you keep to the road. I think. It's been a while since I saw a road."]]},
]
const BANK_FOLK_AT: Array[Vector2] = [Vector2(16.5, 1.2), Vector2(17.5, -18.8)]
const FARMER_SCENE: PackedScene = preload("res://scenes/people/farmer.tscn")
const BRIDGE_SCENE: PackedScene = preload("res://scenes/world/bridge.tscn")
## The west road, as far as the river, and on from the far bank to the hamlet.
const HAMLET_PATH: Array[Vector2] = [Vector2(-9, 6), Vector2(-30, 15), Vector2(-55, 26), Vector2(-72, 38), BRIDGE_MIDDLE - BRIDGE_ALONG * BRIDGE_HALF_LENGTH]
const HAMLET_PATH_FAR: Array[Vector2] = [BRIDGE_MIDDLE + BRIDGE_ALONG * BRIDGE_HALF_LENGTH, Vector2(-121, 45), Vector2(-132, 64)]
## Where hamlet folk once held up poles to sight from this bank. Taken away, so that the player has to
## cross and drive a stake; kept because saved games refer to landmarks by their order. A game that
## had already measured one keeps it, drawn as a stake.
const POLES: Array[Vector2] = [Vector2(16.0, 1.0), Vector2(17.0, -19.0)]
## Grandfather's survey stones, from when he made the great map: a pair at each place worth
## starting from again, far enough apart to measure on from and within one chain of each other.
## Once measured in they're known for good. The river pair is wide enough for two sight lines to
## the same stake to cross properly. Saved games go by their order: add new ones at the end.
const STONES: Array[Vector2] = [
	Vector2(-40.7, 25.4), Vector2(-44.9, 15.2),  # west road
	Vector2(-81.7, 49.7), Vector2(-80.6, 34.8),  # this side of the river
	Vector2(-117.0, 45.7), Vector2(-116.2, 33.7),  # across the river
	Vector2(31.1, 45.0), Vector2(38.4, 36.8),  # farm road, at the foot of the hills
	Vector2(67.0, 75.2), Vector2(75.2, 68.0),  # farm road, further on
	Vector2(90.1, 102.0), Vector2(98.1, 94.5),  # the farm
]
## Lamps where people live: where each stands (x, z), and which way its arm reaches. The ones along the
## roads are set out by _build_lamps(), and one stone of each pair has one over it.
const LAMPS: Array[Vector4] = [
	Vector4(-9.5, -5.5, 1, 1), Vector4(-10, 9, 1, -0.5), Vector4(14.5, -5.2, -1, 0.3),  # the square
	Vector4(109, 105, 0, 1), Vector4(117, 119, -1, -0.3),  # the farm
	Vector4(-131, 45, 0.3, 1),  # the hut
	Vector4(-138, 70, -1, 0),  # the hamlet
]
const LAMPS_APART: float = 24.0
## Just off the road's edge, so that mapping the road takes them in.
const LAMP_FROM_ROAD: float = 1.9
## Forest clusters: (center x, center z, radius).
const FORESTS: Array[Vector3] = [Vector3(60, -60, 45), Vector3(-30, 125, 38), Vector3(150, -10, 45), Vector3(-150, -60, 40), Vector3(20, -150, 40), Vector3(150, 170, 30)]
## Hedgerows: pairs of end points. The first two leave a gateway where the farm path goes through.
const HEDGES: Array[Vector4] = [Vector4(30, 70, 60, 64.5), Vector4(68, 63.1, 85, 60), Vector4(40, 95, 48, 160), Vector4(140, 60, 170, 135), Vector4(-60, 50, -45, 100), Vector4(-40, -30, 30, -45), Vector4(60, 20, 120, 40)]

const GRASS := Color(0.45, 0.68, 0.32)
const ROCK := Color(0.58, 0.53, 0.47)
const STONE := Color(0.8, 0.76, 0.68)
const PLASTER := Color(0.94, 0.86, 0.7)
const ROOF := Color(0.74, 0.34, 0.22)
const WOOD := Color(0.52, 0.34, 0.18)
const LEAVES := Color(0.24, 0.52, 0.26)
const PINE := Color(0.16, 0.42, 0.3)
const HEDGE := Color(0.2, 0.45, 0.2)
const PATH := Color(0.78, 0.65, 0.44)
const WHEAT := Color(0.92, 0.78, 0.34)
const CROPS := Color(0.5, 0.72, 0.2)
const BARN := Color(0.68, 0.2, 0.16)
const WATER := Color(0.32, 0.58, 0.78)
const SAND := Color(0.93, 0.84, 0.62)

var _noise := FastNoiseLite.new()
var _coast_noise := FastNoiseLite.new()
var _coast := PackedVector2Array()  # the water's edge, all the way round
var _sea: ShaderMaterial
var _rng := RandomNumberGenerator.new()
var _path_points := PackedVector2Array()  # every path, for keeping trees off them
## Everyone who can be talked to.
var folk: Array[Talker] = []
var grandfather: Grandfather
var clinometer: Clinometer
var chest := ToolChest.new()
var lamps: Array[Lamp] = []
var farmer: Farmer
var bridge: Bridge

var _farm_path := PackedVector2Array()
var _hamlet_path := PackedVector2Array()
var _far_path := PackedVector2Array()
var _convex_shapes: Dictionary = {}  # Mesh -> Shape3D, shared between copies


func _ready() -> void:
	_noise.seed = 7
	_noise.frequency = 0.008
	_noise.fractal_octaves = 4
	_rng.seed = 42
	_coast_noise.seed = 11
	_coast_noise.frequency = 0.012
	_coast_noise.fractal_octaves = 2
	_find_coast()
	# Tell the survey what's really here, for the Explore mode map and completion.
	SurveyMap.clear_features()
	SurveyMap.island_bounds = Rect2(-EXTENT, -EXTENT, EXTENT * 2.0, EXTENT * 2.0)
	SurveyMap.ground_colour_at = ground_colour_at
	SurveyMap.ground_height_at = height_at
	_build_terrain()
	_build_sea()
	_build_river()
	_build_paths()
	_build_town()
	_build_farm()
	_build_hamlet()
	_build_hut()
	_build_tower()
	_build_hedges()
	_build_trees()
	_build_lamps()
	_build_villagers()
	_add_farmer()
	_add_chest()
	_add_grandfather()


## Ground height at a point: hills, gentle plains around settlements, flat settlement
## cores, all carved by the river, going down to a beach and into the sea at the coast.
func height_at(x: float, z: float) -> float:
	var n := _noise.get_noise_2d(x, z) * 0.5 + 0.5
	var hill_height := n * 28.0
	var plain_height := n * PLAIN_RELIEF
	var hills := 1.0
	for plain: Vector4 in PLAINS:
		var d := Vector2(x - plain.x, z - plain.y).length()
		hills = minf(hills, smoothstep(plain.z, plain.z + plain.w, d))
	for road: Array[Vector2] in [FARM_PATH, HAMLET_PATH, HAMLET_PATH_FAR]:
		var from_road := _distance_to_polyline(Vector2(x, z), road)
		hills *= smoothstep(VALLEY_HALF_WIDTH, VALLEY_HALF_WIDTH + VALLEY_RAMP, from_road)
	var rolling := 1.0
	for core: Vector3 in CORES:
		var d := Vector2(x - core.x, z - core.y).length()
		rolling = minf(rolling, smoothstep(core.z, core.z + 26.0, d))
	var h := lerpf(plain_height * rolling, hill_height, hills)
	var inland := from_coast(Vector2(x, z))
	var sea_bed := WATER_LEVEL - minf(maxf(-inland, 0.0) * 0.3, SEA_BED)
	if inland < COAST_RISE:
		var beach := WATER_LEVEL + BEACH_HEIGHT * clampf(inland / BEACH, 0.0, 1.0)
		h = lerpf(beach, h, smoothstep(BEACH * 0.5, COAST_RISE, inland)) if inland > 0.0 else sea_bed
	# The bed rises to the water's edge at RIVER_HALF_WIDTH, then a lip as high as the bridge,
	# then the bank.
	var from_edge := _distance_to_polyline(Vector2(x, z), RIVER) - RIVER_HALF_WIDTH
	if from_edge < 0.0:
		var out := 1.0 + from_edge / RIVER_HALF_WIDTH
		return minf(lerpf(RIVER_BED, WATER_LEVEL, out * out), sea_bed)
	if inland <= 0.0:
		return sea_bed
	var lip := WATER_LEVEL + Bridge.DECK_HEIGHT * minf(from_edge / 2.0, 1.0)
	return lerpf(lip, h, smoothstep(0.0, RIVER_BANK, from_edge))


## How far a place is from the water's edge: inland, or below 0 out at sea.
func from_coast(p: Vector2) -> float:
	var out := p.abs() - Vector2.ONE * (COAST - COAST_CORNER)
	var past := out.max(Vector2.ZERO).length() + minf(maxf(out.x, out.y), 0.0) - COAST_CORNER
	return _coast_noise.get_noise_2d(p.x, p.y) * COAST_WANDERS - past


## The height of what people stand on here: the bridge's deck, or the ground.
func footing_at(x: float, z: float) -> float:
	var from_middle := Vector2(x, z) - BRIDGE_MIDDLE
	var on_deck := absf(from_middle.dot(BRIDGE_ALONG)) <= BRIDGE_HALF_LENGTH and absf(from_middle.cross(BRIDGE_ALONG)) <= Bridge.WIDTH * 0.5
	return maxf(height_at(x, z), WATER_LEVEL + Bridge.DECK_HEIGHT) if on_deck else height_at(x, z)


## The ground's colour here, matching the terrain mesh (normals from the 2 m grid) and
## its shader: rock on steep slopes, grass elsewhere.
func ground_colour_at(x: float, z: float) -> Color:
	var step := CELL
	var normal := Vector3(height_at(x - step, z) - height_at(x + step, z), 2.0 * step,
			height_at(x, z - step) - height_at(x, z + step)).normalized()
	return SurveyMath.ground_colour(normal.y, GRASS, ROCK).lerp(SAND, _sand_at(Vector2(x, z)))


func _sand_at(p: Vector2) -> float:
	return 1.0 - smoothstep(BEACH * 0.8, BEACH * 1.6, from_coast(p))


func ground_point(x: float, z: float) -> Vector3:
	return Vector3(x, height_at(x, z), z)


## Where a ray from the camera first hits the ground, or null if it misses the island.
func raycast_ground(origin: Vector3, direction: Vector3) -> Variant:
	var step := 1.0
	var t := 0.0
	while t < 1500.0:
		t += step
		var p := origin + direction * t
		if p.y <= height_at(p.x, p.z):
			var a := t - step
			var b := t
			for i: int in 16:
				var m := (a + b) * 0.5
				var q := origin + direction * m
				if q.y <= height_at(q.x, q.z):
					b = m
				else:
					a = m
			var hit := origin + direction * b
			if from_coast(Vector2(hit.x, hit.z)) < 0.0:
				return null
			return ground_point(hit.x, hit.z)
	return null


func _distance_to_polyline(p: Vector2, points: Array[Vector2]) -> float:
	var best := INF
	for i: int in points.size() - 1:
		var closest := Geometry2D.get_closest_point_to_segment(p, points[i], points[i + 1])
		best = minf(best, p.distance_to(closest))
	return best


func _distance_to_paths(p: Vector2) -> float:
	var best := INF
	for q: Vector2 in _path_points:
		best = minf(best, p.distance_squared_to(q))
	return sqrt(best)


# --- Terrain -----------------------------------------------------------------

func _build_terrain() -> void:
	var row := CELLS + 1
	var step := CELL
	var heights := PackedFloat32Array()
	heights.resize(row * row)
	for zi: int in row:
		for xi: int in row:
			heights[zi * row + xi] = height_at(-EXTENT + xi * step, -EXTENT + zi * step)

	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()  # red: how sandy
	var indices := PackedInt32Array()
	for zi: int in row:
		for xi: int in row:
			verts.append(Vector3(-EXTENT + xi * step, heights[zi * row + xi], -EXTENT + zi * step))
			colours.append(Color(_sand_at(Vector2(-EXTENT + xi * step, -EXTENT + zi * step)), 0, 0))
			var left := heights[zi * row + maxi(xi - 1, 0)]
			var right := heights[zi * row + mini(xi + 1, CELLS)]
			var back := heights[maxi(zi - 1, 0) * row + xi]
			var front := heights[mini(zi + 1, CELLS) * row + xi]
			normals.append(Vector3(left - right, 2.0 * step, back - front).normalized())
	for zi: int in CELLS:
		for xi: int in CELLS:
			var i := zi * row + xi
			# Godot treats clockwise triangles (seen from above) as front faces.
			indices.append_array([i, i + 1, i + row, i + 1, i + row + 1, i + row])
	var terrain := MeshInstance3D.new()
	terrain.name = "Terrain"
	terrain.mesh = _array_mesh(verts, normals, indices, colours)
	terrain.material_override = RevealMaterials.terrain(GRASS, ROCK, SAND)
	add_child(terrain)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = terrain.mesh.create_trimesh_shape()
	body.add_child(shape)
	terrain.add_child(body)


func _array_mesh(verts: PackedVector3Array, normals: PackedVector3Array, indices: PackedInt32Array, colours := PackedColorArray()) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	if not colours.is_empty():
		arrays[Mesh.ARRAY_COLOR] = colours
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


# --- Ribbons: paths and the river --------------------------------------------

## A flat strip following a smooth curve through `control` points.
## Returns the evenly spaced centre points. y_of(point) gives the strip's height.
func _build_ribbon(node_name: String, control: Array[Vector2], half_width: float, material: Material, y_of: Callable) -> PackedVector2Array:
	var curve := Curve2D.new()
	for i: int in control.size():
		var prev: Vector2 = control[maxi(i - 1, 0)]
		var next: Vector2 = control[mini(i + 1, control.size() - 1)]
		var handle: Vector2 = (next - prev) * 0.2
		curve.add_point(control[i], -handle, handle)
	var points := curve.tessellate_even_length(5, 2.0)

	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for i: int in points.size():
		var a := points[maxi(i - 1, 0)]
		var b := points[mini(i + 1, points.size() - 1)]
		var tangent := (b - a).normalized()
		var side := Vector2(-tangent.y, tangent.x) * half_width
		for s: Vector2 in [points[i] + side, points[i] - side]:
			verts.append(Vector3(s.x, y_of.call(s), s.y))
			normals.append(Vector3.UP)
	for i: int in points.size() - 1:
		var l0 := i * 2
		_add_up_triangle(verts, indices, l0, l0 + 1, l0 + 2)
		_add_up_triangle(verts, indices, l0 + 1, l0 + 3, l0 + 2)
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = _array_mesh(verts, normals, indices)
	mi.material_override = material
	add_child(mi)
	return points


## Adds a triangle, flipping its winding if needed so it faces up.
func _add_up_triangle(verts: PackedVector3Array, indices: PackedInt32Array, a: int, b: int, c: int) -> void:
	if (verts[c] - verts[a]).cross(verts[b] - verts[a]).y > 0.0:
		indices.append_array([a, b, c])
	else:
		indices.append_array([a, c, b])


# --- The sea -----------------------------------------------------------------

## The water's edge, every 3 m or so round the island.
func _find_coast() -> void:
	var steps := 480
	for i: int in steps:
		var way := Vector2.from_angle(TAU * i / steps)
		var inside := 100.0
		var outside := EXTENT * 1.4
		for k: int in 20:
			var middle := (inside + outside) * 0.5
			if from_coast(way * middle) > 0.0:
				inside = middle
			else:
				outside = middle
		_coast.append(way * inside)


## Flat water out to the horizon, and nobody can walk into it.
func _build_sea() -> void:
	SurveyMap.add_feature("sea", _coast)
	var area := 0.0
	for i: int in _coast.size():
		area += _coast[i].cross(_coast[(i + 1) % _coast.size()]) * 0.5
	SurveyMap.island_area = absf(area)
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 3600.0
	var water := MeshInstance3D.new()
	water.name = "Sea"
	water.mesh = plane
	water.position.y = WATER_LEVEL - 0.03  # just under the river, where they meet
	_sea = RevealMaterials.sea(WATER)
	water.material_override = _sea
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	SurveyMap.changed.connect(_show_sea)
	_show_sea()

	var walls := StaticBody3D.new()
	walls.name = "SeaEdge"
	walls.collision_layer = WATER_LAYER
	walls.collision_mask = 0
	add_child(walls)
	for i: int in _coast.size():
		var a := _coast[i]
		var b := _coast[(i + 1) % _coast.size()]
		var out := (b - a).orthogonal().normalized()
		if out.dot(a) < 0.0:
			out = -out
		# 8 m thick, from just past the edge outward.
		_add_water_wall(walls, a + out * 4.2, b + out * 4.2 + (b - a) * 0.3, 4.0)


## The sea can't be surveyed, so it comes back with the land beside it, further out the more of the map
## there is. With all of it, the whole sea is there.
func _show_sea() -> void:
	_sea.set_shader_parameter(&"shows_past", SurveyMap.settings.sea_shows / maxf(1.0 - SurveyMap.sky_completion(), 0.02))


func _build_river() -> void:
	# Wider than the water, so the banks cut its edges.
	var points := _build_ribbon("River", RIVER, RIVER_HALF_WIDTH + 4.0, RevealMaterials.surface(WATER, false),
			func(_p: Vector2) -> float: return WATER_LEVEL)
	SurveyMap.add_feature("river", points, RIVER_HALF_WIDTH)

	# Nobody can walk into the water: a wall just inside its edge, with a way through where the
	# bridge goes.
	var walls := StaticBody3D.new()
	walls.name = "WaterEdge"
	walls.collision_layer = WATER_LAYER
	walls.collision_mask = 0
	add_child(walls)
	var reach := RIVER_HALF_WIDTH - 0.3
	for i: int in RIVER.size():
		if i < RIVER.size() - 1:
			var a := RIVER[i]
			var along := (RIVER[i + 1] - a).normalized()
			var length := a.distance_to(RIVER[i + 1])
			var at_bridge := (BRIDGE_MIDDLE - a).dot(along)
			if Geometry2D.get_closest_point_to_segment(BRIDGE_MIDDLE, a, RIVER[i + 1]).distance_to(BRIDGE_MIDDLE) < 1.0:
				_add_water_wall(walls, a, a + along * (at_bridge - Bridge.WIDTH * 0.5), reach)
				_add_water_wall(walls, a + along * (at_bridge + Bridge.WIDTH * 0.5), a + along * length, reach)
			else:
				_add_water_wall(walls, a, RIVER[i + 1], reach)
		var bend := CylinderShape3D.new()
		bend.radius = reach
		bend.height = 12.0
		_add_collider(walls, bend, Transform3D(Basis(), Vector3(RIVER[i].x, WATER_LEVEL, RIVER[i].y)))


func _add_water_wall(body: StaticBody3D, a: Vector2, b: Vector2, reach: float) -> void:
	var box := BoxShape3D.new()
	box.size = Vector3(reach * 2.0, 12.0, a.distance_to(b))
	var middle := (a + b) * 0.5
	_add_collider(body, box, Transform3D(Basis(Vector3.UP, atan2(b.x - a.x, b.y - a.y)), Vector3(middle.x, WATER_LEVEL, middle.y)))


## The bridge's place on the ground, `along` its line from the middle and `aside` to its left.
func bridge_point(along: float, aside: float = 0.0) -> Vector3:
	var spot := BRIDGE_MIDDLE + BRIDGE_ALONG * along + Vector2(-BRIDGE_ALONG.y, BRIDGE_ALONG.x) * aside
	return ground_point(spot.x, spot.y)


## The height of a path's surface. Paths never dip below the bridge's deck.
## What someone walking anywhere stands on: the town square and the roads lie a little above the grass.
func walking_height(x: float, z: float) -> float:
	var p := Vector2(x, z)
	if Geometry2D.is_point_in_polygon(p, PackedVector2Array(FOUNDING_CORNERS)):
		return height_at(x, z) + 0.1
	return path_height(p) if _distance_to_paths(p) < 1.6 else footing_at(x, z)


func path_height(p: Vector2) -> float:
	return maxf(height_at(p.x, p.y) + 0.15, WATER_LEVEL + Bridge.DECK_HEIGHT)


func _build_paths() -> void:
	var farm_points := _build_ribbon("PathToFarm", FARM_PATH, 1.5, RevealMaterials.path(PATH), path_height)
	_farm_path = farm_points
	_path_points.append_array(farm_points)
	SurveyMap.add_feature("path", farm_points, 1.5)
	var hamlet_points := _build_ribbon("PathToHamlet", HAMLET_PATH, 1.5, RevealMaterials.path(PATH), path_height)
	_hamlet_path = hamlet_points
	_path_points.append_array(hamlet_points)
	SurveyMap.add_feature("path", hamlet_points, 1.5)
	var far_points := _build_ribbon("PathToHamletFar", HAMLET_PATH_FAR, 1.5, RevealMaterials.path(PATH), path_height)
	_far_path = far_points
	_path_points.append_array(far_points)
	SurveyMap.add_feature("path", far_points, 1.5)
	bridge = BRIDGE_SCENE.instantiate()
	add_child(bridge)
	bridge.setup(self)
	_add_bank_folk()


## The people on the far bank, and the landmarks. The two stones over there stay hidden until their
## land is mapped, so the first thing to measure to on that side is a stake the player drove.
func _add_bank_folk() -> void:
	SurveyMap.clear_landmarks()
	for i: int in BANK_FOLK.size():
		_add_townsperson(BANK_FOLK[i], BANK_FOLK[i]["colour"], bridge_point(BANK_FOLK_AT[i].x, BANK_FOLK_AT[i].y))
	for pole: Vector2 in POLES:
		SurveyMap.add_landmark(bridge_point(pole.x, pole.y), false)
	for spot: Vector2 in STONES:
		var at := ground_point(spot.x, spot.y)
		SurveyMap.add_landmark(at, true, is_over_river(at))  # drawn by the station markers


## How far a place is along the bridge's line from the middle of the river: negative on the town's side.
func along_bridge(at: Vector3) -> float:
	return (Vector2(at.x, at.z) - BRIDGE_MIDDLE).dot(BRIDGE_ALONG)


## Whether a place is on the far bank, near the bridge.
func is_over_river(at: Vector3) -> bool:
	return along_bridge(at) > RIVER_HALF_WIDTH and is_near_bridge(at)


func is_near_bridge(at: Vector3) -> bool:
	return Vector2(at.x, at.z).distance_to(BRIDGE_MIDDLE) < 45.0

# --- Town --------------------------------------------------------------------

func _build_town() -> void:
	_build_plaza()

	# The fountain stands at the triangle's incentre (equally far from all three sides).
	var fountain := Vector2(-4, 0)
	var basin := CylinderMesh.new()
	basin.top_radius = 1.8
	basin.bottom_radius = 1.8
	basin.height = 0.7
	_add_shape(basin, STONE, Vector3(fountain.x, 0.35, fountain.y))
	SurveyMap.add_feature("round", PackedVector2Array([fountain]), 1.8, 0.8)
	var water := CylinderMesh.new()
	water.top_radius = 1.5
	water.bottom_radius = 1.5
	water.height = 0.1
	_add_shape(water, WATER, Vector3(fountain.x, 0.7, fountain.y), 0.0, false, false)

	# Town hall on the north side, where the great map is kept.
	_add_building(Vector2(4, -16), 0.0, Vector3(10, 7, 7), PLASTER, ROOF)
	var spire := CylinderMesh.new()
	spire.top_radius = 0.0
	spire.bottom_radius = 1.4
	spire.height = 4.0
	_add_shape(spire, ROOF, ground_point(4, -16) + Vector3(0, 13.5, 0))

	# Houses facing the square from outside its three sides, leaving gaps for the paths.
	var houses: Array[Vector2] = [Vector2(-6, -15), Vector2(15, -15), Vector2(-19, -8), Vector2(-19, 21),
			Vector2(18, 3), Vector2(-1, 17)]
	var centre := (FOUNDING_CORNERS[0] + FOUNDING_CORNERS[1] + FOUNDING_CORNERS[2]) / 3.0
	for spot: Vector2 in houses:
		var size := Vector3(_rng.randf_range(4.5, 6.0), _rng.randf_range(3.5, 5.0), _rng.randf_range(4.0, 5.5))
		var facing := atan2(centre.x - spot.x, centre.y - spot.y)
		_add_building(spot, facing, size, PLASTER, ROOF)


## The triangular town square: a low stone slab whose corners are the founding markers.
func _build_plaza() -> void:
	var top := 0.1
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for c: Vector2 in FOUNDING_CORNERS:
		verts.append(Vector3(c.x, top, c.y))
		normals.append(Vector3.UP)
	_add_up_triangle(verts, indices, 0, 1, 2)
	# Side faces, so the slab's edge reads as a kerb.
	for i: int in 3:
		var a: Vector2 = FOUNDING_CORNERS[i]
		var b: Vector2 = FOUNDING_CORNERS[(i + 1) % 3]
		var out := Vector3(b.y - a.y, 0.0, a.x - b.x).normalized()
		var centre := (FOUNDING_CORNERS[0] + FOUNDING_CORNERS[1] + FOUNDING_CORNERS[2]) / 3.0
		if out.dot(Vector3(a.x - centre.x, 0.0, a.y - centre.y)) < 0.0:
			out = -out
		var base := verts.size()
		for p: Vector3 in [Vector3(a.x, top, a.y), Vector3(b.x, top, b.y), Vector3(b.x, -0.2, b.y), Vector3(a.x, -0.2, a.y)]:
			verts.append(p)
			normals.append(out)
		# Wind each quad so it faces outward.
		if (verts[base + 1] - verts[base]).cross(verts[base + 2] - verts[base]).dot(out) > 0.0:
			indices.append_array([base, base + 2, base + 1, base, base + 3, base + 2])
		else:
			indices.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
	var mi := MeshInstance3D.new()
	mi.name = "TownSquare"
	mi.mesh = _array_mesh(verts, normals, indices)
	mi.material_override = RevealMaterials.surface(STONE, false)
	add_child(mi)


## The four ground corners (x, z) of a box of `size` (x, z) at `spot`, turned by `rot_y`
## the way Node3D.rotation.y turns it.
func _footprint(spot: Vector2, rot_y: float, size: Vector2) -> PackedVector2Array:
	var across := Vector2(cos(rot_y), -sin(rot_y)) * size.x * 0.5  # the box's local x
	var along := Vector2(sin(rot_y), cos(rot_y)) * size.y * 0.5  # the box's local z
	return PackedVector2Array([spot - across - along, spot + across - along, spot + across + along, spot - across + along])


## Box walls with a triangular roof, standing on the ground.
func _add_building(spot: Vector2, rot_y: float, size: Vector3, wall_color: Color, roof_color: Color) -> void:
	SurveyMap.add_feature("building", _footprint(spot, rot_y, Vector2(size.x, size.z)), 0.0, size.y + minf(size.x, size.z) * 0.35)
	var base := ground_point(spot.x, spot.y)
	var walls := BoxMesh.new()
	walls.size = size
	_add_shape(walls, wall_color, base + Vector3(0, size.y * 0.5, 0), rot_y)
	var roof := PrismMesh.new()
	var roof_height := size.y * 0.6
	roof.size = Vector3(size.x + 0.6, roof_height, size.z + 0.6)
	_add_shape(roof, roof_color, base + Vector3(0, size.y + roof_height * 0.5, 0), rot_y)


# --- Farm --------------------------------------------------------------------

func _build_farm() -> void:
	_add_building(FARM_CENTER + Vector2(6, -4), 0.3, Vector3(9, 5.5, 7), BARN, WOOD)
	_add_building(FARM_CENTER + Vector2(-8, -8), -0.2, Vector3(5, 3.5, 4.5), PLASTER, ROOF)

	# Fields, each surrounded by a low stone wall with a gap on the path side.
	var field_colors: Array[Color] = [WHEAT, CROPS, WHEAT, CROPS]
	for i: int in 4:
		var center := FARM_CENTER + Vector2(-22 + i * 15, 22)
		var field := BoxMesh.new()
		field.size = Vector3(12, 0.3, 16)
		_add_shape(field, field_colors[i], ground_point(center.x, center.y) + Vector3(0, 0.15, 0), 0.0, false, false)
		SurveyMap.add_feature("field", _footprint(center, 0.0, Vector2(12, 16)))
		_add_wall(center + Vector2(-7, -9), center + Vector2(-1, -9), STONE, 0.6, 1.0)
		_add_wall(center + Vector2(2, -9), center + Vector2(7, -9), STONE, 0.6, 1.0)
		_add_wall(center + Vector2(-7, 9), center + Vector2(7, 9), STONE, 0.6, 1.0)
		_add_wall(center + Vector2(-7, -9), center + Vector2(-7, 9), STONE, 0.6, 1.0)
		_add_wall(center + Vector2(7, -9), center + Vector2(7, 9), STONE, 0.6, 1.0)

	# Windmill.
	var mill_spot := FARM_CENTER + Vector2(16, -12)
	var mill_base := ground_point(mill_spot.x, mill_spot.y)
	SurveyMap.add_feature("round", PackedVector2Array([mill_spot]), 1.9, 9.8)
	var tower := CylinderMesh.new()
	tower.top_radius = 1.2
	tower.bottom_radius = 1.9
	tower.height = 8.0
	_add_shape(tower, PLASTER, mill_base + Vector3(0, 4, 0))
	var cap := CylinderMesh.new()
	cap.top_radius = 0.0
	cap.bottom_radius = 1.6
	cap.height = 1.8
	_add_shape(cap, WOOD, mill_base + Vector3(0, 8.9, 0))
	for blade_angle: float in [0.0, PI * 0.5]:
		var blade := BoxMesh.new()
		blade.size = Vector3(0.6, 9.0, 0.15)
		var mi := _add_shape(blade, WOOD, mill_base + Vector3(0, 7.5, 1.6))
		mi.rotation = Vector3(0, 0, blade_angle + PI * 0.25)


# --- Hamlet across the river -------------------------------------------------

func _build_hamlet() -> void:
	for i: int in 5:
		var a := TAU * i / 5.0 + 0.4
		var spot := HAMLET_CENTER + Vector2(cos(a), sin(a)) * 11.0
		_add_building(spot, a, Vector3(4.5, 3.2, 4.0), PLASTER, ROOF)


# --- Grandfather's old hut -----------------------------------------------------

func _build_hut() -> void:
	_add_building(HUT_SPOT, PI * 0.5 + 0.2, Vector3(4.5, 3.0, 4.0), PLASTER, WOOD)
	clinometer = CLINOMETER_SCENE.instantiate()
	add_child(clinometer)
	clinometer.position = ground_point(CLINOMETER_AT.x, CLINOMETER_AT.y)
	clinometer.rotation.y = PI * 0.5  # facing the road


# --- Watchtower on a hill (a future tangent puzzle) ---------------------------

func _build_tower() -> void:
	var base := ground_point(TOWER_SPOT.x, TOWER_SPOT.y)
	SurveyMap.add_feature("round", PackedVector2Array([TOWER_SPOT]), 1.8, 17.0)
	var tower := CylinderMesh.new()
	tower.top_radius = 1.4
	tower.bottom_radius = 1.8
	tower.height = 14.0
	_add_shape(tower, STONE, base + Vector3(0, 7, 0))
	var roof := CylinderMesh.new()
	roof.top_radius = 0.0
	roof.bottom_radius = 2.3
	roof.height = 3.0
	_add_shape(roof, ROOF, base + Vector3(0, 15.5, 0))


# --- Barriers: hedgerows and walls --------------------------------------------

func _build_hedges() -> void:
	for h: Vector4 in HEDGES:
		_add_wall(Vector2(h.x, h.y), Vector2(h.z, h.w), HEDGE, 1.6, 2.2, "hedge")


## A straight wall or hedge from a to b, following the ground at its midpoint.
## Long walls are split into pieces so they follow hills (and appear on the map piece by piece).
func _add_wall(a: Vector2, b: Vector2, color: Color, thickness: float, height: float, kind: String = "wall") -> void:
	var length := a.distance_to(b)
	var pieces := maxi(1, ceili(length / 8.0))
	var piece_length := length / pieces
	for i: int in pieces:
		SurveyMap.add_feature(kind, PackedVector2Array([a.lerp(b, float(i) / pieces), a.lerp(b, float(i + 1) / pieces)]), thickness * 0.5, height)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(thickness, height, piece_length + 0.2)
	var rot_y := atan2(b.x - a.x, b.y - a.y)
	for i: int in pieces:
		var mid := a.lerp(b, (i + 0.5) / pieces)
		_add_shape(mesh, color, ground_point(mid.x, mid.y) + Vector3(0, height * 0.5 - 0.2, 0), rot_y)


# --- Trees (MultiMesh: hundreds of trees in a handful of draw calls) ----------

func _build_trees() -> void:
	var spots: Array[Vector2] = []
	var tries := 0
	while spots.size() < 600 and tries < 8000:
		tries += 1
		var spot: Vector2
		if _rng.randf() < 0.7:
			var forest: Vector3 = FORESTS[_rng.randi_range(0, FORESTS.size() - 1)]
			var r := forest.z * sqrt(_rng.randf())
			var a := _rng.randf() * TAU
			spot = Vector2(forest.x, forest.y) + Vector2(cos(a), sin(a)) * r
		else:
			spot = Vector2(_rng.randf_range(-HALF + 4, HALF - 4), _rng.randf_range(-HALF + 4, HALF - 4))
		if absf(spot.x) > HALF - 3 or absf(spot.y) > HALF - 3:
			continue
		if _too_close_to_landmark(spot):
			continue
		spots.append(spot)

	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.25
	trunk.bottom_radius = 0.35
	trunk.height = 2.0
	var round_top := SphereMesh.new()
	round_top.radius = 1.9
	round_top.height = 3.8
	var pine_top := CylinderMesh.new()
	pine_top.top_radius = 0.0
	pine_top.bottom_radius = 1.7
	pine_top.height = 4.5

	var trunks: Array[Transform3D] = []
	var rounds: Array[Transform3D] = []
	var pines: Array[Transform3D] = []
	# More on the strip between there and the beach, with their own dice so that the rest stay where they were.
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	var old := spots.size()
	for i: int in 400:
		var spot := Vector2(dice.randf_range(-COAST - 20, COAST + 20), dice.randf_range(-COAST - 20, COAST + 20))
		if maxf(absf(spot.x), absf(spot.y)) > HALF - 3 and not _too_close_to_landmark(spot):
			spots.append(spot)
	for i: int in spots.size():
		var spot := spots[i]
		var is_round := (_rng if i < old else dice).randf() < 0.5
		if from_coast(spot) < BEACH * 2.0:
			continue  # it would stand on the beach, or in the sea
		var base := ground_point(spot.x, spot.y)
		trunks.append(Transform3D(Basis(), base + Vector3(0, 1.0, 0)))
		if is_round:
			rounds.append(Transform3D(Basis(), base + Vector3(0, 3.4, 0)))
			SurveyMap.add_feature("tree", PackedVector2Array([spot]), 1.9, 5.3)
		else:
			pines.append(Transform3D(Basis(), base + Vector3(0, 4.1, 0)))
			SurveyMap.add_feature("tree", PackedVector2Array([spot]), 1.7, 6.3)
	_add_multimesh("TreeTrunks", trunk, WOOD, trunks)
	_add_multimesh("RoundTrees", round_top, LEAVES, rounds)
	_add_multimesh("PineTrees", pine_top, PINE, pines)

	# One body holding every tree's collision: trunks plus canopies.
	var colliders := StaticBody3D.new()
	colliders.name = "TreeColliders"
	add_child(colliders)
	var trunk_shape := CylinderShape3D.new()
	trunk_shape.radius = 0.35
	trunk_shape.height = 2.0
	var round_shape := SphereShape3D.new()
	round_shape.radius = 1.9
	var pine_shape := CylinderShape3D.new()
	pine_shape.radius = 1.1
	pine_shape.height = 4.5
	for t: Transform3D in trunks:
		_add_collider(colliders, trunk_shape, t)
	for t: Transform3D in rounds:
		_add_collider(colliders, round_shape, t)
	for t: Transform3D in pines:
		_add_collider(colliders, pine_shape, t)


func _add_collider(body: StaticBody3D, shape: Shape3D, at: Transform3D) -> void:
	var node := CollisionShape3D.new()
	node.shape = shape
	node.transform = at
	body.add_child(node)


func _too_close_to_landmark(spot: Vector2) -> bool:
	if spot.distance_to(TOWN_CENTER) < 30.0 or spot.distance_to(FARM_CENTER) < 40.0:
		return true
	if spot.distance_to(HUT_SPOT) < 9.0:
		return true
	if spot.distance_to(HAMLET_CENTER) < 22.0 or spot.distance_to(TOWER_SPOT) < 6.0:
		return true
	if _distance_to_paths(spot) < 5.0 or _distance_to_polyline(spot, RIVER) < RIVER_HALF_WIDTH + 4.0:
		return true
	return false


func _add_multimesh(node_name: String, mesh: Mesh, color: Color, transforms: Array[Transform3D]) -> void:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	for i: int in transforms.size():
		multimesh.set_instance_transform(i, transforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = multimesh
	mmi.material_override = RevealMaterials.surface(color, true)
	add_child(mmi)


# --- Lamps ---------------------------------------------------------------------

## Over the first stone of each pair, along the roads, and where people live.
func _build_lamps() -> void:
	var lit: Array[Vector2] = []
	for i: int in range(0, STONES.size(), 2):
		var at := ground_point(STONES[i].x, STONES[i].y)
		var pair := STONES[i + 1] - STONES[i]
		var lamp := Lamp.new()
		lamp.stand_over(POLES.size() + i, Vector3(pair.x, 0, pair.y))
		lamp.position = at
		add_child(lamp)
		lamps.append(lamp)
		lit.append(STONES[i])
	for spot: Vector4 in LAMPS:
		_add_lamp(Vector2(spot.x, spot.y), Vector2(spot.z, spot.w))
		lit.append(Vector2(spot.x, spot.y))
	for road: PackedVector2Array in [_farm_path, _hamlet_path, _far_path]:
		var since := LAMPS_APART * 0.5
		var side := 1.0
		for i: int in range(1, road.size() - 2):
			since += road[i].distance_to(road[i - 1])
			if since < LAMPS_APART:
				continue
			var along := (road[i + 1] - road[i - 1]).normalized()
			var out := Vector2(-along.y, along.x) * side
			var at := road[i] + out * LAMP_FROM_ROAD
			if lit.any(func(other: Vector2) -> bool: return other.distance_to(at) < LAMPS_APART * 0.6):
				continue  # somewhere that's lit already
			_add_lamp(at, -out)
			lit.append(at)
			since = 0.0
			side = -side


func _add_lamp(at: Vector2, over: Vector2) -> void:
	var lamp := Lamp.new()
	lamp.stand_alone(Vector3(over.x, 0, over.y))
	lamp.position = ground_point(at.x, at.y)
	add_child(lamp)
	lamps.append(lamp)
	SurveyMap.add_feature("round", PackedVector2Array([at]), 0.15, Lamp.POST_HEIGHT)


# --- Villagers: people are always visible, even in the blank world ------------

func _build_villagers() -> void:
	for words: Dictionary in FOLK:
		var at: Vector2 = words["at"]
		_add_townsperson(words, words["colour"], ground_point(at.x, at.y) + Vector3(0, 0.1 if at.length() < 12.0 else 0.0, 0))


func _add_townsperson(words: Dictionary, colour: Color, at: Vector3) -> void:
	var person := Townsperson.new()
	person.setup(words, colour)
	person.position = at
	person.add_to_group(WhiteFog.FADES)
	person.add_to_group(WhiteFog.THROUGH_FOG)
	add_child(person)
	folk.append(person)

## The way home for the farmer: from where they wait, along the farm path to the farmhouse.
func farmer_route() -> PackedVector2Array:
	var route := PackedVector2Array([FARMER_WAITS_AT])
	var path_end := _farm_path[_farm_path.size() - 1]
	for p: Vector2 in _farm_path:
		if p.distance_to(path_end) < FARMER_STOPS_SHORT:
			break
		route.append(p)
	return route


## The west road all the way to the river, for testing.
func river_route() -> PackedVector2Array:
	return _hamlet_path


## The road on the far bank, as far as the clinometer, for testing that the chain can map it.
func hut_route() -> PackedVector2Array:
	var route := PackedVector2Array()
	for p: Vector2 in _far_path:
		if p.y > CLINOMETER_AT.y:
			break
		route.append(p)
	return route


func _add_chest() -> void:
	add_child(chest)
	chest.position = ground_point(CHEST_AT.x, CHEST_AT.y)
	SurveyMap.add_feature("building", _footprint(CHEST_AT, 0.0, Vector2(ToolChest.SIZE.x, ToolChest.SIZE.z)), 0.0, 0.5)


func _add_grandfather() -> void:
	grandfather = GRANDFATHER_SCENE.instantiate()
	add_child(grandfather)
	folk.append(grandfather)
	grandfather.add_to_group(WhiteFog.THROUGH_FOG)
	grandfather.add_to_group(WhiteFog.FADES)
	var keep_off: Array[Vector2] = FOUNDING_CORNERS.duplicate()
	for person: Talker in folk:
		if person != grandfather and Vector2(person.position.x, person.position.z).distance_to(TOWN_CENTER) < TOWN_VALLEY_RADIUS:
			keep_off.append(Vector2(person.position.x, person.position.z))
	grandfather.settle(GRANDFATHER_AT, TOWN_CENTER, TOWN_VALLEY_RADIUS, height_at, walking_height, keep_off)
	grandfather.is_over_river = is_over_river
	grandfather.is_at_river = func(at: Vector3) -> bool: return along_bridge(at) < 0.0 and along_bridge(at) > -26.0 and is_near_bridge(at)


## The farmer cut off from their farm: walks home once the way there can be seen.
func _add_farmer() -> void:
	farmer = FARMER_SCENE.instantiate()
	add_child(farmer)
	folk.append(farmer)
	farmer.add_to_group(WhiteFog.THROUGH_FOG)
	farmer.add_to_group(WhiteFog.FADES)
	farmer.setup(farmer_route(), path_height)


## Adds one reveal-aware shape. Shapes must not be scaled (the outline relies on true size).
## Solid shapes get collision matching their shape.
func _add_shape(mesh: Mesh, color: Color, pos: Vector3, rot_y: float = 0.0, outlined: bool = true, solid: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = RevealMaterials.surface(color, outlined)
	mi.position = pos
	mi.rotation.y = rot_y
	add_child(mi)
	if solid:
		if not _convex_shapes.has(mesh):
			_convex_shapes[mesh] = mesh.create_convex_shape()
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		shape.shape = _convex_shapes[mesh]
		body.add_child(shape)
		mi.add_child(body)
	return mi
