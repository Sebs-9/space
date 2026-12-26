shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 tint : source_color;
uniform float age : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float radius = length(p);
	float angle = atan(p.y, p.x);
	float edge = mix(0.06, 0.78, sqrt(age));
	float arcs = 0.19 + 0.81 * pow(0.5 + 0.5 * cos(angle * 5.0 - age * 3.0), 2.4);
	float rim = exp(-abs(radius - edge) * 39.0) * arcs * (1.0 - age);
	float pulse = exp(-radius * 8.0 - age * 13.0);
	float ribs = pow(0.5 + 0.5 * sin(angle * 13.0 + 0.57), 8.0);
	float echo = exp(-abs(radius - edge * 0.64) * 32.0) * ribs * (1.0 - age) * 0.58;
	ALBEDO = mix(tint.rgb, vec3(1.0, 0.93, 0.76), pulse);
	ALPHA = (rim + echo + pulse * 1.4) * (1.0 - smoothstep(0.85, 1.0, radius));
}
