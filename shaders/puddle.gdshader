// A thin glaze over the actual path. A dark damp rim and a broken sky
// reflection let the cobbles and dirt show through without a screen texture.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

global uniform float gg_wind;
global uniform float gg_rain;
global uniform float gg_dusk;

float drop(vec2 p, float age) {
	float d = abs(length(p) - age * 0.23);
	return (1.0 - smoothstep(0.003, 0.014, d)) * smoothstep(0.0, 0.12, age) * (1.0 - age);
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
	float wet = 1.0 - smoothstep(-0.018, 0.006, d);
	float mud = 1.0 - smoothstep(0.0, 0.082, d);
	float reflected = 1.0 - clamp(dot(NORMAL, VIEW),0.0,1.0);
	vec3 sky = mix(vec3(0.47,0.73,0.86), vec3(0.52,0.63,0.73), gg_rain);
	sky = mix(sky, vec3(0.81,0.63,0.56), gg_dusk * 0.68);
	float cloud = sin(p.y * 8.0 + 1.2 * sin(p.x * 3.3 + seed) + t * 0.4);
	float shine = smoothstep(0.5, 1.0, cloud) * (0.5 + 0.5 * cos(p.x * 5.0 + seed));
	vec3 paint = mix(sky * 0.85, vec3(0.94,0.99,1.0), 0.28 * reflected + 0.35 * shine);
	vec2 pos = p * vec2(1.02, 0.72);
	float ring = drop(pos - vec2(0.22,0.12), fract(t * 0.83 + seed));
	ring += drop(pos + vec2(0.26,0.12), fract(t * 1.1 - seed));
	ring += drop(pos - vec2(0.08,-0.19), fract(t * 0.68 + seed * 3.1));
	float rim = (1.0 - smoothstep(0.007,0.022,abs(d + 0.047))) * smoothstep(0.1,0.6,cloud);
	float bright = clamp(0.55 * rim + ring * gg_rain,0.0,1.0);
	ALBEDO = mix(vec3(0.19,0.15,0.12), mix(paint,vec3(1.0),bright),wet);
	ALPHA = mix(mud * 0.41,0.56 + 0.23 * reflected + bright * 0.19,wet);
}
