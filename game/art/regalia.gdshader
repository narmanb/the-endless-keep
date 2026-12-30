shader_type spatial;
render_mode unshaded, fog_disabled;

uniform sampler2D brush : filter_nearest;
uniform float flash = 0.0;
varying vec3 pigment;
varying float lift;

void vertex() {
	// Keep a cool fill on the silhouette opposite the warm top light.
	vec3 face = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	lift = dot(face, vec3(-0.47, 0.74, 0.39));
	pigment = COLOR.rgb;
}

void fragment() {
	vec3 light = mix(vec3(0.58, 0.63, 0.81), vec3(1.47, 1.28, 1.07),
		smoothstep(-0.69, 0.83, lift));
	vec3 paint = texture(brush, UV).rgb;
	vec3 cloth = pigment * paint * light;
	float hot = smoothstep(0.88, 0.98, max(pigment.r, pigment.b));
	ALBEDO = mix(mix(cloth, pigment, 0.58 * hot), vec3(1.0, 0.90, 0.72), flash);
}
