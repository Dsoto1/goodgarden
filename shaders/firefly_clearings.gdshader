// Each dot carries its resting place in a picture and its own flight phase.
// No light sources or glow pass. The wings and halo share a single quad.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
global uniform float gg_dusk;
global uniform vec3 gg_child;
uniform vec3 gather = vec3(0.);
uniform bool still = false;
varying vec3 hue;
varying float light;
varying float wings;

void vertex() {
	vec4 seed = INSTANCE_CUSTOM;
	vec3 home = MODEL_MATRIX[3].xyz;
	float dist = length(home.xz - gg_child.xz);
	float active_range = 1.0 - smoothstep(8.0, 15.0, dist);
	if (active_range <= 0.0) {
		VERTEX = vec3(0.);
	} else {
		float site = seed.b;
		float shape = site < 0.25 ? gather.x : (site < 0.75 ? gather.y : gather.z);
		float phase = seed.a * 37.699 + seed.a * seed.a * 117.8;
		float t = still ? 0.0 : TIME * (0.75 + 0.32 * sin(phase));
		float ease = smoothstep(0.0, 1.0, shape);
		vec3 flight = vec3(1.64 * sin(phase + t * 0.76), -0.86 + 0.43 * cos(phase * 1.2 + 1.5 * t), cos(phase - t * 0.68));
		vec3 target = vec3((seed.xy - vec2(0.5)) * 2.5, 0.);
		target.y *= 1.03;
		target.xy += 0.022 * vec2(sin(t + phase), cos(t * 1.35 + phase));
		vec4 centre = VIEW_MATRIX * vec4(home + flight * (1.0 - ease), 1.);
		centre.xyz += target * ease;
		centre.y += 0.23 * sin(ease * PI);
		MODELVIEW_MATRIX = mat4(vec4(1.,0.,0.,0.), vec4(0.,1.,0.,0.), vec4(0.,0.,1.,0.), centre);
		float pulse = 0.5 + 0.5 * sin(t * 2.2 + phase);
		light = mix(0.16 + 0.76 * pulse, 0.87 + 0.13 * pulse, ease);
		light *= smoothstep(0.46, 0.73, gg_dusk) * active_range * smoothstep(1.0, 2.4, -centre.z);
		wings = 0.55 + 0.38 * sin(phase + t * 14.);
		hue = mix(vec3(1.,0.63,0.12), vec3(1.,0.98,0.34), pulse);
		if (site < 0.25) hue = mix(hue, vec3(1.,0.30,0.11), ease * 0.82);
		if (site > 0.75) hue = mix(hue, vec3(0.49,0.89,1.), ease * 0.83);
		if (site > 0.25 && site < 0.75 && seed.a < 0.82) hue = mix(hue, vec3(1.,0.37,0.73), ease * 0.88);
		VERTEX.xy *= 0.45 + 0.25 * light;
	}
}

void fragment() {
	vec2 p = abs(2.0 * UV - 1.0);
	float r = dot(p,p);
	float core = 1.0 - smoothstep(0.011,0.045,r);
	float wing = 1.0 - smoothstep(0.02,0.15,length((p - vec2(0.2,0.14*wings))*vec2(0.82,1.7)));
	float halo = max(0.0, 1.0 - r);
	ALBEDO = mix(hue, vec3(1.,1.,0.95), core * core);
	ALPHA = min(1.0, core + 0.42 * wing + 0.64 * halo * halo * halo) * light;
}
