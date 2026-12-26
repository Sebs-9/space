shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;

uniform float age;
uniform vec3 drift;
varying float heat;

// Each shard is a short swept line, following its own launch velocity in vacuum.
void vertex() {
	vec3 offset = mat3(MODEL_MATRIX) * VERTEX;
	vec3 velocity = offset + drift;
	float life = COLOR.r * 0.74 + 0.26;
	float time = min(age, life);
	vec3 at = MODEL_MATRIX[3].xyz + velocity * time;
	vec3 right = normalize(cross(velocity, CAMERA_POSITION_WORLD - at));
	float size = (0.022 + COLOR.g * 0.039) * (1.0 - smoothstep(0.42, 1.0, age));
	at += right * (UV.x - 0.5) * size - offset * UV.y * min(time, 0.025 + COLOR.b * 0.054);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
	heat = 1.0 - smoothstep(0.05, life, age);
}

void fragment() {
	ALBEDO = mix(vec3(1.0, 0.15, 0.035), vec3(1.0, 0.93, 0.57), heat * (1.0 - UV.y));
	ALPHA = heat * (1.0 - UV.y * UV.y);
}
