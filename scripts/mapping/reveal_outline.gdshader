// Ink outline drawn around objects wherever they are at least sketched.
// Works by drawing the back faces of a slightly enlarged copy of the mesh in ink.
// Assumes simple convex shapes centred on their own origin (Godot's built-in shapes).
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_opaque;

#include "res://scripts/mapping/reveal_common.gdshaderinc"

uniform float outline_width = 0.05;

varying vec3 world_pos;

void vertex() {
	float len = length(VERTEX);
	if (len > 0.0001) {
		VERTEX += VERTEX / len * outline_width;
	}
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (reveal_debug_view == 1) {
		discard;
	}
	float eff_any;
	float eff_connected;
	float eff_full;
	reveal_effective_distances(world_pos, eff_any, eff_connected, eff_full);
	float w = reveal_band_weight(eff_any, reveal_sketch_reach);
	// Dithered fade at the edge of the sketched band, so outlines don't need transparency.
	// Kept to a narrow range around the halfway point so no stray ink specks appear
	// out in the blank white.
	float noise = fract(sin(dot(floor(FRAGCOORD.xy), vec2(12.9898, 78.233))) * 43758.5453);
	if (w <= mix(0.4, 0.6, noise)) {
		discard;
	}
	// Pale ink on dark paper at night, but always dark round things in mapped land.
	float mapped = max(reveal_band_weight(eff_connected, reveal_faded_reach), reveal_band_weight(eff_full, reveal_full_reach));
	vec3 ink = mix(reveal_sketch_ink.rgb, reveal_ink_color.rgb, mapped);
	ALBEDO = mix(ink, reveal_haze_color.rgb, reveal_haze(length(VERTEX)));
}
