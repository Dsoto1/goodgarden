// A soft gold edge round something on a wall (the calendar page, the dress-up
// pegs): the same warm light that stands behind other things on offer
// (offer_halo), lying against the wall instead of facing the camera.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

uniform vec4 glow_color : source_color = vec4(1.0, 0.8, 0.42, 1.0);
uniform float strength = 0.6;
// Half the size of the thing, and how far the light reaches past it, in metres.
uniform vec2 page = vec2(0.7, 0.55);
uniform float reach = 0.22;
// 1.0 breathes slowly; 0.0 holds still (Less motion).
uniform float pulse = 1.0;

varying vec2 at;

void vertex() {
	at = VERTEX.xy;
}

void fragment() {
	float away = length(max(abs(at) - page, 0.0)) / reach;
	float a = 1.0 - smoothstep(0.0, 1.0, away);
	float beat = 1.0 - pulse * 0.3 * (0.5 + 0.5 * sin(TIME * 2.4));
	ALBEDO = glow_color.rgb * a * a * strength * beat;
}
