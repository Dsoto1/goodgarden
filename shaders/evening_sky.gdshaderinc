// An early evening sky above the valley. The points stay fixed as the
// camera turns and sit behind the clouds. No extra sky textures.
uniform float evening_stars = 0.0;
uniform float sitting_time = -1.0;

float first_stars(vec3 dir, float time, float clouds) {
	vec2 p = vec2(atan(dir.x, -dir.z), asin(clamp(dir.y, -1.0, 1.0)));
	vec2 grid = p * vec2(19.1, 18.0);
	vec2 cell = floor(grid);
	vec3 seed = fract(cell.xyx * vec3(0.1031, 0.1030, 0.0973));
	seed += dot(seed, seed.yzx + 33.33);
	seed = fract((seed.xxy + seed.yzz) * seed.zyx);
	vec2 d = abs(fract(grid) - mix(vec2(0.16), vec2(0.84), seed.xy));
	float size = mix(0.017, 0.057, seed.z * seed.z);
	float point = 1.0 - smoothstep(size * 0.27, size, length(d));
	float rays = max(0.0, 1.0 - (min(d.x, d.y) * 6.0 + max(d.x, d.y)) / (size * 2.9));
	float sparkle = (point + 0.55 * rays * rays) * smoothstep(0.42, 0.96, seed.z);
	float twinkle = 0.8 + 0.2 * sin(time * 1.8 + 11.0 * seed.x);
	return sparkle * twinkle * (1.0 - clouds) * smoothstep(0.022, 0.19, dir.y);
}

float shooting_star(vec3 dir, float time) {
	float cycle = mod(time, 21.0);
	if (cycle < 1.3 || cycle > 3.4 || dir.z > -0.48) {
		return 0.0;
	}
	float t = (cycle - 1.3) / 2.1;
	float offset = sin(floor(time / 21.0) * 13.1) * 0.26;
	vec2 travel = vec2(0.99, -0.32);
	vec2 delta = dir.xy / -dir.z - vec2(-0.49 + offset, 0.976) - travel * t;
	vec2 axis = normalize(travel);
	float trail = clamp(-dot(delta, axis), 0.0, 0.29);
	float width = length(delta + axis * trail);
	float fade = (1.0 - trail / 0.29) * smoothstep(0.0, 0.18, t) * (1.0 - smoothstep(0.69, 1.0, t));
	float streak = 0.84 * (1.0 - smoothstep(0.00025, 0.0032, width)) + 0.38 * exp(-width * 120.0);
	float head = 1.0 - smoothstep(0.0028, 0.0078, length(delta)) + 0.75 * exp(-length(delta) * 63.0);
	return (head + streak * fade) * fade;
}
