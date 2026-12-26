shader_type spatial;
render_mode world_vertex_coords, diffuse_burley, specular_schlick_ggx, cull_disabled;

#include "res://shaders/space.gdshaderinc"

uniform vec3 origin;
uniform vec3 axis = vec3(0.0, 0.0, 1.0);
uniform vec3 tint = vec3(0.28, 0.59, 0.72);
uniform float frontier = -5.0;
uniform float marker_emission = 0.0;
uniform float squeeze = 0.978;
uniform float projection_density = 1.0;
varying float compression;
varying float seam;
varying vec3 point;
varying vec3 metal_point;

void vertex() {
	vec3 offset = VERTEX - origin;
	float height = dot(offset, axis);
	vec3 radial = offset - axis * height;
	float radius = length(radial);
	float pass = frontier - radius;
	float phase = clamp((pass + 1.75) / 8.75, 0.0, 1.0);
	compression = phase * phase * (3.0 - 2.0 * phase);
	seam = exp(-abs(pass) * 0.74);
	float slope = 6.0 * phase * (1.0 - phase) / 8.75;
	vec3 collapse_gradient = axis * compression - radial * (height * slope / max(radius, 0.02));
	NORMAL = normalize(NORMAL + collapse_gradient * (dot(NORMAL, axis) * squeeze / (1.0 - compression * squeeze)));
	metal_point = VERTEX - MODEL_MATRIX[3].xyz;
	VERTEX -= axis * height * compression * squeeze;
	point = VERTEX;
}

void fragment() {
	vec3 sheet = point - origin;
	float noise = value_noise(metal_point * 0.36);
	float band = abs(sin(dot(sheet, vec3(1.94, 0.47, 0.76)) * projection_density + noise * 2.1));
	float panels = min(abs(sin(metal_point.x * 1.1 + metal_point.z * 0.23)),
		abs(sin(metal_point.y * 1.8 + metal_point.z * 0.67)));
	float line = 1.0 - smoothstep(0.025, 0.12 + fwidth(panels), panels);
	float grain = value_noise(metal_point * vec3(1.4, 13.0, 7.0));
	grain = mix(grain, 0.50, smoothstep(0.19, 0.66, fwidth(grain)));
	band = mix(band, 0.57, smoothstep(0.36, 0.95, fwidth(band)));
	vec3 physical = tint * (0.65 + 0.30 * noise + 0.12 * grain) * (1.0 - line * 0.46);
	vec3 projection = mix(tint * vec3(0.38, 0.63, 0.70), vec3(0.30, 0.82, 0.94), band * band * 0.70);
	ALBEDO = mix(physical, projection, compression);
	METALLIC = mix(0.76 - line * 0.22, 0.12, compression);
	ROUGHNESS = mix(clamp(0.31 + grain * 0.21 + line * 0.32, 0.27, 0.82), 0.69, compression);
	SPECULAR = 0.48;
	EMISSION = vec3(0.18, 0.51, 0.82) * seam * 0.53 + projection * compression * (0.22 + 0.50 * band * band);
	EMISSION += tint * marker_emission * (1.0 - compression * 0.82);
}
