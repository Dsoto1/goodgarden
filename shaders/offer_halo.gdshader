// The same soft light for things built into the scenery (a grain bin, a
// workbench), whose meshes are merged with their surroundings: a soft warm
// glow that faces the camera and stands just behind the thing, so the thing
// itself hides the middle and the light shows around its edges. The node
// sits on the ground at the thing's foot. Its scale is the glow's width, its
// height, and how high above the ground its middle is (a low basket's light
// is low). Behind a person the light is one soft oval; behind a thing it
// follows the thing's outline with round corners, so a long table and a
// little basket get the same soft rim.
// Near the ground the light fades out, so it never ends in a hard line.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/see_through.gdshaderinc"

uniform vec4 glow_color : source_color = vec4(1.0, 0.89, 0.6, 1.0);
// The far edge of the light. The same gold for people; behind a thing it is
// deeper, so the light shows on a sandy path and a cream wall as well.
uniform vec4 edge_color : source_color = vec4(1.0, 0.89, 0.6, 1.0);
uniform float strength = 0.72;
// How far behind the thing the glow stands, in metres.
uniform float push = 0.12;
// How far the light reaches past the edges of a thing, in metres. 0.0 is the
// oval behind a person.
uniform float reach = 0.0;
// How quickly the light thins out towards its edge.
uniform float falloff = 2.0;
// 1.0 breathes slowly; 0.0 holds still (Less motion).
uniform float pulse = 1.0;
// The middle of the thing that glows, in the world.
varying vec3 middle;
// Metres from that middle, and half the width and height of the thing.
varying vec2 at;
varying vec2 outline;

void vertex() {
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	float lift = length(MODEL_MATRIX[2].xyz);
	middle = MODEL_MATRIX[3].xyz + vec3(0.0, lift, 0.0);
	// Face the camera (as Godot's own billboards do), round that middle.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	at = VERTEX.xy * size;
	outline = size * 0.5 - reach;
	VERTEX.xy = at + vec2(0.0, lift);
	VERTEX.z -= push;
}

void fragment() {
	// Cleared with the thing itself when the camera opens a view of the
	// child through it, never in part.
	if (see_through_cut(middle, FRAGCOORD.xy)) {
		discard;
	}
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float a = 1.0 - smoothstep(0.2, 1.0, length(UV * 2.0 - 1.0));
	if (reach > 0.0) {
		float corner = min(outline.x, outline.y);
		float past = length(max(abs(at) - outline + corner, 0.0)) - corner;
		a = 1.0 - smoothstep(-min(corner * 0.5, 0.12), reach, past);
	}
	float near = a;
	a = pow(a, falloff);
	// Fade out towards the ground the thing stands on.
	a *= smoothstep(0.0, 0.3, world.y - MODEL_MATRIX[3].y);
	float beat = 1.0 - pulse * 0.3 * (0.5 + 0.5 * sin(TIME * 2.4));
	// Blended, not added: gold light added to grass comes out lime green.
	ALBEDO = mix(edge_color.rgb, glow_color.rgb, near);
	ALPHA = a * strength * beat;
}
