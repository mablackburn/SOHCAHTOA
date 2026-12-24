shader_type canvas_item;
// The map page's paper, made in code: fine grain and fibres, broad uneven tone, a few
// age spots, browned ragged edges and two faint fold creases. Fixed to the page, so the
// map slides over it when panned, like a real sheet. Used by FieldMap (behind its drawing).

uniform vec3 paper : source_color = vec3(0.93, 0.89, 0.78);
uniform float grain : hint_range(0.0, 1.0) = 0.5;
uniform float age : hint_range(0.0, 1.0) = 0.5;
uniform vec2 page_size = vec2(1000.0, 600.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int k = 0; k < 5; k++) {
		v += a * value_noise(p);
		p = p * 2.03 + vec2(17.1, 9.3);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 px = UV * page_size;
	vec3 c = paper;

	// Broad uneven tone, as paper never takes light evenly.
	c *= 1.0 + (fbm(px / 260.0) - 0.5) * 0.12 * age;

	// Fine grain.
	float g = value_noise(px / 1.5) * 0.6 + value_noise(px / 4.0) * 0.4;
	c *= 1.0 + (g - 0.5) * 0.10 * grain;

	// Fibres: short streaks running roughly across the sheet.
	vec2 warp = vec2(fbm(px / 80.0), fbm(px / 80.0 + 5.2)) * 6.0;
	float fibre = value_noise(vec2(px.x / 30.0, px.y / 1.3) + warp);
	c *= 1.0 - smoothstep(0.8, 1.0, fibre) * 0.07 * grain;

	// Age spots (foxing).
	float spot = fbm(px / 32.0 + 50.0);
	c = mix(c, c * vec3(0.86, 0.75, 0.58), smoothstep(0.7, 0.8, spot) * 0.4 * age);

	// Browned, ragged edges.
	vec2 to_edge = min(px, page_size - px);
	float edge = min(to_edge.x, to_edge.y) + (fbm(px / 25.0) - 0.5) * 40.0;
	float browned = 1.0 - smoothstep(0.0, 110.0, edge);
	c = mix(c, c * vec3(0.78, 0.65, 0.47), browned * 0.6 * age);

	// Fold creases across the middle: a dark line with a light side.
	vec2 fold = px - page_size * 0.5;
	float crease = exp(-fold.x * fold.x / 3.0) + exp(-fold.y * fold.y / 3.0);
	float lit = exp(-pow(fold.x - 3.0, 2.0) / 8.0) + exp(-pow(fold.y - 3.0, 2.0) / 8.0);
	c *= 1.0 - min(crease, 1.0) * 0.07 * age;
	c *= 1.0 + min(lit, 1.0) * 0.03 * age;

	COLOR = vec4(c, 1.0);
}
