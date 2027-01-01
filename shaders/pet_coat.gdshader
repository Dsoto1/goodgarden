shader_type spatial;
render_mode cull_back, specular_disabled;
#include "res://shaders/storybook_common.gdshaderinc"

// Every pet, including the animated kitten, keeps one opaque surface.
// UV2 carries the brush and pressure from PetPaint via StaticBatch.
uniform bool stays_whole = true;
// A closed-eye smile for a pat, a blink while pecking or a nap.
// No TIME dependency, idle updates or new bone animation for the herd.
uniform float smile = 0.0;
uniform sampler2D fleece : filter_linear_mipmap, repeat_disable;

varying float up;
varying vec3 world_at;

void vertex() {
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = normalize(MODEL_NORMAL_MATRIX * NORMAL).y;
	if (smile > 0.0 && UV2.x >= 14.5 && UV2.x < 16.5) {
		float arch = 0.09 - 0.48 * UV.x * UV.x;
		VERTEX.y += abs(UV2.y) * smile * (arch - 0.865 * UV.y);
		if (UV2.x > 15.5) {
			VERTEX.z += smile * 0.027;
		}
	}
}

void fragment() {
	// Only the tall adults can get between the child and the camera.
	if (!stays_whole && see_through_cut(world_at, FRAGCOORD.xy)) {
		discard;
	}
	int brush = int(UV2.x + 0.5);
	vec3 paint = COLOR.rgb;
	vec3 shine = vec3(0.0);
	float grazing = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	if (brush >= 11 && brush <= 14) {
		// A single atlas, a single lookup. Leave the gutters of each swatch
		// out of the stroke and let mipmaps quiet the detail on a distant pet.
		float tile = float(brush - 11);
		vec2 q = vec2(mod(tile, 2.0), floor(tile * 0.5));
		float ink = texture(fleece, (q + 0.025 + UV * 0.95) * 0.5).r - 0.685;
		float pen = ink * UV2.y;
		paint *= mix(vec3(0.81, 0.74, 0.72), vec3(1.02, 1.0, 0.97), up * 0.5 + 0.5);
		paint += (paint * 0.52 + vec3(0.17, 0.15, 0.13)) * pen;
		paint = max(vec3(0.02), paint);
		// Short light hairs along the silhouette, even on a black coat.
		shine = vec3(1.0, 0.81, 0.59) * grazing * grazing * (0.115 + pen * 0.19);
	} else if (brush == 15 || brush == 16) {
		// Dome coordinates are local, so the iris and both little windows
		// stay on the lens as the head turns or the kitten blinks.
		vec2 p = UV;
		float radius = length(p);
		float honey = 1.0 - smoothstep(-0.76, 0.32, p.y);
		vec3 iris = paint * (0.45 + 0.68 * honey);
		vec3 coffee = vec3(0.145, 0.075, 0.064);
		iris = mix(iris, coffee, smoothstep(0.77, 0.93, radius));
		vec3 pupil = vec3(0.083, 0.046, 0.052) + smoothstep(0.05, 0.8, p.y) * vec3(0.13, 0.126, 0.15);
		// The cat has an independently animated pupil (16).
		if (brush == 16 || UV2.y > 0.0) {
			iris = brush == 16 ? pupil : mix(pupil, iris, smoothstep(0.62, 0.72, length(p - vec2(0.0, 0.105))));
			float glint = 1.0 - smoothstep(0.15, 0.26, length(p - vec2(0.26, 0.36)));
			glint += (1.0 - smoothstep(0.06, 0.155, length(p - vec2(-0.26, -0.29)))) * 0.72;
			shine = vec3(1.0, 0.98, 0.89) * glint;
		}
		iris = mix(iris, coffee, smile);
		shine *= 1.0 - smile;
		paint = iris * 0.76;
		shine += iris * 0.24;
	} else if (brush == 17) {
		paint *= 0.82 + up * 0.16;
		shine = vec3(0.24, 0.18, 0.16) * smoothstep(0.81, 0.98, dot(NORMAL, vec3(-0.35, 0.48, 0.805)));
	}
	ALBEDO = paint;
	EMISSION = shine;
}
