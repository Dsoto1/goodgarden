class_name BoardArt
extends RefCounted
## Shared drawings for the things on a work board that aren't pieces: a row of
## soil, a cloth sack, a woven basket, a bowl, a baking stone. Painted in the
## same style as the pieces (soft light from the top-left, darker rims).


const Paint := preload("res://scripts/activity/activity_art.gd")


static func _round_rect(r: Rect2, radius: float) -> PackedVector2Array:
	# The highlight on a narrow row of soil can be shorter than two arcs.
	# If neighbouring corners cross, Godot cannot fill the polygon.
	radius = minf(radius, minf(r.size.x, r.size.y) * 0.5)
	var pts := PackedVector2Array()
	var corners := [r.position + Vector2(radius, radius), Vector2(r.end.x - radius, r.position.y + radius), r.end - Vector2(radius, radius), Vector2(r.position.x + radius, r.end.y - radius)]
	for k in 4:
		for i in 7:
			var a := PI + k * PI / 2.0 + (PI / 2.0) * i / 6.0
			pts.append(corners[k] + Vector2(cos(a), sin(a)) * radius)
	return pts


static func _fill(ci: CanvasItem, pts: PackedVector2Array, color: Color, rim := 2.5) -> void:
	ci.draw_colored_polygon(pts, color)
	ci.draw_polyline(pts + PackedVector2Array([pts[0]]), color.darkened(0.35), rim, true)


## A raised row of dark, crumbly soil.
static func soil_row(ci: CanvasItem, r: Rect2) -> void:
	ci.draw_colored_polygon(_round_rect(r.grow(6), 18), Color(0, 0, 0, 0.16))
	_fill(ci, _round_rect(r, 18), Color("6b4630"))
	ci.draw_colored_polygon(_round_rect(Rect2(r.position + Vector2(8, 6), Vector2(r.size.x - 16, r.size.y * 0.35)), 12), Color("7d553b"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for i in int(r.size.x / 9.0):
		var p := r.position + Vector2(rng.randf() * r.size.x, rng.randf() * r.size.y)
		ci.draw_circle(p, rng.randf_range(2.0, 4.5), Color("5a3a27") if i % 3 else Color("8a6446"))


static func vessel(ci: CanvasItem, kind: String, r: Rect2) -> void:
	var texture := Paint.picture(kind)
	var rect := Paint.fit(texture.get_size(), r)
	var shadow := Rect2(rect.position + Vector2(2, 4), rect.size)
	ci.draw_texture_rect(texture, shadow, false, Color("35190b40"))
	ci.draw_texture_rect(texture, rect, false)


static func sack(ci: CanvasItem, r: Rect2) -> void:
	vessel(ci, "sack", r)


static func basket(ci: CanvasItem, r: Rect2) -> void:
	vessel(ci, "basket", r)


## A wide bowl or tray seen from above, filled with `inside`.
static func bowl(ci: CanvasItem, c: Vector2, radius: float, inside: Color) -> void:
	ci.draw_circle(c + Vector2(5, 9), radius + 6, Color(0, 0, 0, 0.16))
	ci.draw_circle(c, radius + 4, Color("8a6a4a"))
	ci.draw_circle(c, radius, Color("c49a6c"))
	ci.draw_circle(c, radius - 12, inside.darkened(0.1))
	ci.draw_circle(c + Vector2(-3, -3), radius - 14, inside)
	ci.draw_arc(c, radius - 2, PI * 1.05, PI * 1.6, 12, Color(1, 1, 1, 0.35), 3.0)


## The same coins in a child's purse, on a dish and in the cash box.
static func coin_size(value: int) -> Vector2:
	return Vector2.ONE * (60 if value >= 5 else 54)


static func coin_stamp(ci: CanvasItem, c: Vector2, diameter: float, value: String) -> void:
	# Keep the numerals legible when a large prompt scales down the board.
	var font_size := roundi(diameter * (0.65 if value.length() > 1 else 0.82))
	var baseline := c + Vector2(-diameter / 2.0, font_size * 0.31)
	ci.draw_string(UiStyle.font(), baseline, value, HORIZONTAL_ALIGNMENT_CENTER, diameter, font_size, Color("24170c"))


static func _ellipse(c: Vector2, r: Vector2, n := 24) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	return pts


static func _shadow(pts: PackedVector2Array, offset: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(p + Vector2(offset * 0.6, offset))
	return out


## A linen cloth where loose pieces wait, with a stitched border.
static func cloth(ci: CanvasItem, r: Rect2) -> void:
	var pts := _round_rect(r, 16)
	ci.draw_colored_polygon(_shadow(pts, 5), Color(0, 0, 0, 0.12))
	_fill(ci, pts, Color("e9dcc0"), 2.0)
	var inner := _round_rect(r.grow(-10), 10)
	for i in inner.size():
		if i % 2 == 0:
			ci.draw_line(inner[i], inner[(i + 1) % inner.size()], Color("c8b48e"), 2.0)
	var y := r.position.y + 22
	while y < r.end.y - 16:
		ci.draw_line(Vector2(r.position.x + 18, y), Vector2(r.end.x - 18, y), Color(0.6, 0.5, 0.35, 0.08), 1.0)
		y += 8


## A wooden material box, open, with a lip and grain.
static func wood_box(ci: CanvasItem, r: Rect2) -> void:
	var lip := _round_rect(r.grow(8), 12)
	ci.draw_colored_polygon(_shadow(lip, 8), Color("3e211947"))
	_fill(ci, _shadow(lip, 4), Color("794527"))
	_fill(ci, lip, Color("c88647"))
	_fill(ci, _round_rect(r, 6), Color("b58356"), 2.0)
	ci.draw_colored_polygon(_round_rect(Rect2(r.position + Vector2(3, 8), r.size - Vector2(5, 10)), 5), Color("e8c392"))
	ci.draw_line(r.position + Vector2(3, -5), Vector2(r.end.x - 4, r.position.y - 5), Color("ffdfa3"), 2.5, true)
	for corner: Vector2 in [r.position, r.end, Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y)]:
		var at := corner + (corner - r.get_center()).sign() * 2
		ci.draw_circle(at, 3.2, Color("6d4126"))
		ci.draw_circle(at - Vector2.ONE, 1.9, Color("f5c476"))
	var y := r.position.y + 22
	var k := 0
	while y < r.end.y - 6:
		var pts := PackedVector2Array()
		for x in range(int(r.position.x) + 6, int(r.end.x) - 4, 30):
			pts.append(Vector2(x, y + sin(x * 0.02 + k) * 2.0))
		ci.draw_polyline(pts, Color("ba85577a"), 1.5, true)
		y += 24
		k += 1


## A wooden feeding trough on two legs.
static func trough(ci: CanvasItem, c: Vector2) -> void:
	ci.draw_colored_polygon(_ellipse(c + Vector2(6, 64), Vector2(70, 10)), Color(0, 0, 0, 0.16))
	for x: float in [-50.0, 50.0]:
		_fill(ci, _round_rect(Rect2(c + Vector2(x - 7, 30), Vector2(14, 34)), 3), Color("6b4630"), 1.5)
	var outer := PackedVector2Array([c + Vector2(-74, -36), c + Vector2(74, -36), c + Vector2(58, 40), c + Vector2(-58, 40)])
	_fill(ci, outer, Color("9a6a46"))
	for k in 3:
		var y := c.y - 14 + k * 20
		ci.draw_line(Vector2(c.x - 66 + k * 4, y), Vector2(c.x + 66 - k * 4, y), Color("7b5338"), 2.0)
	var inner := PackedVector2Array([c + Vector2(-62, -28), c + Vector2(62, -28), c + Vector2(52, 28), c + Vector2(-52, 28)])
	ci.draw_colored_polygon(inner, Color("5e3b26"))
	ci.draw_line(c + Vector2(-74, -36), c + Vector2(74, -36), Color("b8875e"), 4.0)


static func hearth(ci: CanvasItem, r: Rect2) -> void:
	Paint.paint(ci, Paint.Book.art("hearth"), r)


## A round clay pot with a lip.
static func pot(ci: CanvasItem, r: Rect2) -> void:
	vessel(ci, "clay", r)


## A landscape in a little cream mount. No animals in the background:
## every creature the child can see belongs to the sorting activity.
static func habitat(ci: CanvasItem, r: Rect2, look: String) -> void:
	var mount := _round_rect(r, 10)
	ci.draw_colored_polygon(_shadow(mount, 5), Color(0, 0, 0, 0.14))
	_fill(ci, mount, Color("fff5d8"))
	Paint.cover(ci, Paint.picture(look), r.grow(-6))
