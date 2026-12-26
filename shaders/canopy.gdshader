shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 glass_tint : source_color = vec4(0.17, 0.54, 0.75, 1.0);
varying vec3 local_position;

void vertex() {
	local_position = VERTEX;
}

void fragment() {
	float facing = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float fresnel = pow(1.0 - facing, 3.0);
	float deck_light = exp(-abs(local_position.y + 0.065) * 56.0);
	float panes = smoothstep(0.09, 0.32, abs(sin(local_position.z * 9.5)));
	ALBEDO = mix(glass_tint.rgb * 0.17, glass_tint.rgb * 0.72, fresnel);
	METALLIC = 0.33;
	ROUGHNESS = mix(0.12, 0.22, deck_light);
	SPECULAR = 0.68;
	EMISSION = glass_tint.rgb * (0.08 + 0.24 * fresnel + 0.23 * deck_light * panes);
}
