// Shared "storybook" lighting for every surface in the world: a soft two-tone
// terminator, cool-tinted shade, and a faint rim light for clear silhouettes.
// Imported KayKit/Quaternius art and procedural pieces all use it, which is
// what makes them read as one world. Per-pack colour grading (saturation and
// tint) pulls each source's palette toward the shared one.

uniform vec4 albedo_color : source_color = vec4(1.0);
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool use_texture = false;
uniform bool use_vertex_color = false;
uniform vec3 tint = vec3(1.0);
uniform float saturation = 1.0;
// 0 = crisp terminator (buildings); ~0.6 = light wraps around (foliage, cloth).
uniform float wrap = 0.0;
uniform float rim_strength = 0.12;
uniform vec3 emission_color : source_color = vec3(0.0);

global uniform vec3 gg_shadow_tint;
// Godot hands custom light() functions LIGHT_COLOR with a factor of PI folded
// in; gg_light_scale (1/PI) brings it back to the energy set on the light.
global uniform float gg_light_scale;

#include "res://shaders/see_through.gdshaderinc"

// Snow: in the winter weeks (gg_snow, 0 to 1, from the day) snow lies on
// every upward-facing surface out of doors: roofs, wall tops, tree crowns.
// Characters and animals opt out (snow_cover 0), and nothing indoors gets
// any: the four gg_snow_hole rects (x0, z0, x1, z1) are the interiors, below
// their ceilings.
uniform float snow_cover = 1.0;
global uniform float gg_snow;
// 1 in Christmas Mode: the snow lies thicker and whiter, on far trees too.
global uniform float gg_christmas;
global uniform vec4 gg_snow_hole_0;
global uniform vec4 gg_snow_hole_1;
global uniform vec4 gg_snow_hole_2;
global uniform vec4 gg_snow_hole_3;
const vec3 SNOW = vec3(0.66, 0.74, 0.84);

// The rooms indoors stand far off the map (x beyond 900): never any snow.
bool snow_free(vec3 p) {
	return p.x > 900.0;
}

bool in_snow_hole(vec3 p, vec4 r) {
	return p.x > r.x && p.x < r.z && p.z > r.y && p.z < r.w && p.y < 3.05;
}

float snow_amount(vec3 p, vec3 world_normal) {
	if (gg_snow <= 0.0 || snow_cover <= 0.0 || snow_free(p)) {
		return 0.0;
	}
	if (in_snow_hole(p, gg_snow_hole_0) || in_snow_hole(p, gg_snow_hole_1) || in_snow_hole(p, gg_snow_hole_2) || in_snow_hole(p, gg_snow_hole_3)) {
		return 0.0;
	}
	// A frost (low gg_snow) only whitens the flattest tops; deep snow covers more.
	float lie = smoothstep(mix(0.92, 0.45, gg_snow), mix(0.98, 0.75, gg_snow), world_normal.y);
	// Keep some of the tile colour visible through snow on sloping roofs.
	return lie * min(1.0, gg_snow * 1.15) * snow_cover * mix(mix(0.65, 0.88, gg_christmas), 1.0, smoothstep(0.75, 1.0, world_normal.y));
}

vec3 grade(vec3 c) {
	float luma = dot(c, vec3(0.299, 0.587, 0.114));
	return mix(vec3(luma), c, saturation) * tint;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float diffuse = clamp((ndl + wrap) / (1.0 + wrap), 0.0, 1.0);
	// Keep a soft edge, then model the form. The old near-binary ramp
	// flattened two adjacent sunlit walls into a single patch of colour.
	float lit = smoothstep(0.0, 0.36, diffuse) * (0.41 + 0.52 * diffuse) * ATTENUATION;
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = edge * edge * edge * rim_strength * lit;
	DIFFUSE_LIGHT += LIGHT_COLOR * (lit + vec3(1.28,1.1,.85)*rim) * gg_light_scale;
	if (LIGHT_IS_DIRECTIONAL) {
		// Sky fill stays cool as the direct light warms at dusk.
		DIFFUSE_LIGHT += gg_shadow_tint * clamp(1.0 - lit, 0.0, 1.0);
	}
}
