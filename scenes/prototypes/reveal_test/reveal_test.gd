extends Node3D
## Prototype for walking around and surveying with the measuring chain
## (DESIGN.md, "Levels of finished" and "Trapped by your tools").
##
## Testing options, passed after `--` on the command line:
##   --demo-survey         a few stakes and readings west of the square (good and bad)
##   --demo-farm           get the clinometer and survey the farm road, so the farmer walks home
##   --demo-hut            survey the west road to Grandfather's old hut (chain only)
##   --sight=<a>,<b>[,<off>]  look from station b back to a through the clinometer, aimed
##                         <off> degrees above the mark (0 if left out)
##   --demo-river          map the west road to the river, then sight across it with the alidade
##   --staff[=<yaw>[,note]] unlock the alidade and stand it where the player is, looking that way
##                         (degrees, 0 = north), and write the line down if asked
##   --spoil=<slack|bent|slope|aim|hump>  as if a reading had just gone wrong that way
##   --sketch              visit Grandfather with the staff, so he draws how to use it
##   --page=<chain|staff|clinometer>  open the journal on that tool's page, drawn and with every note
##   --walk                Grandfather walks with the player
##   --talk[=farmer]       talk to Grandfather, or to the farmer
##   --wait=<seconds>      how long to wait before the screenshot (game time)
##   --hook=<station>      take out the chain, hooked to this station
##   --pulling             hold the "pull tight" button down
##   --open-map            look at the map
##   --view=<journal|map|pack|chest>  look at one of those
##   --press=<a>,<b>,...   press these one after another: keys by name (Tab, Q, Space), joy<button>,
##                         click<x>x<y> or wheel<x>x<y> (in the window), or wait for a moment. With
##                         film: in front, what it does is saved as pictures: <screenshot>-0.png and on. Goes through the Input Map, as if the player did it
##   --hour=<0-24>         what time it is. Time stands still in runs with any of these options (at 13:00)...
##   --time-runs[=<x>]     ...unless this is given (x times faster)
##   --torch               with the torch lit
##   --rest                rest until morning at once, as by a lamp
##   --before-founding     start before the founding triangle is drawn (nothing revealed)
##   --complete=<percent>  show the sky as if the map were this complete
##   --cartographer        start in Cartographer mode
##   --pull=<station>      pull that stake back up (its readings stay)
##   --tune[=<tab>]        open the tuning panel (on that tab)
##   --auto=<move>         have the player and camera move by themselves (AutoMoves.MOVES), over and over
##   --title               start on the title page (runs with any of these options skip it)
##   --menu                open the game menu
##   --map-all            the map page treats the whole island as mapped (testing the map)
##   --show-all           the world itself shows the whole island as mapped (testing its looks)
##   --zoom-map[=<factor>] zoom the map page (default 3×; below 1 zooms out) (with --open-map)
##   --mount=<tool>        have that tool on the tripod (staff = the alidade, clinometer, groma)
##   --has-scope           have the scope in the pack
##   --scope[=<yaw>[,<tilt>]]  have it and look through it, that way (degrees, 0 = north)
##   --carry               carry the alidade in hand
##   --stand-ins           have the stand-in tools too, if they fit in the pack
##   --heatmap             start with the coverage heat map on
##   --height-tool         start with the height tool unlocked
##   --chain               start with the measuring chain in hand
##   --player-at=<x>,<z>   start the player at this spot
##   --distance=<metres>   start with the camera this far away
##   --yaw=<deg> --pitch=<deg>   start with the camera at this angle
##   --set=<setting>:<value>  change one of the tuning panel's numbers (RevealSettings) for this run
##   --gpu-time            print how long the graphics card takes for a frame, then quit
##   --screenshot=<file>   save a PNG after a moment, then quit
##   --save-file=<path>    load and save the game there. Without it, runs with any of these options
##                         never load or save, so they can't touch the real saved game (SaveGame)

## Clicking within this distance of a station takes it down (testing mode only).
@export var pick_radius: float = 2.5

var _screenshot_wait: float = 0.0
var _menu := GameMenu.new()
var _fog := WhiteFog.new()
var _kit := ToolKit.new()
var _day := DayNight.new()
var _torch := Torch.new()
var _scope := Scope.new()
var _moves := AutoMoves.new()
var _conversation := Conversation.new()

@onready var _world: PlaceholderWorld = $World
@onready var _rig: CameraRig = $CameraRig
@onready var _sun: DirectionalLight3D = $Sun
@onready var _player: Player = $Player
@onready var _chain: MeasuringChain = $MeasuringChain
@onready var _bag: StakeBag = $StakeBag
@onready var _sight: ClinometerSight = $ClinometerSight
@onready var _staff: SightingStaff = $SightingStaff
@onready var _tool_bar: CanvasLayer = $ToolBar
@onready var _journal: Journal = $Journal
@onready var _bubble: SpeechBubble = $SpeechBubble


## The player moves in steps with the physics; showing them in between keeps the view smooth on fast
## screens. Nothing else needs it. Switched on before the world is made: turned on after, in the same
## frame, Godot 4.8 draws everything just placed in a pile at the world's origin.
func _enter_tree() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	get_tree().physics_interpolation = true


func _ready() -> void:
	_update_distance()
	_player.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	_player.place(Vector3(2, 0.5, 4))
	_player.view = _rig
	_player.face(PI)  # facing north across the square, away from the camera
	_rig.follow = _player
	_rig.snap_to_follow()
	_capture_mouse(true)

	add_child(_kit)
	_kit.changed.connect(_show_tripod)
	_kit.mounted_changed.connect(_on_mounted_changed)
	_kit.sent_home.connect(_tool_bar.show_sent_home)
	_chain.kit = _kit
	_chain.player = _player
	_chain.ground_height = _world.height_at
	_sight.rig = _rig
	_chain.sight = _sight
	# The walking camera holds still while the player looks through the clinometer.
	_sight.opened.connect(_set_rig_active.bind(false))
	_sight.closed.connect(_set_rig_active.bind(true))
	_bag.player = _player
	_bag.chain = _chain
	_staff.player = _player
	_staff.rig = _rig
	_staff.ground_height = _world.footing_at
	_torch.player = _player
	add_child(_torch)
	_staff.torch = _torch
	_staff.kit = _kit
	_scope.player = _player
	_scope.rig = _rig
	_scope.kit = _kit
	_scope.can_open = _can_look_far
	_scope.opened.connect(_set_rig_active.bind(false))
	_scope.closed.connect(_set_rig_active.bind(true))
	add_child(_scope)
	_staff.opened.connect(_set_rig_active.bind(false))
	_staff.closed.connect(_set_rig_active.bind(true))
	_staff.stands_over.connect(func(station: int) -> void: $StationMarkers.hidden_station = station)
	_bag.staff = _staff
	_tool_bar.setup(_chain, _bag, _staff, _scope)
	_journal.setup(_chain, _staff, _world.grandfather, _kit)
	_journal.play_camera = _play_camera
	_journal.night = _day.night
	_journal.page_light = _page_light
	_journal.torch_wanted.connect(_torch.toggle)
	_journal.talking = _conversation.is_active
	_journal.opened.connect(func() -> void:
		_scope.close()  # before the camera sets off
		_tool_bar.visible = false
		_bubble.offset = Vector2(0, 100000))  # whatever is being said waits out of sight
	_journal.closed.connect(func() -> void:
		_tool_bar.visible = true
		_bubble.offset = Vector2.ZERO)
	_world.chest.opened.connect(_journal.show_chest)

	_fog.player = _player
	_fog.staff = _staff
	_fog.scope = _scope
	_fog.too_low = PlaceholderWorld.WATER_LEVEL - 0.8
	_fog.home = _player.global_position
	_fog.environment = ($WorldEnvironment as WorldEnvironment).environment
	_fog.can_offer = func() -> bool: return not (_chain.is_sighting() or _staff.is_open() or _scope.is_open() or _conversation.is_active())
	_fog.went_back.connect(func() -> void:
		_chain.unhook()
		_rig.snap_to_follow.call_deferred())
	add_child(_fog)
	_day.light = _sun
	_day.environment = _fog.environment
	_day.fog = _fog
	if not OS.get_cmdline_user_args().is_empty():
		_day.held = true
		_day.hour = 13.0
	add_child(_day)
	_conversation.bubble = _bubble
	_conversation.player = _player
	add_child(_conversation)
	for person: Talker in _world.folk:
		_conversation.listen_to(person)

	var grandfather := _world.grandfather
	grandfather.player = _player
	grandfather.drew.connect(_journal.show_tool)
	_chain.reading_taken.connect(grandfather.on_reading_taken)
	_chain.hanging_triangle_closed.connect(grandfather.on_hanging_triangle_closed)
	_world.clinometer.picked_up.connect(grandfather.on_tool_found)
	_staff.sight_taken.connect(grandfather.on_staff_sighted)
	_torch.went_dark.connect(grandfather.on_torch_dark)
	grandfather.has_scope_on = func() -> bool: return _staff.power() > 1.0
	grandfather.can_rest = _day.can_rest
	grandfather.rest_wanted.connect(_rest_by.bind(grandfather))
	for lamp: Lamp in _world.lamps:
		lamp.can_rest = func() -> bool: return _day.can_rest() and not (_chain.active or _staff.active)
		lamp.rest_wanted.connect(_rest)

	SurveyMap.changed.connect(_update_sky)
	SurveyMap.changed.connect(_update_distance)
	SurveyMap.reset()
	# Wait for the island's collision to be registered before checking lines of sight.
	await get_tree().physics_frame
	await get_tree().physics_frame
	_add_town_map()
	_start_game()
	if OS.is_debug_build():
		_handle_test_args()


## Pick up the saved game, then show the title page (or go straight into the game). The order
## matters: the people before the survey, so they don't take what they've already seen for news.
func _start_game() -> void:
	var save := SaveGame.new()
	save.path = SaveGame.path_for_this_run()
	save.parts = {"clinometer": _world.clinometer, "farmer": _world.farmer,
			"grandfather": _world.grandfather, "survey": SurveyMap, "tools": _kit, "player": _player, "fog": _fog, "camera": _rig, "day": _day, "torch": _torch, "scene": self}
	add_child(save)
	var tuning := get_node_or_null(^"RevealTuningPanel") as RevealTuningPanel
	if tuning != null and tuning.is_queued_for_deletion():
		tuning = null  # a released build
	if tuning != null:
		tuning.add_stand_ins(_kit)
		tuning.add_clock(_day)
		_moves.player = _player
		_moves.rig = _rig
		_moves.can_start = _can_be_led
		add_child(_moves)
		tuning.add_moves(_moves)
	add_child(_menu)
	_menu.setup(save, tuning)
	_menu.opened.connect(func() -> void: _tool_bar.visible = _menu.page == GameMenu.Page.TUNING)
	_menu.closed.connect(func() -> void:
		_tool_bar.visible = true
		_capture_mouse(true))
	var loaded := save.load_game()
	if _starts_on_title():
		_menu.open_title(loaded)
	else:
		save.begin()
	SaveGame.skip_title = false


## Whether AutoMoves can walk the player about: not while they're in the middle of something.
func _can_be_led() -> bool:
	return _rig.is_processing() and _chain.anchor < 0 and not (_chain.is_sighting() or _staff.is_open() or _conversation.is_active() or _fog.is_fading())


## Whether the player can raise the scope: with the chain or the alidade in hand too, but not while looking
## through something else.
func _can_look_far() -> bool:
	return _rig.is_processing() and not (_player.led or _chain.is_sighting() or _staff.is_open() or _conversation.is_active() or _fog.is_fading())


func _starts_on_title() -> bool:
	var args := OS.get_cmdline_user_args()
	if SaveGame.skip_title:
		return false
	return args.has("--title") or (args.is_empty() and DisplayServer.get_name() != "headless")


## For SaveGame: which tool is in hand. The chain comes back unhooked.
func save_state() -> Dictionary:
	return {"in_hand": "chain" if _chain.active else "staff" if _staff.active else "", "looked_at": _journal.last_view()}


func load_state(state: Dictionary) -> void:
	_chain.active = state.get("in_hand", "") == "chain"
	_staff.active = state.get("in_hand", "") in ["staff", "groma"] and _kit.mounted == &"staff"
	_journal.set_last_view(clampi(state.get("looked_at", 0), 0, Journal.View.size() - 1) as Journal.View)


## The camera the game is being seen through: walking, or through a tool.
func _play_camera() -> Camera3D:
	if _staff.is_open():
		return _staff.get_node(^"Camera") as Camera3D
	return _sight.get_node(^"Camera") as Camera3D if _chain.is_sighting() else _rig.camera


## What the map and the journal are read by: daylight, moonlight, or the torch or a lamp.
func _page_light() -> Color:
	var by_flame := _torch.burning()
	for lamp: Lamp in _world.lamps:
		if lamp.lights(_player.global_position):
			by_flame = 1.0
	var s := SurveyMap.settings
	return DayMath.page_light(_day.night(), by_flame, s.page_moonlight, s.page_torchlight, s.page_torch_warmth)


## The tripod is on the pack once the player has one, unless it's in their hands.
func _show_tripod() -> void:
	_player.pack.has_tripod = _kit.has_tripod() and (not _staff.active or _staff.aside)
	_player.pack.mounted = _kit.mounted


## Something else is on the tripod now: a tool that was in use on it is put away.
func _on_mounted_changed() -> void:
	if _kit.mounted != &"staff":
		_staff.active = false
	if _kit.mounted != &"clinometer" and _chain.is_sighting():
		_sight.close()
	_show_tripod()


## The town's founding triangle: its three corner markers are stations 0, 1 and 2, the
## known points every survey starts from.
func _add_town_map() -> void:
	for corner: Vector2 in PlaceholderWorld.FOUNDING_CORNERS:
		SurveyMap.add_station(_world.ground_point(corner.x, corner.y), true)


## The sky shows from straight up down to an angle set by how much of the map is done.
func _update_sky() -> void:
	var env := ($WorldEnvironment as WorldEnvironment).environment
	var material := env.sky.sky_material as ShaderMaterial if env.sky != null else null
	if material != null:
		var s := SurveyMap.settings
		material.set_shader_parameter(&"reveal_elevation", SurveyMath.sky_reveal_elevation(SurveyMap.sky_completion()))
		material.set_shader_parameter(&"edge_softness", deg_to_rad(maxf(s.sky_edge_blend, 0.1)))
		material.set_shader_parameter(&"pencil_strength", s.sky_pencil_line)
		material.set_shader_parameter(&"fade_power", s.sky_fade)


## The light blur of the far distance, in every view (RevealSettings "Distance"), and how much of the
## haze is left: like the sky, it clears as the map is completed. The reveal shaders draw it.
func _update_distance() -> void:
	var s := SurveyMap.settings
	RenderingServer.global_shader_parameter_set(&"reveal_haze_strength", s.haze_now(SurveyMap.sky_completion()))
	var world := $WorldEnvironment as WorldEnvironment
	if s.far_blur <= 0.0:
		world.camera_attributes = null
		return
	var eye := world.camera_attributes as CameraAttributesPractical
	if eye == null:
		eye = CameraAttributesPractical.new()
		world.camera_attributes = eye
	eye.dof_blur_far_enabled = true
	eye.dof_blur_far_distance = s.far_blur_start
	eye.dof_blur_far_transition = 60.0
	eye.dof_blur_amount = s.far_blur


func _physics_process(_delta: float) -> void:
	if not _player.led:
		SurveyMap.meet_landmarks(_player.global_position, MeasuringChain.STAKE_PICK_RADIUS)
	var target := _interactable_in_reach()
	var offer := target.prompt() if target != null else ""
	if _conversation.is_active():
		offer = "Ask      [W S / left stick]  Choose      [X / B]  Leave"
	_tool_bar.show_interaction(offer)


func _set_rig_active(on: bool) -> void:
	_rig.set_process(on)
	_rig.set_process_unhandled_input(on)


## The nearest person or thing the "use" button would act on, or null. With the
## chain hooked up and a stake or marker underfoot, the button belongs to the chain.
func _interactable_in_reach() -> Interactable:
	if _chain.is_sighting() or _staff.is_open() or _scope.is_open() or _conversation.is_active() or _fog.is_fading():
		return null
	var here := _player.global_position
	if _chain.anchor >= 0 and SurveyMap.nearest_station(here, MeasuringChain.STAKE_PICK_RADIUS) >= 0:
		return null
	var best: Interactable = null
	for node: Node in get_tree().get_nodes_in_group(Interactable.GROUP):
		var candidate := node as Interactable
		if candidate == _world.grandfather and _world.grandfather.is_following() and _chain.anchor >= 0:
			continue  # he's never far off, and the button is for the chain
		if candidate.can_interact(here) and (best == null or candidate.distance_to(here) < best.distance_to(here)):
			best = candidate
	return best


## Game-level input: the tool buttons, and the mouse cursor.
## The cursor is captured for mouse look while playing; the game menu (Esc) frees it, and with the
## tuning panel open, clicking the game view captures it again.
func _unhandled_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		if click.button_index == MOUSE_BUTTON_LEFT and SurveyMap.tap_places_stations:
			_place_or_remove_station_at(click.position)  # testing mode
		elif click.button_index == MOUSE_BUTTON_LEFT:
			_capture_mouse(true)
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed(&"torch"):
		_torch.toggle()
		get_viewport().set_input_as_handled()
	elif _fog.is_fading():
		return
	elif event.is_action_pressed(&"look_far"):
		if _kit.home.has(&"scope"):
			_tool_bar.show_left_home(&"scope")
		_scope.open()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"tool_toggle"):
		_next_tool()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"tool_use"):
		var target := _interactable_in_reach()
		if target is Talker:
			_conversation.start(target as Talker)
		elif target != null:
			target.interact()
		elif _staff.active:
			_staff.use()
		else:
			_chain.use()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"tool_sight"):
		_chain.start_sighting()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"pull_stake"):
		_bag.pull_up()
		get_viewport().set_input_as_handled()


## Until morning. The time passes while nothing can be seen.
func _rest(and_then: Callable = Callable()) -> void:
	_fog.fade_through(func() -> void:
		_day.wake()
		if and_then.is_valid():
			and_then.call(), 1.0)


func _rest_by(grandfather: Grandfather) -> void:
	await get_tree().create_timer(1.6, false).timeout  # time to read what he says
	_conversation.end()
	_rest(func() -> void: grandfather.said.emit(Grandfather.MORNING))


## Empty hands, then the chain, then the alidade (if that's what is on the tripod), then empty hands again.
## The clinometer is used from the chain's end, with the chain still in hand.
func _next_tool() -> void:
	if _chain.active:
		_chain.active = false
		_staff.active = _kit.mounted == &"staff"
	elif _staff.active:
		_staff.active = false
	else:
		_chain.active = true


func _capture_mouse(on: bool) -> void:
	# Screenshot runs leave the cursor alone so they don't grab the developer's mouse.
	if on and _is_screenshot_run():
		return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE


func _is_screenshot_run() -> bool:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--screenshot="):
			return true
	return false


## Testing only ("Tap places stations" in the tuning panel): click the ground to put a
## station there, or click near one to take it away.
func _place_or_remove_station_at(screen_position: Vector2) -> void:
	var hit: Variant = _ground_under(screen_position)
	if hit == null:
		return
	var existing := SurveyMap.nearest_station(hit, pick_radius)
	if existing >= 0:
		SurveyMap.remove_station(existing)
	else:
		SurveyMap.add_station(hit)


func _ground_under(screen_position: Vector2) -> Variant:
	var cam := _rig.camera
	return _world.raycast_ground(cam.project_ray_origin(screen_position), cam.project_ray_normal(screen_position))


func _handle_test_args() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--demo-survey":
			_add_demo_survey()
		elif arg == "--demo-farm":
			_add_demo_farm_survey()
		elif arg == "--demo-hut":
			_add_demo_hut_survey()
		elif arg == "--demo-river":
			_add_demo_river_survey()
		elif arg.begins_with("--staff"):
			SurveyMap.set_staff(true)
			_kit.mount(&"staff")
			var options := arg.trim_prefix("--staff").trim_prefix("=").split(",")
			await get_tree().process_frame
			_staff.active = true
			_staff.use()
			_staff.look(-rad_to_deg(wrapf(deg_to_rad(-float(options[0])) - _staff._yaw, -PI, PI)), 0.0)
			if options.has("note"):
				await get_tree().create_timer(SightingStaff.EASE_TIME + 0.1).timeout
				_staff.take_sight()
		elif arg.begins_with("--spoil="):
			var faults := {"slack": SurveyMath.ReadingFault.SLACK, "bent": SurveyMath.ReadingFault.BENT, "slope": SurveyMath.ReadingFault.SLOPE,
					"aim": SurveyMath.ReadingFault.AIM, "hump": SurveyMath.ReadingFault.HUMP, "blocked": SurveyMath.ReadingFault.BLOCKED}
			_world.grandfather.on_reading_taken(faults.get(arg.trim_prefix("--spoil="), SurveyMath.ReadingFault.NONE))
		elif arg.begins_with("--sight="):
			var parts := arg.trim_prefix("--sight=").split_floats(",")
			SurveyMap.set_height_tool(true)
			_kit.mount(&"clinometer")
			_chain.active = true
			_chain.hook(int(parts[0]))
			var stand := SurveyMap.positions[int(parts[1])]
			_player.place(stand + Vector3(0, 0.05, 0))
			_chain.start_sighting()
			var off := parts[2] if parts.size() > 2 else 0.0
			_sight.aim(0.0, rad_to_deg(SurveyMath.elevation_angle(stand, SurveyMap.positions[int(parts[0])])) + off)
		elif arg == "--talk":
			_conversation.start(_world.grandfather)
		elif arg == "--sketch":
			SurveyMap.set_staff(true)
			_world.grandfather.interact.call_deferred()
		elif arg == "--walk":
			_world.grandfather.choose(&"come")
		elif arg.begins_with("--page="):
			SurveyMap.set_staff(true)
			SurveyMap.set_height_tool(true)
			_world.grandfather.know_everything()
			_journal.show_tool.call_deferred(StringName(arg.trim_prefix("--page=")))
		elif arg == "--talk=farmer":
			_conversation.start(_world.farmer)
		elif arg.begins_with("--wait="):
			_screenshot_wait = float(arg.trim_prefix("--wait="))
		elif arg.begins_with("--hook="):
			_chain.active = true
			_chain.hook(int(arg.trim_prefix("--hook=")))
		elif arg == "--pulling":
			# Every tick, as a window losing focus lets go of everything.
			get_tree().physics_frame.connect(func() -> void: Input.action_press(&"chain_pull"))
		elif arg.begins_with("--hour="):
			_day.hour = float(arg.trim_prefix("--hour="))
		elif arg.begins_with("--time-runs"):
			_day.held = false
			_day.speed = maxf(float(arg.trim_prefix("--time-runs").trim_prefix("=")), 1.0)
		elif arg == "--torch":
			_torch.lit = true
		elif arg == "--rest":
			_rest()
		elif arg == "--before-founding":
			SurveyMap.set_founding_drawn(false)
		elif arg == "--open-map":
			_journal.show_view.call_deferred(Journal.View.MAP)
		elif arg == "--view=chest":
			_journal.show_chest.call_deferred()
		elif arg.begins_with("--view="):
			_journal.show_view.call_deferred({"journal": Journal.View.JOURNAL, "map": Journal.View.MAP, "pack": Journal.View.PACK}[arg.trim_prefix("--view=")])
		elif arg.begins_with("--press="):
			_press_all(arg.trim_prefix("--press=").split(","))
		elif arg == "--height-tool":
			SurveyMap.set_height_tool(true)
		elif arg == "--chain":
			_chain.active = true
		elif arg.begins_with("--player-at="):
			var xz := arg.trim_prefix("--player-at=").split(",")
			_player.place(_world.ground_point(float(xz[0]), float(xz[1])) + Vector3(0, 0.5, 0))
			_rig.snap_to_follow()
		elif arg.begins_with("--distance="):
			SurveyMap.settings.camera_distance = float(arg.trim_prefix("--distance="))
			_rig.snap_to_follow()
		elif arg.begins_with("--yaw="):
			_rig.yaw_degrees = float(arg.trim_prefix("--yaw="))
			_rig.snap_to_follow()
		elif arg.begins_with("--pitch="):
			_rig.pitch_degrees = float(arg.trim_prefix("--pitch="))
			_rig.snap_to_follow()
		elif arg.begins_with("--complete="):
			SurveyMap.set_completion_override(float(arg.trim_prefix("--complete=")) / 100.0)
		elif arg.begins_with("--pull="):
			SurveyMap.pull_up_stake(int(arg.trim_prefix("--pull=")))
		elif arg.begins_with("--tune"):
			_menu.open_tuning.call_deferred()
			($RevealTuningPanel as RevealTuningPanel).show_tab.call_deferred(arg.trim_prefix("--tune").trim_prefix("="))
		elif arg.begins_with("--auto="):
			_moves.start.call_deferred(StringName(arg.trim_prefix("--auto=")))
		elif arg == "--menu":
			_menu.open_pause.call_deferred()
		elif arg == "--map-all":
			SurveyMap.set_debug_map_all(true)
		elif arg == "--show-all":
			SurveyMap.set_debug_show_all(true)
		elif arg == "--cartographer":
			SurveyMap.set_cartographer_mode(true)
		elif arg.begins_with("--zoom-map"):
			var factor := float(arg.trim_prefix("--zoom-map=")) if arg.contains("=") else 3.0
			_journal.zoom_map.call_deferred(factor)
		elif arg.begins_with("--set="):
			var parts := arg.trim_prefix("--set=").split(":")
			SurveyMap.settings.set(parts[0], parts[1] == "true" if typeof(SurveyMap.settings.get(parts[0])) == TYPE_BOOL else float(parts[1]))
			SurveyMap.settings_changed()
		elif arg == "--gpu-time":
			_print_gpu_time_and_quit()
		elif arg == "--has-scope":
			SurveyMap.set_scope(true)
		elif arg.begins_with("--scope"):
			SurveyMap.set_scope(true)
			_look_far.call_deferred(arg.trim_prefix("--scope").trim_prefix("=").split_floats(","))
		elif arg == "--carry":
			SurveyMap.set_staff(true)
			_kit.mount(&"staff")
			_staff.active = true
		elif arg == "--stand-ins":
			for tool: StringName in ToolKit.TOOLS:
				if ToolKit.TOOLS[tool]["stand_in"]:
					_kit.set_stand_in(tool, true)
		elif arg.begins_with("--mount="):
			var tool := StringName(arg.trim_prefix("--mount="))
			if tool == &"staff":
				SurveyMap.set_staff(true)
			elif tool == &"clinometer":
				SurveyMap.set_height_tool(true)
			_kit.mount(tool)
		elif arg == "--heatmap":
			SurveyMap.set_heat_map(true)
		elif arg.begins_with("--screenshot="):
			_save_screenshot_and_quit(arg.trim_prefix("--screenshot="))


func _look_far(way: PackedFloat64Array) -> void:
	_scope.open()
	_scope.look(rad_to_deg(wrapf(_scope._yaw - deg_to_rad(-way[0]), -PI, PI)), way[1] if way.size() > 1 else 0.0)


## Six pictures of what happens next, 0.08 s apart.
func _film() -> void:
	var frames: Array[Image] = []
	for i: int in 6:
		await get_tree().create_timer(0.08).timeout
		await RenderingServer.frame_post_draw
		frames.append(get_viewport().get_texture().get_image())
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--screenshot="):
			for i: int in frames.size():
				frames[i].save_png("%s-%d.png" % [arg.trim_prefix("--screenshot=").trim_suffix(".png"), i])


func _press_all(names: PackedStringArray) -> void:
	await get_tree().create_timer(0.9).timeout
	for named: String in names:
		var what := named.trim_prefix("film:")
		for down: bool in [true, false]:
			var event: InputEvent
			if what.begins_with("joy"):
				event = InputEventJoypadButton.new()
				event.button_index = int(what.trim_prefix("joy"))
				event.pressed = down
			elif what.begins_with("click") or what.begins_with("wheel"):
				event = InputEventMouseButton.new()
				event.button_index = MOUSE_BUTTON_LEFT if what.begins_with("click") else MOUSE_BUTTON_WHEEL_UP
				event.position = Vector2(float(what.substr(5).get_slice("x", 0)), float(what.get_slice("x", 1)))
				event.global_position = event.position
				event.pressed = down
			elif what != "wait":
				event = InputEventKey.new()
				event.physical_keycode = OS.find_keycode_from_string(what)
				event.keycode = event.physical_keycode
				event.pressed = down
			if event != null:
				Input.parse_input_event(event)
			if down and named != what:
				await _film()
			await get_tree().create_timer(0.12).timeout
		if what in ["Tab", "I", "Q", "E", "wait"] or what in ["joy4", "joy9", "joy10", "joy11"]:
			await get_tree().create_timer(0.8).timeout


## A small survey west of the square, for screenshots:
## stake 3 is measured well from founding corners 0 and 2 (fixed: a mapped triangle);
## stake 4 is measured well from corner 0 but read with a slack chain from stake 3.
func _add_demo_survey() -> void:
	var p := SurveyMap.add_station(_world.ground_point(-24, 4))
	var q := SurveyMap.add_station(_world.ground_point(-26, -12))
	for pair: Vector2i in [Vector2i(0, p), Vector2i(2, p), Vector2i(0, q)]:
		var a := SurveyMap.positions[pair.x]
		var b := SurveyMap.positions[pair.y]
		SurveyMap.record_measurement(pair.x, pair.y, snappedf(a.distance_to(b), 0.1))
	var slack := SurveyMap.positions[p].distance_to(SurveyMap.positions[q])
	SurveyMap.record_measurement(p, q, SurveyMath.chain_reading(
			PackedVector3Array([SurveyMap.positions[p], SurveyMap.positions[q]]), false, SurveyMath.sag_error(slack)))


## Map the farm road with nothing but the chain.
func _add_demo_farm_survey() -> void:
	var first := SurveyMap.add_station(_world.ground_point(-4, 6))
	_demo_measure(0, first)
	_demo_measure(2, first)
	var second := SurveyMap.add_station(_world.ground_point(6, 5))
	_demo_measure(1, second)
	_demo_measure(first, second)
	_add_demo_strip(_world.farmer_route(), 4, first, second)


## Map the way to Grandfather's old hut: across the river to two stakes driven on the far bank,
## placed with the staff, then on with the chain.
func _add_demo_hut_survey() -> void:
	var far := _add_demo_river_survey(2)
	var ends := _add_demo_strip(_world.hut_route(), 5, far[1], far[0])
	# Then off the road, round the table.
	var by_table := PlaceholderWorld.CLINOMETER_AT
	for offset: Vector2 in [Vector2(0.5, 3), Vector2(-0.5, -3), Vector2(-2.5, 3.5)]:
		var stake := _demo_stake(by_table + offset)
		_demo_measure(ends.x, stake)
		_demo_measure(ends.y, stake)
		ends = Vector2i(ends.y, stake)


## Map the west road down to the river with the chain, walk over and drive one or two stakes
## on the far bank, and place them with the staff, each from two spots that line up with a stake on
## this bank and the far one. Returns the far stakes.
func _add_demo_river_survey(count: int = 1) -> Array[int]:
	SurveyMap.set_staff(true)
	var first := SurveyMap.add_station(_world.ground_point(-24, 4))
	_demo_measure(0, first)
	_demo_measure(2, first)
	var second := SurveyMap.add_station(_world.ground_point(-24, 14))
	_demo_measure(2, second)
	_demo_measure(first, second)
	var ends := _add_demo_strip(_world.river_route(), 14, first, second)
	# Two more stakes at the water, one each side of the road.
	var up := _demo_stake_from(ends, _world.bridge_point(-16, -7))
	var down := _demo_stake_from(ends, _world.bridge_point(-16, 8))
	_demo_measure(up, down)
	var over: Array[int] = []
	for k: int in count:
		var far := _world.bridge_point(16.0, 0.5) if count == 1 else _world.bridge_point(18.0, 7.0 if k == 0 else -7.0)
		var target := _demo_stake(Vector2(far.x, far.z))
		over.append(target)
		for ahead: int in [up, down]:
			# Straight back from it through this stake, where the two line up.
			var from := SurveyMap.positions[ahead]
			var back := (from - far).normalized() * 7.0
			var stand := _demo_stake_from(Vector2i(up, down), from + back)
			SurveyMap.record_sighting(stand, ahead, target, 0)
	return over


## A stake measured from two others.
func _demo_stake_from(others: Vector2i, at: Vector3) -> int:
	var stake := _demo_stake(Vector2(at.x, at.z))
	_demo_measure(others.x, stake)
	_demo_measure(others.y, stake)
	return stake


## A narrow strip of triangles along a route, carrying on from two fixed stations. Every
## reading is taken the way the chain takes it (over the ground, and only where nothing is
## in the way, sighting the slope once there's a clinometer), so this also checks the route
## can really be mapped with one bag of stakes. Returns the last two stations.
func _add_demo_strip(route: PackedVector2Array, from_point: int, before: int, last: int) -> Vector2i:
	var side := 1.0
	var at := from_point
	while true:
		var spot := _strip_spot(route, at, side)
		# Path points are about 1.5 m apart: a stake every 6 m or so, on alternate sides, or
		# closer where a hump would spoil the readings.
		for closer: int in 3:
			var ground := _world.ground_point(spot.x, spot.y)
			if _demo_leg_is_good(SurveyMap.positions[before], ground) and _demo_leg_is_good(SurveyMap.positions[last], ground):
				break
			at -= 1
			spot = _strip_spot(route, at, side)
		side = -side
		var stake := _demo_stake(spot)
		_demo_measure(before, stake)
		_demo_measure(last, stake)
		before = last
		last = stake
		if at >= route.size() - 1:
			break
		at = mini(at + 4, route.size() - 1)
	return Vector2i(before, last)


func _strip_spot(route: PackedVector2Array, at: int, side: float) -> Vector2:
	var along := (route[at] - route[at - 1]).normalized()
	var spot := route[at] + Vector2(-along.y, along.x) * 2.5 * side
	return spot + along * 2.0 if at == route.size() - 1 else spot  # a little past the end, to close round it

## Drive a stake, pulling up the oldest one if the bag is empty.
func _demo_stake(spot: Vector2) -> int:
	if SurveyMap.stakes_in_hand() == 0:
		for station: int in SurveyMap.station_count():
			if SurveyMap.pull_up_stake(station):
				break
	return SurveyMap.add_station(_world.ground_point(spot.x, spot.y))


func _demo_measure(a: int, b: int) -> void:
	var length := _demo_length(SurveyMap.positions[a], SurveyMap.positions[b])
	if length < 0.0:
		push_warning("Demo survey: can't measure from station %d to %d" % [a, b])
		return
	SurveyMap.record_measurement(a, b, snappedf(length, 0.1), length)


func _demo_leg_is_good(a: Vector3, b: Vector3) -> bool:
	var length := _demo_length(a, b)
	return length >= 0.0 and SurveyMath.is_good_reading(length, a, b, SurveyMap.settings.measure_tolerance_percent)


## What a careful player would measure between two places on the ground: the chain tight, and
## the slope sighted if there's a clinometer. -1 if something is in the way of the chain
## or the sight line, or it's too far.
func _demo_length(a: Vector3, b: Vector3) -> float:
	var up := Vector3(0, MeasuringChain.MEASURE_HEIGHT, 0)
	var query := PhysicsRayQueryParameters3D.create(a + up, b + up, 1)
	var terrain := _world.get_node(^"Terrain").get_child(0) as StaticBody3D
	query.exclude = [terrain.get_rid()]  # the chain lies over the ground; only things on it block it
	var space := get_world_3d().direct_space_state
	if not space.intersect_ray(query).is_empty() or SurveyMath.ground_distance(a, b) > SurveyMap.settings.chain_length:
		return -1.0
	var angle := SurveyMath.NOT_SIGHTED
	if SurveyMap.height_tool:
		var mark := Vector3(0, SurveyMap.MARK_HEIGHT, 0)
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(b + mark, a + mark, 1)).is_empty():
			return -1.0
		angle = SurveyMath.elevation_angle(b, a)
	var path := SurveyMath.drape_over_ground(PackedVector3Array([a + up, b + up]), _world.height_at, MeasuringChain.GROUND_CLEARANCE)
	return SurveyMath.flat_distance(SurveyMath.chain_length_along(path, true, 0.0), angle)

## The average over 300 frames, once things have settled.
func _print_gpu_time_and_quit() -> void:
	var view := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	for i: int in 120:
		await get_tree().process_frame
	var total := 0.0
	for i: int in 300:
		await get_tree().process_frame
		total += RenderingServer.viewport_get_measured_render_time_gpu(view)
	print("GPU time: %.2f ms a frame at %s" % [total / 300.0, get_window().size])
	get_tree().quit()


func _save_screenshot_and_quit(path: String) -> void:
	if _screenshot_wait > 0.0:
		await get_tree().create_timer(_screenshot_wait).timeout
	for i: int in 30:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	if _menu.page == GameMenu.Page.TUNING:
		($RevealTuningPanel as RevealTuningPanel).picture().save_png(path.trim_suffix(".png") + "-tuning.png")
	get_tree().quit()
