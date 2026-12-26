// Soft lamplight without a separate shadow pass or real light for every lamp.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
#include "res://shaders/evening_lamps.gdshaderinc"
global uniform float gg_rain;
global uniform float gg_wind;
global uniform float gg_christmas;
uniform bool ground = false;
varying float flame;
varying float lit;

void vertex() {
	if (!ground) {
		// Face the viewer and sit just in front of the globe, still depth tested.
		MODELVIEW_MATRIX = mat4(vec4(1.,0.,0.,0.), vec4(0.,1.,0.,0.), vec4(0.,0.,1.,0.), MODELVIEW_MATRIX[3]);
		VERTEX.z += 0.14;
	}
	lit = lamp_lit(way_from_home(MODEL_MATRIX[3].xz));
	flame = 1.0 + 0.034 * gg_wind * sin(TIME * 3.6 + MODEL_MATRIX[3].x);
}

void fragment() {
	float r = min(1., length(UV - 0.5) * 2.);
	float light = max(0.085 + lit * 0.89 + gg_rain * 0.23, 0.42 * gg_christmas);
	float intensity = ground ? 0.48 * pow(1.0-r*r, 3.) : exp(-4.9*r) * (1.0-r*r);
	ALBEDO = mix(vec3(1.0,0.43,0.1), vec3(1.0,0.86,0.38), smoothstep(0.72,1.,1.-r));
	ALPHA = intensity * light * flame;
}
