// Rectangular sashes above the bed and supper table. No depth write, so a
// passing child or a table leg naturally masks the bright spot on the floor.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
global uniform float gg_dusk;
global uniform float gg_rain;
global uniform float gg_snow;
global uniform float gg_wind;
varying float light;
varying float kind;

void vertex() {
	vec4 seed = INSTANCE_CUSTOM;
	kind = seed.r;
	float sunshine = (1.0 - gg_rain) * (1.0 - 0.74 * gg_snow) * (1.0 - smoothstep(0.16, 0.9, gg_dusk));
	light = seed.g * sunshine;
	if ((kind > 0.1 && kind < 0.4) || (kind > 0.6 && kind < 0.75)) {
		float distance_to_eye = length(MODELVIEW_MATRIX[3].xyz);
		light *= smoothstep(1.5, 4.5, distance_to_eye) * (1.0 - smoothstep(18.0, 30.0, distance_to_eye));
	}
	if (kind > 0.75) {
		// Motes drift in place. They never leave the lit part of the room.
		float phase = seed.b * TAU + TIME * gg_wind * (0.44 + 0.37 * seed.a);
		vec3 drift = vec3(sin(phase), cos(phase * 1.3), sin(phase * 0.6)) * 0.085;
		vec4 center = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + drift, 1.);
		MODELVIEW_MATRIX = mat4(vec4(1.,0.,0.,0.), vec4(0.,1.,0.,0.), vec4(0.,0.,1.,0.), center);
		VERTEX.xy *= 0.086 + 0.064 * seed.g;
		light = (0.52 + 0.27 * sin(phase * 2.0)) * sunshine;
	}
	if (light < 0.001) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	vec2 p = abs(UV * 2.0 - 1.0);
	float weight;
	if (kind < 0.1) {
		// The two strips of sun soften away from the curtain.
		float edges = 1.0 - smoothstep(0.56, 0.99, p.x);
		float bar = 0.47 + 0.53 * smoothstep(0.0, 0.16, p.x);
		weight = edges * bar * smoothstep(0.0, 0.07, UV.y) * (1.0 - smoothstep(0.08, 1.0, UV.y));
	} else if (kind < 0.4) {
		float strand = (1.0 - p.x*p.x);
		weight = strand * strand * smoothstep(0.0, 0.28, UV.y) * (1.0 - smoothstep(0.4, 1.0, UV.y));
	} else if (kind < 0.6) {
		// A soft penumbra around each of six panes.
		vec2 edge = 1.0 - smoothstep(vec2(0.59), vec2(1.0), p);
		float bars = smoothstep(0.0, 0.15, p.x) * smoothstep(0.0, 0.13, abs(p.y - 0.282));
		weight = edge.x * edge.y * (0.15 + 0.85 * bars);
	} else if (kind < 0.75) {
		weight = 1.0 - smoothstep(0.0, 0.95, dot(p,p));
	} else {
		float d = dot(p, p);
		weight = 1.0 - smoothstep(0.0, 0.12, d) + 0.24 * (1.0 - smoothstep(0.0, 0.82, d));
	}
	ALBEDO = vec3(1.0, 0.76, 0.35);
	ALPHA = light * weight;
}
