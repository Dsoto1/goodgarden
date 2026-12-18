// A rose seen from the pews, the porch and the workbench. The first pane
// is at twelve o'clock and the same eight colours run clockwise everywhere.
uniform vec4 petals[8];

vec4 rose(vec2 p, bool light) {
	float r = length(p);
	float a = atan(p.x + 0.00001, -p.y) / (TAU / 8.0);
	float sector = floor(a + 0.5);
	int i = int(mod(sector, 8.0));
	float angle = (a - sector) * (TAU / 8.0);
	vec2 q = (vec2(sin(angle), cos(angle)) * r - vec2(0.0, 0.575)) / vec2(0.183, 0.33);
	float pane = length(q);
	vec3 tint = petals[i].rgb;
	vec3 honey = vec3(1.0, 0.755, 0.24);
	if (light) {
		float petal = 1.0 - smoothstep(0.79, 1.17, pane);
		float heart = 1.0 - smoothstep(0.18, 0.27, r);
		float rim = 1.0 - smoothstep(0.01, 0.075, abs(r - 0.94));
		return vec4(mix(tint, honey, max(heart, rim)), max(max(petal, heart), 0.58 * rim));
	}
	// Navy leading, honey-coloured studs and a fine brass outer ring.
	vec3 lead = vec3(0.12, 0.20, 0.31);
	vec3 colour = lead;
	float bevel = smoothstep(0.65, 1.0, pane);
	float glint = 1.0 - smoothstep(0.005, 0.14, abs(q.x + q.y * 1.5 - 0.75));
	tint = mix(tint, vec3(1.), 0.145 * (1.0 + q.y) + glint * 0.22);
	colour = mix(colour, tint * (1.0 - 0.29 * bevel), 1.0 - smoothstep(0.95, 1.0, pane));
	vec2 bead = vec2(0.5 - abs(a - sector), r - 0.79);
	float studs = 1.0 - smoothstep(0.039, 0.052, length(bead * vec2(0.64, 1.0)));
	float ring = 1.0 - smoothstep(0.012, 0.021, abs(r - 0.948));
	colour = mix(colour, honey, max(ring, studs));
	colour = mix(colour, honey, 1.0 - smoothstep(0.20, 0.214, r));
	colour = mix(colour, vec3(1.0, 0.92, 0.62), 1.0 - smoothstep(0.0, 0.15, r));
	return vec4(colour, 1.0 - smoothstep(0.982, 1.0, r));
}
