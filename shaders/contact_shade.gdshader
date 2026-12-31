shader_type spatial;
render_mode unshaded, blend_mul, cull_disabled, depth_draw_never, fog_disabled;

void fragment() {
	// UV and the half-width in UV2 are metres. A percentage inset hid
	// the whole shadow under wide buildings. Keep the edge tight at the
	// foundation, then feather a cooler wash within the 64 cm margin.
	float d = length(max(abs(UV) - max(UV2 - .075, vec2(0.)), vec2(0.)));
	float contact = 1.0 - smoothstep(.05, .31, d);
	float penumbra = 1.0 - smoothstep(.03, .63, d);
	float fade = 1.0 - smoothstep(20.0, 34.0, length(VERTEX));
	ALBEDO = vec3(1.) - (vec3(.26,.25,.23)*contact + vec3(.33,.28,.16)*penumbra)*fade;
	ALPHA = 1.0;
}
