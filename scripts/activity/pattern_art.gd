extends RefCounted
## The string follows the actual centres, including the longer fifteen-place
## variations. A finished row can stay in the scene after its tray goes away.
const Art := preload("res://scripts/activity/builder_art.gd")
const LiteracyArt := preload("res://scripts/activity/literacy_art.gd")
const INK := Color("5b3020")
const GOLD := Color("efbb60")
const PAPER := Color("fff2ce")
const TEAL := Color("144f50")


static func height(style: String, x: float) -> float:
	match style:
		"bunting", "sea_signal_flags", "harvest_garland":
			return 108. + 79. * sin(PI * x / 1000.)
		"path":
			return 266. + 12. * sin(TAU * x / 1000.)
		"plank":
			return 306.
		"book_border":
			return 247.
	return 349.


static func board(ci: CanvasItem, style: String, places: Array[DropSlot], side: float, done: bool) -> void:
	match style:
		"bunting", "sea_signal_flags", "harvest_garland":
			_cord(ci, style, side)
		"book_border":
			_page(ci)
		"plank":
			_table(ci)
	for slot in places:
		var c := slot.center()
		var radius := side * .44
		if slot.is_full():
			if style in ["border", "harvest_garland"]:
				Art.icon(ci, "leaf_sage", c.x - side * .30, c.y + side * .25, side * .55, side * .58)
			elif style == "path":
				var w := side * (1. if slot.accepts == "stone_big" else .61)
				var ripple := BoardArt._ellipse(c + Vector2(0, w * .19), Vector2(w * .53, w * .14))
				ci.draw_colored_polygon(ripple, Color("15616688"))
				ci.draw_polyline(ripple.slice(0, 13), PAPER, 2., true)
		elif style in ["bunting", "sea_signal_flags"]:
			var outline := PackedVector2Array([c + Vector2(-radius, -radius), c + Vector2(radius, -radius), c + Vector2(0, radius)])
			ci.draw_colored_polygon(outline, Color("fff7dfeb"))
			ci.draw_polyline(outline + PackedVector2Array([outline[0]]), INK, 2.7, true)
			for j in 3:
				ci.draw_dashed_line(c.lerp(outline[j], .75), c.lerp(outline[(j + 1) % 3], .75), Color("b28957"), 2., 5.)
		else:
			ci.draw_circle(c, radius + 1, Color("ffefbea8"), true, -1., true)
			ci.draw_circle(c, radius, Color("643921"), false, 3., true)
			ci.draw_circle(c, radius - 3., PAPER, false, 2., true)
	if not done:
		_tray(ci)


static func _cord(ci: CanvasItem, style: String, side: float) -> void:
	var line := PackedVector2Array()
	var h := 0. if style == "harvest_garland" else side * .45
	for x in range(0, 1001, 20):
		line.append(Vector2(x, height(style, x) - h))
	ci.draw_polyline(line, INK, 8., true)
	ci.draw_polyline(line, GOLD if h else Color("547236"), 4., true)
	for end in [line[0], line[-1]]:
		Art.stud(ci, Vector2(clampf(end.x, 10., 990.), end.y), 10.)


static func _tray(ci: CanvasItem) -> void:
	var r := Rect2(23, 405, 954, 120)
	LiteracyArt.panel(ci, r.grow(6), 25., Color("b7713f"), INK, 4.)
	LiteracyArt.panel(ci, r, 20., TEAL, GOLD, 3.)
	for edge in [r.position.y + 10, r.end.y - 10]:
		ci.draw_dashed_line(Vector2(49, edge), Vector2(951, edge), Color("afcead"), 1.7, 7.)
	for x in [36, 964]:
		Art.stud(ci, Vector2(x, r.get_center().y), 6.)


static func _page(ci: CanvasItem) -> void:
	var r := Rect2(19, 37, 962, 335)
	LiteracyArt.panel(ci, r.grow(10.), 16., TEAL, INK, 4.)
	LiteracyArt.panel(ci, r, 9., PAPER, GOLD, 4.)
	ci.draw_rect(r.grow(-12.), Color("b58c49"), false, 2.)
	ci.draw_rect(r.grow(-17.), Color("caad6c"), false, 1.)
	for y in [196, 299]:
		ci.draw_line(Vector2(49, y), Vector2(951, y), GOLD, 2., true)
	for x in [79., 921.]:
		Art.icon(ci, "pressed_leaf", x, 90, 56, 61)
		Art.stud(ci, Vector2(x, 324), 8)
	Art.icon(ci, "pressed_daisy", 500, 123, 107, 110)
	for i in 5:
		for x in [287., 713.]:
			var w := 133. if i == 4 else 204.
			var a := Vector2(x - 102, 94 + 16 * i)
			ci.draw_line(a, a + Vector2(w, 0), Color("96673f99"), 4., true)


static func _table(ci: CanvasItem) -> void:
	LiteracyArt.panel(ci, Rect2(22, 165, 956, 180), 22., Color("f2c586"), INK, 5.)
	for x in [80., 846.]:
		LiteracyArt.panel(ci, Rect2(x, 334, 74, 226), 5., Color("9e5328"), INK, 4.)
	LiteracyArt.panel(ci, Rect2(13, 253, 974, 106), 12., Color("ffe7af"), INK, 4.)
	for y in [262, 350]:
		ci.draw_line(Vector2(22, y), Vector2(978, y), Color("be7035"), 4., true)
	for x in [229., 771.]:
		for layer in [[79, INK], [76, PAPER], [63, TEAL], [59, PAPER]]:
			ci.draw_colored_polygon(BoardArt._ellipse(Vector2(x, 209), Vector2(layer[0], layer[0] * .4)), layer[1])
