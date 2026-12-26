shader_type sky;

#include "res://shaders/space.gdshaderinc"

uniform float sector = 0.0;
uniform bool title_sky = false;
uniform int ray_steps = 22;
uniform sampler2D star_atlas : filter_linear_mipmap, repeat_enable;

vec3 deep_sky(vec3 ray) {
	vec3 pointing = turn_sky(ray, mix(0.70, -1.7, sector), mix(0.36, -0.45, sector));
	vec3 sampled = texture(star_atlas, celestial_uv(pointing)).rgb;
	vec3 volume_dust = turn_sky(pointing, 0.38, 0.94);
	float dust = value_noise(volume_dust * 19.0 + 4.0);
	float band = exp(-abs(volume_dust.y + 0.065 * sin(volume_dust.x * 8.0)) * 19.0);
	vec3 haze = mix(vec3(0.10, 0.15, 0.22), vec3(0.25, 0.16, 0.115), sector);
	return sampled + star_layer(ray, 138.0, 0.44) * 0.19 + haze * band * dust * 0.17
		+ vec3(0.004, 0.006, 0.012);
}

float density_field(vec3 p) {
	vec3 flow = p * vec3(1.1, 1.7, 0.83);
	float large = value_noise(flow + vec3(1.9, 7.1, 0.6));
	float medium = value_noise(flow * 2.17 + vec3(large * 1.8));
	float fine = value_noise(flow * 5.12 + vec3(5.7, 1.2, 9.1));
	return large * 0.55 + medium * 0.31 + fine * 0.14;
}

void sky() {
	vec3 ray = normalize(EYEDIR);
	vec3 stars = deep_sky(ray);
	if (AT_CUBEMAP_PASS) {
		COLOR = vec3(0.065, 0.078, 0.094) + min(stars, vec3(0.18)) * 0.16;
	} else {
		vec3 origin = vec3(0.22, -0.35, 2.5) + sector * vec3(2.0, -0.8, -0.4);
		float step_length = 10.0 / float(ray_steps);
		float transmittance = 1.0;
		vec3 radiance = vec3(0.0);
		for (int i = 0; i < 36; i++) {
			if (i >= ray_steps || transmittance < 0.015) {
				break;
			}
			float distance_from_view = 1.4 + (float(i) + 0.5) * step_length;
			vec3 point = origin + ray * distance_from_view;
			float sheet = point.y - point.x * mix(0.24, -0.27, sector)
				- sin(point.x * 0.49 + point.z * 0.39) * 0.83;
			float envelope = exp(-sheet * sheet * 0.64)
				* exp(-dot(point.xz, point.xz) * 0.024);
			float noise = density_field(point);
			float extinction = envelope * smoothstep(0.40, 0.73, noise) * 0.74;
			float segment = exp(-extinction * step_length);
			vec3 cool = mix(vec3(0.033, 0.10, 0.19), vec3(0.18, 0.064, 0.105), sector);
			vec3 hot = mix(vec3(0.22, 0.46, 0.68), vec3(0.66, 0.27, 0.17), sector);
			vec3 source = mix(cool, hot, smoothstep(0.38, 0.81, noise + 0.07 * sin(point.x * 1.8)));
			radiance += transmittance * (1.0 - segment) * source * 1.32;
			transmittance *= segment;
		}
		vec3 distant_light = normalize(vec3(mix(-0.65, 0.51, sector), 0.32, -0.81));
		float glare = max(dot(ray, distant_light), 0.0);
		radiance += mix(vec3(0.30, 0.55, 0.90), vec3(1.0, 0.57, 0.25), sector)
			* (0.15 * pow(glare, 29.0) + 0.75 * pow(glare, 1400.0));
		COLOR = radiance + stars * transmittance;
		if (title_sky) {
			vec3 sky_ink = radiance * vec3(0.14, 0.17, 0.21);
			COLOR = sky_ink + stars * (0.72 + 0.48 * transmittance) + starfield(ray) * 0.64;
		}
	}
}
