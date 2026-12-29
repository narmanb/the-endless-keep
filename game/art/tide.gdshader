shader_type spatial;
render_mode unshaded, fog_disabled;

varying vec2 pool;

void vertex() {
	pool = VERTEX.xz;
}

void fragment() {
	vec2 p = floor(pool * vec2(17.0, 33.0)) / vec2(17.0, 33.0);
	float t = floor(TIME * 8.0) / 8.0;
	float wave = sin(p.y * 7.0 + t + 1.7 * sin(p.x * 2.1 + t * 0.4));
	float chop = sin(p.y * 27.0 - t + wave * 3.9 + p.x * 1.8);
	float stripe = abs(p.x + 0.53 * wave + 0.43 * chop);
	float glow = 1.0 - smoothstep(0.0, 2.5, stripe);
	vec3 pigment = mix(vec3(0.031,0.098,0.177),vec3(0.078,0.368,0.416),glow);
	pigment += vec3(0.085,0.16,0.145) * step(0.62, wave + 0.42 * chop);
	pigment += vec3(0.34,0.49,0.45) * step(0.95, chop) * glow;
	ALBEDO = mix(pigment, vec3(0.08,0.26,0.32), smoothstep(6.0,19.0,length(VERTEX)));
}
