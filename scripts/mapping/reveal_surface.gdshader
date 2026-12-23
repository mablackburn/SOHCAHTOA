// Surface of any world object that reacts to mapping: full color where well mapped,
// fading to grey, then to an ink sketch, then to blank paper.
//
// Lighting: the mapped part (faded and full) is lit normally by the scene's lights,
// shadows and ambient occlusion. The paper part (blank and sketched) is drawn as flat
// emission, so blank paper stays pure white whatever the lighting.
shader_type spatial;
render_mode cull_back, depth_draw_opaque, diffuse_burley, specular_schlick_ggx;

#include "res://scripts/mapping/reveal_common.gdshaderinc"

uniform vec3 albedo : source_color = vec3(0.8);
// Terrain: color used on steep slopes, and how much to use it (0 = never).
uniform vec3 albedo_steep : source_color = vec3(0.5);
uniform float steep_blend = 0.0;
// Terrain: draw contour lines (once the height tool is unlocked).
uniform bool contour_lines = false;
// How much of the object's own shade shows through in the sketched band (paths use this
// so they stay faintly visible).
uniform float sketch_tint = 0.0;
uniform float roughness : hint_range(0.0, 1.0) = 0.85;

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
	float eff_full;
	reveal_effective_distances(world_pos, eff_any, eff_connected, eff_full);

	if (reveal_debug_view == 1) {
		ALBEDO = vec3(0.0);
		EMISSION = reveal_debug_color(eff_any, eff_connected, eff_full);
	} else {
		vec3 base = albedo;
		if (steep_blend > 0.0) {
			float steep = 1.0 - smoothstep(0.75, 0.9, n.y);
			base = mix(base, albedo_steep, steep * steep_blend);
		}
		vec3 faded_albedo = vec3(reveal_luminance(base)) * 0.55 + 0.4;
		vec3 paper_c = reveal_sketch_paper(n);
		vec3 sketched_c = mix(paper_c, vec3(reveal_luminance(base)), sketch_tint);

		if (contour_lines && reveal_show_contours) {
			// Lines halfway between multiples of the spacing, so flat ground at height 0 has none.
			float h = world_pos.y / max(reveal_contour_spacing, 0.01);
			float dist_to_line = abs(fract(h) - 0.5);
			float line = 1.0 - clamp(dist_to_line / max(fwidth(h), 0.0001), 0.0, 1.0);
			sketched_c = mix(sketched_c, reveal_ink_color.rgb, line * 0.8);
			faded_albedo = mix(faded_albedo, reveal_ink_color.rgb, line * 0.3);
		}

		float s;
		float f;
		float u;
		reveal_weights(eff_any, eff_connected, eff_full, s, f, u);
		float paper_part = (1.0 - f) * (1.0 - u);
		EMISSION = mix(reveal_paper_color.rgb, sketched_c, s) * paper_part;
		ALBEDO = faded_albedo * f * (1.0 - u) + base * u;
		SPECULAR = 0.4 * (1.0 - paper_part);
	}
	ROUGHNESS = roughness;
}
