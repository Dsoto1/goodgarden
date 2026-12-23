// Weather is shared by the ground, building surfaces and foliage. The light
// field follows world coordinates, so a shadow continues across paths and grass.
global uniform float gg_dusk;
global uniform float gg_rain;
global uniform float gg_autumn;
global uniform float gg_detail;
global uniform float gg_wind;
global uniform vec3 gg_child;
// Until the road to Bellhaven opens, a soft mist fills the low valley it
// stands in (gg_mist 1), so the far city is a pale shape among the hills and
// not a place that calls to be visited. As the road opens it rolls close for
// a moment (toward 2), then lifts (0) from a city in full colour (Roads).
global uniform float gg_mist;

// How much of that mist lies between the child's valley and `p`: thick along
// the ground, thinner round the towers, and gone on the hills either side.
// The map looks down from high above it (camera_y) and sees clear land.
float north_mist(vec3 p, float camera_y, float time) {
	if (gg_mist <= 0.0 || p.z > -53.0 || p.x > 900.0 || camera_y > 60.0) {
		return 0.0;
	}
	float north = -p.z - 53.0;
	float middle = mix(6.0, 26.0, clamp((north + 7.0) / 130.0, 0.0, 1.0));
	float wide = 34.0 + 0.34 * north;
	float drift = 0.5 + 0.28 * sin(p.x * 0.05 + time * gg_wind * 0.06) + 0.22 * sin(p.z * 0.04 - p.x * 0.017 + time * gg_wind * 0.04);
	float inside = 1.0 - smoothstep(wide * (0.42 + 0.12 * drift), wide * (0.92 + 0.16 * drift), abs(p.x - middle));
	float high = smoothstep(4.0 + 6.0 * drift, 36.0 + 8.0 * drift, p.y);
	float close = mix(42.0, 7.0, clamp(gg_mist - 1.0, 0.0, 1.0));
	// Keep the upper windows visible through the veil. When the parade
	// lifts the hedge the nearer mist still hides the arriving cottages.
	float veil = mix(.86,.40,high);
	float roll = clamp(gg_mist-1.,0.,1.) * smoothstep(1.,9.,north);
	return inside * (min(gg_mist,1.)*smoothstep(2.,close,north)*veil + roll*(.11+.44*high));
}

// Lighter bands at the foot of each ridge, cooler on high ground.
// The same aerial colour belongs to both the hillside and its trees.
vec3 hill_wash(vec3 colour, vec3 at, float away) {
	float depth = smoothstep(24.,119.,away);
	float valley = 1. - smoothstep(2.,33.,at.y);
	vec3 air = mix(vec3(.34,.44,.63),vec3(.76,.76,.64),valley);
	air = mix(air,mix(vec3(.40,.31,.57),vec3(.91,.53,.38),valley),gg_dusk);
	return mix(colour, air, depth * (.26 + .16*valley) * (1.-.64*gg_rain));
}

// Broad pools of cool shadow and little ochre flecks where leaves turn
// in the sun. Reuse the paint sheet from the characters and the meadow.
vec3 canopy_wash(vec3 colour, vec3 marks, float up) {
	float light = marks.r*.54 + marks.g*.46 - .5 + .13*up;
	vec3 hue = mix(vec3(.54,.66,.81),vec3(1.33,1.19,.94),smoothstep(-.29,.31,light));
	float edge = smoothstep(.62,.9,marks.b)*smoothstep(-.52,.46,up);
	return colour * hue + edge*vec3(.22,.16,.044);
}

vec3 mist_color() {
	vec3 day = mix(vec3(.83,.845,.97), vec3(.72,.46,.54), gg_dusk * 0.9);
	return mix(day, vec3(0.50, 0.60, 0.66), gg_rain * 0.7);
}

// The camera can look ahead or turn towards a conversation. Keep the
// small contact shadow at the child's shoes, even on the low shadow tier.
float underfoot(vec3 p) {
	vec3 v = (p - gg_child) * vec3(1.87, 4.8, 2.15);
	return 0.58 + 0.42 * smoothstep(0.0, 1.0, dot(v, v));
}

vec3 outdoor_light(vec3 p, float time) {
	if (p.x > 900.0 || gg_detail < 0.1) {
		return vec3(1.0);
	}
	vec2 v = (p.xz + vec2(0.57, 0.28) * p.y) * 0.23 + time * gg_wind * vec2(0.112, 0.054);
	float cloud = sin(v.x + sin(v.y * 1.6)) + sin(v.y - v.x * 0.63) + 0.35 * sin(v.y * 3.6 + v.x);
	// A soft, lobed edge with a sliver of warmer light on the sunny side.
	cloud += 0.14 * sin(v.x * 4.2 - v.y * 3.5) * sin(v.y * 5.1 + v.x);
	float shade = smoothstep(0.42, 1.71, cloud);
	float bright = 1.0 - smoothstep(0.0, 0.65, abs(cloud - 0.43));
	vec3 light = mix(vec3(1.0), vec3(0.68,0.79,0.94), shade) + vec3(0.058,0.034,0.007) * bright;
	return mix(vec3(1.0), light, (1.0 - gg_rain) * gg_detail * (1.0 - 0.54 * gg_dusk));
}

// Leave the evergreens dark. Summer meadow and deciduous crowns turn
// honey, russet and red in clumps rather than all changing to one colour.
vec3 leaf_color(vec3 c, vec3 p, bool grass) {
	float green = smoothstep(0.0,0.075,c.g - max(c.r, c.b));
	vec3 hue = mix(c, vec3(c.r*0.83, c.g*0.89, c.b*1.08), green);
	if (gg_autumn > 0.0 && green > 0.0) {
		float patch = 0.5 + 0.25 * sin(p.x*0.9+p.z*0.73) + 0.25 * sin(p.z*1.44);
		vec3 ochre = mix(vec3(1.19,0.46,0.23),vec3(1.31,1.05,0.30), patch) * c.g;
		float tint_amount = grass ? 0.53 : smoothstep(0.12,0.36,c.g - c.b);
		hue = mix(hue, ochre, gg_autumn * green * tint_amount);
	}
	return hue;
}
