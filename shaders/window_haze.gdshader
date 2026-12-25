// What a misted window lets through of the valley behind it: a tiny picture
// made of the large one, so soft that only its colours are left. A lit window
// or a lantern counts for more than what is round it, as light does in mist.
shader_type canvas_item;
render_mode unshaded, blend_disabled;

global uniform float gg_lamps;
uniform sampler2D valley : filter_linear, repeat_disable;

void fragment() {
	vec3 sum = vec3(0.0);
	float whole = 0.0;
	for (int y = -4; y <= 4; y++) {
		for (int x = -4; x <= 4; x++) {
			vec2 by = vec2(float(x), float(y));
			vec3 here = textureLod(valley, clamp(UV + by * vec2(0.018, 0.022), 0.002, 0.998), 0.0).rgb;
			float lit = smoothstep(0.20, 0.45, min(here.r, here.g) - here.b) * smoothstep(0.75, 0.95, here.r);
			float much = exp(-dot(by, by) * 0.13) * (1.0 + 7.0 * lit * gg_lamps);
			sum += here * much;
			whole += much;
		}
	}
	COLOR = vec4(sum / whole, 1.0);
}
