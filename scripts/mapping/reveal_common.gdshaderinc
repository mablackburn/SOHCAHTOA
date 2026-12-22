// Shared code for the mapping reveal. Included by reveal_surface and reveal_outline.
// Must match SurveyMath in survey_math.gd.

// Set from RevealSettings (Project Settings > Shader Globals holds the starting values).
global uniform float reveal_full_reach;
global uniform float reveal_faded_reach;
global uniform float reveal_sketch_reach;
global uniform float reveal_softness;
global uniform float reveal_contour_spacing;
global uniform vec3 reveal_sun_dir;
global uniform vec4 reveal_paper_color;
global uniform vec4 reveal_ink_color;
// 0 = normal, 1 = confidence heat map (testing tool).
global uniform int reveal_debug_view;

// Survey stations: xyz = world position, w = strength.
// w is NEGATIVE for stations not connected to the town square's network: they can only
// sketch, never fade in or color. Set by RevealMaterials.
uniform vec4 stations[64];
uniform int station_count = 0;

// Ground distance to the closest-feeling station, divided by its strength.
// eff_any counts every station (used for the sketched band).
// eff_connected counts only stations connected to the town (used for faded and full).
void reveal_effective_distances(vec3 world_pos, out float eff_any, out float eff_connected) {
	eff_any = 1000000.0;
	eff_connected = 1000000.0;
	for (int i = 0; i < station_count; i++) {
		vec4 s = stations[i];
		float d = distance(world_pos.xz, s.xz) / max(abs(s.w), 0.001);
		eff_any = min(eff_any, d);
		if (s.w > 0.0) {
			eff_connected = min(eff_connected, d);
		}
	}
}

// 1 inside the band's reach, 0 outside, with a soft edge.
float reveal_band_weight(float eff, float reach) {
	float s = max(reveal_softness, 0.001);
	return 1.0 - smoothstep(reach - s, reach + s, eff);
}

float reveal_luminance(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

// Simple soft lighting. Unshaded rendering + our own light keeps it cheap on low-end devices.
float reveal_light(vec3 world_normal) {
	float ndl = max(dot(world_normal, normalize(reveal_sun_dir)), 0.0);
	return 0.6 + 0.4 * ndl;
}

// Paper in the sketched band: very faint shading so drawn shapes read as solid.
vec3 reveal_sketch_paper(vec3 world_normal) {
	float ndl = max(dot(world_normal, normalize(reveal_sun_dir)), 0.0);
	return reveal_paper_color.rgb * (0.88 + 0.12 * ndl);
}

// Heat-map colors for the testing view: yellow = full, teal = faded, blue = sketched, purple = blank.
vec3 reveal_debug_color(float eff_any, float eff_connected) {
	vec3 c = vec3(0.27, 0.0, 0.33);
	c = mix(c, vec3(0.23, 0.32, 0.55), reveal_band_weight(eff_any, reveal_sketch_reach));
	c = mix(c, vec3(0.13, 0.57, 0.55), reveal_band_weight(eff_connected, reveal_faded_reach));
	c = mix(c, vec3(0.99, 0.91, 0.14), reveal_band_weight(eff_connected, reveal_full_reach));
	return c;
}

// Layer the bands: blank paper (flat, nothing shows), then sketched, then faded, then full.
vec3 reveal_compose(float eff_any, float eff_connected, vec3 full_c, vec3 faded_c, vec3 sketched_c) {
	if (reveal_debug_view == 1) {
		return reveal_debug_color(eff_any, eff_connected);
	}
	vec3 c = reveal_paper_color.rgb;
	c = mix(c, sketched_c, reveal_band_weight(eff_any, reveal_sketch_reach));
	c = mix(c, faded_c, reveal_band_weight(eff_connected, reveal_faded_reach));
	c = mix(c, full_c, reveal_band_weight(eff_connected, reveal_full_reach));
	return c;
}
