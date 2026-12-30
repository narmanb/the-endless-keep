shader_type spatial;
render_mode unshaded, fog_disabled;

// Level zero is sampled explicitly for paint. Lower levels only supply averages.
uniform sampler2D pigments : filter_nearest_mipmap, repeat_disable;
// 0 Keep, 1 none, 2 Near Paint, 3 Close Grain, 4 Seamless, 5 Fixed
global uniform int surface_grain;
global uniform bool surface_strokes;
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
	return textureLod(pigments, (cell + fract(coord)) * vec2(0.25, 0.5), 0.0).rgb;
}

vec3 calm(float tile, vec2 coord, float level) {
	vec2 cell = vec2(mod(tile, 4.0), floor(tile / 4.0));
	return textureLod(pigments, (cell + fract(coord)) * vec2(0.25, 0.5), level).rgb;
}

// The grain presets and Van Gogh strokes below are adapted from
// painterly.gdshader in The Unwritten Path (narmanb), 71c3752 and 6029dbe.
// They use this castle's surface coordinates and drop the outdoor cases.
const vec2 G1 = vec2(0.27, 0.41);
const vec2 G2 = vec2(0.61, 0.18);
const vec2 G3 = vec2(0.16, 0.73);
const vec2 G4 = vec2(0.42, 0.29);

vec3 grained(vec3 c, float tile, vec2 uv, float d, float footprint) {
	if (surface_grain == 2 || surface_grain == 3) {
		c = mix(c, paint(tile, uv * 3.5 + G1), 0.68 * (1.0 - smoothstep(8.0, 26.0, d)));
	}
	if (surface_grain == 3) {
		float target = clamp(3.6 / footprint, 3.5, 36.0);
		float lo = target < 8.0 ? 3.5 : (target < 18.0 ? 8.0 : 18.0);
		float hi = target < 8.0 ? 8.0 : (target < 18.0 ? 18.0 : 36.0);
		vec2 oa = target < 8.0 ? G1 : (target < 18.0 ? G2 : G3);
		vec2 ob = target < 8.0 ? G2 : (target < 18.0 ? G3 : G4);
		float a = smoothstep(lo, hi, target);
		vec3 detail = mix(paint(tile, uv * lo + oa), paint(tile, uv * hi + ob), a);
		vec3 mean = mix(calm(tile, uv * lo + oa, 4.0), calm(tile, uv * hi + ob, 4.0), a);
		vec3 reference = mix(calm(tile, uv, 4.0), calm(tile, uv * 3.5 + G1, 4.0), 0.68 * (1.0 - smoothstep(8.0, 26.0, d)));
		vec3 lum = vec3(0.2126, 0.7152, 0.0722);
		float correction = clamp(dot(reference, lum) / max(dot(mean, lum), 0.06), 0.65, 1.40);
		c = mix(c, detail * mix(1.0, correction, 0.85), 0.89 * (1.0 - smoothstep(9.0, 58.0, d)));
	} else if (surface_grain == 4) {
		float target = log2(clamp(3.6 / footprint, 3.5, 36.0));
		vec4 delta = vec4(log2(3.5), 3.0, log2(18.0), log2(36.0)) - target;
		vec4 w = exp2(-0.65 * delta * delta);
		w /= dot(w, vec4(1.0));
		vec3 g = (paint(tile, uv * 3.5 + G1) - calm(tile, uv * 3.5 + G1, 3.0)) * w.x;
		g += (paint(tile, uv * 8.0 + G2) - calm(tile, uv * 8.0 + G2, 3.0)) * w.y;
		g += (paint(tile, uv * 18.0 + G3) - calm(tile, uv * 18.0 + G3, 3.0)) * w.z;
		g += (paint(tile, uv * 36.0 + G4) - calm(tile, uv * 36.0 + G4, 3.0)) * w.w;
		g *= min(1.65, inversesqrt(dot(w, w)));
		vec3 mean = calm(tile, uv, 3.0);
		vec3 layered = clamp(mean + (c - mean) * 0.38 + g * 1.45, vec3(0.0), vec3(1.0));
		c = mix(c, layered, 0.92 * (1.0 - smoothstep(7.0, 62.0, d)));
	} else if (surface_grain == 5) {
		vec2 u1 = uv * 5.7 + G1;
		vec2 u2 = vec2(uv.x * 0.86 - uv.y * 0.51, uv.x * 0.51 + uv.y * 0.86) * 13.3 + G2;
		vec3 fine = mix(paint(tile, u1), paint(tile, u2), 0.32);
		vec3 mean = mix(calm(tile, u1, 4.0), calm(tile, u2, 4.0), 0.32);
		c *= mix(vec3(1.0), clamp(fine / max(mean, vec3(0.08)), vec3(0.55), vec3(1.50)), 0.82);
	}
	return c;
}

vec2 hash2(vec2 q) {
	vec3 p3 = fract(vec3(q.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

float swell(vec2 q) {
	vec2 i = floor(q);
	vec2 f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i).x, hash2(i + vec2(1, 0)).x, f.x),
		mix(hash2(i + vec2(0, 1)).x, hash2(i + vec2(1)).x, f.x), f.y);
}

// q: metres on the surface. Returns the topmost stroke and its coverage.
vec4 strokes(vec2 q, float cell, vec2 heading, float swirl, float tile, float span, float level) {
	vec2 g = floor(q / cell);
	float best = -1.0;
	vec4 result = vec4(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 cl = g + vec2(float(i), float(j));
			vec2 r = hash2(cl + level * 57.0);
			vec2 c = (cl + r) * cell;
			float a = (swell(c * 0.21 + level * 3.1) - 0.5) * 6.2832 * swirl;
			vec2 dir = normalize(heading * cos(a) + vec2(-heading.y, heading.x) * sin(a));
			vec2 o = q - c;
			float along = dot(o, dir) / (cell * 1.6);
			float across = dot(o, vec2(-dir.y, dir.x)) / (cell * 0.48);
			across -= along * along * 0.8 * (r.x - 0.5);
			float shape = along * along + across * across;
			if (shape < 1.0 && r.y > best) {
				best = r.y;
				vec3 col = calm(tile, c / span, 2.0);
				col *= 0.86 + 0.30 * hash2(cl * 1.7 + level * 13.0).x;
				col *= mix(vec3(0.86, 0.96, 1.16), vec3(1.14, 1.04, 0.80), hash2(cl * 2.3 + level * 7.0).y);
				col *= 1.0 - 0.13 * smoothstep(0.55, 1.0, shape);
				result = vec4(col, 1.0);
			}
		}
	}
	return result;
}

vec3 stroked(vec3 c, float tile, vec2 uv, float up) {
	float span = tile < 1.5 ? 4.0 : 1.8;
	vec2 q = uv * span;
	vec2 heading = up > 0.63 ? vec2(1.0, 0.3) : vec2(1.0, 0.08);
	float swirl = 0.12;
	if (tile == 3.0 || tile == 6.0) {
		heading = vec2(0.0, 1.0);
	} else if (tile == 7.0) {
		heading = vec2(0.8, 0.6);
		swirl = 0.5;
	}
	heading = normalize(heading);
	vec2 qx = dFdx(q);
	vec2 qy = dFdy(q);
	float mpp = max(sqrt(abs(qx.x * qy.y - qx.y * qy.x)), max(length(qx), length(qy)) * 0.25);
	float lvl = log2(max(mpp, 0.0001) * 4.0 / 0.05);
	float l0 = floor(lvl);
	float cell = 0.05 * exp2(l0);
	vec4 s0 = strokes(q, cell, heading, swirl, tile, span, l0);
	vec4 s1 = strokes(q, cell * 2.0, heading, swirl, tile, span, l0 + 1.0);
	vec3 under = mix(c, calm(tile, uv, 3.0), 0.5) * 0.82;
	return mix(mix(under, s0.rgb, s0.a), mix(under, s1.rgb, s1.a), smoothstep(0.2, 0.8, fract(lvl)));
}

void fragment() {
	float tile = floor(UV2.x + 0.5);
	vec3 base = paint(tile, UV);
	float d = length(VERTEX);
	// Fixed brush positions in surface coordinates. Fade secondary flecks
	// before they become a field of isolated pixels down the corridor.
	if (surface_grain == 0) {
		vec3 flecks = paint(2.0, UV * 4.3);
		float grain = (flecks.g - 0.43) * (1.0 - smoothstep(2.0, 11.0, d));
		base *= 1.0 + 0.82 * grain;
	} else if (surface_grain > 1) {
		vec2 fp = abs(dFdx(UV)) + abs(dFdy(UV));
		base = grained(base, tile, UV, d, max(max(fp.x, fp.y) * 128.0, 0.001));
	}
	if (surface_strokes) {
		base = stroked(base, tile, UV, abs(face.y));
	}
	base *= stain;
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
	ALBEDO = mix(surface, haze, smoothstep(2.5, 26.0, d) * (surface_strokes ? 0.48 : 0.87));
}
