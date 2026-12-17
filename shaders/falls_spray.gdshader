// All droplets share one draw call. UV2 holds a fixed phase and a kind:
// foam rolling out, fine spray arcing up, or a veil of mist rising behind.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;
global uniform float gg_wind;
varying float opacity;
varying float softness;
varying float height;

void vertex() {
	float phase = UV2.x;
	float seed = fract(phase * 13.728);
	float speed = 0.84 + seed * 0.28;
	float t = TIME * gg_wind * speed;
	float age;
	float size;
	vec3 center = VERTEX;
	if (UV2.y < 0.5) {
		age = fract(phase + t * 0.53);
		center.x += 1.15 * age;
		center.y += sin(age * PI) * (0.16 + 0.28 * seed);
		size = 0.30 + 0.30 * seed + 0.22 * age;
		opacity = 0.87;
		softness = 0.64;
	} else if (UV2.y < 1.5) {
		age = fract(phase + t * 1.18);
		center.x += age * (0.7 + seed);
		center.y += 4.0 * age * (1.0 - age) * (0.5 + seed * 0.94);
		center.z += (seed - 0.5) * age;
		size = 0.018 + 0.036 * seed;
		opacity = 0.91;
		softness = 0.6;
	} else {
		age = fract(phase + t * 0.28);
		center.x += age * 0.85;
		center.y += age * (1.6 + seed * 1.45);
		center.z += 0.48 * sin(age * PI + phase * TAU);
		size = 0.85 + age * 0.70;
		opacity = 0.22;
		softness = 0.0;
	}
	opacity *= smoothstep(0.0, 0.19, age) * (1.0 - smoothstep(0.58, 1.0, age));
	VERTEX = (MODELVIEW_MATRIX * vec4(center, 1.0)).xyz;
	vec2 offset = (UV * 2.0 - 1.0) * size;
	VERTEX.xy += offset;
	// Fade through the waterline to avoid a hard cut across the mist.
	height = center.y + offset.y * INV_VIEW_MATRIX[1].y;
}

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	ALBEDO = mix(vec3(0.96,1.0,1.0), vec3(0.68,0.91,0.94), smoothstep(0.4,1.0,r));
	ALPHA = opacity * smoothstep(0.0, 0.17, height) * (1.0 - smoothstep(softness,1.0,r));
}
