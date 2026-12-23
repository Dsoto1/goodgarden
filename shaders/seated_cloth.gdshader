// Garment and skin colours travel with the body. Only
// garments marked by BodyMesh fold out when they touch the seat.
shader_type spatial;
render_mode specular_disabled, cull_back;

#include "res://shaders/storybook_common.gdshaderinc"
#include "res://shaders/daylight.gdshaderinc"
uniform sampler2D pigment : filter_linear_mipmap, repeat_enable;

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
	// UV is laid down in the rest pose, so the pigment moves with
	// each sleeve. Grade the linen before the sun washes it to white.
	vec3 dye = COLOR.rgb;
	float linen = smoothstep(.62,.95,min(dye.r,dye.g));
	vec2 dab = texture(pigment, UV).rg - vec2(.5);
	dye *= mix(vec3(1.0), vec3(.88,.85,.83), linen);
	dye *= vec3(1.) + dab.x * vec3(.19,.15,.09) + .12 * dab.y;
	ALBEDO = dye * outdoor_light(world_pos, TIME);
}
