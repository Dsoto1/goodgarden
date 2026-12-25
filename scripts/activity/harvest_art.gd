extends RefCounted
## What is counted, bundled, cut and planted on the number boards, put together
## from the painted sheets. The pieces of a picture are laid out by hand here;
## no new image is loaded.

const Paint := preload("res://scripts/activity/activity_art.gd")
const LiteracyArt := preload("res://scripts/activity/literacy_art.gd")


## A painted thing, turned. Unlike a transform this leaves the caller's alone.
static func turned(ci: CanvasItem, kind: String, at: Vector2, size: Vector2, angle: float, tint := Color.WHITE) -> void:
	var tex := Paint.picture(kind)
	var sheet := tex.atlas.get_size()
	var from := tex.region.position / sheet
	var to := tex.region.end / sheet
	var pts := PackedVector2Array()
	for corner: Vector2 in [Vector2(-.5, -.5), Vector2(.5, -.5), Vector2(.5, .5), Vector2(-.5, .5)]:
		pts.append(at + (corner * size).rotated(angle))
	ci.draw_polygon(pts, [tint], [from, Vector2(to.x, from.y), to, Vector2(from.x, to.y)], tex.atlas)


## One ear of wheat on its stalk: kernels side by side up to the tip.
static func stalk(ci: CanvasItem, size: Vector2, outline: bool) -> void:
	var mid := size.x / 2.0
	var ear := size.y * .56
	var ink := Color(.25, .18, .12, .4)
	var straw := ink if outline else Color("c79a45")
	ci.draw_line(Vector2(mid, ear * .8), Vector2(mid, size.y - 2), straw, 5.0, true)
	if not outline:
		ci.draw_line(Vector2(mid - 1, ear * .8), Vector2(mid - 1, size.y - 2), Color("efd07c"), 2.0, true)
		for k in 5: # the beard
			var x := (k - 2.0) * size.x * .13
			ci.draw_line(Vector2(mid + x * .4, size.y * .12), Vector2(mid + x, 0), Color("d9b25c"), 1.3, true)
	var tint := ink if outline else Color.WHITE
	var grain := Vector2(size.x * .74, size.y * .26)
	for row in 4:
		var y := ear * (.92 - row * .23)
		for side: float in [-1.0, 1.0]:
			turned(ci, "grain", Vector2(mid + side * size.x * .19, y), grain, side * .52 - .33, tint)
	turned(ci, "grain", Vector2(mid, size.y * .1), grain, -.33, tint)


## Ten eggs in their tray, two rows of five.
static func egg_tray(ci: CanvasItem, size: Vector2, outline: bool) -> void:
	var r := Rect2(Vector2(2, size.y * .14), Vector2(size.x - 4, size.y * .74))
	if outline:
		BoardArt._fill(ci, BoardArt._round_rect(r, 9), Color(.25, .18, .12, .18))
		return
	BoardArt._fill(ci, BoardArt._round_rect(r, 9), Color("b98a55"))
	BoardArt._fill(ci, BoardArt._round_rect(r.grow(-5), 6), Color("dcb884"), 1.5)
	var egg: Texture2D = LiteracyArt.illustration("egg")
	var cell := Vector2((r.size.x - 12) / 5.0, (r.size.y - 12) / 2.0)
	for i in 10:
		var at := r.position + Vector2(6, 6) + Vector2((i % 5 + .5) * cell.x, (i / 5 + .5) * cell.y)
		Paint.paint(ci, egg, Rect2(at - cell * .52, cell * 1.04))


# --- Round loaves and cheeses, seen from above and cut into equal parts ----------------

## The corners of a slice whose point lies at the origin.
static func slice(radius: float, from: float, span: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	if span < TAU - .01:
		pts.append(Vector2.ZERO)
	var steps := maxi(5, ceili(span / .13))
	for i in steps + (1 if span < TAU - .01 else 0):
		pts.append(Vector2.from_angle(from + span * i / steps) * radius)
	return pts


static func bounds(pts: PackedVector2Array) -> Rect2:
	var r := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		r = r.expand(p)
	return r


## `data` holds the slice: radius, from, span, and which part of the whole it was.
static func wedge(ci: CanvasItem, what: String, data: Dictionary, outline := false) -> void:
	var radius: float = data.radius
	var pts := slice(radius, data.from, data.span)
	var tip := -bounds(pts).position
	draw_slice(ci, what, tip, radius, data.from, data.span, data.get("cut", data.from), outline)


## A slice lying at `tip`. `cut` is the angle it had in the whole, so that the
## crust goes on from one part to the next.
static func draw_slice(ci: CanvasItem, what: String, tip: Vector2, radius: float, from: float, span: float, cut: float, outline := false) -> void:
	var pts := slice(radius, from, span)
	var there := PackedVector2Array()
	var shade := PackedVector2Array()
	for p in pts:
		there.append(tip + p)
		shade.append(tip + p + Vector2(3, 6))
	if outline:
		ci.draw_colored_polygon(there, Color(.25, .18, .12, .12))
		ci.draw_polyline(there + PackedVector2Array([there[0]]), Color(.25, .18, .12, .4), 2.0, true)
		return
	ci.draw_colored_polygon(shade, Color(0, 0, 0, .2))
	if what == "cheese":
		_cheese(ci, tip, there, radius, from, span, cut)
	else:
		# The painted loaf, spread over the round.
		var tex := Paint.picture("loaf_round")
		var sheet := tex.atlas.get_size()
		var uv := PackedVector2Array()
		for p in pts:
			var q := p.rotated(cut - from) / radius
			uv.append((tex.region.position + tex.region.size * (Vector2(.5, .485) + q * Vector2(.435, .36))) / sheet)
		ci.draw_polygon(there, [Color.WHITE], uv, tex.atlas)
		ci.draw_arc(tip, radius - 1.0, from, from + span, 28, Color("7a4521"), 3.0, true)
	if span < TAU - .01: # the crumb along both cuts
		var crumb := Color("fff0c9") if what != "cheese" else Color("fff3b8")
		for a: float in [from, from + span]:
			ci.draw_line(tip, tip + Vector2.from_angle(a) * (radius - 2.0), Color("8a5a30"), 4.5, true)
			var inward := Vector2.from_angle(a).orthogonal() * (-2.6 if a == from else 2.6)
			ci.draw_line(tip + inward, tip + inward + Vector2.from_angle(a) * (radius - 6.0), crumb, 3.4, true)


static func _cheese(ci: CanvasItem, tip: Vector2, there: PackedVector2Array, radius: float, from: float, span: float, cut: float) -> void:
	ci.draw_colored_polygon(there, Color("f4cf5f"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 26: # the holes, wherever the slice was cut
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * radius * .84
		var big := rng.randf_range(.035, .085) * radius
		var off := fposmod(a - cut, TAU)
		if r < radius * .16 or off * r < big + 5.0 or (span - off) * r < big + 5.0:
			continue
		var at := tip + Vector2.from_angle(from + off) * r
		ci.draw_circle(at, big, Color("d9a637"), true, -1, true)
		ci.draw_circle(at + Vector2(1.5, 2), big * .74, Color("eec04e"), true, -1, true)
	ci.draw_arc(tip, radius - 4.0, from, from + span, 28, Color("e0a02f"), 8.0, true)
	ci.draw_arc(tip, radius - .5, from, from + span, 28, Color("a86a1e"), 2.5, true)
	ci.draw_arc(tip, radius - 9.0, from, from + span, 28, Color("fff0a8aa"), 2.0, true)
