// The way to the next job, as light on the ground: warm in the middle, a
// breath of sky blue at the edges, and nothing hard anywhere. Slow waves of
// light run along it towards the goal, so it shows the direction without
// arrows. UV.x is in metres along the way, UV.y goes from edge to edge.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec2 shown; // metres: from the child to the far end
uniform float tip = 2.4; // metres of the far end that thin out
uniform float strength = 0.0;
uniform float still = 0.0; // Less motion: an even light
uniform vec2 lean = vec2(0.0); // from the way to where the child stands
uniform vec3 warm : source_color = vec3(1.0, 0.80, 0.30);
uniform vec3 pale : source_color = vec3(1.0, 0.97, 0.80);
uniform vec3 cool : source_color = vec3(0.36, 0.66, 0.98);

void vertex() {
	float near = 1.0 - smoothstep(shown.x, shown.x + 2.6, UV.x);
	VERTEX.xz += lean * near;
}

void fragment() {
	float s = UV.x;
	float across = abs(UV.y);
	float ends = smoothstep(shown.x + 0.05, shown.x + 1.1, s) * (1.0 - smoothstep(shown.y - tip, shown.y, s));
	// One wave every two metres, at a calm walking breath.
	float wave = 0.5 + 0.5 * sin(6.2832 * (s / 2.1 - TIME * 0.42));
	wave = mix(wave * wave, 0.45, still);
	// The edge wanders a little, like light through leaves.
	float width = 0.80 + 0.08 * sin(s * 2.3 + TIME * 0.5 * (1.0 - still)) + 0.12 * wave;
	float r = across / width;
	float body = exp(-r * r * 3.4) * (1.0 - smoothstep(0.7, 1.0, across));
	float heart = exp(-r * r * 15.0);
	ALBEDO = mix(mix(cool, warm, smoothstep(0.10, 0.52, body)), pale, heart * (0.45 + 0.55 * wave));
	ALPHA = clamp((body * (0.50 + 0.30 * wave) + heart * (0.16 + 0.34 * wave)) * ends * strength, 0.0, 0.95);
}
