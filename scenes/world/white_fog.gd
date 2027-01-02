class_name WhiteFog
extends CanvasLayer
## What the white does to people out in it (DESIGN.md, "Lost in the white"):
## - In unmapped land only people, animals and the player's stakes show, and they sink into the
##   white with distance (group FADES).
## - Stakes and stones fade out near the distance the eye can make them out at, on any land and in
##   every view (SightingStaff.shows), so one that can be seen can be sighted.
## - Away from mapped land a white fog closes in, until even mapped land is out of sight.
## - After a while out there, the player is offered the way back to where they last stood on land
##   that shows. It's only an offer: walking out by themselves works too.
## Distances are in the tuning panel's White tab.

signal went_back

const FADES: StringName = &"fades_in_white"
## People and what they hold up: out to their own distance they show even through thick fog.
const THROUGH_FOG: StringName = &"shows_through_fog"
## Seconds the "go back" button is held.
const HOLD_SECONDS: float = 0.8
const FADE_SECONDS: float = 0.6

## Set by the scene.
var player: Player
var environment: Environment
var staff: SightingStaff
var scope: Scope
## Whether going back can be offered now (no tool being looked through, nobody being talked to).
var can_offer: Callable

## Below this height the player is in the water, or has fallen out of the world. Set by the scene.
var too_low: float = -INF
## Where they go back to if they've never stood on land that shows.
var home := Vector3.ZERO

## Where the player last stood on land that shows, or INF if nowhere yet.
var _last_shown := Vector3.INF
var _thickness: float = 0.0  # of the fog, 0..1
var _wanted: float = 0.0
var _lost_for: float = 0.0
var _held: float = 0.0
var _going: bool = false
var _check_in: float = 0.0
var _power: float = 1.0  # of the scope, last frame
## For each thing in FADES, by instance id: [where it was, whether that's land that shows].
var _on_shown_land: Dictionary = {}
var _sheet := ColorRect.new()
var _offer := Label.new()


func _ready() -> void:
	layer = 4  # under the speech bubble
	_sheet.color = Color(1, 1, 1, 0)
	_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sheet)
	_offer.text = "[Hold B / D-pad left]  Go back to where you last knew the way"
	_offer.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_offer.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_offer.offset_top = -120.0
	_offer.offset_bottom = -96.0
	_offer.add_theme_font_size_override("font_size", 18)
	_offer.add_theme_color_override("font_color", Color(0.12, 0.1, 0.08))
	_offer.add_theme_color_override("font_outline_color", Color(1, 0.98, 0.92))
	_offer.add_theme_constant_override("outline_size", 8)
	_offer.visible = false
	add_child(_offer)
	for person: Node in get_tree().get_nodes_in_group(THROUGH_FOG):
		_keep_out_of_fog(person)
	SurveyMap.changed.connect(func() -> void:
		_on_shown_land.clear()
		_check_in = 0.0)
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_light_energy = 1.0
	environment.fog_sun_scatter = 0.0
	environment.fog_aerial_perspective = 0.0
	environment.fog_depth_curve = 1.0


## The colour blank paper is now (DayNight, which colours the fog itself to match).
func set_colour(colour: Color) -> void:
	_sheet.color = Color(colour, _sheet.color.a)


## Whether everything is hidden for a moment (fade_through).
func is_fading() -> bool:
	return _going


## For SaveGame.
func save_state() -> Dictionary:
	return {"last_shown": _last_shown} if _last_shown.is_finite() else {}


func load_state(state: Dictionary) -> void:
	_last_shown = state.get("last_shown", Vector3.INF)


## Whether the player has been out in the thick of it long enough to be offered the way back.
func is_lost() -> bool:
	return _lost_for >= SurveyMap.settings.lost_seconds and _last_shown.is_finite()


func _physics_process(delta: float) -> void:
	if player == null:
		return
	if player.global_position.y < too_low and not _going:
		if not _last_shown.is_finite():
			_last_shown = home
		go_back()
	_check_in -= delta
	if _check_in <= 0.0:
		_check_in = 0.25
		_look_round()
	_lost_for = _lost_for + delta if _wanted >= 0.9 else 0.0
	_offer.visible = is_lost() and not _going and can_offer.call()
	_held = _held + delta if _offer.visible and Input.is_action_pressed(&"go_back") else 0.0
	if _held >= HOLD_SECONDS:
		go_back()


## A few times a second is enough for this.
func _look_round() -> void:
	var s := SurveyMap.settings
	var away := SurveyMap.distance_from_shown_land(player.global_position)
	_wanted = smoothstep(s.white_fog_starts, s.white_fog_starts + s.white_fog_thickens, away)
	if player.led:
		pass  # a test is walking them about: it finds nothing and isn't where they've been
	elif away <= 0.0 and player.is_on_floor():
		_last_shown = player.global_position
	if not player.led:
		SurveyMap.find_stones(player.global_position, s.find_distance)
	for thing: Node in get_tree().get_nodes_in_group(FADES):
		var at := (thing as Node3D).global_position
		var known: Array = _on_shown_land.get(thing.get_instance_id(), [])
		if known.is_empty() or not at.is_equal_approx(known[0]):  # it's slow, so only when it moves
			_on_shown_land[thing.get_instance_id()] = [at, SurveyMap.distance_from_shown_land(at) <= 0.0]


func _process(delta: float) -> void:
	if player == null:
		return
	var s := SurveyMap.settings
	_thickness = lerpf(_thickness, _wanted, 1.0 - exp(-2.0 * delta))
	environment.fog_enabled = _thickness > 0.005
	environment.fog_density = _thickness
	environment.fog_sky_affect = _thickness
	# Through the scope, or the alidade with it, everything is made out as if it were that much nearer.
	var looking := scope != null and scope.is_open()
	var power := scope.power() if looking else staff.power() if staff != null and staff.is_open() else 1.0
	if power > 1.0 or _power > 1.0:
		RenderingServer.global_shader_parameter_set(&"reveal_haze_start", s.haze_start * power)
		RenderingServer.global_shader_parameter_set(&"reveal_haze_end", s.haze_end * power)
	_power = power
	# Measured from the camera, so the player never sinks into it themselves.
	var behind := 0.0 if looking else player.view.camera.global_position.distance_to(player.global_position) if player.view != null else 0.0
	environment.fog_depth_begin = behind + s.white_fog_distance * 0.2 * power
	environment.fog_depth_end = behind + s.white_fog_distance * power

	var here := staff.stand() if staff != null and staff.is_open() else player.global_position
	for thing: Node in get_tree().get_nodes_in_group(FADES):
		var at := (thing as Node3D).global_position
		var eye := SurveyMath.brought_closer(at, here, power)
		var known: Array = _on_shown_land.get(thing.get_instance_id(), [])
		if not known.is_empty():
			var amount := SurveyMap.fades_to(at, eye)
			if known[1]:
				# The fog hides things on mapped land, all but the people, who sink away by distance.
				amount = maxf(amount, 1.0 - _thickness) if thing.is_in_group(THROUGH_FOG) else 1.0
			if staff != null and not thing.is_in_group(THROUGH_FOG):
				amount = minf(amount, staff.shows(at, eye))  # stakes and stones too far off to make out
			elif known[1]:
				# People on land that shows take the haze as the land does. In steps, as each one is slow.
				var clear := maxf(1.0 - snappedf(s.haze_at(at.distance_to(eye), SurveyMap.sky_completion()), 0.05), 0.25)
				amount = minf(amount, clear)
			_show(thing, amount)


## Leave a person out of the fog; how far off they show is up to _show().
func _keep_out_of_fog(thing: Node) -> void:
	var parts := thing.find_children("*", "MeshInstance3D", true, false)
	if thing is MeshInstance3D:
		parts.append(thing)
	for part: Node in parts:
		var shape := part as MeshInstance3D
		for surface: int in shape.get_surface_override_material_count():
			var paint := shape.get_active_material(surface) as BaseMaterial3D
			if paint != null:
				paint.disable_fog = true


## Fade a thing and everything it's made of. 1 = plain to see.
func _show(thing: Node, amount: float) -> void:
	if is_equal_approx(thing.get_meta(&"white_shown", 1.0), amount):
		return
	thing.set_meta(&"white_shown", amount)
	var parts := thing.find_children("*", "GeometryInstance3D", true, false)
	if thing is GeometryInstance3D:
		parts.append(thing)
	for part: Node in parts:
		var shape := part as GeometryInstance3D
		# Hidden rather than wholly see-through: Godot 4.8 doesn't draw a shape again after that.
		shape.visible = amount > 0.02
		shape.transparency = clampf(1.0 - amount, 0.0, 0.95)
		shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if amount > 0.5 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Everything turns white, then the player is back where they last stood on land that shows.
func go_back() -> void:
	if not _last_shown.is_finite():
		return
	if SurveyMap.distance_from_shown_land(_last_shown) > 0.0:
		_last_shown = home  # that land doesn't show any more
	fade_through(func() -> void:
		went_back.emit()  # puts the tools away before the player goes
		player.clear_leash()
		player.place(_last_shown + Vector3(0, 0.1, 0))
		_lost_for = 0.0
		_wanted = 0.0
		_thickness = 0.0
		_check_in = 0.0)


## Everything goes the colour of blank paper, `meanwhile` happens out of sight, and it all comes back.
## The player stands still for it.
func fade_through(meanwhile: Callable, hidden_for: float = 0.2) -> void:
	if _going:
		return
	_going = true
	player.can_move = false
	var tween := create_tween()
	tween.tween_property(_sheet, "color:a", 1.0, FADE_SECONDS)
	tween.tween_callback(meanwhile)
	tween.tween_interval(hidden_for)
	tween.tween_property(_sheet, "color:a", 0.0, FADE_SECONDS)
	tween.tween_callback(func() -> void:
		player.can_move = true
		_going = false)
