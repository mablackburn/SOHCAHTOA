class_name DayNight
extends Node
## Time passing (DESIGN.md, "Day and night"). Keeps the hour, and gives the sun or the moon, the sky, the
## white and the haze their look for it. It stands still while the game is paused, and is saved.
##
## - The white is the same unmapped land at every hour: only its colour changes, from white through the
##   sunset to a very dark grey. Everything that draws it takes the colour from here.
## - One light does for both the sun and the moon (they're never up together), so there's only ever one set
##   of shadows to draw.
## - Every night has a full moon, which lights mapped land softly.
## How long things take and how they look is in the tuning panel's Day and night tab.

const NEW_GAME_HOUR: float = 8.0
## For saved games from before there was any time.
const OLD_SAVE_HOUR: float = 10.0

## When the player wakes after resting.
const WAKING_HOUR: float = 6.6

const SUNLIGHT := Color(1, 0.95, 0.86)
const LOW_SUN := Color(1, 0.62, 0.36)
const MOONLIGHT := Color(0.66, 0.77, 1)
const DAY_SHADE := Color(0.86, 0.9, 1)
const NIGHT_SHADE := Color(0.55, 0.66, 1)
const DAY_SHADE_ENERGY: float = 0.45
const DAY_HAZE := Color(0.84, 0.89, 0.93)
const INK := Color(0.13, 0.13, 0.18)
## Ink lines in sketched land, on dark paper.
const NIGHT_INK := Color(0.3, 0.32, 0.37)
## Where the sunset's colours come, from day (0) to night (1).
const SUNSET_PLACES: Array[float] = [0.0, 0.28, 0.5, 0.74, 1.0]

## How much of a night it is now, 0..1, for things that only need to know that (night()).
static var darkness_now: float = 0.0

## Set by the scene.
var light: DirectionalLight3D
var environment: Environment
var fog: WhiteFog

## 0 to 24.
var hour: float = NEW_GAME_HOUR:
	set(value):
		hour = fposmod(value, 24.0)
		show_hour()
## Testing: time stands still, or runs this many times faster.
var held: bool = false
var speed: float = 1.0


func _ready() -> void:
	SurveyMap.changed.connect(show_hour)
	show_hour()


func _process(delta: float) -> void:
	if not held:
		var s := SurveyMap.settings
		hour = DayMath.later(hour, delta * speed, s.day_minutes, s.twilight_minutes, s.night_minutes)


## How much of a night it is, 0..1: only properly so once the sun is well down.
func night() -> float:
	return smoothstep(0.4, 1.0, DayMath.darkness(hour))


## Whether it's dark enough to want to rest until morning.
func can_rest() -> bool:
	return night() > 0.3 and (hour > 12.0 or hour < DayMath.SUN_UP)


func wake() -> void:
	hour = WAKING_HOUR


## The colour of blank paper now.
func paper() -> Color:
	var s := SurveyMap.settings
	return DayMath.along_colours([Color.WHITE, s.sunset_early, s.sunset_middle, s.sunset_late, s.night_paper], SUNSET_PLACES, DayMath.darkness(hour))


## For SaveGame.
func save_state() -> Dictionary:
	return {"hour": hour}


func load_state(state: Dictionary) -> void:
	hour = state.get("hour", OLD_SAVE_HOUR)


func show_hour() -> void:
	if light == null:
		return
	var s := SurveyMap.settings
	var dark := DayMath.darkness(hour)
	var nightly := night()
	darkness_now = nightly
	var toward := DayMath.light_direction(hour, s.noon_height)
	var by_day := DayMath.is_sun_up(hour)
	var risen := smoothstep(0.0, 0.2, toward.y)
	light.look_at_from_position(toward * 10.0, Vector3.ZERO, Vector3.UP if toward.y < 0.999 else Vector3.FORWARD)
	light.light_color = LOW_SUN.lerp(SUNLIGHT, smoothstep(0.05, 0.45, toward.y)) if by_day else MOONLIGHT
	light.light_energy = risen * (s.sunlight if by_day else s.moonlight)
	light.shadow_opacity = s.shadow_strength
	light.shadow_enabled = s.shadow_strength > 0.0

	var blank := paper()
	environment.ambient_light_color = DAY_SHADE.lerp(blank, sin(dark * PI) * 0.5).lerp(NIGHT_SHADE, nightly)
	environment.ambient_light_energy = lerpf(DAY_SHADE_ENERGY, s.night_shade, smoothstep(0.1, 1.0, dark)) + 0.15 * sin(dark * PI)
	environment.fog_light_color = blank
	if fog != null:
		fog.set_colour(blank)

	# Shaders that draw paper with it take the colour as it is, so it has to be in light's own (linear) scale.
	var paper_light := blank.srgb_to_linear()
	RenderingServer.global_shader_parameter_set(&"reveal_paper_color", paper_light)
	RenderingServer.global_shader_parameter_set(&"reveal_sketch_ink", INK.lerp(NIGHT_INK, nightly))
	var far := DAY_HAZE.lerp(Color(paper_light.r, paper_light.g, paper_light.b) * 1.4, smoothstep(0.0, 1.0, dark))
	RenderingServer.global_shader_parameter_set(&"reveal_haze_color", Color(far, 1.0))
	RenderingServer.global_shader_parameter_set(&"reveal_sun_dir", toward)

	var sky := environment.sky.sky_material as ShaderMaterial if environment.sky != null else null
	if sky != null:
		sky.set_shader_parameter(&"paper_color", blank)
		sky.set_shader_parameter(&"dusk", sin(dark * PI))
		sky.set_shader_parameter(&"night", nightly)
		sky.set_shader_parameter(&"star_strength", s.star_strength)
		sky.set_shader_parameter(&"moon_up", 0.0 if by_day else 1.0)
