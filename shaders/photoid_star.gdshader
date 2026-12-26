shader_type spatial;
render_mode unshaded, cull_back;

#include "res://shaders/space.gdshaderinc"

uniform float impact = -1.0;
uniform vec3 strike_axis = vec3(0.68, 0.38, 0.63);
varying vec3 surface;

void vertex() {
	surface = normalize(VERTEX);
	float time_after = max(impact, 0.0);
	float angle = acos(clamp(dot(surface, strike_axis), -1.0, 1.0));
	float ridge = exp(-abs(angle - time_after * 2.1) * 9.0);
	float collapse = smoothstep(0.55, 2.75, time_after);
	float tearing = value_noise(surface * 17.0 + vec3(time_after * 0.75));
	VERTEX *= 1.0 + step(0.0, impact) * ridge * 0.18 - collapse * (0.10 + tearing * 0.17);
}

void fragment() {
	vec3 point = normalize(surface);
	float granule = value_noise(point * 12.0 + vec3(TIME * 0.14, 0.0, 0.0));
	float turbulence = value_noise(point * 29.0 + granule * 3.4);
	float cells = value_noise(point * 67.0 + vec3(turbulence * 4.3, granule * 2.6, 4.0));
	float filaments = pow(smoothstep(0.28, 0.82, cells * 0.63 + turbulence * 0.37), 1.6);
	float heat = 0.31 + granule * 0.29 + filaments * 0.39;
	float limb = 0.66 + 0.34 * max(dot(normalize(NORMAL), normalize(VIEW)), 0.0);
	float latitude = acos(clamp(dot(point, strike_axis), -1.0, 1.0));
	float fracture = value_noise(point * 19.0 + vec3(turbulence * 1.7));
	float wave = exp(-abs(latitude - max(0.0, impact) * 2.1 + (fracture - 0.5) * 0.33) * 10.0) * step(0.0, impact);
	float hot_spot = exp(-latitude * 7.0 - max(0.0, impact) * 2.4) * step(0.0, impact);
	float shutdown = 1.0 - smoothstep(0.55, 2.8, impact) * (0.86 + 0.12 * fracture);
	ALBEDO = mix(vec3(0.68, 0.12, 0.02), vec3(1.0, 0.73, 0.27), heat)
				+ vec3(1.0, 0.81, 0.54) * (wave * 1.5 + hot_spot * 2.25);
	ALBEDO *= shutdown * limb;
}
