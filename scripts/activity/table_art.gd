extends RefCounted
## Hand-painted pottery and woven linen for the three table-setting jobs.
## The print on each mat uses the same silhouette as its loose piece.

const BLUE := Color("2d658d")
const MILK := Color("fff9e9")
const STITCH := Color("83654c")


static func _edge(ci: CanvasItem, pts: PackedVector2Array, color: Color, width: float) -> void:
	ci.draw_polyline(pts + PackedVector2Array([pts[0]]), color, width, true)


static func _piece(ci: CanvasItem, pts: PackedVector2Array, outline: bool, color: Color, edge: Color) -> void:
	if outline:
		ci.draw_colored_polygon(pts, Color(STITCH, 0.22))
		_edge(ci, pts, STITCH, 2.0)
	else:
		ci.draw_colored_polygon(BoardArt._shadow(pts, 4), Color("48382533"))
		ci.draw_colored_polygon(pts, color)
		_edge(ci, pts, edge, 2.0)


static func _flower(ci: CanvasItem, c: Vector2, r: float, color: Color) -> void:
	for i in 5:
		var stem := Vector2.UP.rotated(i * TAU / 5.0)
		ci.draw_circle(c + stem * r * 0.6, r * 0.4, color, true, -1.0, true)
	ci.draw_circle(c, r * 0.32, Color("f0b14c"), true, -1.0, true)


static func plate(ci: CanvasItem, size: Vector2, outline: bool) -> void:
	var r := minf(size.x, size.y) * 0.47
	var c := size * 0.5
	_piece(ci, BoardArt._ellipse(c, Vector2.ONE * r, 60), outline, Color("aebfc3"), BLUE)
	if outline:
		ci.draw_arc(c, r * 0.68, 0, TAU, 48, Color(STITCH, 0.55), 1.5, true)
		return
	c -= Vector2(0.02, 0.04) * r
	ci.draw_circle(c, r * 0.97, MILK, true, -1.0, true)
	ci.draw_arc(c, r * 0.915, 0, TAU, 60, BLUE, 2.0, true)
	ci.draw_arc(c, r * 0.94, 3.5, 4.85, 16, Color.WHITE, 1.8, true)
	# A wreath of little blue flowers and paired brush strokes.
	for i in 8:
		var axis := Vector2.RIGHT.rotated(i * TAU / 8.0)
		var bud := c + axis * r * 0.795
		_flower(ci, bud, r * 0.092, BLUE)
		for side: float in [-1.0, 1.0]:
			ci.draw_line(c + axis.rotated(side * 0.16) * r * 0.76, c + axis.rotated(side * 0.30) * r * 0.82, Color("5b999b"), 3.0, true)
	ci.draw_circle(c, r * 0.67, Color("a6b8be"), true, -1.0, true)
	ci.draw_circle(c + Vector2(0.02, 0.04) * r, r * 0.62, Color("eee7d5"), true, -1.0, true)
	ci.draw_circle(c + Vector2(0.05, 0.09) * r, r * 0.56, Color("fffbed"), true, -1.0, true)
	ci.draw_arc(c, r * 0.65, 0.25, 2.1, 16, Color.WHITE, 2.8, true)


static func cup(ci: CanvasItem, size: Vector2, outline: bool) -> void:
	var scale := size / Vector2(56, 60)
	var rim := Vector2(22, 12) * scale
	var handle := BoardArt._ellipse(Vector2(42, 31) * scale, Vector2(10, 12) * scale)
	_edge(ci, handle, STITCH if outline else BLUE, 5.5)
	if not outline:
		_edge(ci, handle, MILK, 2.4)
	var body := PackedVector2Array()
	for i in 17:
		var p := Vector2.RIGHT.rotated(PI * i / 16.0)
		body.append((Vector2(22, 48) + p * Vector2(16, 7)) * scale)
	for i in 17:
		var p := Vector2.LEFT.rotated(PI * i / 16.0)
		body.append(rim + p * Vector2(20, 8) * scale)
	_piece(ci, body, outline, MILK, BLUE)
	if outline:
		return
	ci.draw_colored_polygon(PackedVector2Array([Vector2(33, 17) * scale, Vector2(41, 14) * scale, Vector2(37, 47) * scale, Vector2(31, 50) * scale]), Color("a1babd87"))
	var lip := BoardArt._ellipse(rim, Vector2(19, 7) * scale)
	ci.draw_colored_polygon(lip, Color("a7bec5"))
	_edge(ci, lip, BLUE, 2.0)
	ci.draw_colored_polygon(BoardArt._ellipse(rim + Vector2(2, 2) * scale, Vector2(14, 3.5) * scale), Color("e6e6d9"))
	ci.draw_line(Vector2(8, 22) * scale, Vector2(10, 43) * scale, Color.WHITE, 3, true)
	_flower(ci, Vector2(21, 33) * scale, 8 * scale.x, BLUE)
	for side: float in [-1.0, 1.0]:
		ci.draw_line(Vector2(21 + side * 5, 42) * scale, Vector2(21 + side * 11, 37) * scale, Color("4e8f8b"), 3, true)
	ci.draw_polyline(PackedVector2Array([Vector2(7, 46) * scale, Vector2(15, 49) * scale, Vector2(29, 49) * scale, Vector2(37, 46) * scale]), BLUE, 2, true)


static func napkin(ci: CanvasItem, size: Vector2, outline: bool) -> void:
	var r := Rect2(size * 0.05, size * 0.9)
	_piece(ci, BoardArt._round_rect(r, 4), outline, Color("c34c3d"), Color("8c392f"))
	var fold := PackedVector2Array([r.position + Vector2(1, 2), r.end - Vector2(1, 2)])
	if outline:
		ci.draw_polyline(fold, Color(STITCH, 0.65), 1.8, true)
		return
	var thread := Color("fff6d966")
	for k in 5:
		var x := r.position.x + (k + 0.5) * r.size.x / 5.0
		ci.draw_line(Vector2(x, r.position.y + 1), Vector2(x, r.end.y - 1), thread, r.size.x / 10.0)
	for k in 8:
		var y := r.position.y + (k + 0.5) * r.size.y / 8.0
		ci.draw_line(Vector2(r.position.x + 1, y), Vector2(r.end.x - 1, y), thread, r.size.y / 16.0)
	ci.draw_colored_polygon(PackedVector2Array([fold[0], fold[1], Vector2(r.position.x + 1, r.end.y - 2)]), Color("77241b45"))
	ci.draw_polyline(fold, Color("933629"), 3, true)
	ci.draw_polyline(BoardArt._shadow(fold, 2), MILK, 1.3, true)
	_edge(ci, BoardArt._round_rect(r.grow(-3), 3), Color("fff2d995"), 1.2)


static func utensil(ci: CanvasItem, kind: String, size: Vector2, outline: bool) -> void:
	# One continuous edge, including the gaps between fork tines.
	var pts := PackedVector2Array([Vector2(10, 41)])
	match kind:
		"fork":
			pts.append(Vector2(2, 31))
			for x: float in [2.0, 8.5, 15.0, 21.5]:
				pts.append(Vector2(x, 24))
				pts.append(Vector2(x + 0.5, 3))
				pts.append(Vector2(x + 2, 3))
				pts.append(Vector2(x + 2.5, 24))
			pts.append(Vector2(24, 31))
		"spoon":
			for i in 25:
				var v := Vector2.DOWN.rotated(0.36 + i * (TAU - 0.72) / 24.0)
				pts.append(Vector2(13, 20) + v * Vector2(11.8, 18.5))
		"knife":
			pts.append_array(PackedVector2Array([Vector2(5, 40), Vector2(5, 17), Vector2(8, 7), Vector2(13, 3), Vector2(16, 3)]))
	pts.append_array(PackedVector2Array([Vector2(16, 41), Vector2(19, 94), Vector2(18, 99), Vector2(15, 101), Vector2(11, 101), Vector2(8, 99), Vector2(7, 94)]))
	var scale := size / Vector2(26, 104)
	_piece(ci, Transform2D(0, scale, 0, Vector2.ZERO) * pts, outline, Color("c9d5db"), Color("52606b"))
	if outline:
		return
	ci.draw_line(Vector2(12, 41) * scale, Vector2(10, 94) * scale, Color.WHITE, 2, true)
	ci.draw_line(Vector2(14.5, 44) * scale, Vector2(17, 94) * scale, Color("8598ac"), 2, true)
	ci.draw_circle(Vector2(13, 95) * scale, 2.2 * scale.x, BLUE)
	if kind == "spoon":
		ci.draw_colored_polygon(BoardArt._ellipse(Vector2(13, 19) * scale, Vector2(9, 15) * scale), Color("8fa4b2"))
		ci.draw_colored_polygon(BoardArt._ellipse(Vector2(14, 22) * scale, Vector2(7, 12) * scale), Color("e0ebea"))
		ci.draw_line(Vector2(9, 13) * scale, Vector2(8, 22) * scale, Color.WHITE, 2.2, true)
	elif kind == "fork":
		ci.draw_line(Vector2(4, 27) * scale, Vector2(22, 27) * scale, Color.WHITE, 2.0, true)


## A red double hem on the placemats, a sage cloth for the loose pieces.
static func linen(ci: CanvasItem, r: Rect2, tray := false) -> void:
	var hem := Color("527b71") if tray else Color("b85441")
	var pts := BoardArt._round_rect(r, 14)
	ci.draw_colored_polygon(BoardArt._shadow(pts, 6), Color("4228114d"))
	ci.draw_colored_polygon(pts, hem)
	_edge(ci, pts, hem.darkened(0.28), 2.0)
	ci.draw_colored_polygon(BoardArt._round_rect(r.grow(-4), 10), Color("c0d6be") if tray else Color("fcf0d2"))
	for x in range(int(r.position.x + 13), int(r.end.x - 10), 6):
		ci.draw_line(Vector2(x, r.position.y + 5), Vector2(x, r.end.y - 5), Color("6849260b"), 1.0)
	for y in range(int(r.position.y + 13), int(r.end.y - 10), 6):
		ci.draw_line(Vector2(r.position.x + 5, y), Vector2(r.end.x - 5, y), Color("734e3112"), 1.0)
	_edge(ci, BoardArt._round_rect(r.grow(-9), 7), Color(hem, 0.74), 1.5)
	for side: float in [-1.0, 1.0]:
		var x := r.get_center().x + side * (r.size.x / 2 - 15)
		ci.draw_dashed_line(Vector2(x, r.position.y + 16), Vector2(x, r.end.y - 16), hem, 1.5, 4.0)
	if not tray:
		var c := r.get_center() + Vector2(0, r.size.y * 0.39)
		_flower(ci, c, 9, hem)
		for side: float in [-1.0, 1.0]:
			ci.draw_line(c + Vector2(11 * side, 0), c + Vector2(48 * side, -2), Color("6c9165"), 1.8, true)
			for n in 3:
				var stem := c + Vector2((13 + n * 10) * side, -n * 0.5)
				ci.draw_line(stem, stem + Vector2(7 * side, -5 if n % 2 == 0 else 5), Color("6c9165"), 3, true)


## The spout at (10, 20) is also where the pouring board checks for a glass.
static func pitcher(ci: CanvasItem, size: Vector2, outline: bool) -> void:
	var body := PackedVector2Array()
	for p: Vector2 in [Vector2(5, 16), Vector2(22, 18), Vector2(34, 13), Vector2(74, 13), Vector2(85, 19), Vector2(79, 48), Vector2(85, 69), Vector2(93, 87), Vector2(94, 109), Vector2(87, 126), Vector2(76, 137), Vector2(33, 137), Vector2(21, 127), Vector2(14, 110), Vector2(14, 90), Vector2(28, 48), Vector2(23, 32)]:
		body.append(p * size / Vector2(120, 150))
	var handle := size * Vector2(0.66, 0.46)
	ci.draw_arc(handle, size.x * 0.26, -1.68, 1.57, 28, STITCH if outline else BLUE, 14, true)
	_piece(ci, body, outline, Color("86b8d1"), BLUE)
	if outline:
		return
	ci.draw_arc(handle, size.x * 0.26, -1.35, 1.08, 28, Color("cce8e8"), 6, true)
	ci.draw_colored_polygon(BoardArt._ellipse(size * Vector2(0.45, 0.643), size * Vector2(0.308, 0.239)), MILK)
	ci.draw_colored_polygon(BoardArt._ellipse(size * Vector2(0.45, 0.135), size * Vector2(0.248, 0.051)), BLUE)
	ci.draw_line(size * Vector2(0.21, 0.22), size * Vector2(0.67, 0.22), MILK, 4, true)
	ci.draw_line(size * Vector2(0.27, 0.9), size * Vector2(0.64, 0.9), BLUE, 5, true)
	ci.draw_arc(size * Vector2(0.45, 0.643), size.x * 0.27, 0.0, TAU, 40, BLUE, 2, true)
	_flower(ci, size * Vector2(0.45, 0.643), size.x * 0.17, BLUE)
