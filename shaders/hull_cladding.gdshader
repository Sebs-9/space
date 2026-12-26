shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 livery : source_color = vec4(0.42, 0.53, 0.58, 1.0);
varying vec3 hull_position;
varying vec3 hull_normal;

float hash_panel(vec2 cell) {
	return fract(sin(dot(cell, vec2(33.54, 11.28))) * 1769.56);
}

vec3 panel_layer(vec2 p) {
	float row = floor(p.x);
	p.y += hash_panel(vec2(row, 7.0)) * 0.76;
	vec2 cell = floor(p);
	vec2 tile = fract(p);
	float gap = min(min(tile.x, 1.0 - tile.x), min(tile.y, 1.0 - tile.y));
	float footprint = clamp(max(fwidth(p.x), fwidth(p.y)), 0.003, 0.12);
	float joint = (1.0 - smoothstep(0.014, 0.019 + footprint, gap)) * (1.0 - smoothstep(0.042, 0.12, footprint));
	float panel = 0.76 + 0.31 * hash_panel(cell + vec2(4.0, 2.0));
	float edge = smoothstep(0.014, 0.025 + footprint, gap) * (1.0 - smoothstep(0.042, 0.083 + footprint, gap));
	float brush = sin(p.y * 81.0 + sin(p.x * 14.0) * 0.6) * (1.0 - smoothstep(0.014, 0.065, footprint));
	float chips = step(0.61, hash_panel(vec2(floor(p.y * 12.0), row))) * (1.0 - smoothstep(0.018, 0.043, footprint));
	return vec3(panel * (1.0 - joint * 0.52), edge * (0.16 + chips * 0.21), brush);
}

void vertex() {
	hull_position = VERTEX;
	hull_normal = NORMAL;
}

void fragment() {
	vec3 weights = pow(abs(normalize(hull_normal)), vec3(7.0));
	weights /= weights.x + weights.y + weights.z;
	vec3 side = panel_layer(hull_position.yz * vec2(1.65, 0.55));
	vec3 deck = panel_layer(hull_position.xz * vec2(0.93, 0.54));
	vec3 stern = panel_layer(hull_position.yx * vec2(1.7, 0.84));
	vec3 finish = side * weights.x + deck * weights.y + stern * weights.z;
	vec3 worn_metal = mix(livery.rgb, vec3(0.22, 0.24, 0.25), 0.68);
	ALBEDO = mix(livery.rgb * finish.x * COLOR.rgb, worn_metal, finish.y * 0.64);
	METALLIC = mix(0.48, 0.84, finish.y);
	ROUGHNESS = clamp(0.64 - finish.y * 0.27 + finish.z * 0.045, 0.34, 0.72);
	SPECULAR = 0.46;
}
