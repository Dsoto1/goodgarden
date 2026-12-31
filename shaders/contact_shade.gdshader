shader_type spatial;
render_mode unshaded, blend_mul, cull_disabled, depth_draw_never, fog_disabled;

#include "res://shaders/breeze.gdshaderinc"
global uniform float gg_wind;
global uniform float gg_detail;
global uniform float gg_dusk;
global uniform float gg_snow;
global uniform float gg_rain;
uniform sampler2D pigment : filter_linear_mipmap, repeat_enable;

varying flat float radius;
varying vec2 leaf_uv;
varying flat float strength;

void vertex() {
	radius = UV2.x < 0. ? abs(UV.x) : 0.;
	strength = 0.;
	leaf_uv = vec2(0.);
	if (radius > 0. && gg_detail > 0.) {
		// Vary the drift at each corner. The same patch of leaves
		// opens and closes, with no flicker or scrolling on the path.
		float gust = gg_wind > 0. ? breeze_crest(VERTEX.xz, TIME) : .4;
		leaf_uv = VERTEX.xz * .224 + vec2(.055,.026) * gust;
		strength = gg_detail * (1.-gg_rain) * (1.-gg_dusk) * (1.-gg_snow);
	}
}

void fragment() {
	// UV and the half-width in UV2 are metres. A percentage inset hid
	// the whole shadow under wide buildings. Keep the edge tight at the
	// foundation, then feather a cooler wash within the 64 cm margin.
	float d = length(max(abs(UV) - max(abs(UV2) - .075, vec2(0.)), vec2(0.)));
	float contact = 1.0 - smoothstep(.05, .31, d);
	float penumbra = 1.0 - smoothstep(.03, .63, d);
	float fade = 1.0 - smoothstep(20.0, 34.0, length(VERTEX));
	ALBEDO = vec3(1.) - (vec3(.26,.25,.23)*contact + vec3(.33,.28,.16)*penumbra)*fade;
	if (strength > 0. && fade > 0.) {
		float rim = 1. - smoothstep(.42, 1., length(UV)/radius);
		// The softened paint sheet keeps the pools legible at walking scale.
		vec2 marks = textureLod(pigment, leaf_uv, 1.7).rg;
		float gap = smoothstep(.34,.64, dot(marks,vec2(.64,.36)));
		vec3 tint = mix(vec3(.38,.26,.095), vec3(0.,.013,.072), gap);
		ALBEDO *= vec3(1.) - tint * (rim * strength * fade);
	}
	ALPHA = 1.0;
}
