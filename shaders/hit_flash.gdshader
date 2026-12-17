shader_type canvas_item;
render_mode unshaded;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint_color : source_color = vec4(0.48, 0.95, 0.89, 1.0);
uniform float tint_amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec3 lit = mix(COLOR.rgb, tint_color.rgb * (0.3 + COLOR.rgb), tint_amount * tint_color.a);
	float glint = exp(-abs(UV.x + 0.36 * UV.y - flash_amount * 1.4) * 13.0);
	vec3 gold = vec3(1.9, 1.25, 0.52) + glint * vec3(1.0, 1.2, 1.6);
	// Keep dark lead seams and engraved lines visible under a metallic flash.
	float enamel = smoothstep(0.01, 0.52, dot(COLOR.rgb, vec3(0.21, 0.72, 0.07)));
	COLOR.rgb = mix(lit, gold, flash_amount * (0.04 + 0.76 * enamel));
}
