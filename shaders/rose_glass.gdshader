shader_type spatial;
render_mode unshaded, depth_draw_never;
#include "res://shaders/rose_pattern.gdshaderinc"
global uniform float gg_dusk;
global uniform float gg_rain;

void fragment() {
	vec4 glass = rose(2.0 * UV - 1.0, false);
	// Keep each pane distinct even when the lamps behind it come on.
	ALBEDO = glass.rgb * (0.92 + 0.24 * gg_dusk - 0.09 * gg_rain);
	ALPHA = glass.a;
}
