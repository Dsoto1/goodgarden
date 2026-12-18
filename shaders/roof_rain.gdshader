// Each tiny splash uses the same flight time as the drop that made it.
// Ground quads carry the damp patch and rings. Drops face the camera.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

global uniform float gg_detail;
global uniform float gg_dusk;
varying float kind;
varying float impact;
varying float opacity;

void vertex() {
	vec4 data = INSTANCE_CUSTOM;
	kind = floor(7.0 * data.w + 0.5);
	float height = 5.0 * data.x;
	float flight = sqrt(2.0 * height / 9.8);
	float period = max(1.25 + 0.53 * data.z, flight + 0.49);
	// Zero is the instant the bead detaches. A new bead swells slowly
	// while the previous one's last ripples are still spreading out.
	float age = mod(TIME + period * data.y + 0.32, period) - 0.32;
	impact = mod(age - flight, period);
	vec3 at = MODEL_MATRIX[3].xyz;
	float far_edge = 14.0 + 10.0 * gg_detail;
	opacity = 1.0 - smoothstep(far_edge * 0.64, far_edge, distance(CAMERA_POSITION_WORLD, at));
	if (kind == 0.0) {
		VERTEX = vec3(VERTEX.x, 0.0, VERTEX.y) * 0.68;
	} else {
		float size;
		float stretch = 1.0;
		if (kind == 1.0 || kind == 5.0) {
			float lag = kind == 5.0 ? 0.15 : 0.0;
			float dt = max(age - lag, 0.0);
			size = (kind == 5.0 ? 0.046 : 0.084) * smoothstep(-0.32, 0.0, age - lag);
			at.y += max(0.0, height - 4.9 * dt * dt);
			stretch = 1.36 + 1.15 * dt;
			at.y += (0.5 * dt / flight - 0.30) * size;
			opacity *= 1.0 - step(flight, dt);
		} else {
			float a = kind * 2.4 + data.y * TAU;
			float dt = impact - (kind == 6.0 ? 0.15 : 0.0);
			float velocity = 1.06 + 0.51 * fract(kind * 0.627 + data.z);
			at.y += dt * (velocity - 4.9 * dt);
			at.xz += vec2(cos(a), sin(a)) * dt * 0.68;
			size = (0.033 + 0.016 * fract(a)) * (1.0 - smoothstep(0.08, 0.33, dt));
			opacity *= step(0.0, dt) * step(4.9 * dt, velocity);
		}
		vec4 center = VIEW_MATRIX * vec4(at, 1.0);
		MODELVIEW_MATRIX = mat4(vec4(1.,0.,0.,0.), vec4(0.,1.,0.,0.), vec4(0.,0.,1.,0.), center);
		VERTEX.xy *= size * vec2(1.0, stretch);
	}
	if (opacity <= 0.0) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec3 light = mix(vec3(0.9, 0.99, 1.0), vec3(1.0, 0.84, 0.63), gg_dusk);
	if (kind < 0.5) {
		float r = length(p);
		float damp = 1.0 - smoothstep(0.65, 0.95, r + 0.05 * sin(p.y * 11.0) + 0.1 * cos(p.x * 6.0));
		float edge = max(0.045, fwidth(r));
		float front = r - impact * 1.45;
		float ring = 1.0 - smoothstep(0.015, edge + 0.02, abs(front));
		ring += (1.0 - smoothstep(0.0, edge, abs(front + 0.22))) * 0.5;
		ring *= (1.0 - smoothstep(0.09, 0.65, impact));
		ALBEDO = mix(vec3(0.31, 0.47, 0.52), light, ring);
		ALPHA = opacity * damp * min(1.0, 0.36 + 0.56 * ring);
	} else {
		// The heavy end leads, with a small glint on one shoulder.
		p.x *= 1.23 - p.y * 0.47;
		float r = length(p);
		float fleck = 1.0 - smoothstep(0.0, 0.51, length(p - vec2(-0.28, -0.16)));
		ALBEDO = mix(vec3(0.45, 0.75, 0.89), light, clamp(0.28 + r * 0.52 + fleck, 0.0, 1.0));
		ALPHA = opacity * (1.0 - smoothstep(0.68, 1.0, r)) * 0.94;
	}
}
