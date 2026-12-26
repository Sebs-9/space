vec3 hash3(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}

float value_noise(vec3 p) {
	vec3 g = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float lo = mix(mix(hash3(g).x, hash3(g + vec3(1,0,0)).x, f.x),
		mix(hash3(g + vec3(0,1,0)).x, hash3(g + vec3(1,1,0)).x, f.x), f.y);
	float hi = mix(mix(hash3(g + vec3(0,0,1)).x, hash3(g + vec3(1,0,1)).x, f.x),
		mix(hash3(g + vec3(0,1,1)).x, hash3(g + vec3(1,1,1)).x, f.x), f.y);
	return mix(lo, hi, f.z);
}

vec3 star_layer(vec3 direction, float scale, float probability) {
	vec3 p = direction * scale;
	vec3 bits = hash3(floor(p));
	vec3 offset = fract(p) - (0.28 + bits * 0.44);
	float gate = max(0.0, (probability - bits.x) / probability);
	float core = exp(-dot(offset, offset) * 52.0);
	vec3 tint = mix(vec3(0.49, 0.73, 1.0), vec3(1.0, 0.81, 0.61), bits.y);
	return tint * core * gate * gate;
}

vec3 starfield(vec3 ray) {
	return vec3(0.008, 0.012, 0.024) + star_layer(ray, 59.0, 0.48) * 1.8
		+ star_layer(ray, 146.0, 0.73) * 0.55 + star_layer(ray, 277.0, 0.85) * 0.19;
}

vec2 celestial_uv(vec3 direction) {
	vec3 d = normalize(direction);
	return vec2(fract(0.5 - atan(d.z, d.x + 0.000001) / TAU),
		0.5 - asin(clamp(d.y, -1.0, 1.0)) / PI);
}

vec3 turn_sky(vec3 direction, float heading, float tilt) {
	vec3 d = direction;
	d.xz = mat2(vec2(cos(heading), sin(heading)), vec2(-sin(heading), cos(heading))) * d.xz;
	d.yz = mat2(vec2(cos(tilt), sin(tilt)), vec2(-sin(tilt), cos(tilt))) * d.yz;
	return d;
}
