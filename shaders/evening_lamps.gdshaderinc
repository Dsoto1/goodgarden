// The lamps of an evening come on one after another: `gg_lamps` goes from 0 to
// 1 between the first and the last of them (World.lamps).
global uniform float gg_lamps;

// `turn`: 0 for the first lamp, 1 for the last. Each takes a breath to warm up.
float lamp_lit(float turn) {
	return smoothstep(turn * 0.86, turn * 0.86 + 0.14, gg_lamps);
}

// Lanterns out of doors light up along the way from the cottage to the square.
// (Those of rooms, far away from the valley, right at the beginning.)
float way_from_home(vec2 at) {
	float metres = length(at - vec2(5.0, 1.0));
	return metres > 400.0 ? 0.0 : clamp(metres / 52.0, 0.0, 1.0) * 0.8;
}
