// Arched panes, a warm diamond and a coloured border like the windows.
// Light fades as the sun drops or the sky clouds over.
shader_type spatial;
render_mode unshaded, depth_draw_never, blend_mix;
global uniform float gg_rain;
global uniform float gg_dusk;

void fragment() {
	vec2 p = (UV - 0.5) * vec2(6.5, 4.6);
	p.x -= p.y * 0.24 - gg_dusk * 0.40;
	p.x = (abs(p.x) - 1.52) / 0.77;
	float arch = length(vec2(p.x, max(0., p.y - 0.84) * 1.27));
	float pane = (1. - smoothstep(0.90,1.06,arch)) * smoothstep(-1.7,-1.4,p.y);
	float border = smoothstep(0.69,0.88,arch);
	float light = abs(p.x) + abs(p.y+0.12) * 0.86;
	float lead = smoothstep(0.0,0.105,min(abs(p.x),abs(p.y+0.12)));
	float jewel = 1. - smoothstep(0.19,0.39,light);
	vec3 blue = vec3(0.34,0.72,1.);
	vec3 rose = vec3(1.,0.48,0.49);
	vec3 glass = mix(blue, rose, smoothstep(-0.15,0.15,p.x*(p.y+0.12)));
	glass = mix(glass, vec3(1.,0.89,0.48), max(border,jewel));
	float warmth = 1. - gg_rain * 0.64 - gg_dusk * 0.32;
	ALBEDO = glass;
	ALPHA = 0.45 * pane * warmth * (0.36 + 0.64 * max(lead,jewel));
}
