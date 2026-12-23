// Opaque painted water. Bank distances come from the river mesh so the
// current can follow every bend without a depth texture or a reflection pass.
shader_type spatial;
render_mode specular_disabled;

#include "res://shaders/storybook_common.gdshaderinc"

uniform vec3 deep : source_color = vec3(0.08, 0.404, 0.54);
uniform vec3 shallow : source_color = vec3(0.30, 0.675, 0.645);
uniform bool river = false;
uniform vec2 impact = vec2(0.0);
uniform float lake_radius = 0.0;
uniform float sea_x = 0.0;
global uniform float gg_wind;
global uniform float gg_detail;
global uniform float gg_rain;
global uniform float gg_dusk;

varying vec2 position_xz;

void vertex() {
	position_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

// A small arithmetic hash instead of repeated trig in the ripples.
float wash(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float brush(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(wash(i), wash(i + vec2(1,0)), f.x),
		mix(wash(i + vec2(0,1)), wash(i + vec2(1)), f.x), f.y);
}

void fragment() {
	float t = TIME * gg_wind;
	vec2 p = position_xz;
	float bank = 6.0;
	float speed = 0.10;
	float shallow_width = 3.0;
	if (river) {
		// U and V are signed metres from the north and south banks.
		bank = min(UV.x, UV.y);
		p.y = (UV.x - UV.y) * 0.5;
		speed = 0.38;
		shallow_width = 1.95;
	} else if (lake_radius > 0.0) {
		bank = lake_radius - length(p - MODEL_MATRIX[3].xz);
		shallow_width = 6.0;
	} else if (sea_x > 0.0) {
		// Match the two bends in Terrain._land at the harbour.
		bank = p.x - sea_x - 8.0 * sin(p.y * 0.035) - 4.0 * sin(p.y * 0.11);
		speed = -0.28;
		shallow_width = 9.0;
	}
	vec2 drift = p - vec2(t * speed, 0.0);
	float broad = brush(drift * vec2(0.45, 0.8));
	float wave = brush(drift * vec2(2.7, 0.92) + vec2(broad * 0.95, t * 0.09));
	float fleck = brush(drift * vec2(5.5, 2.2) + vec2(wave * 0.8, t * 0.16));
	float depth = smoothstep(-0.12, shallow_width, bank + (broad - 0.5) * 0.75);
	float slope = 1.0 - max(dot(NORMAL, VIEW), 0.0);
	float sky = slope * slope * slope;
	vec3 base = mix(shallow * vec3(.89,.87,.77), deep * vec3(.98,.78,.82), depth);
	base *= 0.86 + 0.22 * broad + 0.11 * wave;
	vec3 light_color = mix(vec3(0.72,0.94,1.0), vec3(1.0,0.73,0.45), gg_dusk);
	base = mix(base, light_color, sky * (0.23 + 0.18 * broad));
	// Irregular ribbons of reflected sky with little islands of sunlight.
	float detail = 1.0 - smoothstep(8.0, 42.0, length(VERTEX));
	float crest = 0.66 * wave + 0.34 * fleck;
	float glint = smoothstep(0.79, 0.94, crest) * detail;
	float ribbons = (1.0 - smoothstep(0.02, 0.085, abs(wave - 0.63))) * smoothstep(0.4, 0.82, fleck);
	float foam = ribbons * (0.025 + detail * 0.16);
	// A pale, broken wash curls along the land instead of ringing every object.
	float shore = bank + (wave - 0.5) * 0.44 + sin(t * 0.95 + p.x + p.y) * 0.055;
	foam += (1.0 - smoothstep(0.06, 0.16, abs(shore - 0.28))) * (0.10 + fleck * 0.36);
	if (river && impact.x != 0.0) {
		vec2 offset = position_xz - impact;
		float d = length(offset * vec2(1.0, 0.64));
		if (d < 5.5) {
			// Dense broken froth at the foot of the falls, then spreading arcs.
			float distance_out = d + 0.42 * (wave - 0.5) + 0.26 * (fleck - 0.5);
			float rings = abs(fract(distance_out * 0.85 - t * 0.50) - 0.5);
			foam += (1.0 - smoothstep(0.7, 2.0, distance_out)) * (0.48 + fleck);
			foam += (1.0 - smoothstep(0.018, 0.105, rings)) * (1.0 - smoothstep(1.5,5.3,d)) * (0.25 + fleck);
		}
	}
	// Occasional small circles, more numerous when rain patters on the water.
	if (gg_detail > 0.0 && detail > 0.01) {
		vec2 cell = position_xz * (0.38 + gg_rain * 0.55);
		float seed = wash(floor(cell));
		float age = fract(seed * 9.0 + t * (0.38 + gg_rain * 0.62));
		float ring = abs(length(fract(cell) - 0.5) - 0.34 * age);
		float fade = smoothstep(0.0,0.16,age) * (1.0 - smoothstep(0.25,1.0,age));
		foam += (1.0 - smoothstep(0.005,0.021,ring)) * fade * detail * 0.46 * step(seed, 0.11 + 0.6 * gg_rain);
	}
	base = mix(base, vec3(0.83,0.99,0.98), clamp(foam, 0.0, 1.0));
	glint *= 1.0 - 0.8 * gg_rain;
	ALBEDO = grade(mix(base, light_color, glint * 0.85));
	EMISSION = light_color * glint * 0.18 + base * (0.045 + sky * 0.08);
}
