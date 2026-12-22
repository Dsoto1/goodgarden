// Seeds of light that drift along the way to the next job (and the soft
// glow round the bluebird). Round, with no edge to see. INSTANCE_CUSTOM:
// hue 0 to 1, brightness.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

varying float light;
varying vec3 tint;

void vertex() {
	light = INSTANCE_CUSTOM.g;
	tint = mix(vec3(1.0, 0.90, 0.56), vec3(0.86, 0.95, 1.0), smoothstep(0.55, 0.95, INSTANCE_CUSTOM.r));
	float size = length(MODEL_MATRIX[0].xyz);
	vec4 centre = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	MODELVIEW_MATRIX = mat4(vec4(size, 0.0, 0.0, 0.0), vec4(0.0, size, 0.0, 0.0), vec4(0.0, 0.0, size, 0.0), centre);
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float core = 1.0 - smoothstep(0.10, 0.34, r);
	float glow = pow(max(0.0, 1.0 - r), 2.2);
	ALBEDO = mix(tint, vec3(1.0, 1.0, 0.97), core * 0.8);
	ALPHA = clamp(core * 0.85 + glow * 0.6, 0.0, 1.0) * light;
}
