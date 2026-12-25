// Low warm spill around panes, across the paving and in the air about a wick.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
#include "res://shaders/evening_lamps.gdshaderinc"
global uniform float gg_rain;
global uniform float gg_wind;
global uniform float gg_detail;
global uniform float gg_christmas;
varying float light;
varying float kind;
varying float strength;

void vertex() {
	kind = INSTANCE_CUSTOM.r;
	vec4 center = MODELVIEW_MATRIX[3];
	strength = INSTANCE_CUSTOM.g;
	light = max(max(0.23 * gg_rain, 0.34 * gg_christmas), lamp_lit(INSTANCE_CUSTOM.b));
	float distance_to_eye = length(center.xyz);
	light *= smoothstep(0.75, 3.3, distance_to_eye) * (1.0 - smoothstep(22.0, 39.0, distance_to_eye));
	if (kind > 0.75) {
		MODELVIEW_MATRIX = mat4(vec4(1.,0.,0.,0.), vec4(0.,1.,0.,0.), vec4(0.,0.,1.,0.), center);
		VERTEX.xy *= 2.45;
		VERTEX.z += 0.18;
		light *= 1.0 + gg_wind * 0.035 * sin(TIME * 2.8 + MODEL_MATRIX[3].x);
	} else if (kind > 0.25) {
		light *= gg_detail;
	} else {
		// Viewed edge-on, the glow must not detach from its wall.
		light *= smoothstep(0.0, 0.45, dot(normalize(-center.xyz), MODELVIEW_MATRIX[2].xyz));
	}
	if (light < 0.001) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	vec2 p = abs(UV * 2.0 - 1.0);
	float r2 = dot(p, p);
	float rim = max(1.0 - r2, 0.0);
	float weight;
	if (kind > 0.75) {
		float glint = max(0.0, 1.0 - min(p.x, p.y) * 23.0);
		weight = rim * rim * (0.26 / (1.0 + 5.0 * r2) + 0.095 * glint * glint);
	} else if (kind > 0.55) {
		weight = 0.3 * rim * rim; // the round pool under a lantern
	} else if (kind > 0.25) {
		float crossbar = smoothstep(0.0, 0.18, p.x) * smoothstep(0.0, 0.16, p.y);
		vec2 edges = 1.0 - smoothstep(vec2(0.38, 0.47), vec2(0.94, 0.99), p);
		weight = edges.x * edges.y * (0.13 + 0.12 * crossbar) * (1.0 - 0.55 * UV.y);
	} else {
		weight = rim * rim * (0.19 + 0.066 * rim);
	}
	ALBEDO = vec3(1.0, 0.45, 0.135);
	ALPHA = weight * light * strength;
}
