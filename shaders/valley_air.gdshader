// Spring petals, summer pollen, copper leaves, then fireflies above the grass.
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;
global uniform float gg_dusk;
global uniform float gg_autumn;
global uniform vec3 gg_child;
uniform bool summer;
varying vec3 tint;
varying float opacity;
varying float glow;

void vertex() {
	vec4 seed = INSTANCE_CUSTOM;
	float t = TIME * (0.63 + seed.g * 0.59);
	float phase = seed.r * TAU + t * 1.6;
	float age = fract(t * (0.13 + gg_autumn * 0.05) + seed.b);
	float evening = smoothstep(0.45, 0.95, gg_dusk);
	glow = summer ? 1.0 : evening;
	float hover = 0.36 + seed.a * 1.45 + 0.24 * sin(phase);
	vec3 offset = vec3(sin(phase) * 0.44, mix((1.0-age)*4.3, hover, glow), cos(phase*0.61)*0.53);
	offset.x += mix(age * 3.1, sin(t + seed.b * TAU), glow);
	// In the evening a few of the nearest lights come to investigate.
	// Only change their horizontal course so nothing flies up at the eye.
	vec2 towards = gg_child.xz - MODEL_MATRIX[3].xz;
	float curious = evening * (1.0 - smoothstep(1.8, 5.8, length(towards)));
	offset.xz += curious * (towards * 0.38 + vec2(cos(phase), sin(phase)) * 0.52);
	vec4 center = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + offset, 1.0);
	MODELVIEW_MATRIX = mat4(vec4(1.,0.,0.,0.), vec4(0.,1.,0.,0.), vec4(0.,0.,1.,0.), center);
	float angle = phase + sin(phase * 0.75);
	VERTEX.xy *= mix(vec2(0.48+0.4*sin(angle*2.),1.0), vec2(0.9+evening*2.6), glow);
	VERTEX.xy = mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle),cos(angle))) * VERTEX.xy;
	VERTEX.xy *= (0.105 + 0.07*seed.g) * (1.0 + gg_autumn * 0.46);
	vec3 petal = mix(vec3(1.,0.57,0.63), vec3(1.,0.97,0.86), seed.a);
	vec3 leaf = mix(vec3(0.74,0.18,0.045), vec3(1.,0.75,0.1), seed.r);
	tint = mix(mix(petal, leaf, gg_autumn), mix(vec3(1.,0.65,0.16), vec3(0.86,1.,0.44),seed.g), glow);
	float pulse = 0.5 + 0.5 * sin(phase * 1.37 + 0.62 * sin(t * 2.1));
	opacity = mix(smoothstep(0.,0.18,min(age,1.-age)), 0.12 + 0.88 * smoothstep(0.08,0.88,pulse), glow);
	opacity *= smoothstep(2.0,4.0,-center.z) * (1.0 - smoothstep(14.,26.,-center.z));
}

void fragment() {
	vec2 v = (UV - 0.5) * 2.;
	float r = length(v);
	float core = (1.0 - smoothstep(0.064,0.174,r));
	float soft = core + 0.86 * exp(-3.8*r) * (1.0 - smoothstep(0.65,1.0,r));
	float curl = 1.0 - smoothstep(0.70, 0.99, r + abs(v.y)*0.16);
	ALBEDO = tint + mix(0.12 * v.x, 0.5 * core + 0.14 * soft, glow);
	ALPHA = clamp(mix(curl, soft, glow) * opacity, 0., 1.);
}
