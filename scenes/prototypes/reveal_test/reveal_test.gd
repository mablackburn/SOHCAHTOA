extends Node3D
## Prototype for walking around and surveying with the measuring chain
## (DESIGN.md, "Levels of finished" and "Trapped by your tools").
##
## Testing options, passed after `--` on the command line:
##   --demo-stations       place a few stations south of the town square
##   --heatmap             start with the coverage heat map on
##   --height-tool         start with the height tool unlocked
##   --chain               start with the measuring chain in hand
##   --player-at=<x>,<z>   start the player at this spot
##   --distance=<metres>   start with the camera this far away
##   --screenshot=<file>   save a PNG after a moment, then quit

## Survey lines of sight are checked this high above the ground at both ends.
const INSTRUMENT_HEIGHT: float = 1.5
## Landmarks on the town's surviving map: a ring around the square, this far out.
const TOWN_LANDMARK_RADIUS: float = 22.0

## Tapping within this distance of a station takes it down (testing mode only).
@export var pick_radius: float = 2.5

@onready var _world: PlaceholderWorld = $World
@onready var _rig: CameraRig = $CameraRig
@onready var _sun: DirectionalLight3D = $Sun
@onready var _player: Player = $Player
@onready var _chain: MeasuringChain = $MeasuringChain
@onready var _tool_bar: CanvasLayer = $ToolBar


func _ready() -> void:
	# Point the real light (used by people and posts) the same way as the shaders' sun.
	var sun_dir: Vector3 = ProjectSettings.get_setting("shader_globals/reveal_sun_dir")["value"]
	_sun.look_at_from_position(sun_dir.normalized() * 10.0, Vector3.ZERO)

	_player.global_position = Vector3(0, 0.5, 5)
	_rig.follow = _player
	_rig.snap_to_follow()
	_rig.tapped.connect(_on_tapped)
	_rig.held.connect(_on_held)

	_chain.player = _player
	_chain.ground_height = _world.height_at
	_tool_bar.setup(_chain)

	SurveyMap.line_of_sight = _has_line_of_sight
	SurveyMap.reset()
	# Wait for the island's collision to be registered before checking lines of sight.
	await get_tree().physics_frame
	await get_tree().physics_frame
	_add_town_map()
	if OS.is_debug_build():
		_handle_test_args()


## The one piece of the great map that survived: the town square (a fully mapped circle),
## plus landmarks around its edge that new survey lines can tie into.
func _add_town_map() -> void:
	SurveyMap.add_station(Vector3.ZERO, true, true)
	for i: int in 6:
		var a := TAU * i / 6.0
		var spot := Vector2(sin(a), cos(a)) * TOWN_LANDMARK_RADIUS
		SurveyMap.add_station(_world.ground_point(spot.x, spot.y), true)


func _has_line_of_sight(a: Vector3, b: Vector3) -> bool:
	var up := Vector3(0, INSTRUMENT_HEIGHT, 0)
	var query := PhysicsRayQueryParameters3D.create(a + up, b + up, 1)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _on_tapped(screen_position: Vector2) -> void:
	var hit: Variant = _ground_under(screen_position)
	if hit == null:
		return
	if SurveyMap.tap_places_stations:
		var existing := SurveyMap.nearest_station(hit, pick_radius)
		if existing >= 0:
			SurveyMap.remove_station(existing)
		else:
			SurveyMap.add_station(hit)
	else:
		_player.move_to(hit)


func _on_held(screen_position: Vector2) -> void:
	var hit: Variant = _ground_under(screen_position)
	if hit != null:
		_player.move_to(hit)


func _ground_under(screen_position: Vector2) -> Variant:
	var cam := _rig.camera
	return _world.raycast_ground(cam.project_ray_origin(screen_position), cam.project_ray_normal(screen_position))


func _handle_test_args() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--demo-stations":
			for spot: Vector2 in [Vector2(8, 36), Vector2(-8, 36), Vector2(0, 49), Vector2(14, 50), Vector2(-20, 44)]:
				SurveyMap.add_station(_world.ground_point(spot.x, spot.y))
		elif arg == "--height-tool":
			SurveyMap.set_height_tool(true)
		elif arg == "--chain":
			_chain.active = true
		elif arg.begins_with("--player-at="):
			var xz := arg.trim_prefix("--player-at=").split(",")
			_player.global_position = _world.ground_point(float(xz[0]), float(xz[1])) + Vector3(0, 0.5, 0)
			_rig.snap_to_follow()
		elif arg.begins_with("--distance="):
			_rig.distance = float(arg.trim_prefix("--distance="))
			_rig.snap_to_follow()
		elif arg == "--heatmap":
			SurveyMap.set_heat_map(true)
		elif arg.begins_with("--screenshot="):
			_save_screenshot_and_quit(arg.trim_prefix("--screenshot="))


func _save_screenshot_and_quit(path: String) -> void:
	for i: int in 30:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()
