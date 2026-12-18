shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float clock = 0.0;

void fragment() {
	vec3 base = textureLod(scene, SCREEN_UV, 0.0).rgb;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// GLES canvas colors and screen copies are display encoded. Grade in linear light.
	base = pow(max(base, vec3(0.0)), vec3(2.2));
#endif
	vec2 center = SCREEN_UV - 0.5;
	float radius = length(center * vec2(1.11, 1.0)) * 1.65;
	float edge = smoothstep(0.26, 1.12, radius);
	float lum = dot(base, vec3(0.213, 0.715, 0.072));
	vec3 cool = base * vec3(0.64, 1.15, 1.18) + vec3(0.001, 0.016, 0.021);
	vec3 gilded = base * vec3(1.14, 1.04, 0.89);
	vec3 graded = mix(cool, gilded, smoothstep(0.07, 0.39, lum));
	graded *= 1.0 - 0.68 * edge;
	float angle = atan(center.y, center.x + 0.00001);
	float shimmer = pow(max(0.0, cos(68.0 * radius - clock * 2.5)), 20.0);
	float ticks = smoothstep(0.92, 0.99, cos(angle * 120.0 + clock));
	float pulse = pow(1.0 - fract(clock * 1.8), 4.0);
	graded += vec3(0.012, 0.13, 0.105) * (0.24 + 0.27 * pulse + shimmer * (0.15 + 0.65 * ticks)) * edge;
	graded = mix(base, graded, intensity);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	graded = pow(max(graded, vec3(0.0)), vec3(1.0 / 2.2));
#endif
	COLOR = vec4(graded, 1.0);
}
