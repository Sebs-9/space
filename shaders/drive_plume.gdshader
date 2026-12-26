shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;

uniform vec3 tint : source_color = vec3(.25, .72, 1.0);
varying vec3 box_position;
varying vec3 local_eye;

void vertex() {
	box_position = VERTEX;
	local_eye = (inverse(MODELVIEW_MATRIX) * vec4(0., 0., 0., 1.)).xyz;
}

void fragment() {
	// Integrate only the visible chord of a unit box behind the nozzle.
	vec3 ray = normalize(box_position - local_eye);
	vec3 end = mix(vec3(-.5), vec3(.5), step(vec3(0.), ray));
	vec3 span = abs(end - box_position) / max(abs(ray), vec3(.00001));
	float step_length = min(span.x, min(span.y, span.z)) / 12.;
	vec3 sample_at = box_position + ray * step_length * .5;
	float density = 0.;
	float core = 0.;
	for (int i = 0; i < 12; i++) {
		float z = sample_at.z + .5;
		float jet = .5 + .5 * cos(z * 28. - TIME * 5.);
		float width = .118 + .046 * jet + .065 * z;
		float r2 = dot(sample_at.xy, sample_at.xy) / (width * width);
		float fade = (1. - smoothstep(.05, 1., z)) * smoothstep(0., .036, z);
		density += exp(-r2) * fade;
		core += exp(-r2 * 4.) * fade * (1. - z) * (.52 + .48 * jet);
		sample_at += ray * step_length;
	}
	float grazing = 1. - abs(ray.z);
	ALBEDO = (tint * density * .89 + vec3(.69, .78, .93) * core) * step_length * (.43 + 2.8 * grazing);
	ALPHA = 1.;
}
