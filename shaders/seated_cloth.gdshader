// Same opaque vertex colours and light as the other characters. Only
// garments marked by BodyMesh fold out when they touch the seat.
shader_type spatial;
render_mode specular_disabled, cull_back;

#include "res://shaders/storybook_common.gdshaderinc"
#include "res://shaders/daylight.gdshaderinc"

uniform float support = -1.0;
varying vec3 world_pos;

void vertex() {
	if (COLOR.a < 0.5 && VERTEX.y < support) {
		float tucked = support - VERTEX.y;
		VERTEX.y = support + 0.004 + tucked * 0.05;
		VERTEX.x *= 1.0 + tucked * 0.24;
	}
	world_pos = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}

void fragment() {
	if (see_through_cut(world_pos, FRAGCOORD.xy)) {
		discard;
	}
	ALBEDO = grade(COLOR.rgb) * outdoor_light(world_pos, TIME);
}
