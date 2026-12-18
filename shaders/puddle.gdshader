// A thin glaze over the actual path. A dark damp rim and a broken sky
// reflection let the cobbles and dirt show through without a screen texture.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

global uniform float gg_wind;
global uniform float gg_rain;
global uniform float gg_dusk;
global uniform float gg_detail;
uniform float splash = 1.0;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float cloud(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash(cell), hash(cell + vec2(1,0)), f.x),
		mix(hash(cell + vec2(0,1)), hash(cell + vec2(1)), f.x), f.y);
}

// Paired glints on a raised wave. The darker trough between them
// bends the reflected patches of sky as the wave passes.
float ripple(float distance_out, float age, float reach, float width) {
	float front = distance_out - age * reach;
	float outer = 1.0 - smoothstep(0.002, width, abs(front));
	float inner = 1.0 - smoothstep(0.001, width, abs(front + reach * 0.23));
	float trough = 1.0 - smoothstep(0.0, width * 1.6, abs(front + reach * 0.11));
	return (outer + 0.52 * inner - 0.48 * trough)
		* smoothstep(0.0, 0.09, age) * (1.0 - smoothstep(0.19, 1.0, age));
}

// Each new drop lands somewhere slightly different.
float patter(vec2 p, float phase, float width) {
	float n = floor(phase);
	vec2 shift = vec2(hash(vec2(n, 0.7)), hash(vec2(n, 8.1))) - 0.5;
	return ripple(length(p + shift * 0.22), fract(phase), 0.25, width);
}

void fragment() {
	vec2 p = 2.0 * UV - 1.0;
	float t = TIME * gg_wind;
	float seed = dot(MODEL_MATRIX[3].xz, vec2(0.38, 0.7));
	// The outline stays still, with two little beads left on the muddy edge.
	vec2 q = p + vec2(0.105 * sin(p.y * 5.2 + seed), 0.135 * cos(p.x * 6.0 + seed));
	float d = length(q) - 0.685 + 0.033 * sin(14.0 * q.x + 9.0 * q.y + seed);
	d = min(d, length((p - vec2(-0.64,0.62)) * vec2(0.8,1.25)) - 0.077);
	d = min(d, length((p - vec2(0.68,-0.54)) * vec2(0.8,1.25)) - 0.054);
	float pixel = max(0.011, 1.15 * fwidth(p.x) + 0.45 * fwidth(p.y));
	float wet = 1.0 - smoothstep(-0.018 - pixel, pixel, d);
	float mud = 1.0 - smoothstep(-0.011, 0.115, d);
	float detail = 1.0 - smoothstep(7.0, 21.0, length(VERTEX));
	vec2 pos = p * vec2(1.02, 0.72);
	float wave = 0.0;
	if (detail > 0.0 && gg_rain > 0.0 && gg_wind > 0.0) {
		wave = patter(pos - vec2(0.24,0.11), t * 1.01 + seed, pixel);
		wave += patter(pos + vec2(0.29,0.08), t * 1.23 - seed, pixel);
		if (gg_detail > 0.0) {
			wave += patter(pos - vec2(0.02,-0.2), t * 0.93 + 3.0 * seed, pixel);
			wave += patter(pos + vec2(0.12,-0.17), t * 0.91 + seed, pixel);
		}
		wave *= detail * 0.72;
	}
	if (splash < 1.0) {
		wave += ripple(length(pos), splash, 0.86, pixel + 0.023);
		wave += 0.75 * ripple(length(pos), max(0.0, splash - 0.18) * 1.22, 0.75, pixel + 0.012);
	}
	// Sample a painted sky along the reflected view ray. The reflected
	// clouds slide across the path naturally as the camera moves past.
	vec3 ray = reflect(normalize(world - CAMERA_POSITION_WORLD), vec3(0,1,0));
	float horizon = 1.0 - clamp(ray.y, 0.0, 1.0);
	vec2 drift = world.xz + ray.xz * (2.3 / max(0.33, ray.y)) + vec2(t * 0.06, 0.0);
	float glimmer = sin(12.0 * pos.y + seed + t * 0.88 + 0.7 * sin(7.0 * pos.x - t * 0.61));
	drift.y += glimmer * 0.048 + wave * 0.31;
	float cover = cloud(drift * 0.69);
	if (gg_detail > 0.0 && detail > 0.0) {
		cover = mix(cover, cloud(drift * vec2(1.62, 2.34)), 0.24 * detail);
	}
	vec3 sky = mix(vec3(0.23,0.57,0.81), vec3(0.32,0.53,0.68), gg_rain);
	vec3 light = mix(vec3(0.96,1.0,1.0), vec3(1.0,0.79,0.54), gg_dusk);
	sky = mix(sky, vec3(0.49,0.42,0.68), gg_dusk);
	float silver = smoothstep(0.42, 0.7, cover + 0.14 * horizon);
	vec3 water = mix(sky, light, 0.57 * silver + 0.24 * horizon);
	float rim = 1.0 - smoothstep(0.005, 0.018 + pixel, abs(d + 0.045));
	float glint = smoothstep(0.94,1.0,glimmer) * smoothstep(0.63,0.81,cover) * detail;
	float bright = clamp(0.53 * rim * smoothstep(0.15,0.81,glimmer) + glint + wave, -0.32, 1.0);
	ALBEDO = mix(vec3(0.15,0.15,0.14), mix(water,light,bright), wet);
	ALPHA = mix(mud * 0.41, 0.60 + 0.17 * horizon + abs(bright) * 0.22, wet);
}
