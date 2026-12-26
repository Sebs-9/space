shader_type canvas_item;
render_mode unshaded;

#include "res://shaders/space.gdshaderinc"

uniform float progress = 0.0;
uniform float sector = 0.0;
uniform vec2 entrance = vec2(0.5);
uniform bool extended = false;

void fragment() {
	vec2 origin = mix(entrance, vec2(.5), smoothstep(.08, .48, progress));
	vec2 p = (SCREEN_UV - origin) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	float radius = length(p);
	vec2 ray = p / max(radius, 0.001);
	float depth = 1.0 / max(radius * 1.67, 0.038);
	float travel = progress * 17.5;
	float twist = depth * 0.19 + progress * 3.5;
	vec2 around = mat2(vec2(cos(twist), sin(twist)), vec2(-sin(twist), cos(twist))) * ray;
	float domain = value_noise(vec3(around * 3.1, depth * 0.30 - travel * 0.19));
	float flow = value_noise(vec3(around * (5.0 + domain * 2.5), depth * 0.47 - travel * 0.92));
	float currents = value_noise(vec3(around * 15.0 + flow * 1.7, depth * 0.32 - travel));
	float fog = exp(-depth * 0.094);
	float streaks = pow(smoothstep(0.34, 0.92, flow * 0.47 + currents * 0.53), 2.45);
	float pulse = 0.60 + 0.40 * sin(depth * 3.2 - travel * 2.4 + domain * 3.6);
	float middle = exp(-pow((progress - 0.50) * 14.0, 2.0));
	float mouth = exp(-radius * radius * 63.0);
	float envelope = smoothstep(0.08, 0.31, progress) * (1.0 - smoothstep(0.74, 0.99, progress));
	if (extended) {
		// Let the opening expand out of the portal and reveal the new sky from its center.
		float edge = smoothstep(.0, .98, radius);
		envelope = smoothstep(.045 + .10 * edge, .29 + .10 * edge, progress)
			* (1.0 - smoothstep(.62 + .12 * edge, .87 + .12 * edge, progress));
	}
	float zone = mix(sector, 1.0 - sector, smoothstep(0.43, 0.60, progress));
	vec3 ice = mix(vec3(0.10, 0.68, 1.0), vec3(1.0, 0.36, 0.14), zone);
	vec3 cloud = mix(vec3(0.17, 0.12, 0.39), vec3(0.41, 0.11, 0.20), zone);
	vec3 glow = cloud * (0.38 + 0.59 * flow) * fog
		+ ice * streaks * (0.54 + 0.80 * pulse) * fog
		+ ice * mouth * 0.37 + vec3(0.74, 0.87, 1.0) * middle * (0.27 + 0.41 * mouth);
	COLOR = vec4(glow + vec3(0.009, 0.015, 0.029), envelope);
}
