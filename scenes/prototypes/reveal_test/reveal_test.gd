extends Node3D
## Prototype for the mapping reveal (DESIGN.md, "Levels of finished").
## Tap the ground to set up survey stations and watch the world fill in around them.
##
## Testing options, passed after `--` on the command line:
##   --demo-stations       place a few stations along the path to the farm
##   --heatmap             start with the coverage heat map on
##   --height-tool         start with the height tool unlocked
##   --distance=<metres>   start with the camera this far away
##   --screenshot=<file>   save a PNG after a moment, then quit

## Tapping within this distance of a station takes it down instead of adding one.
@export var pick_radius: float = 2.5

@onready var _world: PlaceholderWorld = $World
@onready var _rig: CameraRig = $CameraRig
@onready var _sun: DirectionalLight3D = $Sun


func _ready() -> void:
	# Point the real light (used by people and posts) the same way as the shaders' sun.
	var sun_dir: Vector3 = ProjectSettings.get_setting("shader_globals/reveal_sun_dir")["value"]
	_sun.look_at_from_position(sun_dir.normalized() * 10.0, Vector3.ZERO)

	SurveyMap.reset()
	# The one piece of the great map that survived: the town square.
	SurveyMap.add_station(Vector3.ZERO, true)
	_rig.tapped.connect(_on_tapped)
	if OS.is_debug_build():
		_handle_test_args()


func _on_tapped(screen_position: Vector2) -> void:
	var cam := _rig.camera
	var hit: Variant = _world.raycast_ground(cam.project_ray_origin(screen_position), cam.project_ray_normal(screen_position))
	if hit == null:
		return
	var existing := SurveyMap.nearest_station(hit, pick_radius)
	if existing >= 0:
		SurveyMap.remove_station(existing)
	else:
		SurveyMap.add_station(hit)


func _handle_test_args() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--demo-stations":
			# A fan of triangles off the town square, a chain heading up into the hills toward
			# the farm, and a separate triangle at the farm that isn't linked to town.
			for spot: Vector2 in [Vector2(26, 6), Vector2(20, 22), Vector2(4, 28), Vector2(38, 34), Vector2(56, 52),
					Vector2(100, 100), Vector2(122, 104), Vector2(108, 124)]:
				SurveyMap.add_station(_world.ground_point(spot.x, spot.y))
		elif arg == "--height-tool":
			SurveyMap.set_height_tool(true)
		elif arg.begins_with("--distance="):
			_rig.distance = float(arg.trim_prefix("--distance="))
			_rig._update_camera()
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
