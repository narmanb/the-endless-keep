shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;

void fragment() {
	float edge = smoothstep(0.0,0.31,min(UV.x,1.0-UV.x));
	float fade = smoothstep(0.26,1.8,length(VERTEX)) * (1.0-smoothstep(0.1,1.0,UV.y));
	vec2 sample_point = UV * vec2(7.0,60.0) + vec2(0.0,floor(TIME*12.0)*0.045);
	float seed = dot(floor(sample_point),vec2(16.31,19.28));
	float mote = step(0.94,fract(sin(seed)*128.5)) * step(length(fract(sample_point)-0.5),0.15);
	ALBEDO = vec3(0.47,0.83,1.0);
	ALPHA = edge * fade * (0.16 + 0.46*mote);
}
