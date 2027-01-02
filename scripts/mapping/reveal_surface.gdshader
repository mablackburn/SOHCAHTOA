// Surface of any world object that reacts to mapping: full color where well mapped,
// fading to grey, then to an ink sketch, then to blank paper.
//
// Full colour is the map's paint: softened and uneven like the map page (map_paint).
// Lighting: the mapped part (faded and full) is lit normally by the scene's lights,
// shadows and ambient occlusion. The paper part (blank and sketched) is drawn as flat
// emission, so blank paper stays one flat colour whatever the lighting: white by day, and whatever
// the hour makes it (DayNight). Lamps can't light it either. Distance haze only ever
// touches the mapped part.
shader_type spatial;
render_mode cull_back, depth_draw_opaque, diffuse_burley, specular_schlick_ggx;

#include "res://scripts/mapping/reveal_common.gdshaderinc"

uniform vec3 albedo : source_color = vec3(0.8);
// Terrain: color used on steep slopes, and how much to use it (0 = never).
uniform vec3 albedo_steep : source_color = vec3(0.5);
uniform float steep_blend = 0.0;
// Terrain: draw contour lines (once the height tool is unlocked).
uniform bool contour_lines = false;
// Terrain: the sand, used as far as the mesh's own colour says (red), which only the terrain has.
uniform vec3 albedo_sand : source_color = vec3(0.9, 0.82, 0.62);
uniform float sand_blend = 0.0;
// The sea: shows this far (metres) past the edge of mapped land, paling away over the last part.
uniform float shows_past = 0.0;
// How much of the object's own shade shows through in the sketched band (paths use this
// so they stay faintly visible).
uniform float sketch_tint = 0.0;
uniform float roughness : hint_range(0.0, 1.0) = 0.85;

varying vec3 world_pos;
varying vec3 world_normal;
varying float sand;

// Without a sine, which comes out a little different from one patch to the next far out at sea.
float paint_hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float paint_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(paint_hash(i), paint_hash(i + vec2(1.0, 0.0)), u.x),
			mix(paint_hash(i + vec2(0.0, 1.0)), paint_hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

// The map's paint on the world: colours softened toward the map's paper, laid on
// unevenly like a watercolour wash (more pigment here, less there), as on the map page.
vec3 map_paint(vec3 c, vec3 p) {
	// The world is lit (sun plus sky) and the map page isn't, so the same softness would
	// look much paler here: soften about half as much and take the brightness down a little.
	c = mix(c, reveal_paint_paper.rgb, reveal_paint_softness * 0.5) * 0.9;
	float blot = (paint_noise(p.xz * 0.05) * 0.65 + paint_noise(p.xz * 0.15 + 7.3) * 0.35 - 0.5) * 1.2;
	c = mix(c, reveal_paint_paper.rgb, max(-blot, 0.0) * 0.6 * reveal_watercolour);
	return c * (1.0 - max(blot, 0.0) * 0.25 * reveal_watercolour);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	sand = COLOR.r * sand_blend;
}

void fragment() {
	vec3 n = normalize(world_normal);
	float eff_any;
	float eff_connected;
	float eff_full;
	reveal_effective_distances(world_pos, eff_any, eff_connected, eff_full);
	if (shows_past > 0.0) {
		vec3 past = max(vec3(eff_any, eff_connected, eff_full) - shows_past * 0.4, 0.0) * reveal_softness / (shows_past * 0.6);
		eff_any = past.x;
		eff_connected = past.y;
		eff_full = past.z;
	}

	if (reveal_debug_view == 1) {
		ALBEDO = vec3(0.0);
		EMISSION = reveal_debug_color(eff_any, eff_connected, eff_full);
	} else {
		vec3 base = albedo;
		if (steep_blend > 0.0) {
			float steep = 1.0 - smoothstep(0.75, 0.9, n.y);
			base = mix(base, albedo_steep, steep * steep_blend);
			base = mix(base, albedo_sand, sand);
		}
		vec3 faded_albedo = vec3(reveal_luminance(base)) * 0.55 + 0.4;
		vec3 paper_c = reveal_sketch_paper(n);
		vec3 sketched_c = mix(paper_c, reveal_paper_color.rgb * reveal_luminance(base), sketch_tint);

		if (contour_lines && reveal_show_contours) {
			// Lines halfway between multiples of the spacing, so flat ground at height 0 has none.
			float h = world_pos.y / max(reveal_contour_spacing, 0.01);
			float dist_to_line = abs(fract(h) - 0.5);
			float line = 1.0 - clamp(dist_to_line / max(fwidth(h), 0.0001), 0.0, 1.0);
			sketched_c = mix(sketched_c, reveal_sketch_ink.rgb, line * 0.8);
			faded_albedo = mix(faded_albedo, reveal_ink_color.rgb, line * 0.3);
		}

		float s;
		float f;
		float u;
		reveal_weights(eff_any, eff_connected, eff_full, s, f, u);
		float paper_part = (1.0 - f) * (1.0 - u);
		// Haze replaces the lit paint, shadows and all, and leaves the paper as it is.
		float haze = reveal_haze(length(VERTEX));
		EMISSION = mix(reveal_paper_color.rgb, sketched_c, s) * paper_part + reveal_haze_color.rgb * haze * (1.0 - paper_part);
		ALBEDO = (faded_albedo * f * (1.0 - u) + map_paint(base, world_pos) * u) * (1.0 - haze);
		SPECULAR = 0.4 * (1.0 - paper_part) * (1.0 - haze);
	}
	ROUGHNESS = roughness;
}
