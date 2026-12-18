// Weather is shared by the ground, building surfaces and foliage. The light
// field follows world coordinates, so a shadow continues across paths and grass.
global uniform float gg_dusk;
global uniform float gg_rain;
global uniform float gg_autumn;
global uniform float gg_detail;
global uniform float gg_wind;
global uniform vec3 gg_child;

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
