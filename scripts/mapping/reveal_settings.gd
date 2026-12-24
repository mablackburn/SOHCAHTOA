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
## A reading counts as a good measurement if it's within this many metres of the true
## horizontal distance. (A 20 m chain on a 12% slope reads about 0.15 m long.)
@export_range(0.0, 1.0, 0.01) var measure_tolerance: float = 0.15
## Two measurements fix a stake only if their lines meet at least this sharply
## (and no more than 180° minus this). Thin triangles pin a point down badly.
@export_range(0.0, 60.0, 1.0) var min_fix_angle: float = 20.0

@export_group("Look")
## Height between contour lines on sketched terrain (shown once the height tool is unlocked).
@export_range(0.25, 6.0, 0.25) var contour_spacing: float = 2.0

@export_group("Sky")
## Degrees over which the revealed sky blends into the blank paper at its edge.
@export_range(0.0, 30.0, 0.5) var sky_edge_blend: float = 1.5
## How dark the pencil line at the sky's edge is (0 = none).
@export_range(0.0, 1.0, 0.05) var sky_pencil_line: float = 0.5
## How the sky's blue pales toward the horizon: low = deep blue reaching far down,
## high = pale most of the way up.
@export_range(0.1, 3.0, 0.05) var sky_fade: float = 0.5


## Send the values the shaders use to the renderer. They are declared as
## shader globals in Project Settings, so every reveal material sees them at once.
func apply_shader_globals() -> void:
	RenderingServer.global_shader_parameter_set(&"reveal_full_reach", full_reach)
	RenderingServer.global_shader_parameter_set(&"reveal_faded_reach", faded_reach)
	RenderingServer.global_shader_parameter_set(&"reveal_sketch_reach", sketch_reach)
	RenderingServer.global_shader_parameter_set(&"reveal_softness", softness)
	RenderingServer.global_shader_parameter_set(&"reveal_contour_spacing", contour_spacing)
