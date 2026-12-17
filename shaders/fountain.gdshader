shader_type spatial;
render_mode specular_disabled, cull_disabled;

#include "res://shaders/storybook_common.gdshaderinc"

global uniform float gg_wind;
global uniform float gg_dusk;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (see_through_cut(world, FRAGCOORD.xy)) {
		discard;
	}
	// Less motion sets gg_wind to zero, freezing highlights and ripples.
	float t = TIME * gg_wind;
	vec3 sky = mix(vec3(0.85, 0.995, 1.0), vec3(1.0, 0.81, 0.56), gg_dusk);
	float edge = 1.0 - abs(dot(NORMAL, VIEW));
	if (UV2.x > 0.5) {
		float pulse = sin(18.0 * UV.y - 10.8 * t + UV2.y * 6.28);
		float bright = smoothstep(0.20, 1.0, pulse);
		vec3 stream = mix(vec3(0.18, 0.67, 0.80), sky, 0.23 + bright * 0.36 + edge * 0.40);
		ALBEDO = stream;
		EMISSION = stream * 0.26;
	} else {
		// Fold the pool into equal sectors to find the nearest landing
		// without a texture lookup or a loop over all spouts.
		vec2 p = abs(UV);
		vec2 q = vec2(max(p.x, p.y), min(p.x, p.y));
		float d = length(q - vec2(0.47, 0.0));
		if (UV2.y < 0.5) {
			d = min(length(q - vec2(1.24, 0.0)), length(q - vec2(0.87681)));
		}
		float wave = sin(UV.x * 14.0 + t) * sin(UV.y * 21.0 - 1.4 * t);
		float dist = d + wave * 0.012;
		float ripple = abs(fract(dist * 5.6 - t * 0.93) - 0.5);
		float foam = (1.0 - smoothstep(0.022, 0.115, ripple)) * (1.0 - smoothstep(0.1, 0.47, d));
		foam += 1.0 - smoothstep(0.032, 0.106 + wave * 0.04, d);
		vec3 teal = mix(vec3(0.062, 0.33, 0.44), vec3(0.18, 0.64, 0.68), 0.46 + 0.17 * wave + edge * 0.36);
		ALBEDO = mix(teal, sky, clamp(foam * 0.85, 0.0, 1.0));
		EMISSION = ALBEDO * (0.055 + foam * 0.07);
	}
}
