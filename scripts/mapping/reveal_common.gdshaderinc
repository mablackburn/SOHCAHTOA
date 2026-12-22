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

// Survey stations: xyz = world position, w = strength. Set by RevealMaterials.
uniform vec4 stations[64];
uniform int station_count = 0;

// Ground distance to the closest-feeling station, divided by its strength.
float reveal_effective_distance(vec3 world_pos) {
	float best = 1000000.0;
	for (int i = 0; i < station_count; i++) {
		vec4 s = stations[i];
		best = min(best, distance(world_pos.xz, s.xz) / max(s.w, 0.001));
	}
	return best;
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

// Blank paper: shapes are only faintly readable.
vec3 reveal_paper(vec3 world_normal) {
	float ndl = max(dot(world_normal, normalize(reveal_sun_dir)), 0.0);
	return reveal_paper_color.rgb * (0.86 + 0.14 * ndl);
}

// Heat-map colors for the testing view: yellow = full, teal = faded, blue = sketched, purple = blank.
vec3 reveal_debug_color(float eff) {
	vec3 c = vec3(0.27, 0.0, 0.33);
	c = mix(c, vec3(0.23, 0.32, 0.55), reveal_band_weight(eff, reveal_sketch_reach));
	c = mix(c, vec3(0.13, 0.57, 0.55), reveal_band_weight(eff, reveal_faded_reach));
	c = mix(c, vec3(0.99, 0.91, 0.14), reveal_band_weight(eff, reveal_full_reach));
	return c;
}

// Layer the four bands: paper, then sketched, then faded, then full color on top.
vec3 reveal_compose(float eff, vec3 full_c, vec3 faded_c, vec3 sketched_c, vec3 paper_c) {
	if (reveal_debug_view == 1) {
		return reveal_debug_color(eff);
	}
	vec3 c = paper_c;
	c = mix(c, sketched_c, reveal_band_weight(eff, reveal_sketch_reach));
	c = mix(c, faded_c, reveal_band_weight(eff, reveal_faded_reach));
	c = mix(c, full_c, reveal_band_weight(eff, reveal_full_reach));
	return c;
}
