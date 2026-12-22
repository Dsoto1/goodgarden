// Opaque surfaces: buildings, furniture, props, characters, rocks.
// Procedural pieces add a painted surface pattern (shaders/patterns.gdshaderinc).
shader_type spatial;
render_mode specular_disabled, cull_back;

#include "res://shaders/storybook_common.gdshaderinc"
#include "res://shaders/patterns.gdshaderinc"
#include "res://shaders/daylight.gdshaderinc"
// Small animals: too low to hide the child, so the camera never cuts them
// away (see_through.gdshaderinc). The hen being petted keeps her head.
uniform bool stays_whole = false;
uniform bool window_pane = false;
uniform bool deciduous = false;

// 0 none, 1 wood, 2 stone, 3 shingles, 4 thatch, 5 plaster, 6 path, 7 soil, 8 cloth, 9 cobble, 10 awning stripes.
uniform int pattern = 0;
uniform float pattern_strength = 1.0;
// Merged scenery (StaticBatch) carries each piece's pattern in its vertices
// (UV2: pattern, strength), so pieces with different patterns share a mesh.
uniform bool vertex_pattern = false;
// Grass and low plants (set by their grade): frosted all over on a frosty
// morning, rather than only on their flat tops.
uniform bool up_normals = false;
// Decorations (Trimmings) say for themselves where snow may lie: on the tips
// of a garland, never over a red bow. Their vertices' alpha is the share.
uniform bool snow_in_alpha = false;
// The far trees on the hills: too many sides, too steep for snow to lie on,
// so at Christmas it dusts them all over, thickest on top (Forest).
uniform bool far_tree = false;

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	// Derivatives have to be taken before the cutaway's discard. One pixel
	// can span several centimetres along a receding wall, even up close.
	vec3 span = fwidth(world_pos);
	float footprint = max(max(span.x, span.y), span.z);
	if (!stays_whole && see_through_cut(world_pos, FRAGCOORD.xy)) {
		discard;
	}
	vec4 c = albedo_color;
	if (use_texture) {
		c *= texture(albedo_texture, UV);
	}
	if (use_vertex_color) {
		c *= COLOR;
	}
	int pat = pattern;
	float pat_strength = pattern_strength;
	if (vertex_pattern) {
		pat = int(UV2.x + 0.5);
		pat_strength = UV2.y;
	}
	float detail = 1.0;
	if (pat > 0 && pat < 10) {
		float near = 1.0 - smoothstep(14.0, 46.0, length(VERTEX));
		if (near > 0.0) {
			detail = mix(1.0, pattern_value(pat, world_pos, world_normal, footprint), pat_strength * near);
		}
	}
	ALBEDO = grade(c.rgb) * detail;
	if (deciduous) {
		ALBEDO = leaf_color(ALBEDO, world_pos, false);
	}
	if (pat == 6 || pat == 9) {
		if (pat == 9) {
			float wear = p_noise(world_pos.xz * 0.62);
			ALBEDO *= mix(vec3(0.83,0.88,0.97), vec3(1.02,0.98,0.92), wear);
		}
		ALBEDO *= mix(vec3(1.0), vec3(0.69, 0.75, 0.83), gg_rain);
		ALBEDO = mix(ALBEDO, SNOW, gg_snow * 0.32);
	}
	if (pat == 10) {
		// Market awning stripes: alternate the colour with cream.
		vec3 a = abs(world_normal);
		float across = a.x > a.z ? world_pos.z : world_pos.x;
		float stripe = step(0.5, fract(across / 0.5));
		ALBEDO = mix(grade(c.rgb), vec3(0.96, 0.93, 0.86), stripe);
	}
	if (up_normals && !snow_free(world_pos)) {
		ALBEDO = mix(ALBEDO, vec3(0.86, 0.91, 0.98), clamp(gg_snow * 2.2, 0.0, 0.9) * 0.8 * snow_cover);
	} else if (pat != 6 && pat != 7 && pat != 9) {
		ALBEDO = mix(ALBEDO, SNOW, snow_amount(world_pos, world_normal) * (snow_in_alpha ? c.a : 1.0));
		if (far_tree) {
			ALBEDO = mix(ALBEDO, SNOW, gg_christmas * smoothstep(-0.35, 0.75, world_normal.y) * 0.72);
		}
	}
	ALBEDO *= outdoor_light(world_pos, TIME);
	if (snow_cover > 0.0 && world_normal.y > 0.62) {
		ALBEDO *= underfoot(world_pos);
	}
	EMISSION = emission_color;
	if (window_pane) {
		float lamplight = clamp(0.10 + 0.86 * gg_dusk + 0.27 * gg_rain + 0.5 * gg_christmas, 0.0, 1.0);
		float glint = smoothstep(0.82, 0.97, fract((world_pos.x + world_pos.z - world_pos.y * 0.66) * 1.46));
		ALBEDO *= mix(vec3(0.62, 0.82, 0.99), vec3(0.88, 0.52, 0.22), lamplight);
		EMISSION = c.rgb * vec3(1.0,0.65,0.28) * lamplight + glint * vec3(0.12,0.13,0.14);
	}
	float mist = north_mist(world_pos, CAMERA_POSITION_WORLD.y, TIME);
	if (mist > 0.0) {
		ALBEDO *= 1.0 - mist;
		EMISSION = mix(EMISSION, mist_color(), mist);
	}
}
