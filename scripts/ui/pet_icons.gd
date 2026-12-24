extends RefCounted
## The pictures for "My pets": the eight picture names, the bunny, walking
## together, coming home, plain colour swatches, and on the pets page each
## coat, marking, collar and ribbon as it would look. Drawn in code like the
## rest of Icon, so they stay crisp at any text size.

const Figures := preload("res://scripts/ui/pet_figures.gd")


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
	if kind == "guide_bird":
		Figures.pet(ci, Pets.GUIDE, c, s, Pets.look(Pets.GUIDE))
		return true
	# "coat_cat_grey", "mark_cat_socks_grey", "collar_cloth_red", "bow_none".
	if kind.begins_with("coat_") or kind.begins_with("mark_"):
		var bits := kind.split("_")
		var plain := {"coat": bits[2], "marks": "none"} if bits[0] == "coat" else {"coat": bits[3], "marks": bits[2]}
		Figures.pet(ci, bits[1], c, s, plain)
		return true
	if kind.begins_with("collar_"):
		Figures.collar(ci, c, s, kind.substr(7).replace("none", ""))
		return true
	if kind.begins_with("scarf_"):
		var cloth := kind.substr(6)
		var dye := Palette.color(cloth) if cloth != "none" else Color("d8c9a8")
		for end: Array in [[Vector2(0.1, 0.17), 0.12], [Vector2(-0.04, 0.2), -0.16]]:
			ci.draw_set_transform(c + (end[0] as Vector2) * s, end[1])
			ci.draw_rect(Rect2(Vector2(-0.075, -0.17) * s, Vector2(0.15, 0.38) * s), dye.darkened(0.12))
			ci.draw_rect(Rect2(Vector2(-0.075, 0.11) * s, Vector2(0.15, 0.045) * s), dye.lightened(0.55))
		ci.draw_set_transform(Vector2.ZERO)
		ci.draw_colored_polygon(Figures.oval(c + Vector2(0, -0.13) * s, Vector2(0.33, 0.17) * s), dye)
		ci.draw_colored_polygon(Figures.oval(c + Vector2(0, -0.18) * s, Vector2(0.2, 0.075) * s), Color("fffaf0"))
		if cloth == "none":
			ci.draw_line(c + Vector2(-0.3, 0.32) * s, c + Vector2(0.3, -0.34) * s, Color("a5654f"), maxf(2.0, s * 0.045), true)
		return true
	if kind.begins_with("bow_"):
		Figures.bow(ci, c, s, kind.substr(4).replace("none", ""))
		return true
	# A little wooden name board, with the picture of the name on it.
	if kind.begins_with("board_"):
		for side: float in [-1.0, 1.0]:
			ci.draw_line(c + Vector2(0, -0.44) * s, c + Vector2(side * 0.3, -0.17) * s, Color("a08a68"), maxf(1.5, s * 0.026), true)
		ci.draw_circle(c + Vector2(0, -0.44) * s, 0.034 * s, Color("7b5338"))
		_board(ci, Rect2(c + Vector2(-0.45, -0.2) * s, Vector2(0.9, 0.62) * s), Color("c4935a"), Color("8a5f38"), s)
		_board(ci, Rect2(c + Vector2(-0.38, -0.13) * s, Vector2(0.76, 0.48) * s), Color("fbf3de"), Color("e0cda2"), s)
		Icon.draw(ci, kind.substr(6), Rect2(c + Vector2(-0.215, -0.105) * s, Vector2(0.43, 0.43) * s) if kind != "board_letters" else Rect2(c + Vector2(-0.34, -0.23) * s, Vector2(0.68, 0.68) * s))
		return true
	match kind:
		"paws":
			# Two paw prints, one step after the other.
			for at: Vector2 in [Vector2(-0.18, 0.17), Vector2(0.18, -0.13)]:
				ci.draw_colored_polygon(_oval(c + (at + Vector2(0, 0.08)) * s, Vector2(0.135, 0.105) * s), ink)
				for toe: Vector2 in [Vector2(-0.145, -0.03), Vector2(-0.055, -0.125), Vector2(0.055, -0.125), Vector2(0.145, -0.03)]:
					ci.draw_circle(c + (at + toe) * s, 0.05 * s, ink)
		"looks":
			# A paint palette with a dab of each colour, and its brush.
			ci.draw_colored_polygon(_oval(c + Vector2(-0.04, 0.08) * s, Vector2(0.42, 0.33) * s), Color("8a5f38"))
			ci.draw_colored_polygon(_oval(c + Vector2(-0.04, 0.06) * s, Vector2(0.4, 0.31) * s), Color("dcb27c"))
			ci.draw_colored_polygon(_oval(c + Vector2(0.13, 0.2) * s, Vector2(0.075, 0.055) * s), Color("f7ecd3"))
			for dab: Array in [[-0.27, 0.12, "d9a944"], [-0.2, -0.06, "8d857a"], [-0.02, -0.13, "f7f2e8"], [0.17, -0.06, "c96f5a"], [-0.08, 0.22, "6d8fc0"]]:
				ci.draw_circle(c + Vector2(dab[0], dab[1]) * s, 0.078 * s, Color(str(dab[2])).darkened(0.2))
				ci.draw_circle(c + Vector2(dab[0], dab[1]) * s, 0.066 * s, Color(str(dab[2])))
			ci.draw_line(c + Vector2(0.44, -0.44) * s, c + Vector2(0.17, -0.12) * s, Color("7b5338"), maxf(2.0, 0.055 * s), true)
			ci.draw_line(c + Vector2(0.23, -0.19) * s, c + Vector2(0.15, -0.09) * s, Color("d9dde0"), maxf(2.0, 0.07 * s), true)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0.185, -0.085) * s, c + Vector2(0.115, -0.14) * s, c + Vector2(0.03, 0.03) * s]), Color("c96f5a"))
		"rub_out":
			# An eraser with a few crumbs.
			var slant := Vector2(0.8, -0.6)
			var over := Vector2(0.6, 0.8)
			var mid := c + Vector2(0.02, -0.04) * s
			for part: Array in [[-0.36, 0.36, "7a4a4a"], [-0.33, 0.02, "ee9aa4"], [0.02, 0.33, "7fa3cf"]]:
				var fat := 0.19 if part[2] == "7a4a4a" else 0.16
				ci.draw_colored_polygon(PackedVector2Array([mid + (slant * float(part[0]) - over * fat) * s, mid + (slant * float(part[1]) - over * fat) * s, mid + (slant * float(part[1]) + over * fat) * s, mid + (slant * float(part[0]) + over * fat) * s]), Color(str(part[2])))
			for crumb: Vector2 in [Vector2(0.0, 0.38), Vector2(0.14, 0.4), Vector2(0.28, 0.36)]:
				ci.draw_circle(c + crumb * s, 0.026 * s, Color("d98a94"))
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
			# A jar with a drip running down from the lid.
			_board(ci, Rect2(c + Vector2(-0.28, -0.24) * s, Vector2(0.56, 0.64) * s), Color("eba93b"), Color("b8751f"), s)
			ci.draw_circle(c + Vector2(-0.17, -0.06) * s, 0.05 * s, Color("f8d98a"))
			ci.draw_line(c + Vector2(0.15, -0.24) * s, c + Vector2(0.15, -0.09) * s, Color("c98a2a"), maxf(2.0, 0.085 * s), true)
			ci.draw_circle(c + Vector2(0.15, -0.08) * s, 0.05 * s, Color("c98a2a"))
			_board(ci, Rect2(c + Vector2(-0.33, -0.38) * s, Vector2(0.66, 0.16) * s), Color("a56a3f"), Color("71452a"), s)
			ci.draw_colored_polygon(_oval(c + Vector2(0, 0.16) * s, Vector2(0.19, 0.13) * s), Color("fff6dd"))
			_heart(ci, c + Vector2(0, 0.165) * s, 0.075 * s, Color("d98a2a"))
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
			# One white bell nodding on its stalk, with two green leaves.
			for leaf: Array in [[-0.05, -0.34], [0.2, 0.3]]:
				var blade := PackedVector2Array()
				for p in _oval(Vector2.ZERO, Vector2(0.055, 0.21) * s):
					blade.append(c + Vector2(leaf[0], 0.26) * s + p.rotated(float(leaf[1])))
				ci.draw_colored_polygon(blade, Color("6a9a4c"))
			ci.draw_line(c + Vector2(0.09, 0.45) * s, c + Vector2(0.1, -0.2) * s, Color("5f8a3f"), maxf(2.0, s * 0.05), true)
			ci.draw_arc(c + Vector2(-0.035, -0.2) * s, 0.135 * s, PI, TAU, 14, Color("5f8a3f"), maxf(2.0, s * 0.05), true)
			for petal: Array in [[-0.1, 0.42, "ffffff"], [0.1, -0.42, "ffffff"], [0.0, 0.0, "f3f7f0"]]:
				var bell := PackedVector2Array()
				for p in _oval(Vector2.ZERO, Vector2(0.075, 0.16) * s):
					bell.append(c + Vector2(-0.17 + float(petal[0]), 0.0) * s + p.rotated(float(petal[1])))
				ci.draw_colored_polygon(bell, Color(str(petal[2])))
				bell.append(bell[0])
				ci.draw_polyline(bell, Color("a9b8a4"), maxf(1.2, s * 0.018), true)
			ci.draw_circle(c + Vector2(-0.17, -0.15) * s, 0.068 * s, Color("7fb862"))
		"name_bramble":
			# A ripe blackberry under its leaf.
			ci.draw_line(c + Vector2(0.0, -0.2) * s, c + Vector2(0.1, -0.44) * s, Color("6a4a2e"), maxf(2.0, s * 0.05), true)
			for row: Array in [[-0.09, 3], [0.03, 4], [0.15, 3], [0.265, 2], [0.355, 1]]:
				for k in int(row[1]):
					var berry := c + Vector2((k - (int(row[1]) - 1) / 2.0) * 0.145, row[0]) * s
					ci.draw_circle(berry, 0.088 * s, Color("3a2140"))
					ci.draw_circle(berry, 0.074 * s, Color("5a3464"))
					ci.draw_circle(berry + Vector2(-0.022, -0.026) * s, 0.02 * s, Color("a98ab0"))
			for side: float in [-1.0, 1.0]:
				var leaf := PackedVector2Array()
				for p in _oval(Vector2.ZERO, Vector2(0.17, 0.08) * s):
					leaf.append(c + Vector2(side * 0.14, -0.2) * s + p.rotated(side * 0.3))
				ci.draw_colored_polygon(leaf, Color("5f9a48") if side < 0.0 else Color("73ad58"))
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


## A plain rounded shape with a darker edge.
static func _board(ci: CanvasItem, r: Rect2, fill: Color, edge: Color, s: float) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(maxi(1, roundi(s * 0.028)))
	box.set_corner_radius_all(maxi(2, roundi(s * 0.08)))
	ci.draw_style_box(box, r)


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
