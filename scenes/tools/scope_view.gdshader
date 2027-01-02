shader_type canvas_item;
// Looking down the scope's tube: a round view with a brass rim, and dark all round it.

uniform float radius = 0.47; // of the view, as a share of the screen's height
uniform float light = 1.0; // on the brass

const vec3 BRASS = vec3(0.72, 0.55, 0.26);
const vec3 DARK = vec3(0.045, 0.036, 0.03);

void fragment() {
	float wide = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float from_middle = length((UV - 0.5) * vec2(wide, 1.0));
	float past = from_middle - radius;
	// A little shade just inside the edge, then the rim, then the dark.
	float shade = 0.45 * smoothstep(-0.07, 0.0, past);
	float rim = smoothstep(0.0, 0.002, past) * (1.0 - smoothstep(0.012, 0.016, past));
	float outside = smoothstep(0.0, 0.002, past);
	float shine = 0.55 + 0.45 * sin(clamp(past / 0.014, 0.0, 1.0) * PI);
	COLOR = vec4(mix(DARK, BRASS * shine * light, rim), max(shade, outside));
}
