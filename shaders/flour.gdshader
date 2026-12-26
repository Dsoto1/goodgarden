// Flour on a wooden table top, and what fingers have drawn in it. Red in
// `marks` says how far it is pushed aside there: a little, and it stands up
// as a rim; a lot, and the wood shows through.
shader_type spatial;
render_mode specular_disabled, cull_back;

#include "res://shaders/storybook_common.gdshaderinc"
#include "res://shaders/patterns.gdshaderinc"

uniform sampler2D marks : filter_linear, repeat_disable;
uniform sampler2D pigment : filter_linear_mipmap, repeat_enable;
uniform vec2 extent = vec2(1.5, 0.94); // metres
uniform float floured = 1.0; // 0 is the bare table
uniform vec4 wood : source_color = vec4(0.60, 0.40, 0.25, 1.0);
uniform vec4 flour : source_color = vec4(0.755, 0.755, 0.75, 1.0);

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// How thick it lies: 0 is wood, 1 as it was strewn, and a little more where
// a finger has heaped it up.
float lies(float pushed, float grain) {
	float bare = smoothstep(0.34, 0.60, pushed + grain);
	float rim = smoothstep(0.02, 0.18, pushed) * (1.0 - smoothstep(0.22, 0.44, pushed));
	return (1.0 - bare) * (1.0 + 0.55 * rim);
}

void fragment() {
	vec2 p = (UV - 0.5) * extent;
	float footprint = fwidth(p.x) + fwidth(p.y);
	float close = 1.0 - smoothstep(0.004, 0.016, footprint);

	// Boards along the table, a little worn.
	vec3 board = wood.rgb * pat_wood(vec3(p.x, 0.0, p.y + 0.11), vec3(0.0, 1.0, 0.0), footprint);
	board *= 0.92 + 0.22 * texture(pigment, p * 0.9).r;

	// Clumps of a few centimetres, and grains.
	vec3 clump = texture(pigment, p * 2.3 + 0.37).rgb;
	float fine = p_noise(p * 330.0) - 0.5;
	float grain = ((clump.r - 0.5) * 0.10 + fine * 0.24 * close);

	// Strewn by hand: thick in the middle, with a loose edge.
	vec2 corner = abs(p) - (extent * 0.5 - vec2(0.17, 0.15));
	float outside = length(max(corner, 0.0)) + min(max(corner.x, corner.y), 0.0) - 0.075;
	float loose = (texture(pigment, p * 1.1 + 0.11).r - 0.5) * 0.075 + (clump.g - 0.5) * 0.030 + fine * 0.030 * close;
	float strewn = (1.0 - smoothstep(-0.030, 0.022, outside + loose)) * floured;
	// A few grains lie farther out.
	float dusting = smoothstep(0.62, 0.80, clump.g + fine * 0.5 * close) * (1.0 - smoothstep(0.0, 0.10, outside)) * 0.42 * floured;

	// The sun comes in from the front and the left: one side of a groove is
	// bright, the other in shade.
	vec2 texel = vec2(-0.0042, 0.0036) / extent;
	float here = lies(texture(marks, UV).r, grain);
	float toward = lies(texture(marks, UV + texel).r, grain);
	float away = lies(texture(marks, UV - texel).r, grain);
	float slope = clamp(away - toward, -1.0, 1.0);

	float cover = clamp(here, 0.0, 1.0);
	vec3 powder = flour.rgb * (0.945 + 0.07 * clump.r + 0.035 * fine * close);
	powder *= 1.0 + 0.10 * max(slope, 0.0) + 0.05 * max(here - 1.0, 0.0);
	powder = mix(powder, powder * vec3(0.72, 0.70, 0.76), clamp(-slope, 0.0, 1.0) * 0.55);
	// Where a finger has been, a film of flour stays on the wood.
	float film = 0.10 + 0.20 * smoothstep(0.35, 0.8, clump.g + fine * 0.3 * close);
	vec3 bared = mix(board, flour.rgb * 0.93, film);
	bared *= 1.0 - 0.30 * clamp(-slope, 0.0, 1.0);

	ALBEDO = grade(mix(mix(board, flour.rgb, dusting), mix(bared, powder, cover), strewn));
}
