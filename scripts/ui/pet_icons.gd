extends RefCounted
## The pictures for "My pets": the eight picture names, the bunny, walking
## together, coming home, and plain colour swatches. Drawn in code like the
## rest of Icon, so they stay crisp at any text size.


## Draws `kind` and returns true, or returns false for kinds it doesn't know.
static func draw(ci: CanvasItem, kind: String, r: Rect2, ink: Color) -> bool:
	var c := r.get_center()
	var s := minf(r.size.x, r.size.y)
	if kind.begins_with("swatch_"):
		var name := kind.substr(7)
		if name == "none" or name.is_empty():
			ci.draw_arc(c, 0.3 * s, 0, TAU, 24, ink, maxf(1.5, s * 0.05), true)
			ci.draw_line(c + Vector2(-0.2, 0.2) * s, c + Vector2(0.2, -0.2) * s, ink, maxf(1.5, s * 0.05))
		else:
			ci.draw_circle(c, 0.34 * s, Palette.color(name))
			ci.draw_arc(c, 0.34 * s, 0, TAU, 24, ink, maxf(1.2, s * 0.04), true)
		return true
	match kind:
		"name_clover":
			for k in 3:
				var a := TAU * k / 3.0 - PI / 2.0
				var p := c + Vector2(cos(a), sin(a)) * 0.15 * s + Vector2(0, -0.05) * s
				ci.draw_circle(p, 0.14 * s, Color("5f9a48"))
			ci.draw_circle(c + Vector2(0, -0.05) * s, 0.05 * s, Color("7fb862"))
			ci.draw_line(c + Vector2(0, 0.05) * s, c + Vector2(0.08, 0.42) * s, Color("4f7a3a"), maxf(2.0, s * 0.05))
		"name_button":
			ci.draw_circle(c, 0.34 * s, Color("d9733a"))
			ci.draw_arc(c, 0.26 * s, 0, TAU, 24, Color("a8522a"), maxf(1.5, s * 0.03), true)
			for p: Vector2 in [Vector2(-0.08, -0.08), Vector2(0.08, -0.08), Vector2(-0.08, 0.08), Vector2(0.08, 0.08)]:
				ci.draw_circle(c + p * s, 0.045 * s, Color("7a3a1e"))
		"name_honey":
			ci.draw_rect(Rect2(c + Vector2(-0.26, -0.18) * s, Vector2(0.52, 0.56) * s), Color("e8a33c"))
			ci.draw_rect(Rect2(c + Vector2(-0.3, -0.3) * s, Vector2(0.6, 0.14) * s), Color("8a5a3a"))
			ci.draw_circle(c + Vector2(-0.1, 0.0) * s, 0.06 * s, Color("f6d27a"))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0.02, -0.18) * s, c + Vector2(0.14, -0.18) * s, c + Vector2(0.08, 0.04) * s]), Color("e8a33c"))
		"name_pebble":
			ci.draw_colored_polygon(_oval(c + Vector2(0, 0.06) * s, Vector2(0.36, 0.24) * s), Color("a39b8e"))
			ci.draw_colored_polygon(_oval(c + Vector2(-0.08, -0.02) * s, Vector2(0.14, 0.07) * s), Color("c7c0b4"))
		"name_sunny":
			for i in 8:
				var a := TAU * i / 8.0
				ci.draw_line(c + Vector2(cos(a), sin(a)) * 0.28 * s, c + Vector2(cos(a), sin(a)) * 0.44 * s, Color("e8a33c"), maxf(2.0, s * 0.05))
			ci.draw_circle(c, 0.24 * s, Color("f2c14e"))
			ci.draw_arc(c + Vector2(0, 0.02) * s, 0.12 * s, 0.3, PI - 0.3, 10, Color("a8522a"), maxf(1.5, s * 0.03))
			for x: float in [-0.08, 0.08]:
				ci.draw_circle(c + Vector2(x, -0.06) * s, 0.025 * s, Color("7a3a1e"))
		"name_biscuit":
			ci.draw_rect(Rect2(c + Vector2(-0.32, -0.24) * s, Vector2(0.64, 0.48) * s), Color("d6a25e"))
			ci.draw_rect(Rect2(c + Vector2(-0.32, -0.24) * s, Vector2(0.64, 0.48) * s), Color("a8733e"), false, maxf(1.5, s * 0.03))
			for p: Vector2 in [Vector2(-0.16, -0.1), Vector2(0, -0.1), Vector2(0.16, -0.1), Vector2(-0.16, 0.1), Vector2(0, 0.1), Vector2(0.16, 0.1)]:
				ci.draw_circle(c + p * s, 0.025 * s, Color("8a5a3a"))
		"name_snowdrop":
			ci.draw_arc(c + Vector2(0.18, 0.0) * s, 0.36 * s, PI * 0.95, PI * 1.45, 12, Color("5f8a3f"), maxf(2.0, s * 0.05))
			for x: float in [-0.08, 0.08]:
				ci.draw_colored_polygon(_oval(c + Vector2(-0.18 + x, 0.04) * s, Vector2(0.07, 0.18) * s), Color("f8f6f0"))
			ci.draw_colored_polygon(_oval(c + Vector2(-0.18, 0.06) * s, Vector2(0.07, 0.17) * s), Color("e8eee4"))
			ci.draw_circle(c + Vector2(-0.18, -0.14) * s, 0.05 * s, Color("7fb862"))
			ci.draw_line(c + Vector2(-0.05, 0.42) * s, c + Vector2(0.05, 0.0) * s, Color("5f8a3f"), maxf(2.0, s * 0.04))
		"name_bramble":
			ci.draw_line(c + Vector2(-0.3, 0.34) * s, c + Vector2(0.24, -0.3) * s, Color("6a4a2e"), maxf(2.0, s * 0.05))
			for p: Vector2 in [Vector2(-0.1, 0.0), Vector2(0.06, 0.08), Vector2(-0.02, 0.16), Vector2(0.14, -0.04)]:
				for k in 4:
					var a := TAU * k / 4.0
					ci.draw_circle(c + (p + Vector2(cos(a), sin(a)) * 0.04) * s, 0.04 * s, Color("4a2a4e"))
			ci.draw_colored_polygon(_oval(c + Vector2(0.2, -0.22) * s, Vector2(0.12, 0.06) * s), Color("5f9a48"))
		"bunny":
			ci.draw_circle(c + Vector2(0.02, 0.16) * s, 0.24 * s, Color("a8825e"))
			ci.draw_circle(c + Vector2(0, -0.12) * s, 0.16 * s, Color("a8825e"))
			for side: float in [-1.0, 1.0]:
				ci.draw_colored_polygon(_oval(c + Vector2(side * 0.08, -0.36) * s, Vector2(0.05, 0.14) * s), Color("a8825e"))
				ci.draw_circle(c + Vector2(side * 0.06, -0.14) * s, 0.022 * s, ink)
			ci.draw_circle(c + Vector2(0, -0.06) * s, 0.03 * s, Color("e9a8a8"))
			ci.draw_circle(c + Vector2(0.28, 0.24) * s, 0.07 * s, Color("f8f6f0"))
		"walk":
			# The child and a little cat walking together.
			ci.draw_circle(c + Vector2(-0.16, -0.24) * s, 0.12 * s, Color("e9c9a4"))
			ci.draw_rect(Rect2(c + Vector2(-0.26, -0.12) * s, Vector2(0.2, 0.3) * s), Color("5f93b8"))
			ci.draw_line(c + Vector2(-0.2, 0.18) * s, c + Vector2(-0.26, 0.42) * s, ink, maxf(2.0, s * 0.05))
			ci.draw_line(c + Vector2(-0.12, 0.18) * s, c + Vector2(-0.04, 0.42) * s, ink, maxf(2.0, s * 0.05))
			ci.draw_colored_polygon(_oval(c + Vector2(0.24, 0.3) * s, Vector2(0.15, 0.08) * s), Color("e0a35a"))
			ci.draw_circle(c + Vector2(0.38, 0.2) * s, 0.07 * s, Color("e0a35a"))
			ci.draw_arc(c + Vector2(0.08, 0.2) * s, 0.08 * s, PI * 0.5, PI * 1.4, 8, Color("c98a45"), maxf(1.5, s * 0.04))
		"come_home":
			# The cottage with a heart on it: "come home with me".
			ci.draw_rect(Rect2(c + Vector2(-0.3, -0.02) * s, Vector2(0.6, 0.4) * s), Color("f2e6cf"))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.42, 0.0) * s, c + Vector2(0, -0.38) * s, c + Vector2(0.42, 0.0) * s]), Color("b8584a"))
			_heart(ci, c + Vector2(0, 0.16) * s, 0.13 * s, Color("e0607e"))
		"pets":
			ci.draw_circle(c + Vector2(-0.18, 0.14) * s, 0.18 * s, Color("e0a35a"))
			ci.draw_circle(c + Vector2(-0.18, -0.1) * s, 0.13 * s, Color("e0a35a"))
			for side: float in [-1.0, 1.0]:
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.18 + side * 0.12, -0.14) * s, c + Vector2(-0.18 + side * 0.11, -0.3) * s, c + Vector2(-0.18 + side * 0.03, -0.21) * s]), Color("e0a35a"))
			ci.draw_circle(c + Vector2(0.2, 0.16) * s, 0.18 * s, Color("e6cfa6"))
			ci.draw_circle(c + Vector2(0.2, -0.08) * s, 0.15 * s, Color("e6cfa6"))
			ci.draw_circle(c + Vector2(0.2, -0.03) * s, 0.07 * s, Color("5a3f30"))
			for side: float in [-1.0, 1.0]:
				ci.draw_circle(c + Vector2(0.2 + side * 0.13, -0.16) * s, 0.05 * s, Color("5a3f30"))
			_heart(ci, c + Vector2(0, -0.36) * s, 0.08 * s, Color("e0607e"))
		_:
			return false
	return true


static func _heart(ci: CanvasItem, at: Vector2, size: float, fill: Color) -> void:
	ci.draw_circle(at + Vector2(-0.5, -0.3) * size, 0.55 * size, fill)
	ci.draw_circle(at + Vector2(0.5, -0.3) * size, 0.55 * size, fill)
	ci.draw_colored_polygon(PackedVector2Array([at + Vector2(-1.02, -0.1) * size, at + Vector2(1.02, -0.1) * size, at + Vector2(0, 0.95) * size]), fill)


static func _oval(c: Vector2, radii: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16.0
		pts.append(c + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	return pts
