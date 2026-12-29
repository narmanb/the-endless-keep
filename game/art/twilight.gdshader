shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never;
varying vec3 direction;

void vertex() {
	direction = VERTEX;
	POSITION = PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * VERTEX, 1.0);
}

float hash(vec2 p) {
	return fract(sin(dot(p,vec2(23.5,81.37))) * 812.37);
}

float cloud(vec2 p) {
	vec2 f = smoothstep(vec2(0.0),vec2(1.0),fract(p));
	vec2 i = floor(p);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x), mix(hash(i+vec2(0,1)),hash(i+1.0),f.x),f.y);
}

void fragment() {
	vec3 ray = normalize(direction);
	float h = max(ray.y, 0.0);
	vec2 p = ray.xz / (h + 0.16);
	float mist = cloud(p*vec2(1.6,3.3))*0.59 + cloud(p*8.0)*0.29 + cloud(p*42.0)*0.12;
	vec3 horizon = mix(vec3(0.78,0.42,0.34), vec3(0.23,0.28,0.46),smoothstep(0.14,0.68,h));
	vec3 night = mix(horizon,vec3(0.08,0.09,0.23),smoothstep(0.48,0.99,h));
	float moon = distance(ray, normalize(vec3(0.259,0.777,-1.0)));
	night += vec3(0.67,0.74,0.72) * pow(max(0.0,1.0-moon*2.8),4.0);
	if (moon < 0.078) { night = vec3(1.0,0.91,0.66); }
	float wisps = floor(smoothstep(0.43,0.85,mist)*6.0)/6.0;
	ALBEDO = mix(night, vec3(0.135,0.127,0.245),wisps*0.88);
}
