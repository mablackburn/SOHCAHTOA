shader_type sky;
// The sky comes back as the island is mapped, from straight up downwards
// (DESIGN.md, "The sky"). Below the revealed edge it's blank paper, like unmapped land.
// reveal_elevation is set from the map's completion: SurveyMath.sky_reveal_elevation().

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

void sky() {
	float elevation = asin(clamp(EYEDIR.y, -1.0, 1.0));
	vec3 sky = mix(horizon_color, zenith_color, pow(max(EYEDIR.y, 0.0), fade_power));
	// A soft sun disc where the light comes from.
	float sun = smoothstep(0.9990, 0.9996, dot(EYEDIR, LIGHT0_DIRECTION));
	sky = mix(sky, vec3(1.0, 0.97, 0.88), sun * float(LIGHT0_ENABLED));

	// The edge sits just above reveal_elevation, so nothing shows at all at 0%.
	float revealed = smoothstep(reveal_elevation, reveal_elevation + edge_softness, elevation);
	vec3 color = mix(paper_color, sky, revealed);
	// A faint pencil line where the drawn sky stops (only once some sky is showing).
	float line = 1.0 - smoothstep(0.0, 0.004, abs(elevation - reveal_elevation - edge_softness * 0.5));
	color = mix(color, pencil_color, line * pencil_strength * step(reveal_elevation, 1.5));
	COLOR = color;
}
