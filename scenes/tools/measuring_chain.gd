class_name MeasuringChain
extends Node3D
## The first surveying tool: the town's old well chain (settings.chain_length, 20 m), made
## of metal links with a brass tally tag every 2 m. It was made for finding how deep the
## water is, not for maps, but in the emergency it does the job on flat ground.
##
## How it works, like a real one:
## - Use it at a stake or town landmark to hook one end there.
## - Walk away: the chain pays out behind you and drags on the ground. You can't walk
##   farther than its length from where it's hooked.
## - It hooks to the top of the stake or marker and hangs between there and your hand.
## - It catches on trees, walls and buildings: walk round one and the chain wraps round
##   it (walk back the way you came to unwrap it).
## - Hold "pull" to pull it tight (you stop walking while you pull).
## - Use it again to read the chain: at another stake, or on open ground to drive a new
##   stake (if there's one left in the StakeBag). The reading goes into the field book, and the chain stays hooked at the stake
##   you just reached, ready for the next leg. Use it at the hooked stake to unhook.
## The reading is the chain's real length along its path. A slack, wrapped or sloping
## chain reads long, and the map won't come back; nothing here says so (Grandfather can).

signal prompt_changed(text: String)
## The chain has just been read. For Grandfather, not for the screen.
signal reading_taken(fault: SurveyMath.ReadingFault)

## Standing this close to a stake counts as "at" it.
const STAKE_PICK_RADIUS: float = 1.3
## Readings are taken between points this high above each station's ground (the same
## at both ends, so the marker's own height never changes a reading).
const MEASURE_HEIGHT: float = 1.0
## The chain never dips closer to the ground than this.
const GROUND_CLEARANCE: float = 0.3
const LINK_LENGTH: float = 0.2
const MAX_LINKS: int = 220
const TAG_EVERY: float = 2.0
const MAX_BENDS: int = 16
## How far off an obstacle's surface a wrapped chain sits.
const WRAP_OFFSET: float = 0.18

var player: Player
## Ground height at (x, z), so the dragging chain lies on the ground: (x, z) -> float.
var ground_height: Callable
## Whether the chain is in the player's hand (taken out of the backpack).
var active: bool = false:
	set(value):
		active = value
		if not value:
			unhook()
		visible = value
		_update_prompt()
## The station the chain is hooked to, or -1.
var anchor: int = -1
## Whether the player is pulling the chain tight right now.
var pulling: bool = false

## Points where the chain is wrapped round something, in order from the anchor.
var _bends: Array[Vector3] = []
## For each bend, which way it wraps (to know when the player has swung back to unwrap).
var _bend_normals: Array[Vector3] = []
var _links := MultiMeshInstance3D.new()
var _tags := MultiMeshInstance3D.new()
var _prompt: String = ""


func _ready() -> void:
	visible = false
	var link_mesh := CylinderMesh.new()
	link_mesh.top_radius = 0.016
	link_mesh.bottom_radius = 0.016
	link_mesh.height = LINK_LENGTH * 0.92
	link_mesh.radial_segments = 4
	link_mesh.rings = 1
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.32, 0.3, 0.28)
	iron.metallic = 0.7
	iron.roughness = 0.45
	link_mesh.material = iron
	_links.multimesh = _make_multimesh(link_mesh, MAX_LINKS)
	add_child(_links)

	var tag_mesh := BoxMesh.new()
	tag_mesh.size = Vector3(0.09, 0.09, 0.012)
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.85, 0.65, 0.25)
	brass.metallic = 0.8
	brass.roughness = 0.3
	tag_mesh.material = brass
	_tags.multimesh = _make_multimesh(tag_mesh, 16)
	add_child(_tags)

	SurveyMap.changed.connect(_on_survey_changed)


func _make_multimesh(mesh: Mesh, count: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count
	mm.visible_instance_count = 0
	return mm


## Hook the chain to a station.
func hook(station: int) -> void:
	anchor = station
	_bends.clear()
	_bend_normals.clear()
	_update_prompt()


func unhook() -> void:
	anchor = -1
	pulling = false
	_bends.clear()
	_bend_normals.clear()
	if player != null:
		player.clear_leash()
		player.can_move = true
	_links.multimesh.visible_instance_count = 0
	_tags.multimesh.visible_instance_count = 0
	_update_prompt()


## The "use tool" button.
func use() -> void:
	if not active or player == null:
		return
	var feet := player.global_position
	var here := SurveyMap.nearest_station(feet, STAKE_PICK_RADIUS)
	if anchor < 0:
		if here >= 0:
			hook(here)
		else:
			SurveyMap.add_station(feet)  # a lone stake, to hook to later
			_update_prompt()
		return
	if here == anchor:
		unhook()
		return

	var target := here
	if target < 0:
		target = SurveyMap.add_station(feet)
		if target < 0:
			return
	var up := Vector3(0, MEASURE_HEIGHT, 0)
	var path := PackedVector3Array([SurveyMap.positions[anchor] + up])
	path.append_array(PackedVector3Array(_bends))
	path.append(SurveyMap.positions[target] + up)
	path = SurveyMath.drape_over_ground(path, ground_height, GROUND_CLEARANCE)  # humps and dips add length
	var paid_out := _length_of(path)
	var tight := is_tight()
	var sag := SurveyMath.sag_error(paid_out)
	var length := SurveyMath.chain_length_along(path, tight, sag, SurveyMap.height_tool)
	SurveyMap.record_measurement(anchor, target, snappedf(length, 0.1), length)
	reading_taken.emit(SurveyMath.reading_fault(path, tight, sag, SurveyMap.height_tool,
			SurveyMap.positions[anchor], SurveyMap.positions[target], SurveyMap.settings.measure_tolerance_percent))
	hook(target)  # carry on from here


## Tight if the player is pulling, or has walked out the chain's whole length.
func is_tight() -> bool:
	return pulling or _remaining_slack() < 0.1


func _physics_process(_delta: float) -> void:
	if player == null:
		return
	if not active or anchor < 0:
		_update_prompt()
		return
	pulling = Input.is_action_pressed(&"chain_pull")
	player.can_move = not pulling

	var hand := player.hand_position()
	_update_wraps(hand)

	# The rest of the chain is free from the last bend (or the hook) to the player.
	var pivot := _last_point()
	var used := _fixed_length()
	player.set_leash(pivot, maxf(SurveyMap.settings.chain_length - used, 0.5))
	_draw_chain(hand)
	_update_prompt()


func _on_survey_changed() -> void:
	if anchor >= SurveyMap.station_count():
		unhook()


## The top of the stake or marker, where the chain's ring hooks on.
func _hook_point(station: int) -> Vector3:
	return SurveyMap.positions[station] + Vector3(0, SurveyMap.marker_height(station), 0)


func _last_point() -> Vector3:
	return _bends[-1] if not _bends.is_empty() else _hook_point(anchor)


## Length of chain from the hook to the last bend (the part that's caught and can't move).
func _fixed_length() -> float:
	var length := 0.0
	var prev := _hook_point(anchor)
	for bend: Vector3 in _bends:
		length += prev.distance_to(bend)
		prev = bend
	return length


func _remaining_slack() -> float:
	if anchor < 0 or player == null:
		return INF
	var free := Vector2(player.global_position.x - _last_point().x, player.global_position.z - _last_point().z).length()
	return SurveyMap.settings.chain_length - _fixed_length() - free


func _length_of(path: PackedVector3Array) -> float:
	var length := 0.0
	for i: int in range(1, path.size()):
		length += path[i - 1].distance_to(path[i])
	return length


## Wrap the chain round anything between its last bend and the player's hand, and
## unwrap it when the player swings back round the way they came.
func _update_wraps(hand: Vector3) -> void:
	while not _bends.is_empty():
		var bend: Vector3 = _bends[-1]
		var prev: Vector3 = _bends[-2] if _bends.size() >= 2 else _hook_point(anchor)
		var turn := (bend - prev).cross(hand - bend)
		if turn.dot(_bend_normals[-1]) < 0.0 and _is_clear(prev, hand):
			_bends.pop_back()
			_bend_normals.pop_back()
		else:
			break

	if _bends.size() >= MAX_BENDS:
		return
	var from := _last_point()
	var hit := _ray(from, hand)
	if hit.is_empty():
		return
	var corner: Vector3 = hit["position"] + (hit["normal"] as Vector3) * WRAP_OFFSET
	var turn := (corner - from).cross(hand - corner)
	if turn.length() < 0.0001 or corner.distance_to(from) < 0.05:
		return
	_bends.append(corner)
	_bend_normals.append(turn.normalized())


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	return get_world_3d().direct_space_state.intersect_ray(query)


func _is_clear(from: Vector3, to: Vector3) -> bool:
	return _ray(from, to).is_empty()


## Lay the chain's links along its path. Slack, it droops between the points it hangs
## from; pulled tight it runs nearly straight. It never drops below GROUND_CLEARANCE.
func _draw_chain(hand: Vector3) -> void:
	var points := PackedVector3Array([_hook_point(anchor)])
	points.append_array(PackedVector3Array(_bends))
	points.append(hand)
	var sag := 0.008 if is_tight() else 0.05

	var samples := PackedVector3Array()
	samples.append(points[0])
	for s: int in range(1, points.size()):
		var a := points[s - 1]
		var b := points[s]
		var span := a.distance_to(b)
		var steps := maxi(1, ceili(span / LINK_LENGTH))
		for k: int in range(1, steps + 1):
			var t := float(k) / steps
			var p := a.lerp(b, t)
			p.y -= sag * span * 4.0 * t * (1.0 - t)
			if ground_height.is_valid():
				p.y = maxf(p.y, float(ground_height.call(p.x, p.z)) + GROUND_CLEARANCE)
			samples.append(p)

	var links := _links.multimesh
	var tags := _tags.multimesh
	var link_count := 0
	var tag_count := 0
	var along := 0.0
	var next_tag := TAG_EVERY
	for i: int in range(1, samples.size()):
		if link_count >= MAX_LINKS:
			break
		var a := samples[i - 1]
		var b := samples[i]
		var dir := b - a
		var length := dir.length()
		if length < 0.001:
			continue
		var basis := Basis(Quaternion(Vector3.UP, dir / length)).scaled(Vector3(1, length / LINK_LENGTH, 1))
		links.set_instance_transform(link_count, Transform3D(basis, (a + b) * 0.5))
		link_count += 1
		along += length
		if along >= next_tag and tag_count < tags.instance_count:
			tags.set_instance_transform(tag_count, Transform3D(Basis(Quaternion(Vector3.UP, dir / length)), b))
			tag_count += 1
			next_tag += TAG_EVERY
	links.visible_instance_count = link_count
	tags.visible_instance_count = tag_count


## The context prompt: what the "use" button would do here. Never says whether a
## measurement is any good.
func _update_prompt() -> void:
	var text := ""
	if active and player != null:
		var here := SurveyMap.nearest_station(player.global_position, STAKE_PICK_RADIUS)
		var have_stake := SurveyMap.stakes_in_hand() > 0
		if anchor < 0:
			if here >= 0:
				text = "[E / A]  Hook the chain here"
			else:
				text = "[E / A]  Drive a stake" if have_stake else "No stakes left in your bag"
		elif here == anchor:
			text = "[E / A]  Unhook the chain"
		else:
			var action := "[E / A]  Read the chain at this stake"
			if here < 0:
				action = "[E / A]  Drive a stake and read the chain" if have_stake else "No stakes left to drive"
			text = "%s      [Hold right mouse / RT]  Pull tight" % action
	if text != _prompt:
		_prompt = text
		prompt_changed.emit(text)
