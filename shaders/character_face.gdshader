// Ink and watercolour on the head itself. All distances are in millimetres
// from the centre of the sphere, before it is stretched to fit a character.
shader_type spatial;
render_mode specular_disabled, cull_back;
#include "res://shaders/storybook_common.gdshaderinc"
#include "res://shaders/daylight.gdshaderinc"

uniform vec3 iris : source_color;
uniform vec3 brow : source_color;
uniform bool child;
uniform bool bearded;
uniform float face_range;
uniform vec4 mood = vec4(1.0, 0.0, 0.0, 0.0); // smile, mouth opening, brow lift, brow tilt
uniform vec4 eyes = vec4(0.0); // squint, lip purse, blink, sideways glance
varying vec3 local;
varying vec3 world_pos;

void vertex() {
	local = VERTEX * 1000.0;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float ink(float distance_to_edge, float aa) {
	return 1.0 - smoothstep(-aa, aa, distance_to_edge);
}

float oval(vec2 p, vec2 r) {
	return (length(p / r) - 1.0) * min(r.x, r.y);
}

vec3 portrait(vec2 pos, vec3 skin, float aa) {
	vec2 p = vec2(abs(pos.x), pos.y);
	vec3 umber = vec3(0.155, 0.081, 0.099);
	// Warm half-transparent wash at the ears, cheeks and hairline.
	float blush = 1.0 - smoothstep(0.05, 1.03, length((p - vec2(97.0, -37.0)) / vec2(48.0, 30.0)));
	vec3 paint = mix(skin, skin * vec3(1.16,0.69,0.78), blush * 0.57);
	paint *= 1.0 - 0.14 * smoothstep(63.0, 145.0, p.y);
	if (child) {
		float marks = min(length(p-vec2(82.,-30.)), min(length(p-vec2(99.,-26.)), length(p-vec2(92.,-40.))));
		paint = mix(paint, skin * vec3(.62,.47,.45), ink(marks-3.7, aa)*0.83);
	}

	// Arched brows, with the inner ends raised for concern.
	float bx = (p.x - 65.0) / 32.0;
	float by = p.y - (72.0 + mood.z - 10.0 * bx * bx - (3.5 + mood.w * 33.0) * bx);
	float arch = max(abs(by) - (5.4 - bx * 1.5), (abs(bx)-0.91)*32.0);
	paint = mix(paint, brow, ink(arch, aa + 1.6));

	// Upper lashes, creamy sclera, dark limbal ring, warm reflected light.
	float happy = eyes.x;
	float shut = max(eyes.z, smoothstep(0.28,0.43,happy));
	vec2 e = p - vec2(64., 12. + 6. * happy);
	vec2 size = (child ? vec2(34.,38.) : vec2(30.,33.)) * vec2(1.,1.-0.66*happy);
	float socket = oval(e, size);
	float lid = 6.5 - 0.016*e.x*e.x;
	float lash = max(abs(e.y - lid)-4.9, abs(e.x)-size.x);
	vec3 white = mix(vec3(1.0,0.965,0.87),vec3(.72,.62,.61),smoothstep(0.1,1.,e.y/size.y));
	float r = (child ? 26. : 23.);
	vec2 g = vec2(pos.x - sign(pos.x)*61. - eyes.w, e.y + 1.5);
	float ring = length(g * vec2(1.06,0.94));
	vec3 jewel = mix(iris * 0.63, iris * 1.32 + vec3(.19,.13,.048), smoothstep(-0.24,1.,-g.y/r));
	vec3 pupil = vec3(.094,.061,.094);
	vec3 eye = mix(white, umber, ink(ring-r-1.6,aa));
	eye = mix(eye,jewel,ink(ring-r+2.2,aa));
	eye = mix(eye,pupil,ink(ring-r*.66,aa));
	float light = min(length(g-vec2(8.,10.))-7.7, length(g+vec2(8.,9.))-3.7);
	eye = mix(eye,vec3(1.,.99,.95),ink(light,aa));
	float outline = socket - 1.3 - 4.2 * smoothstep(-5.,18.,e.y);
	vec3 open_eye = mix(paint, umber, ink(outline, aa));
	open_eye = mix(open_eye, eye, ink(socket+1.2, aa));
	paint = mix(open_eye, mix(paint, umber, ink(lash, aa)), shut);

	// One continuous smile. Keep the corners round, including while talking.
	float width = (bearded ? 33.0 : 40.0) * (1.0 - 0.56 * eyes.y);
	float u = min(p.x / width, 1.);
	float curve = mood.x * (u * u - .32) * 12.0;
	float gap = mood.y * 22. * sqrt(max(0.,1.0-u*u));
	float y = p.y + (bearded ? 66.0 : 72.0) - curve;
	float mouth = length(vec2(max(0.,p.x-width),max(0.,abs(y+0.31*gap)-gap)));
	vec3 inside = mix(vec3(.30,.093,.118), vec3(.69,.21,.25), smoothstep(.15,.87,-y/max(gap,1.)));
	float tongue = oval(vec2(p.x, y + gap*1.26), vec2(width*.73, max(0.1,gap*.6)));
	inside = mix(inside, vec3(.99,.49,.47),ink(tongue,aa)*smoothstep(2.,7.,gap));
	inside = mix(inside, vec3(1.,.94,.81), smoothstep(5.,9.,gap)*smoothstep(0.2,0.6,mood.x)*ink(1.0+0.16*gap-y,aa));
	paint = mix(paint,vec3(.31,.091,.11),ink(mouth-5.6, aa));
	return mix(paint,inside,ink(mouth-0.3,aa));
}

void fragment() {
	if (see_through_cut(world_pos, FRAGCOORD.xy)) {
		discard;
	}
	vec3 paint = albedo_color.rgb;
	float aa = clamp(0.6*length(fwidth(local.xy)),0.9,13.);
	if (local.z < -57. && length(VERTEX) < face_range) {
		paint = portrait(local.xy, paint, aa);
	}
	ALBEDO = paint * outdoor_light(world_pos,TIME);
}
