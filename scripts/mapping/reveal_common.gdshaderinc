// Shared code for the mapping reveal. Included by reveal_surface and reveal_outline.
// Must match SurveyMath in survey_math.gd.

// Set from RevealSettings (Project Settings > Shader Globals holds the starting values).
global uniform float reveal_full_reach;
global uniform float reveal_faded_reach;
global uniform float reveal_sketch_reach;
global uniform float reveal_softness;
global uniform float reveal_contour_spacing;
// Contour lines only appear once the player has a height-measuring tool.
global uniform bool reveal_show_contours;
global uniform vec3 reveal_sun_dir;
// The hour changes the paper's colour, and the ink's in sketched land so it shows on it (DayNight).
global uniform vec4 reveal_paper_color;
global uniform vec4 reveal_ink_color;
global uniform vec4 reveal_sketch_ink;
// 0 = normal, 1 = coverage heat map (testing tool).
global uniform int reveal_debug_view;
// The map paints the world: mapped land takes the map page's softened colours
// (RevealSettings.map_land_softness, map_watercolour) and the colour of its paper.
global uniform float reveal_paint_softness;
global uniform vec4 reveal_paint_paper;
global uniform float reveal_watercolour;
// Distance: painted land pales toward the haze colour between these distances (metres) from
// the eye, by at most the strength (RevealSettings, "Distance"). Paper never does.
global uniform float reveal_haze_start;
global uniform float reveal_haze_end;
global uniform float reveal_haze_strength;
global uniform vec4 reveal_haze_color;

// The survey network, set by RevealMaterials. Sizes must match RevealMaterials.MAX_*.
// A negative last value means "not connected to the town": that piece can only sketch.
// Points: x, z, core radius (fully mapped inside it), reach scale.
uniform vec4 net_points[64];
uniform int net_point_count = 0;
// Links: end a (x, z), end b (x, z). Info: x = reach scale.
uniform vec4 net_links[256];
uniform vec4 net_link_info[256];
uniform int net_link_count = 0;
// Triangles: corner a (x, z), corner b (x, z). Extra: corner c (x, z), connected (+1/-1).
uniform vec4 net_tris[256];
uniform vec4 net_tri_extra[256];
uniform int net_tri_count = 0;

// Signed distance from p to triangle abc: negative inside, positive outside.
float reveal_sd_triangle(vec2 p, vec2 a, vec2 b, vec2 c) {
	vec2 e0 = b - a;
	vec2 e1 = c - b;
	vec2 e2 = a - c;
	vec2 v0 = p - a;
	vec2 v1 = p - b;
	vec2 v2 = p - c;
	vec2 pq0 = v0 - e0 * clamp(dot(v0, e0) / max(dot(e0, e0), 0.0001), 0.0, 1.0);
	vec2 pq1 = v1 - e1 * clamp(dot(v1, e1) / max(dot(e1, e1), 0.0001), 0.0, 1.0);
	vec2 pq2 = v2 - e2 * clamp(dot(v2, e2) / max(dot(e2, e2), 0.0001), 0.0, 1.0);
	float s = sign(e0.x * e2.y - e0.y * e2.x);
	vec2 d = min(min(vec2(dot(pq0, pq0), s * (v0.x * e0.y - v0.y * e0.x)),
			vec2(dot(pq1, pq1), s * (v1.x * e1.y - v1.y * e1.x))),
			vec2(dot(pq2, pq2), s * (v2.x * e2.y - v2.y * e2.x)));
	return -sqrt(d.x) * sign(d.y);
}

void reveal_take(float d, float connected_sign, inout float eff_any, inout float eff_connected) {
	eff_any = min(eff_any, d);
	if (connected_sign > 0.0) {
		eff_connected = min(eff_connected, d);
	}
}

// How far (in metres, scaled) this point is from surveyed land.
// eff_any: the whole survey (sketching). eff_connected: only what's tied to the town
// (fading in). eff_full: only mapped triangles and the town's map (full color) — a single
// measurement never brings full color.
void reveal_effective_distances(vec3 world_pos, out float eff_any, out float eff_connected, out float eff_full) {
	vec2 p = world_pos.xz;
	eff_any = 1000000.0;
	eff_connected = 1000000.0;
	eff_full = 1000000.0;
	for (int i = 0; i < net_tri_count; i++) {
		vec4 ab = net_tris[i];
		vec4 extra = net_tri_extra[i];
		float d = max(reveal_sd_triangle(p, ab.xy, ab.zw, extra.xy), 0.0);
		reveal_take(d, extra.z, eff_any, eff_connected);
		if (extra.z > 0.0) {
			eff_full = min(eff_full, d);
		}
	}
	for (int i = 0; i < net_link_count; i++) {
		vec4 l = net_links[i];
		float scale = net_link_info[i].x;
		vec2 pa = p - l.xy;
		vec2 ba = l.zw - l.xy;
		float h = clamp(dot(pa, ba) / max(dot(ba, ba), 0.0001), 0.0, 1.0);
		float d = length(pa - ba * h) / max(abs(scale), 0.001);
		reveal_take(d, scale, eff_any, eff_connected);
	}
	for (int i = 0; i < net_point_count; i++) {
		vec4 s = net_points[i];
		float d = max(distance(p, s.xy) - s.z, 0.0) / max(abs(s.w), 0.001);
		reveal_take(d, s.w, eff_any, eff_connected);
		if (s.z > 0.0 && s.w > 0.0) {
			eff_full = min(eff_full, d);
		}
	}
}

// 1 within `reach` of mapped land, fading to 0 over `softness` metres beyond it.
float reveal_band_weight(float eff, float reach) {
	return 1.0 - smoothstep(reach, reach + max(reveal_softness, 0.001), eff);
}

// How much haze lies between the eye and something this far off, 0..1.
float reveal_haze(float eye_distance) {
	return reveal_haze_strength * smoothstep(reveal_haze_start, max(reveal_haze_end, reveal_haze_start + 1.0), eye_distance);
}

float reveal_luminance(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

// Paper in the sketched band: very faint shading so drawn shapes read as solid.
vec3 reveal_sketch_paper(vec3 world_normal) {
	float ndl = max(dot(world_normal, normalize(reveal_sun_dir)), 0.0);
	return reveal_paper_color.rgb * (0.88 + 0.12 * ndl);
}

// Heat-map colors for the testing view: yellow = full, teal = faded, blue = sketched, purple = blank.
vec3 reveal_debug_color(float eff_any, float eff_connected, float eff_full) {
	vec3 c = vec3(0.27, 0.0, 0.33);
	c = mix(c, vec3(0.23, 0.32, 0.55), reveal_band_weight(eff_any, reveal_sketch_reach));
	c = mix(c, vec3(0.13, 0.57, 0.55), reveal_band_weight(eff_connected, reveal_faded_reach));
	c = mix(c, vec3(0.99, 0.91, 0.14), reveal_band_weight(eff_full, reveal_full_reach));
	return c;
}

// How much of each band shows here, layered blank -> sketched -> faded -> full.
// The final look is mix(mix(mix(paper, sketched, s), faded, f), full, u).
void reveal_weights(float eff_any, float eff_connected, float eff_full, out float s, out float f, out float u) {
	s = reveal_band_weight(eff_any, reveal_sketch_reach);
	f = reveal_band_weight(eff_connected, reveal_faded_reach);
	u = reveal_band_weight(eff_full, reveal_full_reach);
}
