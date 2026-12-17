shader_type spatial;
render_mode unshaded, blend_mul, cull_disabled, depth_draw_never, fog_disabled;

void fragment() {
	vec2 outside = max(abs(UV) - UV2 * 0.84, vec2(0.0));
	float weight = 1.0 - smoothstep(0.0, 0.65, length(outside));
	weight *= 1.0 - smoothstep(20.0, 34.0, length(VERTEX));
	ALBEDO = vec3(1.) - vec3(0.35,0.31,0.22) * weight;
	ALPHA = 1.0;
}
