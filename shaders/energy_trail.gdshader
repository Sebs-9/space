shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 tint : source_color;

void fragment() {
	float tail = UV.y;
	float across = abs(UV.x * 2.0 - 1.0);
	float head = exp(-pow((tail - 0.08) / 0.061, 2.0) - pow(across * 3.7, 2.0));
	float taper = mix(0.94, 0.32, tail);
	float sheath = exp(-pow(across / taper * 2.6, 2.0));
	float spine = exp(-pow(across / taper * 6.6, 2.0));
	float wake = smoothstep(0.015, 0.11, tail) * (1.0 - smoothstep(0.17, 1.0, tail));
	float bursts = 0.76 + 0.24 * sin(tail * 43.0 - TIME * 33.0);
	ALBEDO = mix(tint.rgb, vec3(1.0, 0.97, 0.86), clamp(head * 0.81 + spine * 0.20, 0.0, 1.0));
	ALPHA = clamp(head * 0.92 + (sheath * 0.43 * bursts + spine * 0.64) * wake, 0.0, 1.0);
}
