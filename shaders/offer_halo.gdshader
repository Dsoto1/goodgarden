// The same soft light for things built into the scenery (a grain bin, a
// workbench), whose meshes are merged with their surroundings: a soft warm
// glow that faces the camera and stands just behind the thing, so the thing
// itself hides the middle and the light shows around its edges. The node
// sits at the thing's foot and its scale is the glow's width and height.
// Near the ground the light fades out, so it never ends in a hard line.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/see_through.gdshaderinc"

uniform vec4 glow_color : source_color = vec4(1.0, 0.89, 0.6, 1.0);
uniform float strength = 0.72;
// How far behind the thing the glow stands, in metres.
uniform float push = 0.12;
// 1.0 breathes slowly; 0.0 holds still (Less motion).
uniform float pulse = 1.0;
// The middle of the thing that glows, in the world.
varying vec3 middle;

void vertex() {
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	middle = MODEL_MATRIX[3].xyz + vec3(0.0, size.y * 0.5, 0.0);
	// Face the camera (as Godot's own billboards do), rising from the foot.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX.xy = (VERTEX.xy + vec2(0.0, 0.5)) * size;
	VERTEX.z -= push;
}

void fragment() {
	// Cleared with the thing itself when the camera opens a view of the
	// child through it, never in part.
	if (see_through_cut(middle, FRAGCOORD.xy)) {
		discard;
	}
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 p = UV * 2.0 - 1.0;
	float a = 1.0 - smoothstep(0.2, 1.0, length(p));
	a *= a;
	// Fade out towards the ground the thing stands on.
	a *= smoothstep(0.0, 0.3, world.y - MODEL_MATRIX[3].y);
	float beat = 1.0 - pulse * 0.3 * (0.5 + 0.5 * sin(TIME * 2.4));
	// Blended, not added: gold light added to grass comes out lime green.
	ALBEDO = glow_color.rgb;
	ALPHA = a * strength * beat;
}
