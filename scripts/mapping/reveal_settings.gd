class_name RevealSettings
extends Resource
## Tunable numbers for the mapping reveal.
## The tuning panel (testing builds only) edits these live, and can save them to
## res://config/reveal_defaults.tres so they become the game's defaults.
## That file can also be opened and edited in the Godot Inspector.
##
## Land inside a mapped triangle (or the town square's surviving map) is in full color.
## The reach values say how far each band spreads beyond that, and along single
## measurements (scaled by link_reach_scale; single measurements never give full color).

@export_group("Reach beyond mapped triangles (metres)")
## Full color continues this far past a triangle's edge.
@export_range(0.0, 20.0, 0.5) var full_reach: float = 1.0
## Faded (black and white) continues this far past the edge.
@export_range(0.0, 30.0, 0.5) var faded_reach: float = 3.0
## Sketched (outlines) continues this far past the edge. Beyond: pure white.
@export_range(0.0, 50.0, 0.5) var sketch_reach: float = 6.0
## Each band fades out over this many metres past its reach.
@export_range(0.0, 15.0, 0.5) var softness: float = 2.0

@export_group("Survey")
## Reach along a single good measurement, as a multiple of the reach above.
@export_range(0.0, 3.0, 0.05) var link_reach_scale: float = 1.0
## The measuring chain's length: you can't walk farther than this from where it's hooked.
@export_range(1.0, 100.0, 1.0) var chain_length: float = 20.0
## Explore mode: the chain is always tight, so there's no pulling it before reading it. Cartographer mode
## always leaves that to the player.
@export var explore_keeps_tight: bool = true
## A reading counts as a good measurement if it's within this percent of the true
## horizontal distance, at any length (0.5% = "1 in 200"). A chain laid along a slope
## reads long, so this also sets the steepest ground the chain can measure:
## 0.5% allows about a 10% slope (6°); 0.2% about 6%; 1% about 14%.
@export_range(0.0, 3.0, 0.05) var measure_tolerance_percent: float = 0.5
## Two measurements fix a stake only if their lines meet at least this sharply
## (and no more than 180° minus this). Thin triangles pin a point down badly.
@export_range(0.0, 60.0, 1.0) var min_fix_angle: float = 20.0
## A staff sighting counts as good if what it sighted is within this many degrees of straight
## on. 0.5° is about 25 cm at 30 m.
@export_range(0.05, 3.0, 0.05) var sight_tolerance_degrees: float = 0.5
## How many stakes the player can carry (better equipment and transport raise it later).
## Stakes in the ground count against it until they're pulled up again.
@export_range(2, 60, 1) var stake_capacity: int = 10

@export_group("Look")
## Height between contour lines on sketched terrain (shown once the height tool is unlocked).
@export_range(0.25, 6.0, 0.25) var contour_spacing: float = 2.0

@export_group("Distance")
## How far past mapped land the sea shows (metres) while the map is young. It grows as the map is completed,
## until the whole sea is back.
@export_range(5.0, 200.0, 5.0) var sea_shows: float = 60.0
## Far land, buildings and trees pale toward a soft blue-grey, as in a watercolour. It starts this far
## from the eye (metres)...
@export_range(0.0, 200.0, 5.0) var haze_start: float = 30.0
## ...and is at its palest here.
@export_range(20.0, 500.0, 5.0) var haze_end: float = 220.0
## How pale that is before anything is mapped (0 = no haze, 1 = nothing left but the haze). It clears as
## the map is completed, like the sky...
@export_range(0.0, 1.0, 0.05) var haze_strength: float = 0.65
## ...down to this once the whole island is done, so the far hills still look far off.
@export_range(0.0, 1.0, 0.05) var haze_when_mapped: float = 0.15
## Light blur of the far distance (0 = off). Costs more than the haze does.
@export_range(0.0, 0.2, 0.005) var far_blur: float = 0.04
## Where the blur starts (metres). Kept past the staff's 80 m, it never softens what can be sighted.
@export_range(20.0, 300.0, 5.0) var far_blur_start: float = 85.0

@export_group("Sky")
## Degrees over which the revealed sky blends into the blank paper at its edge.
@export_range(0.0, 30.0, 0.5) var sky_edge_blend: float = 1.5
## How dark the pencil line at the sky's edge is (0 = none).
@export_range(0.0, 1.0, 0.05) var sky_pencil_line: float = 0.5
## How the sky's blue pales toward the horizon: low = deep blue reaching far down,
## high = pale most of the way up.
@export_range(0.1, 3.0, 0.05) var sky_fade: float = 0.5

@export_group("Light and shadow")
## The light the map page is drawn by, for its shadows (map_shadows). It never moves; the world's does
## ("Day and night").
## Compass bearing the light comes from, in degrees (0 = north, 90 = east, 180 = south).
@export_range(0.0, 360.0, 1.0) var sun_bearing: float = 127.0
## How high the light is above the horizon, in degrees (low = long shadows).
@export_range(10.0, 89.0, 1.0) var sun_height: float = 55.0
## How dark shadows are, on the map and in the world (0 = none).
@export_range(0.0, 1.0, 0.05) var shadow_strength: float = 0.75

@export_group("Day and night")
## Minutes of play each part of the day takes: full daylight, a sunset (and a sunrise), and the night.
@export_range(1.0, 120.0, 0.5) var day_minutes: float = 16.0
@export_range(0.25, 30.0, 0.25) var twilight_minutes: float = 2.0
@export_range(0.5, 60.0, 0.5) var night_minutes: float = 4.0
## How high the sun and the moon climb (degrees; low = long shadows all day).
@export_range(15.0, 89.0, 1.0) var noon_height: float = 62.0
## How bright the sun is, the moon, and what the moon leaves in shade. They only ever light mapped land.
@export_range(0.0, 2.0, 0.05) var sunlight: float = 1.0
@export_range(0.0, 1.0, 0.01) var moonlight: float = 0.2
@export_range(0.0, 1.0, 0.01) var night_shade: float = 0.12
@export_range(0.0, 2.0, 0.05) var star_strength: float = 1.0
## Lamps: how bright, and how far round one its light reaches (metres).
@export_range(0.0, 12.0, 0.1) var lamp_light: float = 4.0
@export_range(3.0, 40.0, 0.5) var lamp_reach: float = 12.0
## The walking stick's torch, the same way.
@export_range(0.0, 12.0, 0.1) var torch_light: float = 3.0
@export_range(3.0, 40.0, 0.5) var torch_reach: float = 11.0
## How far off a stake or a stone can be made out on a full night by a lamp's or the torch's light (metres).
## Without any, as far as the chain is long.
@export_range(10.0, 80.0, 1.0) var night_sight: float = 50.0
## The colours unmapped land goes through as the sun sets, and what it is at night.
@export var sunset_early := Color(1.0, 0.9, 0.7)
@export var sunset_middle := Color(0.97, 0.64, 0.47)
@export var sunset_late := Color(0.43, 0.34, 0.5)
@export var night_paper := Color(0.13, 0.13, 0.15)

@export_group("Map page")
## Whether the map page is drawn with shadows and shaded hills, by its own fixed light (sun_bearing, sun_height).
@export var map_shadows: bool = false
## How much mapped land's colour is softened toward the paper (0 = the world's colours,
## 1 = plain paper). The world's mapped land is painted the same way: the map colours it.
@export_range(0.0, 1.0, 0.05) var map_land_softness: float = 0.4
## How finely the land colour follows the ground (metres between colour samples).
@export_range(0.5, 8.0, 0.5) var map_land_detail: float = 2.0
## Opacity of buildings, trees, walls, paths and the river (Explore mode).
@export_range(0.0, 1.0, 0.05) var map_object_opacity: float = 1.0
## Ink line width for the founding triangle's sides (page pixels).
@export_range(0.5, 6.0, 0.25) var map_ink_width: float = 2.5
## Pencil line width for readings (page pixels).
@export_range(0.5, 4.0, 0.25) var map_pencil_width: float = 1.5
## Size of the reading labels (font pixels).
@export_range(8, 24, 1) var map_label_size: int = 13
## Length of each compass arc where a stake's readings cross (page pixels each side).
@export_range(0.0, 60.0, 1.0) var map_crossing_arc_length: float = 22.0
## Width of those compass arcs (page pixels).
@export_range(0.5, 4.0, 0.1) var map_crossing_arc_width: float = 1.4
## Size of the station marks (stakes ⊙ and founding corners △).
@export_range(2.0, 12.0, 0.5) var map_station_size: float = 5.0
## How strongly the marks of pulled-up stakes still show: their reading lines and labels,
## arcs, sight lines and rings (1 = like any other, 0 = gone).
@export_range(0.0, 1.0, 0.05) var map_pulled_marks: float = 0.25
## Size of the "you are here" arrow (Explore mode).
@export_range(4.0, 24.0, 1.0) var map_player_size: float = 10.0
## How far hand-drawn lines wander either side of true (page pixels; 0 = ruler-straight).
@export_range(0.0, 5.0, 0.1) var map_wobble: float = 1.2
## Paper grain and fibres (0 = smooth).
@export_range(0.0, 1.0, 0.05) var map_paper_grain: float = 0.5
## Age stains: browned edges, blotches, fold creases (0 = clean new paper).
@export_range(0.0, 1.0, 0.05) var map_paper_age: float = 0.5
## Watercolour wash on mapped land: uneven colour, darker where it dried at the edges.
## The world's mapped land shows the same uneven wash.
@export_range(0.0, 1.0, 0.05) var map_watercolour: float = 0.6
## Hachures: short strokes running downhill on steep mapped ground, as on old maps
## (0 = none). They start about where the chain stops working.
@export_range(0.0, 1.0, 0.05) var map_hachures: float = 0.7
## Metres between hachure strokes.
@export_range(1.0, 10.0, 0.5) var map_hachure_spacing: float = 3.0
## How bright the map and the journal look at night, by moonlight (1 = as by day).
@export_range(0.1, 1.0, 0.01) var page_moonlight: float = 0.5
## The same by the lit torch or a lamp, and how orange that light is (0 = white).
@export_range(0.1, 1.0, 0.01) var page_torchlight: float = 0.88
@export_range(0.0, 1.0, 0.05) var page_torch_warmth: float = 0.6


@export_group("White")
## How far people, animals and the player's stakes can be seen in unmapped land (metres). The
## white swallows everything else there.
@export_range(10.0, 200.0, 1.0) var white_see_distance: float = 60.0
## Out in the white, a fog closes in and hides even mapped land. It starts this far from land that
## shows, and is at its thickest this much further on.
@export_range(0.0, 60.0, 1.0) var white_fog_starts: float = 10.0
@export_range(1.0, 100.0, 1.0) var white_fog_thickens: float = 25.0
## How far the player can see in it at its thickest.
@export_range(5.0, 200.0, 1.0) var white_fog_distance: float = 35.0
## How close the player has to come to find a survey stone.
@export_range(1.0, 30.0, 0.5) var find_distance: float = 8.0
## Seconds out in thick fog before the game offers the way back.
@export_range(5.0, 300.0, 5.0) var lost_seconds: float = 45.0

@export_group("Talking")
## Size of the words in speech bubbles; the bubble follows.
@export_range(12.0, 28.0, 1.0) var speech_text_size: float = 16.0
## How long a bubble stays up by itself: a moment to notice it, plus this long per letter.
@export_range(0.5, 6.0, 0.25) var speech_notice_seconds: float = 1.5
@export_range(0.01, 0.12, 0.005) var speech_seconds_per_letter: float = 0.04
## Grandfather walking along with the player: how fast, and how far behind he stays.
@export_range(0.5, 6.0, 0.1) var grandfather_pace: float = 2.2
@export_range(3.0, 12.0, 0.5) var grandfather_follows_at: float = 4.0

@export_group("Backpack")
## Squares across and down inside the player's pack (ToolGrid).
@export_range(1, 6, 1) var pack_columns: int = 3
@export_range(1, 6, 1) var pack_rows: int = 3
## Squares each tool takes up, lying the way it's drawn (it can be turned on its side).
@export_range(1, 5, 1) var alidade_columns: int = 3
@export_range(1, 5, 1) var alidade_rows: int = 1
@export_range(1, 5, 1) var clinometer_columns: int = 2
@export_range(1, 5, 1) var clinometer_rows: int = 2
@export_range(1, 5, 1) var groma_columns: int = 2
@export_range(1, 5, 1) var groma_rows: int = 2
@export_range(1, 5, 1) var scope_columns: int = 3
@export_range(1, 5, 1) var scope_rows: int = 1
## How many times bigger things look through the scope.
@export_range(1.5, 10.0, 0.5) var scope_zoom: float = 4.0
## How many times as far off stakes, stones and people can be made out through it, and sighted with the alidade
## when both are in the pack.
@export_range(1.0, 4.0, 0.25) var scope_reach: float = 2.0

@export_group("Movement")
## Metres per second: walking normally, holding "sprint", and holding "walk slowly" (a stick
## pushed part way gives anything up to the normal speed).
@export_range(1.0, 10.0, 0.1) var walk_speed: float = 6.0
@export_range(2.0, 15.0, 0.1) var sprint_speed: float = 8.5
@export_range(0.2, 4.0, 0.1) var slow_speed: float = 1.5
## With the sighting staff in hand, for getting into line. Sprinting then is the normal walk.
@export_range(0.2, 6.0, 0.1) var staff_carry_speed: float = 1.8
## Shuffling while looking along the staff. "Walk slowly" makes it a third of this.
@export_range(0.05, 1.5, 0.05) var staff_shuffle_speed: float = 0.35
## Seconds the view takes to come round to where the mouse or stick points it (0 = at once).
@export_range(0.0, 0.6, 0.01) var camera_smoothing: float = 0.14
## Seconds the camera takes to catch up as the player walks (0 = fixed to them).
@export_range(0.0, 1.0, 0.01) var camera_follow_smoothing: float = 0.16
## Degrees turned per pixel of mouse movement.
@export_range(0.02, 0.4, 0.01) var camera_mouse_sensitivity: float = 0.12
## Degrees per second at full stick.
@export_range(40.0, 300.0, 5.0) var camera_stick_speed: float = 150.0
## How far behind the player the camera stays (metres).
@export_range(2.0, 20.0, 0.25) var camera_distance: float = 6.0
## Obstacles: how far to each side (degrees) the camera looks for things about to get between it and the
## player, to come in early instead of all at once. 0 = it only notices when something is in the way.
@export_range(0.0, 60.0, 1.0) var camera_look_ahead: float = 35.0
## Seconds it takes to come in toward the player...
@export_range(0.0, 1.5, 0.01) var camera_come_in: float = 0.25
## ...and at most this, once something really is in the way (longer is smoother, but shows more of the inside
## of walls)...
@export_range(0.0, 1.0, 0.01) var camera_get_clear: float = 0.12
## ...and to go back out again...
@export_range(0.0, 3.0, 0.05) var camera_go_out: float = 0.9
## ...after the way has been clear for this long, so it doesn't pump in and out between trees.
@export_range(0.0, 2.0, 0.05) var camera_wait_out: float = 0.25
## Metres it stays in front of what it would run into.
@export_range(0.1, 1.5, 0.05) var camera_gap: float = 0.3
## Whether the player can zoom instead (the wheel, not the D-pad), starting from wherever they left it.
@export var camera_zoom: bool = false
## Whether the player always faces where the camera looks, so they're only seen from behind,
## stepping sideways and backwards rather than turning.
@export var face_with_camera: bool = false


## Send the values the shaders use to the renderer. They are declared as
## shader globals in Project Settings, so every reveal material sees them at once.
func apply_shader_globals() -> void:
	RenderingServer.global_shader_parameter_set(&"reveal_full_reach", full_reach)
	RenderingServer.global_shader_parameter_set(&"reveal_faded_reach", faded_reach)
	RenderingServer.global_shader_parameter_set(&"reveal_sketch_reach", sketch_reach)
	RenderingServer.global_shader_parameter_set(&"reveal_softness", softness)
	RenderingServer.global_shader_parameter_set(&"reveal_contour_spacing", contour_spacing)
	RenderingServer.global_shader_parameter_set(&"reveal_paint_softness", map_land_softness)
	RenderingServer.global_shader_parameter_set(&"reveal_watercolour", map_watercolour)
	RenderingServer.global_shader_parameter_set(&"reveal_haze_start", haze_start)
	RenderingServer.global_shader_parameter_set(&"reveal_haze_end", haze_end)


## How strong the haze is with this much of the island mapped (0..1). Mapping never adds to it.
func haze_now(completion: float) -> float:
	return lerpf(haze_strength, minf(haze_when_mapped, haze_strength), clampf(completion, 0.0, 1.0))


## How much haze lies between the eye and something this far off, 0..1. As in reveal_common.gdshaderinc.
func haze_at(distance: float, completion: float) -> float:
	return haze_now(completion) * smoothstep(haze_start, maxf(haze_end, haze_start + 1.0), distance)


## The direction toward the map page's light (y up, north = -z, east = +x). The world's is DayMath's.
func sun_direction() -> Vector3:
	var bearing := deg_to_rad(sun_bearing)
	var height := deg_to_rad(sun_height)
	return Vector3(sin(bearing) * cos(height), sin(height), -cos(bearing) * cos(height))
