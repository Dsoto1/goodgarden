// Ink and watercolour on the head itself. All distances are in millimetres
// from the centre of the sphere, before it is stretched to fit a character.
shader_type spatial;
render_mode specular_disabled, cull_back;
#include "res://shaders/storybook_common.gdshaderinc"
#include "res://shaders/daylight.gdshaderinc"
uniform sampler2D pigment : filter_linear_mipmap, repeat_enable;

uniform vec3 iris : source_color;
uniform vec3 brow : source_color;
uniform bool child;
uniform bool lash_sweep;
uniform bool freckles;
uniform bool glasses;
uniform bool bearded;
uniform vec3 silhouette = vec3(1.,1.,0.);
uniform vec4 eye_shape = vec4(64.,30.,32.,0.);
uniform vec4 brow_shape = vec4(60.,8.,5.1,0.);
uniform vec4 smile_shape = vec4(40.,12.,0.,0.);
uniform float smile_lines;
uniform float cheek_wash = 0.54;
uniform bool beauty_mark;
uniform float face_range;
uniform vec4 mood = vec4(1.0, 0.0, 0.0, 0.0); // smile, mouth opening, brow lift, brow tilt
uniform vec4 eyes = vec4(0.0); // squint, lip purse, blink, sideways glance
varying vec3 local;
varying vec3 world_pos;

void vertex() {
	// Shape the lower face only. Leave the hairline, ears and nose seated
	// on the same head, and keep the painted features in their own space.
	local = VERTEX * 1000.0;
	float cheek = 1.0 - smoothstep(0.,113.,abs(local.y+45.));
	float jaw = smoothstep(45.,158.,-local.y);
	// Round the chin like a little pear, especially on the children. Keep
	// the nose and the space behind the ears fixed for hats and glasses.
	float scale_x = mix(mix(1.,silhouette.x,cheek),silhouette.y,jaw);
	scale_x += jaw * (child ? 0.205 : 0.11);
	// Let the cheeks project a little in three-quarter view, while
	// keeping the bridge at the nose and the temples under the hair.
	float apple = cheek * smoothstep(25.,80.,abs(local.x)) * smoothstep(0.,95.,-local.z);
	VERTEX.z -= 0.009 * apple;
	VERTEX.x *= scale_x;
	VERTEX.y -= 0.001 * (silhouette.z - (child ? 9. : 5.)) * smoothstep(70.,170.,-local.y);
	NORMAL.x /= scale_x;
	NORMAL = normalize(NORMAL);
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
	// Deeper ink keeps fine expressions legible on the darkest complexions.
	float contrast = mix(0.59,1.0,smoothstep(0.09,0.53,skin.r));
	vec3 umber = vec3(0.155, 0.081, 0.099) * contrast;
	// Warm half-transparent wash at the ears, cheeks and hairline.
	float blush = 1.0 - smoothstep(0.05, 1.03, length((p - vec2(96., -44.)) / vec2(51., 35.)));
	vec3 paint = mix(skin, skin * vec3(1.14,0.54,0.58), blush * 0.68 * cheek_wash);
	// Warm reflected light on the cheek and a soft shadow at the hairline.
	vec2 wash = (p-vec2(61.,-28.)) / vec2(114.,130.);
	paint *= vec3(0.99,0.94,0.91) + vec3(.057,.043,.035) * max(0.,1.-dot(wash,wash));
	paint *= 1.0 - 0.22 * smoothstep(51.0, 135.0, p.y);
	paint *= 1.0 - 0.16 * smoothstep(93.,163.,-p.y);
	if (freckles) {
		// Warm, uneven pinpricks below the frames, tinted by the child's skin.
		vec2 q = p + vec2(2.5,1.8) * sign(pos.x);
		float spots = min(length(q-vec2(82.,-44.))-3.7, length(q-vec2(100.,-37.))-4.0);
		spots = min(spots, length(p-vec2(94.,-55.))-3.1);
		spots = min(spots, length(q-vec2(66.,-49.))-2.5);
		spots = min(spots, length(p-vec2(114.,-47.))-2.4);
		paint = mix(paint, skin * vec3(.56,.37,.34), ink(spots, aa)*0.92);
	}
	if (glasses) {
		float rim = abs(oval(p-vec2(66.,7.), vec2(54.,48.)));
		paint *= 0.91 + 0.09*smoothstep(0.,12.,rim);
	}
	if (beauty_mark) {
		paint = mix(paint, umber, ink(length(pos-vec2(-101.,-53.))-4.8,aa)*0.86);
	}

	// Arched brows, with the inner ends raised for concern.
	float bx = (p.x - eye_shape.x - 1.) / 27.;
	// Keep the inside tips below the fringe when the eyebrows go up.
	float lift = (child ? 5. : 10.) + brow_shape.x + mood.z * 0.49 + sign(pos.x)*brow_shape.w;
	float by = p.y - (lift - brow_shape.y*bx*bx - (3. + mood.w*29.)*bx);
	float arch = length(vec2(max(abs(bx)-1.0,0.0)*27.0, by)) - (brow_shape.z - bx * 1.8);
	paint = mix(paint, brow, ink(arch, aa + 0.9));

	// Upper lashes, creamy sclera, dark limbal ring, warm reflected light.
	float happy = eyes.x;
	float smiling = smoothstep(0.25,0.43,happy);
	float blink = eyes.z * (1. - smiling);
	float shut = max(eyes.z, smiling);
	float surprise = smoothstep(0.30,0.45,eyes.y);
	vec2 e = p - vec2(eye_shape.x, (child ? 6. : 10.) + 5. * happy);
	vec2 size = eye_shape.yz * vec2(1.04,1.08+0.12*surprise-0.57*happy-0.66*blink);
	float slant = eye_shape.w * e.x / size.x;
	// A softer lower lid. Keep the pupil tucked beneath the upper lashes.
	float socket = oval(e + vec2(0.,0.29 * min(e.y,0.) - slant), size);
	paint *= 1. - 0.16 * (1. - smoothstep(0.,16.,socket)) * smoothstep(-12.,14.,e.y) * (1.-shut);
	if (smile_lines > 0.) {
		// Two short watercolour strokes crease beside an older friend's eyes.
		vec2 fold = e - vec2(size.x + 13., -4.);
		float top = oval(vec2(fold.x,fold.y-0.28*fold.x),vec2(10.,2.2));
		float lower = oval(vec2(fold.x,fold.y+9.+0.14*fold.x),vec2(8.,2.1));
		float wrinkles = ink(min(top,lower),aa+1.6)*smile_lines;
		paint *= 1.0 - wrinkles * (0.27 + 0.28 * happy);
	}
	float lid = mix(7.0 - 0.012*e.x*e.x, -4. + 0.006*e.x*e.x, blink);
	float lash = length(vec2(max(abs(e.x)-size.x+3.,0.), e.y-lid))-4.6;
	vec3 white = mix(vec3(1.0,0.965,0.89),vec3(.67,.59,.61),smoothstep(-0.12,1.,e.y/size.y));
	// Broad pools of colour stay legible on small screens. A single,
	// shared light in both eyes, with a tiny echo on the lower edge.
	float r = eye_shape.z * 0.43 + (child ? 14.1 : 12.0);
	vec2 g = vec2(pos.x - sign(pos.x)*(eye_shape.x-4.) - eyes.w, e.y - 3.1);
	float ring = length(g * vec2(1.03,0.96));
	float sun = smoothstep(-0.36,1.,-g.y/r);
	vec3 jewel = mix(iris * 0.70, iris * 1.10 + vec3(.27,.17,.052), sun);
	vec3 pupil = mix(vec3(.116,.065,.093), vec3(.21,.124,.12), sun);
	vec3 eye = mix(white, umber * 0.79, ink(ring-r-1.8,aa));
	eye = mix(eye,jewel,ink(ring-r+2.1,aa));
	eye = mix(eye,pupil,ink(ring-r*.66,aa));
	float light = min(length(g-vec2(7.,8.))-7.4, length(g+vec2(9.,9.))-3.4);
	eye = mix(eye,vec3(1.,.99,.95),ink(light,aa));
	float outline = socket - 0.7 - 5.0 * smoothstep(-5.,18.,e.y);
	if (lash_sweep) {
		// A tapered flick grows from the outer corner and follows the lid.
		vec2 tip = e - vec2(size.x - 6., 0.58*size.y + slant);
		float flick = max(abs(tip.y-0.48*tip.x) - 5. + 0.37*tip.x, abs(tip.x-4.)-6.);
		outline = min(outline,flick);
	}
	float lower_lid = smoothstep(-size.y * .61,2.,e.y);
	vec3 open_eye = mix(paint, umber, ink(outline, aa) * mix(.22,1.,lower_lid));
	open_eye = mix(open_eye, eye, ink(socket+1.2, aa));
	paint = mix(open_eye, mix(paint, umber, ink(lash, aa)), smoothstep(0.48,0.88,shut));

	// One continuous smile. Keep the corners round, including while talking.
	float width = smile_shape.x * (1.07 + 0.11 * happy) * (1.0 - 1.09 * eyes.y);
	float u = min(p.x / width, 1.);
	float curve = mood.x * (u * u - .32) * smile_shape.y * 1.12;
	curve += sign(pos.x) * u * smile_shape.z * smoothstep(0.,1.,mood.x);
	float grin = smoothstep(1.,1.55,mood.x) * min(16.,mood.y*49.);
	float gap = max(mood.y * (23.+4.*surprise), grin) * sqrt(max(0.,1.0-u*u));
	float y = p.y + (bearded ? 66.0 : 70.0) - curve;
	if (smile_shape.w > 0.) {
		vec2 cheek = vec2(p.x-width-14.,y-1.);
		float dimple = oval(vec2(cheek.x+.27*cheek.y,cheek.y),vec2(3.4,6.));
		paint *= 1.0 - ink(dimple,aa+3.8)*0.32*smile_shape.w*smoothstep(0.,1.,mood.x);
	}
	// Keep the little O of surprise round at the sides, too.
	float mouth = length(vec2(max(0.,p.x-width),max(0.,abs(y+0.31*gap)-gap)));
	vec3 inside = mix(vec3(.30,.093,.118), vec3(.48,.14,.12), smoothstep(.15,.87,-y/max(gap,1.)));
	float tongue = oval(vec2(p.x, y + gap*1.26), vec2(width*.73, max(0.1,gap*.6)));
	inside = mix(inside, vec3(.99,.49,.47),ink(tongue,aa)*smoothstep(2.,7.,gap));
	inside = mix(inside, vec3(1.,.94,.81), smoothstep(2.,6.,gap)*smoothstep(0.2,0.6,mood.x)*ink(-0.16*gap-y,aa));
	paint = mix(paint,skin * vec3(1.1,.65,.68),ink(mouth-6.,aa+4.));
	paint = mix(paint,vec3(.26,.075,.045)*contrast,ink(mouth-4.2, aa) * (1. - 0.78 * smoothstep(2.,7.,gap) * smoothstep(-.4,1.,-y/max(gap,1.))));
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
		// A translucent wash in head space follows the expression.
		float paper = texture(pigment, local.xy * .0022).g;
		paint *= 0.974 + 0.052 * paper;
	}
	// Let passing clouds tint the cheeks without hiding an expression.
	vec3 daylight = mix(vec3(1.), outdoor_light(world_pos,TIME), .58);
	ALBEDO = paint * daylight * vec3(.97,.96,.93);
}
