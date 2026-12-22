// See-through: the camera rig sets where the camera is (gg_view_from) and
// what it is framing (gg_view_to: the child, or the people talking). Anything
// standing close to the line between them, nearer the camera and above knee
// height, is cleared in a round hole with a soft stippled rim, so a
// washing line, tree or wall never hides the child. gg_see_through is 0 when
// the map renders the valley from above.
global uniform vec3 gg_view_from;
global uniform vec3 gg_view_to;
global uniform float gg_see_through;

// Clear in the middle, an even stipple (4x4 ordered dither) at the rim.
bool stippled(vec2 frag, float fade) {
	ivec2 q = ivec2(frag) % 4;
	int i = q.x + q.y * 4;
	float bayer[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (bayer[i] + 0.5) / 16.0 < fade * gg_see_through;
}

bool see_through_cut(vec3 p, vec2 frag) {
	if (gg_see_through <= 0.0) {
		return false;
	}
	vec3 ab = gg_view_to - gg_view_from;
	float len2 = dot(ab, ab);
	if (len2 < 0.01) {
		return false;
	}
	float t = dot(p - gg_view_from, ab) / len2;
	// Never right in front of the lens, and never the child or what is beside them.
	if (t < 0.05 || t > 0.9 || p.y < gg_view_to.y - 0.65) {
		return false;
	}
	float d = distance(p, gg_view_from + ab * t);
	// Near the lens a fixed-width hole could erase most of a wall. Narrow
	// toward the camera so just the sightline to the child opens up.
	float radius = mix(0.18, 1.12, t);
	if (d > radius) {
		return false;
	}
	return stippled(frag, 1.0 - smoothstep(radius * 0.7, radius, d));
}

// A tree's crown never crowds the lens: whatever is above the child's head and
// within a few metres of the camera clears too. (Walls and roofs stop the
// camera instead: CameraRig._clearance.) A close shot keeps what it frames:
// the room shrinks with the distance to it.
bool lens_cut(vec3 p, vec2 frag) {
	if (p.y < gg_view_to.y + 0.6) {
		return false;
	}
	float room = min(3.2, 0.4 * distance(gg_view_from, gg_view_to));
	return stippled(frag, 1.0 - smoothstep(room * 0.7, room, distance(p, gg_view_from)));
}

// A tree between the lens and the child steps out of the picture altogether:
// a hole round the child would leave its crown filling the view. 0 is whole,
// 1 gone. `foot` is where it stands, `reach` its crown's radius in metres.
// (Region.steps_aside is the same rule, for the checks.)
float steps_aside(vec3 foot, float reach) {
	vec2 ahead = gg_view_to.xz - gg_view_from.xz;
	float dist = length(ahead);
	if (dist < 1.0) {
		return 0.0;
	}
	ahead /= dist;
	vec2 at = foot.xz - gg_view_from.xz;
	float t = dot(at, ahead) / dist;
	float room = abs(at.x * ahead.y - at.y * ahead.x) - reach - 0.6 - 1.2 * t;
	return (1.0 - smoothstep(0.0, 0.4, room)) * smoothstep(-0.12, 0.0, t) * (1.0 - smoothstep(0.88, 0.95, t));
}
