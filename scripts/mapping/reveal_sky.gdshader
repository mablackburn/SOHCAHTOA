shader_type sky;
// The sky comes back as the island is mapped, from straight up downwards
// (DESIGN.md, "The sky"). Below the revealed edge it's blank paper, like unmapped land.
// reveal_elevation is set from the map's completion: SurveyMath.sky_reveal_elevation().
// The hour comes from DayNight: the paper's colour, and how much of a sunset and a night it is.

// Elevation angle (radians above the horizon) where the revealed sky ends.
// PI / 2 = nothing yet; 0 = the whole sky.
uniform float reveal_elevation = 1.5707963;
uniform float edge_softness = 0.03;  // radians of blend at the edge
uniform float pencil_strength = 0.5;  // the pencil line at the edge (0 = none)
uniform float fade_power = 0.5;  // how the blue pales toward the horizon
uniform vec3 paper_color : source_color = vec3(1.0);
uniform vec3 zenith_color : source_color = vec3(0.3, 0.52, 0.85);
uniform vec3 horizon_color : source_color = vec3(0.7, 0.82, 0.94);
uniform vec3 pencil_color : source_color = vec3(0.55, 0.53, 0.5);
uniform vec3 dusk_zenith_color : source_color = vec3(0.36, 0.38, 0.62);
uniform vec3 night_zenith_color : source_color = vec3(0.05, 0.08, 0.2);
uniform vec3 night_horizon_color : source_color = vec3(0.14, 0.18, 0.32);
uniform float dusk = 0.0;
uniform float night = 0.0;
uniform float star_strength = 1.0;
// Whether the light is the moon's rather than the sun's.
uniform float moon_up = 0.0;

float star_hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

// One star in a few of the boxes the sky is cut into, each its own size and brightness.
float stars(vec3 way) {
	vec3 q = way * 70.0;
	vec3 box = floor(q);
	float pick = star_hash(box);
	vec3 spot = vec3(star_hash(box + 3.1), star_hash(box + 7.7), star_hash(box + 11.3)) * 0.5 + 0.25;
	float size = mix(0.05, 0.13, star_hash(box + 19.9));
	return step(0.95, pick) * (1.0 - smoothstep(size * 0.4, size, distance(fract(q), spot))) * mix(0.35, 1.0, star_hash(box + 23.5));
}

void sky() {
	float elevation = asin(clamp(EYEDIR.y, -1.0, 1.0));
	float up = pow(max(EYEDIR.y, 0.0), fade_power);
	vec3 sky = mix(horizon_color, zenith_color, up);
	// At sunset the sky meets the horizon in the paper's own colour.
	sky = mix(sky, mix(paper_color, dusk_zenith_color, up), dusk);
	sky = mix(sky, mix(night_horizon_color, night_zenith_color, up), night);

	float facing = dot(EYEDIR, LIGHT0_DIRECTION);
	float moon = smoothstep(0.99955, 0.9997, facing) * moon_up * night;
	float halo = pow(max(facing, 0.0), 300.0) * moon_up * night;
	sky += vec3(stars(EYEDIR)) * star_strength * night * smoothstep(0.05, 0.3, EYEDIR.y) * (1.0 - halo);
	sky += vec3(0.16, 0.19, 0.26) * halo;
	sky = mix(sky, vec3(0.93, 0.94, 0.9), moon);
	// A soft sun disc where the light comes from, with a wide glow round it when it's low.
	sky += vec3(0.5, 0.24, 0.08) * pow(max(facing, 0.0), 12.0) * dusk * (1.0 - moon_up);
	float sun = smoothstep(0.9990, 0.9996, facing) * (1.0 - moon_up);
	sky = mix(sky, vec3(1.0, 0.97, 0.88), sun * float(LIGHT0_ENABLED));

	// The edge sits just above reveal_elevation, so nothing shows at all at 0%.
	float revealed = smoothstep(reveal_elevation, reveal_elevation + edge_softness, elevation);
	vec3 color = mix(paper_color, sky, revealed);
	// A faint pencil line where the drawn sky stops (only once some sky is showing).
	float line = 1.0 - smoothstep(0.0, 0.004, abs(elevation - reveal_elevation - edge_softness * 0.5));
	color = mix(color, pencil_color, line * pencil_strength * step(reveal_elevation, 1.5) * (1.0 - night * 0.7));
	COLOR = color;
}
