// Pressed snow picks up the light already on the ground, even in shadow.
shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, shadows_disabled, fog_disabled;

varying float weight;
varying float side;
varying float shape;

void vertex() {
	shape = INSTANCE_CUSTOM.b * 3.0;
	weight = INSTANCE_CUSTOM.r;
	side = INSTANCE_CUSTOM.g * 2.0 - 1.0;
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(1.0, 1.58);
	// Broad toe, a small notch at the instep and a round heel.
	p.x *= side;
	float toe = length((p - vec2(-0.022, -0.23)) * vec2(1.0, 0.84)) - 0.315;
	float arch = length((p - vec2(0.07, 0.056)) * vec2(1.0, 0.52)) - 0.171;
	float heel = length((p - vec2(0.0, 0.35)) * vec2(1.0, 0.99)) - 0.245;
	float d = min(min(toe, arch), heel);
	// The companion shares this pass. Four toes and a soft pad, two
	// halves of a cloven hoof, or the round print of the foal.
	if (shape > 0.5) {
		vec2 q = vec2(abs(p.x), p.y);
		if (shape < 1.5) {
			float pad = length((q - vec2(0.055, 0.125)) * vec2(0.83, 1.0)) - 0.195;
			float outer = length(q - vec2(0.328, -0.096)) - 0.092;
			float inner = length(q - vec2(0.135, -0.297)) - 0.108;
			d = min(pad, min(outer, inner));
		} else if (shape < 2.5) {
			d = length((q - vec2(0.193 + 0.11 * q.y, 0.0)) * vec2(1.0, 0.45)) - 0.141;
		} else {
			d = length(p * vec2(1.0, 0.79)) - 0.32;
			d = max(d, 0.015 - abs(p.x) - 0.65 * (0.095 - p.y));
		}
	}
	float soft = max(0.046, 0.64 * fwidth(d));
	float inside = 1.0 - smoothstep(-soft, soft, d);
	float lip = 1.0 - smoothstep(0.0, soft + 0.042, abs(d - 0.052));
	float tread = 1.0 - smoothstep(0.01, 0.026 + soft, abs(p.y + 0.13 - p.x * 0.12));
	float press = inside * (0.74 - 0.25 * p.y - 0.21 * tread * (1.0 - step(0.5, shape))) - lip * 0.32;
	ALBEDO = vec3(1.0) - vec3(0.36, 0.28, 0.18) * press * weight;
	ALPHA = 1.0;
}
