shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

#include "res://shaders/space.gdshaderinc"

uniform sampler2D background : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform float inclination = 0.27;

float disk_density(vec2 disk, float radius) {
	vec2 azimuth = disk / max(radius, 0.002);
	float rotation = TIME * 0.34 / sqrt(0.23 + radius) - log(max(radius, 0.03)) * 0.88;
	vec2 flow = mat2(vec2(cos(rotation), sin(rotation)), vec2(-sin(rotation), cos(rotation))) * azimuth;
	float braid = value_noise(vec3(radius * 42.0, flow * 6.0));
	float fiber = value_noise(vec3(radius * 126.0, flow * 14.0));
	float streaks = smoothstep(0.25, 0.85, 0.71 * braid + 0.29 * fiber);
	float rings = 0.82 + 0.18 * sin(radius * 101.0 + braid * 3.8);
	return (0.24 + streaks * 0.91) * rings;
}

vec3 plasma(float radius, float horizontal) {
	float inner_heat = 1.0 - smoothstep(0.29, 0.81, radius);
	float velocity = clamp(horizontal, -1.0, 1.0);
	float doppler = pow(1.0 / (1.0 - 0.27 * velocity), 3.0);
	vec3 outer = vec3(0.33, 0.062, 0.018);
	vec3 hot = mix(vec3(0.94, 0.40, 0.14), vec3(0.83, 0.94, 1.0), smoothstep(-0.1, 0.92, velocity) * 0.67);
	return mix(outer, hot, inner_heat) * doppler;
}

float lens_line(float x, float width, float pixel) {
	return exp(-pow(x / max(width, pixel * 0.77), 2.0)) * min(1.0, width / max(pixel * 0.65, 0.0001));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float radius = length(p);
	float pixel = max(fwidth(radius), 0.001);
	float shadow = 1.0 - smoothstep(0.282 - pixel, 0.282 + pixel, radius);
	float fade = 1.0 - smoothstep(0.70, 0.97, radius);
	float lens = 0.078 / (0.14 + radius * radius * 2.8);
	vec2 uv_scale = 1.0 / (VIEWPORT_SIZE * max(vec2(length(dFdx(p)), length(dFdy(p))), vec2(0.001)));
	vec2 displaced = SCREEN_UV - (p / max(radius, 0.003)) * lens * fade * uv_scale;
	vec2 sample_uv = clamp(displaced, vec2(0.002), vec2(0.998));
	// Depth is reversed: greater depth means the displaced pixel is foreground.
	float foreground = step(FRAGCOORD.z + 0.0002, texture(scene_depth, sample_uv).r);
	vec3 behind = texture(background, mix(sample_uv, SCREEN_UV, foreground)).rgb;

	vec2 disk_xy = mat2(vec2(0.974, 0.227), vec2(-0.227, 0.974)) * p;
	float tilt = max(inclination * 0.78, 0.10);
	vec2 disk_coords = vec2(disk_xy.x, disk_xy.y / tilt);
	float disk_radius = length(disk_coords);
	float disk_extent = smoothstep(0.262, 0.320, disk_radius) * (1.0 - smoothstep(0.68, 0.94, disk_radius));
	float nearer_half = smoothstep(-0.018, 0.018, disk_xy.y);
	float disk = disk_extent * disk_density(disk_coords, disk_radius) * (1.0 - shadow * (1.0 - nearer_half));
	vec3 disk_color = plasma(disk_radius, -disk_coords.x / max(disk_radius, 0.003));

	float up = clamp(-disk_xy.y / max(radius, 0.003), 0.0, 1.0);
	float down = clamp(disk_xy.y / max(radius, 0.003), 0.0, 1.0);
	float arch_radius = 0.302 + 0.23 * pow(up, 1.55);
	float underside_radius = 0.293 + 0.069 * pow(down, 1.28);
	float arch_delta = radius - arch_radius;
	float underside_delta = radius - underside_radius;
	float arch_width = (0.014 + 0.025 * up);
	float arch_tex = disk_density(vec2(disk_xy.x, disk_xy.y * 0.45), clamp(0.43 + arch_delta * 3.9, 0.26, 0.86));
	float arch = lens_line(arch_delta, arch_width, pixel) * smoothstep(0.01, 0.30, up) * (0.33 + arch_tex);
	arch += lens_line(arch_delta - 0.039, 0.010, pixel) * up * arch_tex * 0.46;
	float underside = lens_line(underside_delta, 0.013, pixel) * smoothstep(0.08, 0.72, down) * 0.65;
	float arcs = (arch * 0.81 + underside) * (1.0 - shadow);
	vec3 arcs_color = plasma(0.39 + abs(arch_delta), -disk_xy.x / max(radius, 0.003));

	float hot_ring = lens_line(radius - 0.287, 0.0045, pixel);
	float second_ring = lens_line(radius - 0.299, 0.0026, pixel);
	float shimmer = 0.68 + 0.32 * value_noise(vec3(p * (18.0 / max(radius, 0.01)), TIME * 0.21));
	vec3 rim_color = plasma(0.31, -disk_xy.x / max(radius, 0.003));
	float halo = exp(-abs(radius - arch_radius) * 9.0) * up * 0.054
		+ exp(-abs(radius - 0.29) * 17.0) * 0.036;
	vec3 light = disk_color * disk * 1.37 + arcs_color * arcs
		+ rim_color * ((hot_ring * 1.49 + second_ring * 0.41) * shimmer + halo);
	float dust_cover = clamp(disk * 0.95 + arcs * 0.44, 0.0, 0.82);
	ALBEDO = behind * (1.0 - shadow) * (1.0 - dust_cover) + light;
	ALPHA = clamp(max(shadow, max(fade * 0.86, max(disk_extent, arcs))), 0.0, 1.0);
}
