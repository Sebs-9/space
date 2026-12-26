shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

#include "res://shaders/space.gdshaderinc"

uniform float sector = 0.0;
uniform bool deep_space = false;
uniform vec3 sun = vec3(0.0, 1.0, 0.0);
uniform float planet_radius = 1.0;
varying vec3 ring_point;

void vertex() {
	ring_point = mat3(MODEL_MATRIX) * VERTEX / planet_radius;
}

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float edge = smoothstep(0.62, 0.642, r) * (1.0 - smoothstep(0.94, 0.98, r));
	float detail = value_noise(vec3(r * 149.0, 17.0, 9.0));
	float fine = 0.5 + 0.5 * cos(r * 324.0 + detail * 2.0);
	float fine_mix = 1.0 - smoothstep(0.004, 0.012, fwidth(r));
	float bands = 0.38 + 0.38 * detail + 0.23 * mix(0.5, fine, fine_mix);
	float gap = smoothstep(0.006, 0.017, abs(r - 0.807));
	float shade = 0.62 + 0.38 * smoothstep(-0.4, 0.75, (UV.x - 0.5) * 2.0);
	ALBEDO = mix(vec3(0.60, 0.72, 0.82), vec3(0.94, 0.66, 0.49), sector) * shade;
	float inner_gap = smoothstep(0.005, 0.011, abs(r - 0.718));
	ALPHA = bands * gap * inner_gap * edge * 0.64;
	if (deep_space) {
		float t = max(0.0, -dot(ring_point, normalize(sun)));
		float clearance = length(ring_point + normalize(sun) * t);
		ALBEDO *= mix(.056, 1.14, smoothstep(.94, 1.04, clearance));
		ALPHA *= .94 + .19 * detail;
	}
}
