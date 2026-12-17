// Short brush strokes ride down the curtain. Its vertical UV is travel time,
// so the strokes accelerate from the curved lip to the plunge pool.
shader_type spatial;
render_mode specular_disabled, cull_disabled;

#include "res://shaders/storybook_common.gdshaderinc"
#include "res://shaders/patterns.gdshaderinc"

uniform vec3 water : source_color = vec3(0.16,0.60,0.69);
uniform vec3 foam : source_color = vec3(0.92,0.995,1.0);
global uniform float gg_wind;

void fragment() {
	float t = TIME * gg_wind;
	float u = UV.x + 0.012 * sin(8.0 * UV.y + 15.0 * UV.x + 1.8 * t);
	float travel = UV.y - t * 0.45;
	float ribbon = p_noise(vec2(u * 12.0, travel * 5.2));
	float spray = p_noise(vec2(u * 41.0, travel * 12.0 + 0.45 * t));
	float v = ribbon * 0.67 + spray * 0.33;
	float crest = 1.0 - smoothstep(0.0, 0.28, UV.y);
	float impact = smoothstep(0.85, 1.0, UV.y + (spray - 0.5) * 0.11);
	float edge = smoothstep(0.42,0.51,abs(UV.x - 0.5));
	float milk = 0.18 * v + 0.55 * smoothstep(0.39,0.65,v) + 0.28 * smoothstep(0.67,0.82,spray);
	float white = clamp(milk + crest * 0.56 + impact * 0.84 + edge * 0.39, 0.0, 1.0);
	vec3 paint = mix(water, foam, white);
	ALBEDO = grade(paint);
	EMISSION = paint * (0.075 + white * 0.14);
}
