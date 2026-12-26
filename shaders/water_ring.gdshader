// A ring on still water: two thin crests with a darker trough behind them,
// widening quickly at first and then more slowly while they fade.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

global uniform float gg_dusk;
// The middle of the water, and how far from it the stone in it and its rim are.
uniform vec2 middle;
uniform vec2 rim = vec2(0.0, 1000.0);
// Less motion: the ring lies where it is and only fades.
uniform bool still = false;

varying vec4 ring; // how old (0 to 1), how strong
varying vec2 place;

void vertex() {
	ring = INSTANCE_CUSTOM;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz - middle;
	VERTEX.y += 0.006;
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float age = still ? 0.45 : 1.0 - pow(1.0 - ring.r, 1.7);
	float front = mix(0.05, 0.92, age);
	float soft = max(fwidth(d), 0.008);
	// Broad when the finger goes in, and thinner the farther they have run.
	float thin = mix(0.075, 0.040, age) + soft;
	float crest = 1.0 - smoothstep(thin * 0.35, thin, abs(d - front));
	float second = 1.0 - smoothstep(thin * 0.3, thin * 0.9, abs(d - front * 0.66));
	float third = 1.0 - smoothstep(thin * 0.3, thin * 0.8, abs(d - front * 0.36));
	float trough = 1.0 - smoothstep(0.0, thin * 1.9, abs(d - front + thin * 1.6));
	float fade = 1.0 - ring.r * ring.r;
	fade *= ring.g * (1.0 - smoothstep(0.62, 1.0, ring.r));
	float light = (crest + second * 0.62 * smoothstep(0.08, 0.3, age) + third * 0.36 * smoothstep(0.2, 0.5, age)) * fade;
	float shade = trough * 0.42 * fade * (1.0 - crest);
	float away = length(place);
	float inside = smoothstep(rim.x - 0.01, rim.x + 0.03, away) * (1.0 - smoothstep(rim.y - 0.03, rim.y, away));
	vec3 bright = mix(vec3(0.90, 1.0, 1.0), vec3(0.62, 0.66, 0.78), gg_dusk);
	ALPHA = clamp(light * 0.92 + shade, 0.0, 1.0) * inside;
	ALBEDO = mix(vec3(0.015, 0.14, 0.25), bright, clamp(light / max(light + shade, 0.001), 0.0, 1.0));
}
