class_name RevealSettings
extends Resource
## Tunable numbers for the mapping reveal.
## The tuning panel (testing builds only) edits these live, and can save them to
## res://config/reveal_defaults.tres so they become the game's defaults.
## That file can also be opened and edited in the Godot Inspector.
##
## Land inside a survey triangle (or the town square's surviving map) is fully mapped.
## The reach values say how far coverage spreads beyond that.

@export_group("Reach beyond mapped triangles (metres)")
## Full color continues this far past a triangle's edge.
@export_range(0.0, 20.0, 0.5) var full_reach: float = 1.0
## Faded (black and white) continues this far past the edge.
@export_range(0.0, 30.0, 0.5) var faded_reach: float = 3.0
## Sketched (outlines) continues this far past the edge. Beyond: pure white.
@export_range(0.0, 50.0, 0.5) var sketch_reach: float = 6.0
## Each band fades out over this many metres past its reach.
@export_range(0.0, 15.0, 0.5) var softness: float = 2.0

@export_group("Survey network")
## Reach around a single link (not part of a triangle), as a multiple of the reach above.
@export_range(0.0, 3.0, 0.05) var link_reach_scale: float = 0.75
## Reach around a lone station, as a multiple of the reach above.
@export_range(0.0, 3.0, 0.05) var station_reach_scale: float = 0.5
## Radius of the town square's surviving map, fully mapped from the start.
@export_range(0.0, 80.0, 1.0) var town_radius: float = 24.0
## The measuring chain's length: stations farther apart than this can't be measured.
@export_range(1.0, 100.0, 1.0) var chain_length: float = 20.0
## Each station tries to link to this many of its nearest stations.
@export_range(1, 4, 1) var links_per_station: int = 2
## Without a height tool, stations can't be linked across ground steeper than this
## (rise over run: 0.1 = 1 m up for every 10 m across).
@export_range(0.0, 1.0, 0.01) var max_slope_without_height_tool: float = 0.1

@export_group("Look")
## Height between contour lines on sketched terrain (shown once the height tool is unlocked).
@export_range(0.25, 6.0, 0.25) var contour_spacing: float = 2.0


## Send the values the shaders use to the renderer. They are declared as
## shader globals in Project Settings, so every reveal material sees them at once.
func apply_shader_globals() -> void:
	RenderingServer.global_shader_parameter_set(&"reveal_full_reach", full_reach)
	RenderingServer.global_shader_parameter_set(&"reveal_faded_reach", faded_reach)
	RenderingServer.global_shader_parameter_set(&"reveal_sketch_reach", sketch_reach)
	RenderingServer.global_shader_parameter_set(&"reveal_softness", softness)
	RenderingServer.global_shader_parameter_set(&"reveal_contour_spacing", contour_spacing)
