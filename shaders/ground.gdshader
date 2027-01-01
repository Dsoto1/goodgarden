// The whole landscape: soft patches of two greens with warm sunlit meadows on
// the valley floor, darker forest-floor greens on the hills, rock on steep
// slopes and snow on the high peaks.
shader_type spatial;
render_mode specular_disabled;

#include "res://shaders/storybook_common.gdshaderinc"
#include "res://shaders/daylight.gdshaderinc"
#include "res://shaders/breeze.gdshaderinc"
uniform sampler2D pigment : filter_linear_mipmap, repeat_enable;

uniform vec3 grass_light : source_color = vec3(0.38, 0.62, 0.22);
uniform vec3 grass_deep : source_color = vec3(0.21, 0.44, 0.17);
uniform vec3 grass_warm : source_color = vec3(0.6, 0.66, 0.24);
uniform vec3 forest_floor : source_color = vec3(0.16, 0.33, 0.14);
uniform vec3 rock : source_color = vec3(0.42, 0.44, 0.48);
uniform vec3 snow : source_color = vec3(0.95, 0.96, 1.0);
uniform vec3 sand : source_color = vec3(0.86, 0.77, 0.55);
uniform vec3 dirt : source_color = vec3(0.72, 0.58, 0.38);
// The seven roads and the cottage turn (a.xy, b.xy) in world x/z.
uniform vec4 roads[48];
uniform int road_count = 0;
// Half-open range within the existing array. Both zero on a closed road.
uniform ivec2 cart_lane = ivec2(0);
varying float wheel_side;

varying vec3 world_pos;
varying vec3 world_normal;
varying float road_distance;
varying float meadow_sheen;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

// Tiny points of light lying on the snow near the child, each one winking in
// its own time (still, with Less motion).
float glints(vec2 p, float away) {
	if (away > 26.0) {
		return 0.0;
	}
	vec2 cell = floor(p * 4.0);
	float pick = hash(cell + 7.0);
	if (pick < 0.86) {
		return 0.0;
	}
	vec2 at = (cell + 0.25 + 0.5 * vec2(hash(cell + 3.0), hash(cell + 11.0))) / 4.0;
	float wink = pow(0.5 + 0.5 * sin(TIME * gg_wind * (0.9 + pick) + pick * 900.0), 6.0);
	float size = 0.012 + 0.0022 * away;
	return wink * (1.0 - smoothstep(size * 0.3, size, distance(p, at))) * (1.0 - smoothstep(15.0, 26.0, away));
}

// Terrain uses metre-wide cells along the roads. Here the distance to
// either side of a straight road varies linearly right up to its bends.
// Measuring the network once per vertex keeps its cost independent of screen resolution.
vec2 nearest_road(vec2 p) {
	float side = 0.0;
	float d2 = 25.0;
	for (int i = 0; i < min(road_count, roads.length()); i++) {
		vec2 offset = p - roads[i].xy;
		vec2 segment = roads[i].zw - roads[i].xy;
		float t = clamp(dot(offset, segment) / dot(segment, segment), 0.0, 1.0);
		vec2 gap = offset - segment * t;
		float next_d2 = dot(gap, gap);
		if (next_d2 < d2) {
			d2 = next_d2;
			side = (i >= cart_lane.x && i < cart_lane.y)
				? (segment.y * gap.x < segment.x * gap.y ? -1.0 : 1.0) : 0.0;
		}
	}
	float dist = sqrt(d2);
	return vec2(dist, side == 0.0 ? 5.0 : side * dist);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec2 road = nearest_road(world_pos.xz);
	road_distance = road.x;
	wheel_side = road.y;
	// A single vertex wave catches on the existing brush marks, between
	// tufts. Keep wheel tracks, the distant hills and snow quiet.
	meadow_sheen = 0.;
	if (gg_detail > 0. && gg_wind > 0.) {
		float field = smoothstep(1.6, 2.8, road.x) * (1. - smoothstep(14., 27., length(VERTEX - CAMERA_POSITION_WORLD)));
		float sun = (1. - gg_snow) * (1. - gg_rain) * (1. - gg_dusk);
		meadow_sheen = breeze_crest(world_pos.xz, TIME) * field * sun * gg_detail;
	}
}

void fragment() {
	float glitter = 0.0;
	vec2 p = world_pos.xz;
	float n = noise(p * 0.07) * 0.65 + noise(p * 0.21) * 0.35;
	vec3 c = mix(grass_light, grass_deep, smoothstep(0.38, 0.72, n));
	c = mix(c, grass_warm, smoothstep(0.62, 0.9, noise(p * 0.035 + 17.0)) * 0.55);
	c = leaf_color(c, world_pos, true);
	// Softer ground beneath the blades, with overlapping irregular brush marks.
	float h = world_pos.y;
	float steep = 1.0 - world_normal.y;
	vec2 slope = vec2(p.x + p.y, h + p.y * 0.32 - p.x * 0.14);
	vec2 brush = steep > 0.4 ? slope : p;
	// A few broken blades per dab. One filtered sheet replaces two
	// layers of procedural noise and softens into the distant hillside.
	vec3 marks = texture(pigment, brush * .137).rgb - vec3(.5);
	float tufts = marks.r*.68 + marks.g*.48;
	c *= mix(vec3(.51,.67,.93), vec3(1.31,1.12,.83), smoothstep(-.34,.34,tufts));
	c *= vec3(.92,.96,1.07) + vec3(.54,.41,.16)*marks.b;
	// A stipple of tiny clover tips, already filtered by the mip chain.
	float clover = smoothstep(.24,.40,marks.b)*smoothstep(.02,.19,marks.r);
	c = mix(c,vec3(.96,.87,.47),clover*.77);
	c *= vec3(1.) + vec3(.39,.19,.035)*meadow_sheen*clamp(.48 + tufts + marks.b, 0., 1.);
	c = mix(c, vec3(0.72,0.55,0.22), gg_autumn * smoothstep(0.3,0.84,n) * 0.44);
	// Slow strokes down the slope show shelves of light beyond the valley.
	if (h > .6) {
		vec2 ridge = vec2(p.x+.52*p.y,h*1.6-.27*p.x+.31*p.y);
		vec2 bands = texture(pigment,ridge*.022).rg;
		vec3 hill = mix(forest_floor * vec3(.8,1.,1.37),grass_warm*vec3(.92,.97,1.09),
			smoothstep(.15,.91,bands.r*.61+bands.g*.39)*.60);
		c = mix(c, hill, smoothstep(.6,12.,h)*.8);
	}
	if (steep > 0.22) {
		float strata = .47 + .54*marks.r + .31*marks.g;
		vec3 cliff = mix(rock * vec3(0.71,0.76,0.80), rock * vec3(1.07,0.96,0.85), strata);
		c = mix(c, cliff, smoothstep(0.22, 0.68, steep) * (0.82 + 0.35 * marks.r));
	}
	// Sandy shores where the land meets the sea and the lake.
	if (h < 1.6 && p.x > 58.0) {
		float shore = smoothstep(150.0, 172.0, p.x) + (1.0 - smoothstep(18.0, 24.0, distance(p, vec2(82.0, 46.0))));
		c = mix(c, sand * (0.92 + 0.12 * noise(p * 0.8)), clamp(shore, 0.0, 1.0) * (1.0 - smoothstep(0.6, 1.6, h)));
	}
	// Keep the soft edges in world space. Winter needs the distance out
	// to 2.4 metres, plus up to 0.6 metres of wavering.
	float road = road_distance;
	if (road < 3.0) {
		road += (noise(p * 0.25) - 0.5) * 1.2;
		road += .32*tufts + .15*marks.b;
		vec3 clay = dirt * (vec3(.94,.90,.91) + vec3(.22,.26,.32)*tufts + .19*marks.b);
		// Keep the wagon lane broad enough for both wheels. Let meadow
		// colours come back along its crown in small, uneven brush strokes.
		// All the detail comes from the same filtered pigment sample.
		if (abs(wheel_side) < 3.0 && p.y > 5.1 && p.y < 69.68) {
			float across = abs(wheel_side);
			float track = smoothstep(5.1, 7., p.y) * (1. - smoothstep(69., 69.68, p.y));
			road = mix(road, across + .53 * (road - road_distance), track);
			float lane = smoothstep(7., 15., p.y) * (1. - smoothstep(62., 69., p.y));
			float crown = (1. - smoothstep(.06, .44, across + .15 * marks.r))
				* smoothstep(-.21, .24, tufts + .38 * marks.b);
			clay = mix(clay, c, .58 * lane * crown);
			clay *= 1. + .15 * smoothstep(.18, .39, marks.b) + .1 * smoothstep(62., 69., p.y);
		}
		c = mix(c, clay, 1.0 - smoothstep(1.0, 1.9, road));
	}
	// The wood between the village and the watchtower. Give the trees
	// mottled shade on both verges, even outside the short shadow range.
	if (p.y < -45. && p.y > -105.) {
		float bend = smoothstep(52.,96.,-p.y);
		float side = abs(p.x - mix(6.,25.,bend));
		float edge = smoothstep(.2,4.7,side+2.5*tufts);
		float wood = smoothstep(45.,53.,-p.y)*(1.-smoothstep(84.,105.,-p.y));
		wood *= 1.-smoothstep(11.,20.,side);
		c *= mix(vec3(1.), mix(vec3(1.12,1.035,.92),vec3(.51,.69,.86),edge),wood);
	}
	// Let a hint of the sky settle into the distant valley.
	c = hill_wash(c,world_pos,length(VERTEX));
	// Seasonal snow and the permanent caps on the high peaks.
	if (gg_snow > 0.0 && steep < 0.7) {
		float drift = 0.85 + 0.3 * noise(p * 0.15);
		float lie = gg_snow * (1.0 - smoothstep(0.35, 0.7, steep)) * clamp(drift, 0.0, 1.0);
		lie *= mix(0.55, 1.0, smoothstep(1.2, 2.4, road));
		vec3 powder = SNOW * (0.83 + 0.075 * noise(p * 1.3) + 0.14 * noise(p * 0.31));
		c = mix(c, powder, clamp(lie * 1.65, 0.0, 1.0));
		c = mix(c, c * vec3(1.13, 1.09, 1.05), gg_christmas * clamp(lie, 0.0, 1.0));
		glitter = gg_christmas * clamp(lie, 0.0, 1.0);
	}
	// Interpolating signed distance lets the two ruts cross metre-wide
	// triangles without a seam down the middle. Reuse the painted flecks
	// for a broken edge and catch a little sun on the raised inside lip.
	if (road_distance < 1.5 && abs(wheel_side) < 1.3 && p.y > 5.1 && p.y < 69.) {
		float rim = abs(wheel_side + .093 * marks.r) - .59;
		float fade = smoothstep(5.1, 8.6, p.y) * (1.0 - smoothstep(64., 69., p.y));
		// Broaden the dusty shoulders, breaking up the hard parallel lines
		// without losing the paired grooves when snow covers the lane.
		float worn = 1.0 - smoothstep(.013, .17 + .085 * marks.g, abs(rim));
		float lip = 1.0 - smoothstep(.0, .116, abs(rim + .157));
		float wear = mix(clamp(.76 + .96 * tufts, .23, 1.), .92, gg_snow);
		c *= 1.0 + (.155 * lip - .27 * worn) * fade * wear;
	}
	if (h > 78.0 && steep < 0.75) {
		float snowline = 78.0 + 18.0 * noise(p * 0.02);
		c = mix(c, snow, smoothstep(snowline, snowline + 10.0, h) * (1.0 - smoothstep(0.35, 0.75, steep)));
	}
	// At Christmas the shade of a passing cloud stays light on the snow,
	// and here and there a flake catches the sun.
	ALBEDO = grade(c) * mix(outdoor_light(world_pos, TIME), vec3(1.0), 0.45 * glitter) * underfoot(world_pos);
	if (glitter > 0.5) {
		EMISSION = vec3(0.92, 0.96, 1.0) * glints(p, distance(world_pos, CAMERA_POSITION_WORLD));
	}
	float mist = north_mist(world_pos, CAMERA_POSITION_WORLD.y, TIME);
	if (mist > 0.0) {
		ALBEDO *= 1.0 - mist;
		EMISSION = mix(EMISSION, mist_color(), mist);
	}
}
