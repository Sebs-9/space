shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 tint : source_color;

// A single strip faces the lens even on an oblique approach.
void vertex() {
	vec3 axis = normalize(MODEL_MATRIX[2].xyz);
	vec3 eye = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	vec3 across = cross(axis, normalize(eye));
	float span = length(across);
	across = span > 0.001 ? across / span : normalize(MODEL_MATRIX[0].xyz);
	vec3 world = MODEL_MATRIX[3].xyz + MODEL_MATRIX[2].xyz * VERTEX.z
		+ across * (UV.x - 0.5) * 2.8;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
}

void fragment() {
	float t = UV.y;
	float x = abs(UV.x - 0.5) * 2.0;
	float flow = (1.0 - smoothstep(0.06, 0.99, t)) * smoothstep(0.0, 0.025, t);
	float w = max(0.052, fwidth(x) * 0.58);
	float filament = exp(-x * x / (w * w)) * min(1.0, 0.083 / w);
	float gas = exp(-x * 5.4) * (0.85 + 0.15 * sin(31.0 * t - 14.0 * TIME));
	float slug = exp(-abs(t - 0.052) * 19.0 - 7.0 * x);
	ALBEDO = (tint.rgb * (gas * 0.73 + filament * 0.81) + vec3(1.0, 0.91, 0.77) *
		(filament * (1.0 - t) * 0.91 + slug * 1.4)) * flow;
	ALPHA = 1.0;
}
