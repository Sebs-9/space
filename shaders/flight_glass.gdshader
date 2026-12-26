shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;

uniform sampler2D instruments : source_color, filter_linear, repeat_disable;
uniform vec2 look;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float edge = smoothstep(0.60, 1.0, length(p * vec2(1.1, 0.91)));
	vec2 mirrored = vec2(p.x * 0.77, -(p.y - 0.61) * 5.3) + 0.5 + look * 0.19;
	mirrored.y += p.x * p.x * 0.69;
	vec3 reflected = texture(instruments, mirrored).rgb;
	float band = smoothstep(0.0, 0.18, mirrored.y) * (1.0 - smoothstep(0.81, 1.0, mirrored.y));
	float glint = exp(-abs(p.y + p.x * 0.44 - look.x * 0.2 + 0.61) * 13.0);
	ALBEDO = vec3(0.15, 0.52, 0.8) * (0.045 * edge + 0.032 * glint)
		+ reflected * vec3(0.056, 0.090, 0.103) * band;
	ALPHA = 1.0;
}
