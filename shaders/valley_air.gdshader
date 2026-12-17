// Spring petals, summer pollen, copper leaves, then fireflies above the grass.
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;
global uniform float gg_dusk;
global uniform float gg_autumn;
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
	vec4 center = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + offset, 1.0);
	MODELVIEW_MATRIX = mat4(vec4(1.,0.,0.,0.), vec4(0.,1.,0.,0.), vec4(0.,0.,1.,0.), center);
	float angle = phase + sin(phase * 0.75);
	VERTEX.xy *= mix(vec2(0.48+0.4*sin(angle*2.),1.0), vec2(0.9+evening*1.7), glow);
	VERTEX.xy = mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle),cos(angle))) * VERTEX.xy;
	VERTEX.xy *= (0.105 + 0.07*seed.g) * (1.0 + gg_autumn * 0.46);
	vec3 petal = mix(vec3(1.,0.57,0.63), vec3(1.,0.97,0.86), seed.a);
	vec3 leaf = mix(vec3(0.74,0.18,0.045), vec3(1.,0.75,0.1), seed.r);
	tint = mix(mix(petal, leaf, gg_autumn), vec3(1.0,0.91,0.47), glow);
	opacity = mix(smoothstep(0.,0.18,min(age,1.-age)), 0.62+0.36*sin(phase*1.6), glow);
	opacity *= smoothstep(2.0,4.0,-center.z) * (1.0 - smoothstep(14.,26.,-center.z));
}

void fragment() {
	vec2 v = (UV - 0.5) * 2.;
	float r = length(v);
	float soft = (1.0 - smoothstep(0.08,0.26,r)) + 0.54 * exp(-3.6*r);
	float curl = 1.0 - smoothstep(0.70, 0.99, r + abs(v.y)*0.16);
	ALBEDO = tint + mix(0.12 * v.x, 0.36 * soft, glow);
	ALPHA = clamp(mix(curl, soft, glow) * opacity, 0., 1.);
}
