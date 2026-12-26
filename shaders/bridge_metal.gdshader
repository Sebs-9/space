shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://shaders/space.gdshaderinc"

uniform vec4 finish : source_color;
varying vec3 panel;
varying float edge;

void vertex() {
	panel = VERTEX;
	vec3 n = abs(NORMAL);
	edge = 1.0 - smoothstep(0.72, 1.0, max(max(n.x, n.y), n.z));
}

void fragment() {
	float mottling = value_noise(panel * 29.0);
	float grain = value_noise(panel * vec3(92.0, 330.0, 196.0));
	float worn = edge * smoothstep(0.31, 0.89, 0.65 * mottling + 0.35 * grain);
	vec3 base = finish.rgb * (0.72 + 0.24 * mottling + 0.28 * grain);
	ALBEDO = mix(base, vec3(0.46, 0.49, 0.51), worn * 0.51);
	METALLIC = mix(0.58, 0.85, worn);
	ROUGHNESS = clamp(0.48 + 0.22 * grain - 0.21 * worn, 0.28, 0.77);
}
