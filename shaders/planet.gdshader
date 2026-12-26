shader_type spatial;
render_mode unshaded, cull_back;

#include "res://shaders/space.gdshaderinc"

uniform vec3 star_direction = vec3(-0.65, 0.30, 0.63);
uniform float sector = 0.0;
uniform bool deep_space = false;
uniform vec3 ring_normal = vec3(0.0, 1.0, 0.0);
varying vec3 sphere_point;
varying vec3 world_normal;
varying vec3 world_point;

void vertex() {
	sphere_point = normalize(VERTEX);
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(world_normal);
	vec3 point = normalize(sphere_point);
	vec3 zonal = point * vec3(6.5, 21.0, 6.5);
	float coarse = value_noise(zonal + vec3(4.7, 0.0, 1.9));
	float warp = value_noise(zonal * 1.8 + vec3(coarse * 2.8, 8.6, 2.3));
	vec3 cloud_point = vec3(point.x * 9.0, point.y * 54.0, point.z * 9.0)
		+ vec3(coarse * 4.1, warp * 2.2, warp * 2.6);
	float fibers = value_noise(cloud_point) * 0.57 + value_noise(cloud_point * 2.4) * 0.43;
	float latitude = point.y + (coarse - 0.5) * 0.14 + (warp - 0.5) * 0.067;
	float stripe = 0.5 + 0.5 * sin(latitude * 46.0 + fibers * 2.8);
	float storm = smoothstep(0.50, 0.77, coarse) * smoothstep(0.27, 0.85, fibers);
	vec3 dark = mix(vec3(0.065, 0.19, 0.27), vec3(0.27, 0.092, 0.056), sector);
	vec3 middle = mix(vec3(0.22, 0.42, 0.52), vec3(0.56, 0.28, 0.15), sector);
	vec3 light = mix(vec3(0.53, 0.68, 0.77), vec3(0.79, 0.56, 0.38), sector);
	vec3 clouds = mix(mix(dark, middle, fibers), light, smoothstep(0.19, 0.91, stripe) * (0.52 + fibers * 0.38));
	clouds = mix(clouds, light, storm * 0.42);
	float sun = dot(n, normalize(star_direction));
	float day = smoothstep(-0.10, 0.78, sun);
	vec3 eye = normalize(CAMERA_POSITION_WORLD - world_point);
	float air = pow(1.0 - clamp(dot(n, eye), 0.0, 1.0), 4.1);
	vec3 air_tint = mix(vec3(0.23, 0.51, 0.84), vec3(0.76, 0.29, 0.13), sector);
	ALBEDO = clouds * (0.048 + day * (0.98 + fibers * 0.18)) + air_tint * air * (0.20 + day * 0.59);
	if (deep_space) {
		// Intersect the sun ray with the same tilted plane as the ring mesh.
		vec3 sun_dir = normalize(star_direction);
		float t = -dot(n, ring_normal) / max(dot(sun_dir, ring_normal), 0.001);
		float r = length(n + sun_dir * t) / 2.025;
		float shadow = sector * step(0.0, t) * smoothstep(.62, .655, r) * (1.0 - smoothstep(.93, .98, r));
		shadow *= .55 + .45 * smoothstep(.002, .017, abs(r - .807));
		float bands = sin(latitude * 19.0 + warp * .68) * .5 + .5;
		clouds = mix(clouds, mix(middle, light, bands), .44) * (.88 + .19 * fibers);
		float haze = pow(air, .44) * smoothstep(-.28, .38, sun);
		vec3 dusk = mix(air_tint, vec3(.98, .56, .23), sector * .36);
		ALBEDO = clouds * (.019 + pow(max(sun, 0.0), .65) * (1.12 - .59 * shadow))
			+ dusk * (.075 * air + .69 * haze) + light * air * air * day;
	}
}
