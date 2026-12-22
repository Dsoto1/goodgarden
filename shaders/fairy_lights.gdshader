// Strings of little lights: every bulb of a place in one draw (FairyLights).
// A bright bead with a soft round glow, turned to the viewer. By day the glow
// is a tint on the snow behind it; as the light goes it fills the air.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;

#include "res://shaders/see_through.gdshaderinc"

global uniform float gg_dusk;
global uniform float gg_wind;
// While the child makes them dance, the lights run along their strings.
uniform float dance = 0.0;
varying vec3 paint;
varying float shine;
varying float bead_size;
varying flat vec3 at;

void vertex() {
	vec4 center = MODELVIEW_MATRIX[3];
	at = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[0].xyz);
	// Far-off strings stay a row of sparks instead of thinning to nothing.
	size *= max(1.0, -center.z / 21.0);
	MODELVIEW_MATRIX = mat4(vec4(size, 0.0, 0.0, 0.0), vec4(0.0, size, 0.0, 0.0), vec4(0.0, 0.0, size, 0.0), center);
	VERTEX.z += 0.16;
	bead_size = 1.0 - INSTANCE_CUSTOM.b; // 0: only a glow, round a star or a candle
	paint = COLOR.rgb;
	// Each bulb breathes in its own time (still, with Less motion).
	float slow = 0.86 + 0.14 * sin(TIME * gg_wind * (1.1 + INSTANCE_CUSTOM.r) + INSTANCE_CUSTOM.r * 40.0);
	float run = pow(0.5 + 0.5 * sin(INSTANCE_CUSTOM.g * 1.05 - TIME * gg_wind * 8.0), 2.0) * 1.5;
	shine = mix(slow, mix(1.35, run, gg_wind), dance);
}

void fragment() {
	if (see_through_cut(at, FRAGCOORD.xy)) {
		discard;
	}
	float r = length(UV - 0.5) * 2.0;
	float bead = bead_size * (1.0 - smoothstep(0.17, 0.25, r));
	float glow = pow(max(1.0 - r, 0.0), 2.2) * mix(0.46, 0.8, gg_dusk) * shine;
	float spark = 1.0 - smoothstep(0.02, 0.13, length(UV - vec2(0.47, 0.465)) * 2.0);
	ALBEDO = mix(mix(paint, vec3(1.0, 0.96, 0.86), clamp(shine - 0.72, 0.0, 0.8) * bead), vec3(1.0), spark * bead * 0.8);
	ALPHA = clamp(bead + glow, 0.0, 1.0);
}
