// Surface of any world object that reacts to mapping: full color where well mapped,
// fading to grey, then to an ink sketch, then to blank paper.
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;

#include "res://scripts/mapping/reveal_common.gdshaderinc"

uniform vec3 albedo : source_color = vec3(0.8);
// Terrain: color used on steep slopes, and how much to use it (0 = never).
uniform vec3 albedo_steep : source_color = vec3(0.5);
uniform float steep_blend = 0.0;
// Terrain: draw contour lines in the sketched band (once the height tool is unlocked).
uniform bool contour_lines = false;
// How much of the object's own shade shows through in the sketched band (paths use this
// so they stay faintly visible).
uniform float sketch_tint = 0.0;

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec3 n = normalize(world_normal);
	float eff_any;
	float eff_connected;
	reveal_effective_distances(world_pos, eff_any, eff_connected);

	vec3 base = albedo;
	if (steep_blend > 0.0) {
		float steep = 1.0 - smoothstep(0.75, 0.9, n.y);
		base = mix(base, albedo_steep, steep * steep_blend);
	}

	float light = reveal_light(n);
	vec3 full_c = base * light;
	vec3 faded_c = vec3(reveal_luminance(full_c)) * 0.85 + 0.1;
	vec3 paper_c = reveal_sketch_paper(n);
	vec3 sketched_c = mix(paper_c, vec3(reveal_luminance(base)) * light, sketch_tint);

	if (contour_lines && reveal_show_contours) {
		// Lines halfway between multiples of the spacing, so flat ground at height 0 has none.
		float h = world_pos.y / max(reveal_contour_spacing, 0.01);
		float dist_to_line = abs(fract(h) - 0.5);
		float line = 1.0 - clamp(dist_to_line / max(fwidth(h), 0.0001), 0.0, 1.0);
		sketched_c = mix(sketched_c, reveal_ink_color.rgb, line * 0.8);
		faded_c = mix(faded_c, reveal_ink_color.rgb, line * 0.3);
	}

	ALBEDO = reveal_compose(eff_any, eff_connected, full_c, faded_c, sketched_c);
}
