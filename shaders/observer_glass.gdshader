shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float edge = smoothstep(0.63, 1.18, max(abs(p.x), abs(p.y)));
	float streak = (p.y + 0.45 * p.x - 0.57) * 5.5;
	float reflection = exp(-streak * streak);
	float seam = exp(-abs(p.x + 0.12 * p.y + 0.84) * 95.0);
	ALBEDO = mix(vec3(0.075, 0.20, 0.27), vec3(0.32, 0.48, 0.52), reflection * 0.52 + seam * 0.14);
	ALPHA = 0.027 + edge * 0.11 + reflection * 0.039 + seam * 0.10;
}
