shader_type spatial;
render_mode unshaded, fog_disabled;

uniform sampler2D pigments : filter_nearest, repeat_disable;
uniform sampler2D contact_map : filter_linear, repeat_disable;
uniform mat4 room_from_world;
uniform vec3 ambient;
uniform vec3 haze;
uniform vec3 bounds; // half width, center z, half depth
uniform vec4 lights[4]; // signed reach distinguishes amber and moonlight
varying vec3 point;
varying vec3 face;
varying vec3 stain;

void vertex() {
	mat4 room_from_model = room_from_world * MODEL_MATRIX;
	point = (room_from_model * vec4(VERTEX, 1.0)).xyz;
	face = mat3(room_from_model) * NORMAL;
	stain = COLOR.rgb;
}

vec3 paint(float tile, vec2 coord) {
	vec2 cell = vec2(mod(tile, 4.0), floor(tile / 4.0));
	return texture(pigments, (cell + fract(coord)) * vec2(0.25, 0.5)).rgb;
}

void fragment() {
	float tile = floor(UV2.x + 0.5);
	vec3 base = paint(tile, UV);
	float d = length(VERTEX);
	// Fixed brush positions in surface coordinates. Fade secondary flecks
	// before they become a field of isolated pixels down the corridor.
	vec3 flecks = paint(2.0, UV * 4.3);
	float grain = (flecks.g - 0.43) * (1.0 - smoothstep(2.0, 11.0, d));
	base = base * stain * (1.0 + 0.82 * grain);
	float lift = dot(face, vec3(-0.32,0.7,0.21));
	vec3 light = ambient * (0.88 + 0.34 * lift);
	float pulse = sin(floor(TIME * 12.0) * 1.7);
	for (int i = 0; i < 4; i++) {
		vec3 offset = lights[i].xyz - point;
		float radius = lights[i].w;
		float distance_to_light = length(offset);
		float strength = max(0.0, 1.0 - distance_to_light / max(0.01, abs(radius)));
		float facing = dot(face, offset / max(distance_to_light, 0.01));
		vec3 tint = radius < 0.0 ? vec3(0.56,1.13,1.53) : vec3(2.06,1.16,0.41) * (1.0 + pulse * 0.034);
		light += tint * strength * strength * (0.34 + max(0.0, facing));
	}
	float edge = min(bounds.x - abs(point.x), bounds.z - abs(point.z - bounds.y));
	float contact = mix(0.51, 1.0, smoothstep(0.0, 0.54, point.y + max(edge,0.0)));
	if (abs(face.y) < 0.5) {
		contact *= mix(0.57,1.0,smoothstep(0.0,0.48,point.y));
	}
	vec2 floor_uv = (point.xz - vec2(0.0,bounds.y)) / (2.0*bounds.xz) + 0.5;
	float shade = texture(contact_map, floor_uv).r;
	contact *= mix(shade, 1.0, smoothstep(0.01,0.44,point.y));
	vec3 surface = base * light * contact + vec3(0.027,0.021,0.046);
	// Roll off bright pigments while retaining the amber hue of the flame.
	vec3 hot = max(surface - 0.68, vec3(0.0));
	surface = min(surface,vec3(0.68)) + hot / (1.0 + 2.8 * hot);
	surface = mix(surface, stain, UV2.y);
	ALBEDO = mix(surface, haze, smoothstep(2.5, 26.0, d) * 0.87);
}
