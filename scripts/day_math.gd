class_name DayMath
extends RefCounted
## The sums behind day and night, kept apart from anything drawn so they can be tested.
## The day is told in hours, 0 to 24. Sunrise runs from 5 to 7 and sunset from 19 to 21; the sun is on
## the horizon halfway through each. How long each part takes to play is up to RevealSettings.

const SUNRISE_STARTS: float = 5.0
const DAY_STARTS: float = 7.0
const SUNSET_STARTS: float = 19.0
const NIGHT_STARTS: float = 21.0
## When the sun crosses the horizon.
const SUN_UP: float = 6.0
const SUN_DOWN: float = 20.0


## The hour it is `seconds` of play later. Each part of the day runs at its own pace, in minutes of play
## for the whole part.
static func later(hour: float, seconds: float, day_minutes: float, twilight_minutes: float, night_minutes: float) -> float:
	var left := seconds
	var now := fposmod(hour, 24.0)
	for _part: int in 100:  # never more than a few
		var ends: float
		var hours: float
		var minutes: float
		if now < SUNRISE_STARTS or now >= NIGHT_STARTS:
			ends = SUNRISE_STARTS if now < SUNRISE_STARTS else SUNRISE_STARTS + 24.0
			hours = 24.0 - NIGHT_STARTS + SUNRISE_STARTS
			minutes = night_minutes
		elif now < DAY_STARTS:
			ends = DAY_STARTS
			hours = DAY_STARTS - SUNRISE_STARTS
			minutes = twilight_minutes
		elif now < SUNSET_STARTS:
			ends = SUNSET_STARTS
			hours = SUNSET_STARTS - DAY_STARTS
			minutes = day_minutes
		else:
			ends = NIGHT_STARTS
			hours = NIGHT_STARTS - SUNSET_STARTS
			minutes = twilight_minutes
		var pace := hours / maxf(minutes * 60.0, 1.0)  # hours a second
		var takes := (ends - now) / pace
		if takes > left:
			return fposmod(now + left * pace, 24.0)
		left -= takes
		now = fposmod(ends, 24.0)
	return now


## How far from day to night it is: 0 all day, 1 all night, and evenly between at sunset and sunrise.
static func darkness(hour: float) -> float:
	var now := fposmod(hour, 24.0)
	if now < 12.0:
		return clampf((DAY_STARTS - now) / (DAY_STARTS - SUNRISE_STARTS), 0.0, 1.0)
	return clampf((now - SUNSET_STARTS) / (NIGHT_STARTS - SUNSET_STARTS), 0.0, 1.0)


static func is_sun_up(hour: float) -> bool:
	var now := fposmod(hour, 24.0)
	return now >= SUN_UP and now < SUN_DOWN


## The way toward the sun, or at night the moon (y up, north = -z, east = +x). Both rise due east, stand
## highest in the south at `highest` degrees, and set due west. The moon is always full, so it's up just
## when the sun isn't.
static func light_direction(hour: float, highest: float) -> Vector3:
	var now := fposmod(hour, 24.0)
	var along := (now - SUN_UP) / (SUN_DOWN - SUN_UP) if is_sun_up(now) else fposmod(now - SUN_DOWN, 24.0) / (24.0 - SUN_DOWN + SUN_UP)
	var turn := along * PI
	var tilt := deg_to_rad(highest)
	return Vector3(cos(turn), sin(turn) * sin(tilt), sin(turn) * cos(tilt))


## The light a page is read by, to multiply its colours with: white by day. In the dark it's moonlight, as
## bright as `moon`; `by_flame` (0..1) is how much of a torch's or lamp's light falls on it, as bright as `flame`
## and as orange as `warmth` (0..1).
static func page_light(dark: float, by_flame: float, moon: float, flame: float, warmth: float) -> Color:
	var moonlit := Color(0.8, 0.88, 1.0) * moon
	var firelit := Color.WHITE.lerp(Color(1.0, 0.78, 0.5), warmth) * maxf(flame, moon)
	return Color(Color.WHITE.lerp(moonlit.lerp(firelit, by_flame), dark), 1.0)


## The colour some of the way along a row of colours: `at` 0..1, with a place on that line for each.
static func along_colours(colours: Array[Color], places: Array[float], at: float) -> Color:
	for i: int in range(1, colours.size()):
		if at <= places[i]:
			return colours[i - 1].lerp(colours[i], smoothstep(places[i - 1], places[i], at))
	return colours[-1]


## "13:05"
static func as_clock(hour: float) -> String:
	var minutes := int(fposmod(hour, 24.0) * 60.0)
	return "%02d:%02d" % [minutes / 60, minutes % 60]
