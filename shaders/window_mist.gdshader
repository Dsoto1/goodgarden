// A cottage window misted over from inside. Red in `marks` says how far the
// mist is wiped away, and there the valley shows (`beyond`: one picture of
// it). The mist itself lets only its colours through (`haze`), and in the
// evening the large soft light of the lanterns.
shader_type spatial;
render_mode unshaded, fog_disabled, cull_back;

#include "res://shaders/daylight.gdshaderinc"
#include "res://shaders/evening_lamps.gdshaderinc"
global uniform float gg_night;

const vec2 GLASS = vec2(0.615, 0.505); // half of it, in metres
const float BAR = 0.17; // the two across, above and below the middle

uniform sampler2D marks : filter_linear, repeat_disable;
uniform sampler2D beyond : source_color, filter_linear, repeat_disable;
uniform sampler2D haze : source_color, filter_linear, repeat_disable;
uniform sampler2D pigment : filter_linear_mipmap, repeat_enable;
uniform vec2 span = vec2(1.31, 1.09); // metres of the window the picture fills
uniform float seen = 0.0; // 1 when there is a picture
uniform float snows = 0.0;
uniform vec4 lights[5]; // where in the picture, how large, and its turn in the evening

varying vec2 at; // metres from the middle, y up
varying vec2 aside; // of the viewer

void vertex() {
	at = VERTEX.xy;
	UV = vec2(at.x, -at.y) / (2.0 * GLASS) + 0.5;
	vec3 viewer = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	aside = clamp(viewer.xy / max(viewer.z, 0.5), -1.0, 1.0);
}

// Flakes drifting down outside: one in most cells of a grid.
float flakes(vec2 p, float size, float time) {
	p.y -= time;
	p.x += 0.18 * sin(p.y * 1.3 + time * 0.6);
	float h = fract(sin(dot(mod(floor(p), 57.0), vec2(12.99, 78.23))) * 437.58);
	vec2 to = fract(p) - vec2(0.3 + 0.4 * h, 0.3 + 0.4 * fract(h * 7.3));
	return step(0.35, h) * (1.0 - smoothstep(size * 0.5, size, length(to)));
}

void fragment() {
	float here = texture(marks, UV).r;
	vec3 wash = texture(pigment, at * 0.83 + 0.17).rgb;
	vec3 beads = texture(pigment, at * 6.3).rgb;
	// It comes back from the edges in, so a line grows thin before it is gone.
	float clear = smoothstep(0.16, 0.40, here + (beads.g - 0.5) * 0.10);

	// A little of what is hidden by the frame shows as one looks round it.
	vec2 look = (vec2(at.x, -at.y) - vec2(aside.x, -aside.y) * 0.035) / span + 0.5;
	vec3 valley = texture(beyond, clamp(look, 0.002, 0.998)).rgb;
	vec3 through = texture(haze, clamp(look + (wash.rg - 0.5) * 0.05, 0.01, 0.99)).rgb;

	vec3 veil = mix(mix(vec3(0.83, 0.88, 0.91), vec3(0.72, 0.52, 0.60), gg_dusk), vec3(0.19, 0.205, 0.36), gg_night);
	// Before anybody has looked out: light from the sky, and snow below.
	vec3 nothing = veil * (0.58 + 0.16 * smoothstep(-0.1, 0.5, at.y) + 0.10 * (wash.g - 0.5));
	valley = mix(nothing, valley, seen);
	through = mix(nothing * 1.2, through, seen);

	// Thickest along the bars and in the corners, where the glass is coldest.
	vec2 bar = min(vec2(abs(at.x), abs(abs(at.y) - BAR)) - 0.028, GLASS - abs(at));
	float cold = 1.0 - smoothstep(-0.02, 0.085, min(bar.x, bar.y) + (wash.b - 0.5) * 0.05);
	float thick = 0.56 + 0.20 * cold + 0.22 * (wash.r - 0.5) + 0.05 * (beads.g - 0.5);
	vec3 mist = mix(through, veil, clamp(thick, 0.0, 0.94));
	mist += veil * 0.10 * smoothstep(0.68, 0.86, beads.b); // a bead of water here and there
	mist *= 1.0 - 0.13 * smoothstep(0.03, 0.18, here); // wet, beside a finger's way

	float glow = 0.0;
	float shine = 0.0;
	if (gg_lamps > 0.0) {
		for (int i = 0; i < 5; i++) {
			vec2 to = (look - lights[i].xy) * vec2(span.x / span.y, 1.0) / max(lights[i].z, 0.001);
			float d = dot(to, to);
			float lit = lamp_lit(lights[i].w) * step(0.001, lights[i].z);
			glow += exp(-d * 5.0) * lit;
			shine += exp(-d * 42.0) * lit;
		}
	}
	mist += vec3(1.0, 0.60, 0.22) * glow * 0.40 * (0.85 + 0.4 * beads.g);
	valley += vec3(1.0, 0.62, 0.26) * (glow * 0.10 + shine * 0.45) * seen;
	if (snows > 0.0) {
		vec2 air = look * vec2(10.8, 9.0);
		float t = TIME * gg_wind;
		vec3 snow = mix(vec3(0.95, 0.97, 1.0), vec3(0.62, 0.64, 0.80), gg_night);
		valley = mix(valley, snow, 0.75 * snows * max(flakes(air * 1.3, 0.13, -t * 1.4), flakes(air * 2.5 + 3.7, 0.13, -t * 1.9)));
	}
	// Through clean glass everything is a little deeper in colour, and the
	// water a finger has pushed aside lies along its way.
	valley = max(mix(vec3(dot(valley, vec3(0.3, 0.6, 0.1))), valley, 1.12) * 0.95, vec3(0.0));
	float rim = clear * (1.0 - smoothstep(0.46, 0.90, here));
	valley = mix(valley, veil * 1.06, rim * 0.34);
	ALBEDO = mix(mist, valley, clear);
}
