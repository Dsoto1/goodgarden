// Leaves, grass and flowers: alpha-cut cards, lit from both sides, swaying
// gently in the wind. gg_wind is 0 when the child chooses "Less motion".
shader_type spatial;
render_mode specular_disabled, cull_disabled, depth_draw_opaque;

#include "res://shaders/storybook_common.gdshaderinc"

uniform sampler2D pigment : filter_linear_mipmap, repeat_enable;
uniform bool hedge_leaves = false;
uniform float sway = 0.0; // relative strength; 1.0 suits a tree canopy
uniform float alpha_cut = 0.5;
// Grass and small plants: light them like the ground they grow from (normals
// point up) and darken toward the root, so they melt into the ground colour.
uniform bool up_normals = false;
uniform float root_shade = 1.0;
// A tree: its crown's radius, in the model's own units (0: not a tree).
uniform float crown_reach = 0.0;
#include "res://shaders/daylight.gdshaderinc"

varying float height_frac;
varying vec3 world_pos;
varying vec3 world_normal;
varying flat float aside;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_pos = world;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// Sway grows with height above the plant's base, so trunks and roots stay put.
	float h = clamp((world.y - MODEL_MATRIX[3].y) / 4.0, 0.0, 1.0);
	height_frac = clamp((world.y - MODEL_MATRIX[3].y) / 0.45, 0.0, 1.0);
	aside = crown_reach > 0.0 ? steps_aside(MODEL_MATRIX[3].xyz, crown_reach * length(MODEL_MATRIX[0].xyz)) : 0.0;
	float t = TIME * 1.2 + world.x * 0.35 + world.z * 0.27;
	vec3 push = vec3(sin(t) + 0.4 * sin(t * 2.3), 0.0, 0.6 * cos(t * 0.8)) * sway * gg_wind * h * h * 0.12;
	if (up_normals && gg_wind > 0.0) {
		// Brush blades apart around the child's ankles, keeping their
		// roots planted. The cards can face any direction in a MultiMesh.
		vec2 away = world.xz - gg_child.xz;
		float brush = (1.0 - smoothstep(0.025, 0.56, dot(away, away))) * height_frac;
		brush *= 1.0 - smoothstep(0.32, 1.0, abs(MODEL_MATRIX[3].y - gg_child.y));
		float ripple = sin(t * 2.2 + 0.5 * sin(world.x - t));
		push += vec3(0.032, 0.0, 0.014) * ripple * height_frac * height_frac * gg_detail;
		push += vec3(away.x, -0.26 * brush, away.y) * brush * 0.65;
	}
	// Transform a world-space offset to the local axes (including scale).
	mat3 basis = mat3(MODEL_MATRIX);
	vec3 lengths = vec3(dot(basis[0], basis[0]), dot(basis[1], basis[1]), dot(basis[2], basis[2]));
	VERTEX += (push * basis) / max(lengths, vec3(0.00001));
}

void fragment() {
	bool cut = see_through_cut(world_pos, FRAGCOORD.xy);
	// (The sun's shadow pass looks along straight rays: a crown cleared from
	// the view still throws its whole shadow. The foot of the trunk stays too,
	// so nobody walks into nothing.)
	if (!cut && PROJECTION_MATRIX[3][3] < 0.5) {
		cut = lens_cut(world_pos, FRAGCOORD.xy)
				|| (aside > 0.0 && stippled(FRAGCOORD.xy, aside * smoothstep(0.7, 1.0, height_frac)));
	}
	if (cut) {
		discard;
	}
	vec4 c = albedo_color;
	if (use_texture) {
		c *= texture(albedo_texture, UV);
	}
	if (use_vertex_color) {
		c *= COLOR;
	}
	// Use the unswayed position so a gust carries the painted leaf with it.
	if (crown_reach > 0. || hedge_leaves) {
		vec2 uv = world_pos.xy + vec2(.56,-.48)*world_pos.z;
		vec3 marks = texture(pigment,uv*.143).rgb;
		float green = smoothstep(.015,.125,c.g-c.r);
		vec3 leaves = canopy_wash(c.rgb,marks,world_normal.y);
		vec3 bark = c.rgb * (.80+.21*marks.g+.21*marks.r);
		c.rgb = mix(bark,leaves,green);
		c.rgb = hill_wash(c.rgb,world_pos,length(VERTEX));
		// Cool violet blossoms hold the last skylight at dusk.
		float bells = smoothstep(.085,.25,c.b-c.g);
		EMISSION = vec3(.19,.17,.32)*bells*gg_dusk*(1.-gg_rain);
	}
	ALBEDO = grade(c.rgb) * mix(root_shade, 1.0, height_frac);
	ALBEDO = leaf_color(ALBEDO, world_pos, up_normals) * outdoor_light(world_pos, TIME);
	ALBEDO *= mix(vec3(0.75,0.83,0.94),vec3(1.0),height_frac);
	// Grass and low plants: frosted at the tips on a frosty morning, then
	// white all over as the snow deepens (deep snow hides the grass anyway).
	float frost = snow_free(world_pos) ? 0.0 : clamp(gg_snow * 2.2, 0.0, 0.9) * mix(0.5, 1.0, height_frac) * snow_cover;
	// Tree crowns: snow on their tops, and a light hoarfrost all over.
	float crown = max(snow_amount(world_pos, world_normal) * 0.85, clamp(gg_snow * 0.8, 0.0, mix(0.4, 0.62, gg_christmas)) * smoothstep(-0.2, 0.6, world_normal.y) * snow_cover);
	ALBEDO = mix(ALBEDO, up_normals ? vec3(0.86, 0.91, 0.98) : SNOW, up_normals ? frost : crown);
	float mist = north_mist(world_pos, CAMERA_POSITION_WORLD.y, TIME);
	if (mist > 0.0) {
		ALBEDO *= 1.0 - mist;
		EMISSION = mist_color() * mist;
	}
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = alpha_cut;
	if (up_normals) {
		NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	} else if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
