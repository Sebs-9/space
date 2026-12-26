shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform float impact = -1.0;
uniform vec2 strike_center = vec2(0.0);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec2 hit = p - strike_center;
	float r = length(hit);
	float t = max(0.0, impact);
	float visible_impact = step(0.0, impact);
	float theta = atan(hit.y, hit.x + 0.0001);
	float scallop = 0.023 * sin(theta * 11.0 + t * 3.1) + 0.018 * sin(theta * 19.0 - t);
	float shell = 0.10 + 0.42 * t;
	float arcs = 0.45 + 0.55 * sin(theta * 8.0 + shell) * sin(theta * 8.0 + shell);
	float shock = exp(-abs(r - shell + scallop) * 83.0) * arcs * exp(-t * 0.95);
	float echo = exp(-abs(r - shell * 0.72 - scallop) * 35.0) * exp(-t * 1.2);
	float plume = pow(max(0.0, 0.5 + 0.5 * sin(theta * 13.0 + sin(theta * 5.0))), 9.0);
	float glare = exp(-r * 8.0 - t * 6.0);
	float ejecta_light = exp(-r * 5.4 - t * 1.75) * plume;
	float corona = exp(-length(p) * 10.5) * 0.27 * (1.0 - smoothstep(1.0, 3.1, t));
	ALBEDO = mix(vec3(1.0, 0.47, 0.16), vec3(1.0, 0.93, 0.76), glare * 0.9 + shock * 0.22);
	ALPHA = (corona + visible_impact * (shock * 0.65 + echo * 0.25 + glare * 1.6 + ejecta_light * 0.74))
		* (1.0 - smoothstep(0.84, 0.99, length(p)));
}
