// "You can do something here": a soft warm light along the edge of an
// animal, drawn as an overlay on its own meshes (see Interactable._set_glow). The shell is pushed out a hair along the normals,
// so the light just spills past the outline. Unshaded and added on top, so
// it costs one extra pass per glowing mesh and nothing else.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

#include "res://shaders/see_through.gdshaderinc"

uniform vec4 glow_color : source_color = vec4(1.0, 0.8, 0.42, 1.0);
uniform float strength = 0.85;
uniform float grow = 0.012; // metres
// 1.0 breathes slowly; 0.0 holds still (Less motion).
uniform float pulse = 1.0;
// As on the animal itself (storybook.gdshader): small ones are never cut away.
uniform bool stays_whole = false;
varying vec3 world;

void vertex() {
	// In metres whatever the model's own units: the farm animals are drawn
	// about twenty times too small and scaled up, which threw the light off
	// them in shards.
	VERTEX += NORMAL * grow / max(length(MODEL_MATRIX[0].xyz), 0.001);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Where the camera clears a view of the child, the glow clears too.
	if (!stays_whole && see_through_cut(world, FRAGCOORD.xy)) {
		discard;
	}
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float rim = pow(1.0 - facing, 2.0);
	float beat = 1.0 - pulse * 0.3 * (0.5 + 0.5 * sin(TIME * 2.4));
	ALBEDO = glow_color.rgb * rim * strength * beat;
}
