extends RefCounted
## The calendar's own pictures: the calendar itself, the weather, a crescent
## moon for each sleep, and the treats a week can bring (a picnic, a
## snowman, Lantern Night). Drawn in code like the rest of Icon.


## Draws `kind` and returns true, or returns false for kinds it doesn't know.
static func draw(ci: CanvasItem, kind: String, r: Rect2, ink: Color) -> bool:
	var c := r.get_center()
	var s := minf(r.size.x, r.size.y)
	match kind:
		"calendar":
			# A page on two rings, with one golden day.
			_patch(ci, c, s, Rect2(-0.4, -0.34, 0.8, 0.76), Color("fffaf0"), ink, 0.07)
			_patch(ci, c, s, Rect2(-0.4, -0.34, 0.8, 0.22), Color("c8584a"), ink, 0.07)
			for x: float in [-0.2, 0.2]:
				ci.draw_line(c + Vector2(x, -0.44) * s, c + Vector2(x, -0.24) * s, ink, maxf(2.0, s * 0.06), true)
			for row in 2:
				for col in 4:
					var at := c + Vector2(-0.255 + col * 0.17, 0.03 + row * 0.19) * s
					var today := row == 1 and col == 1
					ci.draw_circle(at, s * (0.085 if today else 0.052), Color("f2b93b") if today else Color("cdbb97"))
		"rain":
			_cloud(ci, c + Vector2(0, -0.1) * s, s, Color("8fa9bd"), Color("a9bfd0"))
			for x: float in [-0.2, 0.0, 0.2]:
				var top := c + Vector2(x + 0.03, 0.19) * s
				ci.draw_line(top, top + Vector2(-0.07, 0.19) * s, Color("4f8fc0"), maxf(2.0, s * 0.055), true)
		"snowflake":
			for k in 6:
				var d := Vector2.from_angle(TAU * k / 6.0 - PI / 2.0)
				var w := maxf(1.6, s * 0.055)
				ci.draw_line(c, c + d * 0.42 * s, Color("6fa6cf"), w, true)
				for side: float in [-1.0, 1.0]:
					var fork := c + d * 0.25 * s
					ci.draw_line(fork, fork + d.rotated(side * 0.85) * 0.14 * s, Color("6fa6cf"), w, true)
			ci.draw_circle(c, s * 0.07, Color("d8ecf8"))
		"snowman":
			ci.draw_circle(c + Vector2(0, 0.21) * s, 0.25 * s, Color("b9cbdc"))
			ci.draw_circle(c + Vector2(0, 0.2) * s, 0.23 * s, Color("fbfdff"))
			ci.draw_circle(c + Vector2(0, -0.13) * s, 0.18 * s, Color("b9cbdc"))
			ci.draw_circle(c + Vector2(0, -0.14) * s, 0.165 * s, Color("fbfdff"))
			ci.draw_rect(Rect2(c + Vector2(-0.19, -0.03) * s, Vector2(0.38, 0.08) * s), Color("c8584a"))
			ci.draw_rect(Rect2(c + Vector2(0.06, 0.02) * s, Vector2(0.09, 0.2) * s), Color("c8584a"))
			ci.draw_rect(Rect2(c + Vector2(-0.2, -0.33) * s, Vector2(0.4, 0.05) * s), Color("4a3a34"))
			ci.draw_rect(Rect2(c + Vector2(-0.12, -0.48) * s, Vector2(0.24, 0.17) * s), Color("4a3a34"))
			for x: float in [-0.06, 0.06]:
				ci.draw_circle(c + Vector2(x, -0.18) * s, maxf(1.2, 0.024 * s), Color("4a3a34"))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.01, -0.15) * s, c + Vector2(0.14, -0.11) * s, c + Vector2(-0.01, -0.09) * s]), Color("e8893a"))
			for y: float in [0.14, 0.25]:
				ci.draw_circle(c + Vector2(0, y) * s, maxf(1.2, 0.024 * s), Color("4a3a34"))
		"picnic":
			# A basket under a checked cloth, with an apple peeping out.
			ci.draw_arc(c + Vector2(0, -0.02) * s, 0.3 * s, PI, TAU, 18, Color("8a5a34"), maxf(2.0, s * 0.055), true)
			ci.draw_circle(c + Vector2(0.15, -0.07) * s, 0.12 * s, Color("c9483c"))
			ci.draw_line(c + Vector2(0.15, -0.18) * s, c + Vector2(0.18, -0.25) * s, Color("6a4a2c"), maxf(1.4, s * 0.03), true)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.4, -0.03) * s, c + Vector2(0.4, -0.03) * s, c + Vector2(0.3, 0.38) * s, c + Vector2(-0.3, 0.38) * s]), Color("c98f4c"))
			for y: float in [0.16, 0.27]:
				ci.draw_line(c + Vector2(-0.34, y) * s, c + Vector2(0.34, y) * s, Color("a8713a"), maxf(1.4, s * 0.03), true)
			for k in 5:
				var x := -0.4 + k * 0.16
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(x, -0.05) * s, c + Vector2(x + 0.16, -0.05) * s, c + Vector2(x + 0.08, 0.12) * s]), Color("d9564a") if k % 2 == 0 else Color("fff6e6"))
		"lantern":
			ci.draw_circle(c + Vector2(0, 0.07) * s, 0.42 * s, Color(1.0, 0.83, 0.42, 0.28))
			ci.draw_arc(c + Vector2(0, -0.3) * s, 0.11 * s, PI, TAU, 12, ink, maxf(2.0, s * 0.045), true)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.12, -0.3) * s, c + Vector2(0.12, -0.3) * s, c + Vector2(0.24, -0.15) * s, c + Vector2(-0.24, -0.15) * s]), ink)
			_patch(ci, c, s, Rect2(-0.2, -0.16, 0.4, 0.44), Color("ffdf8a"), ink, 0.05)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -0.09) * s, c + Vector2(0.09, 0.1) * s, c + Vector2(0, 0.2) * s, c + Vector2(-0.09, 0.1) * s]), Color("f08a35"))
			ci.draw_rect(Rect2(c + Vector2(-0.25, 0.27) * s, Vector2(0.5, 0.08) * s), ink)
		"sleep":
			_crescent(ci, c, 0.42 * s, Color(Color("e0a22b"), clampf(ink.a * 1.15, 0.0, 1.0)))
		_:
			return false
	return true


## A crescent moon, as one shape so it sits cleanly on any colour.
static func _crescent(ci: CanvasItem, c: Vector2, r: float, fill: Color) -> void:
	var disc := PackedVector2Array()
	var bite := PackedVector2Array()
	for k in 28:
		var d := Vector2.from_angle(TAU * k / 28.0)
		disc.append(c + d * r)
		bite.append(c + Vector2(0.46, -0.26) * r + d * r * 0.84)
	for part in Geometry2D.clip_polygons(disc, bite):
		ci.draw_colored_polygon(part, fill)


static func _cloud(ci: CanvasItem, c: Vector2, s: float, shade: Color, light: Color) -> void:
	for layer: Array in [[Vector2(0, 0.03), shade], [Vector2.ZERO, light]]:
		var o: Vector2 = c + (layer[0] as Vector2) * s
		for puff: Array in [[Vector2(-0.2, 0.05), 0.15], [Vector2(-0.03, -0.07), 0.2], [Vector2(0.2, 0.04), 0.16]]:
			ci.draw_circle(o + (puff[0] as Vector2) * s, float(puff[1]) * s, layer[1])
		ci.draw_rect(Rect2(o + Vector2(-0.2, 0.04) * s, Vector2(0.4, 0.16) * s), layer[1])


static func _patch(ci: CanvasItem, centre: Vector2, s: float, at: Rect2, fill: Color, edge: Color, radius: float) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(maxi(1, roundi(s * 0.035)))
	box.set_corner_radius_all(roundi(radius * s))
	ci.draw_style_box(box, Rect2(centre + at.position * s, at.size * s))
