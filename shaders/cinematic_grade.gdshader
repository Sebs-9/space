shader_type canvas_item;
render_mode unshaded;

uniform sampler2D film_frame : hint_screen_texture, filter_linear, repeat_disable;
uniform float exposure = 1.0;
uniform float visibility = 1.0;
uniform float grain_time = 0.0;
uniform float glare = 0.45;
uniform float saturation = 0.87;
uniform float vignette_strength = 0.26;
uniform float grain_strength = 0.009;

vec3 highlight(vec2 uv) {
	vec3 sample_color = texture(film_frame, uv).rgb;
	float energy = max(sample_color.r, max(sample_color.g, sample_color.b));
	return sample_color * smoothstep(0.68, 1.0, energy);
}

void fragment() {
	vec2 p = SCREEN_UV;
	vec2 size = SCREEN_PIXEL_SIZE;
	vec3 source = texture(film_frame, p).rgb;
	vec3 spill = highlight(p + size * vec2(5.0, 2.0)) + highlight(p - size * vec2(5.0, 2.0));
	spill += highlight(p + size * vec2(-4.0, 5.0)) + highlight(p - size * vec2(-4.0, 5.0));
	spill += 0.45 * (highlight(p + size * vec2(25.0, 1.8)) + highlight(p - size * vec2(25.0, 1.8)));
	spill += 0.24 * (highlight(p + size * vec2(54.0, 1.0)) + highlight(p - size * vec2(54.0, 1.0)));
	vec3 graded = source * exposure + spill * (glare * 0.095);
	float luma = dot(graded, vec3(0.2126, 0.7152, 0.0722));
	graded = mix(vec3(luma), graded, saturation);
	graded *= mix(vec3(0.92, 1.02, 1.09), vec3(1.03, 1.0, 0.94), smoothstep(0.08, 0.62, luma));
	graded = graded / (1.0 + max(graded - 0.68, vec3(0.0)) * 0.40);
	float vignette = smoothstep(0.25, 1.12, length((p - 0.5) * vec2(1.55, 1.8)));
	float grain = fract(52.9829189 * fract(dot(floor(p / size), vec2(0.06711056, 0.00583715))
		+ grain_time * 0.031)) - 0.5;
	graded = graded * (1.0 - vignette * vignette_strength) + grain * grain_strength * smoothstep(0.016, 0.25, luma);
	COLOR = vec4(max(vec3(0.0), graded * visibility), 1.0);
}
