shader_type canvas_item;
render_mode unshaded, blend_add;
uniform float energy_boost : hint_range(0.0, 1.0) = 0.0;
uniform float span = 1.0;
uniform float clock = 0.0;
varying float opacity;

void vertex() {
	opacity = COLOR.a;
}

void fragment() {
	float x = UV.x * span;
	float y = UV.y * 2.0 - 1.0;
	float flow = x * 0.29 - clock * (8.0 + 10.0 * energy_boost);
	float links = sin(flow) * (0.21 + 0.07 * energy_boost);
	float plasma = sin(x * 0.08 - clock * 7.0) * 0.07;
	float glow = exp(-abs(y) * 3.4);
	float wire = 1.0 - smoothstep(0.025, 0.095, abs(y - plasma));
	float braid = 1.0 - smoothstep(0.02, 0.085, abs(abs(y) - abs(links)));
	float flare = pow(max(0.0, cos(flow * 0.5)), 9.0);
	vec3 fire = vec3(1.0, 0.34, 0.035) * (0.53 * glow + 0.47 * braid);
	fire += vec3(1.0, 0.75, 0.24) * (wire * 1.6 + 1.8 * glow * flare);
	COLOR = vec4(fire * (1.0 + energy_boost * 1.35), opacity);
}
