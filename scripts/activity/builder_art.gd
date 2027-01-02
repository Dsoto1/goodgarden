extends RefCounted
## The fixed part of a construction board. All positions are in the same
## 1000 × 560 coordinates as the lesson outlines. Only a visitor moves.
const Paint := preload("res://scripts/activity/activity_art.gd")
const PROJECTS := [
	"road_footbridge", "workshop_birdhouse", "abbey_bee_house", "patch_roof",
	"city_lantern_panes", "winter_window", "workshop_window", "abbey_floor", "arrange_tables",
]
const INK := Color("58301e")
const HONEY := Color("f6c779")
const CREAM := Color("fff2c8")
const TEAL := Color("17514d")


static func icon(ci: CanvasItem, art: String, x: float, y: float, w: float, h: float) -> void:
	Paint.paint(ci, Paint.picture(art), Rect2(x - w * .5, y - h * .5, w, h))


static func panel(ci: CanvasItem, r: Rect2, color: Color, radius := 10., width := 3.) -> void:
	BoardArt._fill(ci, BoardArt._round_rect(r, radius), color, width)


static func stud(ci: CanvasItem, at: Vector2, radius := 6.) -> void:
	ci.draw_circle(at, radius, INK, true, -1., true)
	ci.draw_circle(at, radius * .76, Color("d99437"), true, -1., true)
	ci.draw_circle(at - Vector2(.16, .2) * radius, radius * .42, CREAM, true, -1., true)


static func _diamond(ci: CanvasItem, p: Vector2, radius: float, c: Color) -> void:
	ci.draw_colored_polygon(PackedVector2Array([p - Vector2(0, radius), p + Vector2(radius, 0), p + Vector2(0, radius), p - Vector2(radius, 0)]), c)


## Keep the outlines and the movable silhouettes identical even when turned.
static func inset(ci: CanvasItem, project: String, kind: String, pts: PackedVector2Array, sz: Vector2, outline: bool) -> void:
	var line := pts + PackedVector2Array([pts[0]])
	if outline:
		ci.draw_colored_polygon(pts, Color("fff0cb"))
		ci.draw_polyline(line, INK, 3., true)
		for i in pts.size():
			ci.draw_dashed_line(pts[i], line[i + 1], Color("bd8546"), 2., 6.)
		return
	var triangle := kind == "shape_triangle"
	var square := kind == "shape_square"
	var glass := project in ["city_lantern_panes", "workshop_window", "winter_window"]
	var color := Color("d8873b") if square else Color("edb864")
	if glass or project == "abbey_floor":
		color = Color("46abb5") if square else Color("ec9955")
		if project == "city_lantern_panes":
			color = Color("ffd15f") if square else Color("ec8a3c")
		elif project == "winter_window":
			color = Color("83cde4") if square else Color("7797d3")
	elif triangle or project == "patch_roof":
		color = Color("bf4a37") if not square else Color("e57048")
	elif project == "arrange_tables" and sz.y < 45:
		color = Color("498b81")
	var mid := Vector2.ZERO
	for q in pts:
		mid += q
	mid /= pts.size()
	ci.draw_colored_polygon(pts, color)
	ci.draw_polyline(line, INK, 3., true)
	var inner := PackedVector2Array()
	for q in line:
		inner.append(q.lerp(mid, .13))
	ci.draw_polyline(inner, color.lightened(.58), 2., true)
	if triangle or kind == "shape_semicircle":
		stud(ci, mid)
		return
	if glass or project == "abbey_floor":
		var side := minf(sz.x, sz.y)
		_diamond(ci, mid, side * .39, color.darkened(.27))
		_diamond(ci, mid, side * .32, color.lightened(.22))
		if glass:
			for x in [10., 20.]:
				ci.draw_line(Vector2(x, 29), Vector2(x + 16, 11), Color(1, 1, .96, .72), 4., true)
		stud(ci, mid, 6.)
		return
	# Grain, two brass pegs, and a bevel. A board turned end for end
	# still fits, so the grain runs along its length.
	for i in 3:
		var y := sz.y * (.3 + i * .2)
		var end := sz.x - 10
		ci.draw_polyline(PackedVector2Array([Vector2(10, y), Vector2(end * .45, y - 2), Vector2(end * .72, y + 1), Vector2(end, y)]), color.darkened(.16), 1.8, true)
	for x in [sz.x * .18, sz.x * .82]:
		stud(ci, Vector2(x, mid.y), minf(5., sz.y * .1))
	if square and project in ["workshop_birdhouse", "abbey_bee_house"]:
		entrance(ci, mid, project)


static func entrance(ci: CanvasItem, mid: Vector2, project: String) -> void:
	if project == "workshop_birdhouse":
		ci.draw_circle(mid, 38., HONEY, true, -1., true)
		ci.draw_circle(mid, 32., INK, true, -1., true)
		ci.draw_circle(mid + Vector2(0, 48), 9., INK, true, -1., true)
		ci.draw_circle(mid + Vector2(0, 45), 7., HONEY, true, -1., true)
	elif project == "abbey_bee_house":
		for j in range(-1, 2):
			for i in range(-1, 2):
				var at := mid + Vector2(27 * i + (0 if j == 0 else 9), 27 * j)
				ci.draw_circle(at, 12., HONEY, true, -1., true)
				ci.draw_circle(at, 8., INK, true, -1., true)


static func scene(ci: CanvasItem, project: String, completed: bool) -> void:
	match project:
		"road_footbridge":
			_bridge(ci)
			if completed:
				return
		"abbey_bee_house", "workshop_birdhouse":
			_house(ci, project == "abbey_bee_house")
		"patch_roof":
			_coop(ci)
		"workshop_window", "winter_window":
			_window(ci, project == "winter_window")
		"city_lantern_panes":
			_lantern(ci)
		"abbey_floor", "arrange_tables":
			_hall(ci, project == "arrange_tables")
	# A stitched lining keeps even the palest glass and the last spare
	# piece easy to find. The longest table must fit when upright.
	var deep := project == "arrange_tables"
	var top := 343. if deep else 353.
	ci.draw_rect(Rect2(0, top + 12, 1000, 560 - top - 12), Color("8f522e"))
	panel(ci, Rect2(5, top, 990, 557 - top), Color("b8753b"), 18, 4)
	panel(ci, Rect2(15, top + 7, 970, 543 - top), TEAL, 14)
	for y in [top + 14, 543]:
		ci.draw_dashed_line(Vector2(40, y), Vector2(960, y), HONEY, 2., 10.)
		for x in [30, 970]:
			stud(ci, Vector2(x, y))


static func _bridge(ci: CanvasItem) -> void:
	panel(ci, Rect2(300, 51, 400, 244), INK, 12)
	for x in [304, 608]:
		for i in 3:
			var y := 60 + i * 70
			panel(ci, Rect2(x, y, 88, 68), Color("b36430") if i != 1 else Color("c47d41"), 5)
			for j in 3:
				ci.draw_line(Vector2(x + 8, y + 15 + j * 16), Vector2(x + 80, y + 11 + j * 16), Color("975028"), 2., true)
			stud(ci, Vector2(x + 44, y + 33))
	for y in [44, 285]:
		panel(ci, Rect2(304, y - 8, 392, 16), Color("a9562d"), 5)
		ci.draw_line(Vector2(311, y - 5), Vector2(690, y - 5), HONEY, 3., true)
		for x in [307, 693]:
			panel(ci, Rect2(x - 16, y - 14, 32, 38), Color("844023"), 6)
			var cap := Vector2(x, y - 14)
			for r in [21., 16., 10., 5.]:
				ci.draw_circle(cap, r, INK if r > 20 else HONEY, true, -1., true)
				ci.draw_circle(cap, r * .81, Color("a85528"), true, -1., true)
	icon(ci, "fern_rock", 224, 327, 129, 90)
	icon(ci, "bluebells", 846, 326, 131, 85)
	icon(ci, "copper_leaf", 499, 324, 49, 45)


static func _house(ci: CanvasItem, bees: bool) -> void:
	panel(ci, Rect2(476, 210, 48, 151), INK)
	panel(ci, Rect2(408, 140, 184, 188), Color("99653b"))
	panel(ci, Rect2(400, 308, 200, 38), INK)
	var roof := PackedVector2Array([Vector2(391, 160), Vector2(500, 48), Vector2(609, 160)])
	BoardArt._fill(ci, roof, Color("ad5334"))
	ci.draw_polyline(roof, INK, 12., true)
	ci.draw_polyline(roof, Color("ee9058"), 5., true)
	icon(ci, "lupins" if bees else "geranium", 235, 243, 230, 214)
	icon(ci, "bluebells", 764, 253, 220, 176)
	icon(ci, "golden_bee" if bees else "nest_bluebird", 316, 132, 94, 100)


static func _coop(ci: CanvasItem) -> void:
	panel(ci, Rect2(335, 169, 330, 187), Color("bf8049"))
	for i in 8:
		panel(ci, Rect2(342 + i * 40, 244, 38, 112), Color("df9c54"), 3.)
	panel(ci, Rect2(446, 244, 108, 124), INK, 30)
	icon(ci, "happy_hen", 500, 311, 87, 86)
	panel(ci, Rect2(341, 53, 318, 229), Color("823828"))
	for x in [318., 648.]:
		for i in 3:
			panel(ci, Rect2(x, 57 + i * 71, 34, 71), Color("ba4d35"), 6.)
	icon(ci, "bluebells", 245, 283, 182, 143)
	icon(ci, "lupins", 753, 236, 177, 230)


static func _window(ci: CanvasItem, snow: bool) -> void:
	panel(ci, Rect2(347, 15, 306, 320), INK)
	panel(ci, Rect2(355, 23, 290, 304), Color("407573") if snow else Color("ab5733"))
	panel(ci, Rect2(384, 48, 232, 236), INK)
	for x in [193, 668]:
		panel(ci, Rect2(x, 37, 139, 269), Color("2e6767"))
		for i in 8:
			panel(ci, Rect2(x + 10, 47 + i * 30, 119, 26), Color("649893"), 4)
		if snow:
			panel(ci, Rect2(x - 2, 32, 143, 19), Color("fffdf3"))
	panel(ci, Rect2(128, 294, 744, 38), Color("fffdf5") if snow else Color("b27141"))
	icon(ci, "geranium", 230, 235, 154, 136)
	icon(ci, "ginger_nap", 741, 246, 184, 107)


static func _lantern(ci: CanvasItem) -> void:
	ci.draw_rect(Rect2(0, 0, 1000, 380), Color("233046"))
	for i in 22:
		var x := (i * 337 + 67) % 980
		if absf(x - 500.) > 160:
			_diamond(ci, Vector2(x, 23 + (i * 47) % 217), 3. + i % 4, CREAM)
	for i in 10:
		var y := 235 + (i * 47) % 73
		panel(ci, Rect2(i * 100, y, 100, 146), Color("192133"), 2.)
		for j in 3:
			ci.draw_rect(Rect2(i * 100 + 11 + j * 29, y + 17, 13, 23), Color("feca77"))
	ci.draw_circle(Vector2(500, 42), 30, HONEY, false, 9., true)
	panel(ci, Rect2(411, 45, 178, 240), Color("734128"))
	for y in [48, 276]:
		panel(ci, Rect2(392, y - 8, 216, 26), Color("ba7837"))
	ci.draw_line(Vector2(500, 289), Vector2(500, 344), HONEY, 6.)
	_diamond(ci, Vector2(500, 330), 16., HONEY)


static func _hall(ci: CanvasItem, tables: bool) -> void:
	panel(ci, Rect2(243, 19, 514, 301), Color("894535"), 23.)
	panel(ci, Rect2(251, 26, 498, 287), HONEY, 19.)
	panel(ci, Rect2(261, 36, 478, 267), Color("993f34"), 16.)
	for x in [290., 710.]:
		for i in 6:
			_diamond(ci, Vector2(x, 62 + i * 43), 13., HONEY)
	if not tables:
		panel(ci, Rect2(385, 50, 230, 230), INK)
		for x in [397., 537.]:
			panel(ci, Rect2(x, 132, 66, 66), Color("d69047"), 4.)
		for y in [62., 202.]:
			panel(ci, Rect2(467, y, 66, 66), Color("d69047"), 4.)
	for x in [135., 865.]:
		icon(ci, "wild_vase" if tables else "geranium", x, 210, 166, 208)
