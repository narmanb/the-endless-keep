shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled;

varying float phase;

void vertex() {
	phase = MODEL_MATRIX[3].z * 11.0;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float tick = floor(TIME * 12.0 + phase);
	float halo = pow(max(0.0, 1.0 - length(p)), 3.0);
	float t = tick * 0.73;
	vec2 q = floor(p * 40.0) / 40.0;
	float y = 0.24 - q.y;
	float tongue = q.x + 0.039 * sin(y * 14.0 - t) + 0.065 * y * sin(t);
	float dist = length(vec2(tongue * (3.8 + y * 6.0), y * (1.3 + 0.19 * sin(t))));
	vec3 fire = vec3(1.0, 0.32, 0.045) * halo * 0.8;
	if (y > -0.03 && dist < 0.87) {
		fire += vec3(1.0,0.29,0.012);
		if (dist < 0.65) { fire += vec3(0.2,0.53,0.1); }
		if (dist < 0.42) { fire += vec3(0.1,0.3,0.64); }
	}
	for (int i = 0; i < 5; i++) {
		float age = fract(tick * 0.049 + float(i) * 0.23);
		float x = sin(float(i)*8.8 + age*4.0) * (0.12 + 0.11*age);
		if (length(q - vec2(x, -age * 0.94)) < 0.021) {
			fire += vec3(1.0,0.54,0.12) * (1.0 - age);
		}
	}
	ALBEDO = fire;
	ALPHA = 1.0 - smoothstep(13.0, 24.0, length(VERTEX));
}
