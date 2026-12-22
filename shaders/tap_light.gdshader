// Where the child tapped to walk: a small pool of light on the ground, in the
// colours of the guide bird's ribbon. One ring opens out of it like a drop on
// water, then the pool waits quietly until the child is there.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float strength = 0.0;
uniform float opened = 1.0; // the ring, from 0 (just tapped) to 1 (gone)
uniform vec3 warm : source_color = vec3(1.0, 0.80, 0.30);
uniform vec3 pale : source_color = vec3(1.0, 0.97, 0.80);

void vertex() {
	// Seen in the same place, but a hand nearer: path stones and rugs would
	// cut into it otherwise.
	vec3 seen = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX = seen * (1.0 - 0.25 / max(length(seen), 0.5));
	MODELVIEW_MATRIX = mat4(1.0);
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float pool = 1.0 - smoothstep(0.0, 0.7, r);
	float ring = 1.0 - smoothstep(0.0, 0.17, abs(r - mix(0.3, 0.82, opened)));
	ring *= 1.0 - opened;
	float heart = 1.0 - smoothstep(0.0, 0.4, r);
	ALBEDO = mix(warm, pale, clamp(heart * 0.75 + ring * 0.6, 0.0, 1.0));
	ALPHA = clamp(pool * 0.95 + ring, 0.0, 0.92) * strength;
}
