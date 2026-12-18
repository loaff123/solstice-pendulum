shader_type canvas_item;
render_mode unshaded;

// UV space is local to the eclipse. The soft inner shadow is offset a little
// so a narrow crescent of photosphere remains visible under the lunar disk.
uniform float clock = 0.0;

float coronal_wind(vec2 p, float time) {
	float slow = 0.5 + 0.5 * sin(p.x * 17.0 + 4.0 * p.y + time);
	float fast = 0.5 + 0.5 * cos(p.y * 26.0 - 7.0 * p.x + time * 0.61);
	float fine = 0.5 + 0.5 * sin(51.0 * p.x + 66.0 * p.y - time * 1.4);
	return 0.35 * slow + 0.46 * fast + 0.19 * fine;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	vec2 n = p / max(r, 0.001);
	vec2 moon = vec2(-0.047 + 0.018 * sin(clock * 0.24), 0.061);
	float horizon = length(p - moon);
	float wind = coronal_wind(n, clock * 0.75);
	float height = max(r - 0.498, 0.0);
	float flares = exp(-height * (32.0 - 24.0 * wind));
	float veil = exp(-height * 5.2);
	float ring = 1.0 - smoothstep(0.49, 0.51 + wind * 0.018, r);
	vec3 ochre = vec3(0.73, 0.195, 0.023);
	vec3 solar = vec3(1.68, 0.92, 0.24);
	vec3 corona = ochre * (flares + veil * 0.28) + solar * (0.56 + 0.44 * wind) * ring;
	vec3 disk = vec3(0.0035, 0.005, 0.014) + vec3(0.028, 0.041, 0.065) * horizon;
	disk += vec3(0.35, 0.089, 0.01) * pow(clamp(horizon / 0.49, 0.0, 1.0), 11.0) * (0.62 - n.y * 0.35);
	float visible = smoothstep(0.481, 0.495, horizon);
	vec3 result = mix(disk, corona, visible);
	result += vec3(1.32, 0.71, 0.22) * exp(-abs(horizon - 0.49) * 136.0) * (0.6 - n.y * 0.36);
	float alpha = 1.0 - smoothstep(0.55, 0.95, r);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// Match the Forward+ moon shadow and preserve HDR corona highlights.
	result = max(result, pow(max(result, vec3(0.0)), vec3(1.0 / 2.2)));
#endif
	COLOR = vec4(result, alpha);
}
