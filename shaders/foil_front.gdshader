shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

uniform float frontier = -5.0;
uniform float width = 172.0;

void fragment() {
	vec2 p = (UV - 0.5) * width;
	float r = length(p);
	float angle = atan(p.y, p.x + 0.0001);
	float ripples = 0.72 * sin(angle * 17.0 + frontier * 0.34) + 0.38 * sin(angle * 29.0 - frontier * 0.28);
	float behind = frontier - r;
	float opened = smoothstep(0.0, 2.4, frontier);
	float rim = exp(-abs(behind + ripples) * 2.05);
	float halo = exp(-abs(behind + ripples) * 0.34);
	float echo = exp(-abs(behind - 3.0 - ripples * 0.6) * 1.25);
	float mapped = smoothstep(0.0, 7.0, behind);
	vec2 rotated = mat2(vec2(0.82, 0.57), vec2(-0.57, 0.82)) * p;
	vec2 lattice = abs(sin(rotated * vec2(0.52, 0.76)));
	float spacing = min(lattice.x, lattice.y);
	float lines = 1.0 - smoothstep(0.025, 0.12 + fwidth(spacing), spacing);
	float interference = 0.26 + 0.74 * pow(0.5 + 0.5 * sin(r * 0.76 - frontier * 0.43), 2.0);
	float seed = exp(-r * r * 0.5) * exp(-abs(frontier) * 0.29);
	ALBEDO = mix(vec3(0.13, 0.53, 0.82), vec3(0.88, 0.99, 1.0), rim * 0.79 + echo * 0.15) + seed;
	ALPHA = clamp(opened * (rim * 0.90 + halo * 0.22 + echo * 0.40 + mapped * (0.08 + lines * 0.22 * interference))
		+ seed, 0.0, 1.0) * (1.0 - smoothstep(76.0, 85.0, r));
}
