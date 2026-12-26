// Small fish near the surface. The pool's water is opaque, so whatever part of
// a fish is under it is laid on top of the water where the eye would see it
// through it, bluer and fainter the deeper it is: a fish that dives melts away.
// The body swims in the vertex shader; all the fish of a pool are one drawing.
shader_type spatial;
render_mode specular_disabled, cull_disabled, depth_draw_always, shadows_disabled;

#include "res://shaders/storybook_common.gdshaderinc"

uniform float water = 0.0; // the height of the surface, in the world
uniform vec3 depths : source_color = vec3(0.10, 0.42, 0.50);

varying vec3 paint; // fin, shade, eye
varying vec3 skin_at; // on the fish itself, a metre long
varying float under;
varying float friend;

void vertex() {
	paint = COLOR.rgb;
	skin_at = VERTEX;
	// Instance: where its tail is in its swing, how far it swings, how it bends
	// into a turn, and which of them it is.
	float back = clamp(VERTEX.z + 0.5, 0.0, 1.0); // from its nose to its tail
	float wag = sin(INSTANCE_CUSTOM.r - back * 3.6) * INSTANCE_CUSTOM.g * (0.18 + back * back);
	float turn = INSTANCE_CUSTOM.b * back * back;
	VERTEX.x += wag + turn;
	VERTEX.z -= abs(turn) * 0.22 * back;
	// The side fins row a little, against the tail.
	VERTEX.y += COLOR.a * sin(INSTANCE_CUSTOM.r * 0.5) * 0.05;
	friend = INSTANCE_CUSTOM.a;
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	NORMAL = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	under = water - at.y;
	if (under > 0.0) {
		vec3 eye = CAMERA_POSITION_WORLD;
		at = eye + (at - eye) * ((eye.y - water) / max(eye.y - at.y, 0.001));
		at.y += 0.004 + 0.012 * exp(-7.0 * under);
	}
	VERTEX = at;
	MODELVIEW_MATRIX = VIEW_MATRIX;
	MODELVIEW_NORMAL_MATRIX = mat3(VIEW_MATRIX);
}

void fragment() {
	vec3 coat = mix(vec3(1.0, 0.36, 0.035), vec3(1.0, 0.70, 0.20), friend);
	vec3 pale = mix(vec3(1.0, 0.86, 0.66), vec3(1.0, 0.95, 0.85), friend);
	// White under the belly, a saddle across the back and a blaze on the nose.
	// The friend has its saddle farther back and a cap of gold.
	vec3 p = skin_at;
	float saddle = length((p - vec3(0.05, 0.13, mix(0.045, -0.10, friend))) * vec3(1.0, 0.8, 1.35)) - 0.105;
	saddle += 0.018 * sin(p.x * 34.0 + p.z * 21.0);
	float belly = p.y + 0.052 + 0.012 * sin(p.z * 26.0);
	float nose = length(p - vec3(0.0, 0.03, -0.5)) - 0.055;
	float white = 1.0 - smoothstep(-0.008, 0.010, min(min(saddle, belly), nose));
	white = max(white, step(0.01, paint.r) * paint.r);
	vec3 skin = mix(coat, pale, white) * mix(0.55, 1.12, paint.g);
	// Two rows of scales catch the light along its sides.
	float scales = sin(p.z * 95.0 + sin(p.y * 70.0) * 1.2) * step(paint.r, 0.01);
	skin *= 1.0 + 0.07 * scales * smoothstep(-0.36, -0.26, p.z);
	float glint = smoothstep(0.90, 0.96, dot(NORMAL, normalize(vec3(-0.35, 0.72, 0.6))));
	skin = mix(skin, mix(vec3(0.012, 0.012, 0.03), vec3(1.0), glint), paint.b);
	float deep = clamp(under / 0.34, 0.0, 1.0);
	ALBEDO = mix(skin, depths, step(0.0001, under) * (0.12 + 0.62 * deep));
	EMISSION = ALBEDO * 0.10;
	ALPHA = 1.0 - smoothstep(0.45, 1.0, deep);
}
