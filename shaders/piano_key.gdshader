shader_type spatial;
render_mode unshaded;

// Painted enamel. Keep the colour the child learnt on the small keyboard
// even in the shadow of the trees. The world still supplies distance fog.
uniform vec3 enamel : source_color;
uniform vec2 half_size;
uniform bool sharp = false;
uniform bool pressed = false;
varying vec2 key;
varying float top;

void vertex() {
	key = VERTEX.xz;
	top = NORMAL.y;
}

void fragment() {
	vec3 ivory = vec3(1., .955, .80);
	vec3 brass = vec3(.97, .68, .25);
	vec2 inset = half_size - abs(key);
	float edge = min(inset.x,inset.y);
	vec3 paint = mix(enamel * .84, enamel, smoothstep(-half_size.y, .45, key.y));
	paint = mix(paint, ivory, .18 * (1. - smoothstep(.02,.075,edge)));
	paint = mix(paint, ivory, .12 * (1. - smoothstep(.0,.26,abs(key.y+.35*key.x+.15))));
	if (pressed) {
		paint = mix(paint, ivory, .54);
		paint = mix(brass, paint, smoothstep(.05,.09,edge));
	}
	if (sharp) {
		// Brass diamond on the tip of the blue-black keys.
		vec2 d = abs(key - vec2(0.,.51));
		paint = mix(paint,brass,1. - smoothstep(.075,.112,d.x+ .6*d.y));
	} else {
		// A warm porcelain inset under each letter, elongated to read
		// as a roundel when seen from the child's low camera.
		float r = length((key-vec2(0.,.79))*vec2(1.,.68));
		float aa = clamp(fwidth(r),.008,.06);
		paint = mix(paint, vec3(.47,.25,.12), 1. - smoothstep(.313-aa,.313+aa,r));
		paint = mix(paint, brass, 1. - smoothstep(.29-aa,.29+aa,r));
		paint = mix(paint, pressed ? vec3(1.,.86,.34) : ivory, 1. - smoothstep(.253-aa,.253+aa,r));
	}
	ALBEDO = mix(enamel * .59, paint, top);
}
