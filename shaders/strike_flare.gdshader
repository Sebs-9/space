shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;

#include "res://shaders/space.gdshaderinc"

uniform vec4 tint : source_color;
uniform float age;
uniform float power = 1.0;
uniform bool detonation = false;

void vertex() {
	MODELVIEW_MATRIX = mat4(vec4(1.,0.,0.,0.), vec4(0.,1.,0.,0.), vec4(0.,0.,1.,0.), MODELVIEW_MATRIX[3]);
	MODELVIEW_MATRIX[0].x *= length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX[1].y *= length(MODEL_MATRIX[1].xyz);
}

void fragment() {
	vec2 p = 2.0 * UV - 1.0;
	float r = length(p);
	float core = exp(-r * 18.0);
	float cloud = exp(-r * 5.7);
	float flash = exp(-age * 10.5);
	float streak = exp(-abs(p.y) * 118.0 - abs(p.x) * 3.7);
	vec3 energy = (vec3(1.0, 0.94, 0.79) * (core * 3.4 + streak * 0.87) + tint.rgb * cloud * 1.6) * flash;
	if (detonation) {
		float swirl = value_noise(vec3(p * 12.0, age * 4.0));
		swirl += value_noise(vec3(p * 27.0, 0.4 + age * 9.0)) * 0.43;
		float gas = smoothstep(0.26, 0.86, swirl - r * 0.49) * exp(-r * 4.6);
		float heat = (1.0 - smoothstep(0.0, 0.90, age)) * smoothstep(0.0, 0.09, age);
		energy += mix(vec3(1.0, 0.17, 0.025), vec3(1.0, 0.71, 0.26), gas) * gas * heat * 2.3;
	}
	ALBEDO = energy * power * (1.0 - smoothstep(0.70, 1.0, r));
	ALPHA = 1.0;
}
