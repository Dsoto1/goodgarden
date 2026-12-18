// A fine gold thread edged in kingfisher blue. Follow the little arrowheads
// even when the bird is waiting just around a corner. UV.x is in metres.
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec2 shown;
uniform vec3 gilt : source_color = vec3(1.0, 0.85, 0.28);
uniform vec3 ink : source_color = vec3(0.04, 0.34, 0.48);

void fragment() {
	float wing = abs(UV.y);
	float tip = abs(fract((UV.x + 0.15 * wing) / 0.68) - 0.5);
	if (UV.x < shown.x || UV.x > shown.y || (wing > 0.31 && tip > 0.14)) {
		discard;
	}
	bool arrow = tip < 0.087 && wing < 0.81;
	ALBEDO = (arrow || wing < 0.16) ? mix(gilt, vec3(1.0), 0.28 * (1.0 - wing)) : ink;
}
