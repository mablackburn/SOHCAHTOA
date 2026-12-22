class_name RevealSettings
extends Resource
## Tunable numbers for the mapping reveal.
## The tuning panel (testing builds only) edits these live, and can save them to
## res://config/reveal_defaults.tres so they become the game's defaults.
## That file can also be opened and edited in the Godot Inspector.

@export_group("Band reach (metres, for a station of strength 1)")
## Inside this effective distance the world is in full color.
@export_range(0.0, 60.0, 0.5) var full_reach: float = 6.0
## Inside this, the world is faded toward black and white (paths still visible).
@export_range(0.0, 80.0, 0.5) var faded_reach: float = 12.0
## Inside this, the world is ink outlines on white paper. Beyond it: blank.
@export_range(0.0, 120.0, 0.5) var sketch_reach: float = 20.0
## How gradually one band blends into the next.
@export_range(0.0, 15.0, 0.1) var softness: float = 2.0

@export_group("Survey network")
## Strength of a station with no links.
@export_range(0.0, 3.0, 0.05) var base_strength: float = 0.6
## Extra strength for each link to another station.
@export_range(0.0, 1.5, 0.05) var strength_per_link: float = 0.25
## Player stations' strength never goes above this.
@export_range(0.1, 6.0, 0.1) var max_strength: float = 2.0
## Strength of the permanent stations: the piece of the great map that survived
## (the town square). Not limited by max_strength.
@export_range(0.1, 10.0, 0.1) var town_strength: float = 3.5
## Stations closer than this (across the ground) are linked automatically.
@export_range(0.0, 100.0, 1.0) var link_range: float = 30.0

@export_group("Look")
## Height between contour lines drawn on sketched terrain.
@export_range(0.25, 6.0, 0.25) var contour_spacing: float = 1.5


## Send the values the shaders use to the renderer. They are declared as
## shader globals in Project Settings, so every reveal material sees them at once.
func apply_shader_globals() -> void:
	RenderingServer.global_shader_parameter_set(&"reveal_full_reach", full_reach)
	RenderingServer.global_shader_parameter_set(&"reveal_faded_reach", faded_reach)
	RenderingServer.global_shader_parameter_set(&"reveal_sketch_reach", sketch_reach)
	RenderingServer.global_shader_parameter_set(&"reveal_softness", softness)
	RenderingServer.global_shader_parameter_set(&"reveal_contour_spacing", contour_spacing)
