// Thin rings spreading from a waterbird. Each bird drifts in its own phase.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

global uniform float gg_wind;

void fragment() {
	float t = TIME * gg_wind;
	float d = length(UV - 0.5) * 2.0;
	float phase = MODEL_MATRIX[3].x * 0.71;
	float ripple = abs(fract(d * 2.85 - t * 0.48 + phase) - 0.5);
	float width = max(fwidth(d) * 2.85, 0.024);
	float band = 1.0 - smoothstep(0.0001, 0.04 + width, ripple);
	float fade = smoothstep(0.13, 0.31, d) * (1.0 - smoothstep(0.5, 1.0, d));
	ALBEDO = vec3(0.86,0.99,1.0);
	ALPHA = band * fade * 0.63;
}
