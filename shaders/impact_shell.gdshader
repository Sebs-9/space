shader_type spatial;
render_mode unshaded, cull_back, blend_add, depth_draw_never, shadows_disabled;

uniform vec3 strike;
uniform float age;
uniform vec4 tint : source_color;
varying vec3 radial;

void vertex() {
	radial = VERTEX;
}

void fragment() {
	vec3 n = normalize(radial);
	float d = length(n - strike);
	float wave = sqrt(age) * 1.85;
	float cut = d - wave;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.1);
	float filaments = sin(35.0 * n.x + 7.0 * n.y) * sin(21.0 * n.z - 8.0 * n.x);
	float pulse = exp(-abs(cut + 0.047 * filaments) * 24.0);
	float after = exp(-abs(cut + 0.23 + 0.08 * filaments) * 10.0);
	float field = smoothstep(0.0, 0.14, wave - d) * exp(-abs(cut) * 2.7);
	float strength = (pulse * 0.92 + after * 0.30 + field * (0.42 + 0.16 * filaments))
		* (0.52 + rim) * (1.0 - smoothstep(0.09, 0.98, age));
	ALBEDO = tint.rgb * strength + vec3(0.46, 0.64, 0.82) * pulse * strength * 0.62;
	ALPHA = 1.0;
}
