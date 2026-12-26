// Lamplight that gathers on the child's bed as the night comes: an invitation,
// in place of a clock. It lies over the quilt and a little of the floor.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

global uniform float gg_night;
uniform vec4 lamplight : source_color = vec4(1.0, 0.76, 0.38, 1.0);
// 1.0 breathes slowly; 0.0 holds still (Less motion).
uniform float pulse = 1.0;
// 1.0 shines by day as well (a candle in the snow).
uniform float own_light = 0.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float away = length(pow(abs(p), vec2(2.4)));
	float a = 1.0 - smoothstep(0.12, 1.0, away);
	float beat = 1.0 - pulse * 0.24 * (0.5 + 0.5 * sin(TIME * 1.5));
	ALBEDO = lamplight.rgb * a * a * 0.62 * beat * max(own_light, smoothstep(0.15, 1.0, gg_night));
}
