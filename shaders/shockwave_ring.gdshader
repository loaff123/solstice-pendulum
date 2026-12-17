shader_type canvas_item;
render_mode unshaded, blend_add;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec4 ring_color : source_color = vec4(1.0, 0.72, 0.19, 1.0);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float radius = 0.12 + 0.84 * (1.0 - pow(1.0 - progress, 2.7));
	float d = radius - r;
	float a = atan(p.y, p.x + 0.00001);
	float facets = abs(fract(a * 7.63944 + progress * 0.5) - 0.5) * 2.0;
	float glass = smoothstep(0.0, 0.017, d) * (1.0 - smoothstep(0.08, 0.18, d));
	float facet_line = exp(-130.0 * abs(d - 0.12 * facets));
	float rim = exp(-130.0 * abs(d)) + 0.46 * exp(-190.0 * abs(d - 0.13));
	float aura = exp(-18.0 * abs(d));
	vec3 light = ring_color.rgb * (2.8 * rim + 0.6 * aura + glass * (0.23 + 0.85 * facet_line));
	light += vec3(1.0, 0.71, 0.28) * (rim + 0.31 * facet_line);
	COLOR = vec4(light, ring_color.a * (1.0 - smoothstep(0.28, 1.0, progress)));
}
