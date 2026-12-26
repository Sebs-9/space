shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// The vertex palette holds linear metal tints. Alpha tags luminous details.
varying vec3 point;
varying vec3 face;
uniform float span;
uniform float radius;
uniform bool detailed = false;
uniform bool hostile = false;

void vertex() {
	point = VERTEX;
	face = NORMAL;
}

float seed(vec2 tile) {
	vec3 h = fract(tile.xyx * vec3(.1031, .1030, .0973));
	h += dot(h, h.yzx + 33.33);
	return fract((h.x + h.y) * h.z);
}

void fragment() {
	vec3 n = abs(normalize(face));
	vec2 uv = n.z > max(n.x, n.y) ? point.xy : vec2(n.x > n.y ? point.y : point.x, point.z);
	uv *= vec2(2.4, .91);
	uv.y += seed(vec2(floor(uv.x), 2.0));
	float id = seed(floor(uv));
	vec2 edge = .5 - abs(fract(uv) - .5);
	float d = min(edge.x, edge.y);
	float pixel = max(fwidth(uv.x), fwidth(uv.y));
	float seam = (1.0 - smoothstep(.005, .013 + pixel, d)) * (1.0 - smoothstep(.04, .20, pixel));
	float brush = sin(uv.x * 106.0 + sin(uv.y * 4.0)) * (1.0 - smoothstep(.015, .062, pixel));
	float rim = pow(1.0 - max(0.0, dot(NORMAL, VIEW)), 3.0);
	ALBEDO = COLOR.rgb * (.75 + .42 * id) * (1.0 - .58 * seam) * (.97 + .03 * brush);
	METALLIC = .58 + .23 * id;
	ROUGHNESS = .53 - id * .21 + .13 * seam + brush * .045;
	EMISSION = COLOR.rgb * ((1.0 - COLOR.a) * 1.75 + rim * .14);
	if (detailed && COLOR.a > .99) {
		// Break up large panels with recessed fasteners and abraded edges.
		float visible = 1. - smoothstep(.045, .16, pixel);
		float lip = (1. - smoothstep(.01, .034 + pixel, abs(d - .036))) * visible;
		float bolt = 1. - smoothstep(.009, .021 + pixel, length((edge - vec2(.093, .073)) * vec2(.55, 1.)));
		float wear = seed(floor(uv * vec2(16., 36.)));
		ALBEDO *= 1. - .72 * bolt * visible;
		ALBEDO += lip * (.015 + .048 * wear);
		ROUGHNESS = clamp(ROUGHNESS + .12 * (wear - .5) * visible - lip * .09, .24, .78);
		float drives = length(vec2(abs(point.x) - span, point.y));
		float backlight = smoothstep(2.2, 4.3, point.z) * (1. - smoothstep(.55, 1.35, drives));
		vec3 spill = hostile ? vec3(.13, .047, .019) : vec3(.028, .078, .12);
		EMISSION += spill * backlight * (.22 + .78 * rim);
	}
	if (COLOR.a < .05) {
		vec2 turbine = vec2(abs(point.x) - span, point.y) / radius;
		float r = length(turbine);
		float aa = min(.15, fwidth(r));
		float core = 1.0 - smoothstep(.19, .38 + aa, r);
		float ring = 1.0 - smoothstep(.032, .084 + aa, abs(r - .54));
		float vanes = .66 + .34 * cos(atan(turbine.y, turbine.x + .0001) * 16.0);
		ALBEDO = vec3(.026);
		EMISSION = COLOR.rgb * (core * 1.7 + ring * .92 * vanes + .035) + vec3(.47) * core;
	}
}
