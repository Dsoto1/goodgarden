extends RefCounted
## The same cream stock and maple edges for picture cards and their labels.

const PAPER := Color("fff8e4")
const MAPLE := Color("c58d50")
const MarketArt := preload("res://scripts/activity/market_art.gd")


static func panel(ci: CanvasItem, r: Rect2, radius: float, fill: Color, rim: Color, width := 1.5) -> void:
	var pts := BoardArt._round_rect(r, radius)
	ci.draw_colored_polygon(pts, fill)
	pts.append(pts[0])
	ci.draw_polyline(pts, rim, width, true)


## The edge of a tile is visible below the face. Return the writing area.
static func bevel(ci: CanvasItem, r: Rect2, rim := MAPLE, depth := 3.0, radius := 9.0, width := 1.8) -> Rect2:
	var face := r.grow_side(SIDE_BOTTOM, -depth)
	var shade := r
	shade.position += Vector2(1, 3)
	ci.draw_colored_polygon(BoardArt._round_rect(shade, radius), Color("3b231a45"))
	panel(ci, r, radius, rim.darkened(0.12), rim.darkened(0.4))
	panel(ci, face, radius, PAPER, rim, width)
	ci.draw_line(face.position + Vector2(radius, 2), face.position + Vector2(face.size.x - radius, 2), Color.WHITE, 1.5, true)
	return face


static func blank(ci: CanvasItem, r: Rect2, tint := Color("795738")) -> void:
	panel(ci, r, 9, Color("ffefcaa0"), tint, 2.0)
	ci.draw_line(r.position + Vector2(8, 3), r.position + Vector2(r.size.x - 8, 3), Color(tint, 0.36), 3.0, true)


static func _oval(ci: CanvasItem, c: Vector2, radii: Vector2, fill: Color, angle := 0.0) -> void:
	var points := Transform2D(angle, c) * BoardArt._ellipse(Vector2.ZERO, radii, 36)
	ci.draw_colored_polygon(points, fill)
	points.append(points[0])
	ci.draw_polyline(points, fill, 1.0, true)


## A little pastoral print. Keep a quiet, light field behind the actual clue.
static func _print(ci: CanvasItem, r: Rect2, kind: String) -> void:
	var c := r.get_center()
	var s := minf(r.size.x, r.size.y)
	var sky := Color("d9eee7")
	var land := Color("b4cb84")
	if kind in ["boat", "anchor", "fish", "flag"]:
		land = Color("83bfcc")
	elif kind == "moon":
		sky = Color("597594")
		land = Color("425f70")
	elif kind in ["egg", "pot", "lid", "pan", "jam", "bun", "bread", "fig", "nut", "log", "box", "book", "hammer", "measure", "paint", "note", "plank"]:
		sky = Color("f4e4c7")
		land = Color("dcb28a")
	panel(ci, r, s * 0.1, sky, sky.darkened(0.18))
	# Two overlapping hills, contained in the rounded frame.
	for side: float in [-1.0, 1.0]:
		_oval(ci, c + Vector2(0.19 * side, 0.31) * s, Vector2(0.295, 0.12) * s, land.lightened(0.2 if side < 0 else 0.0))
	_oval(ci, c + Vector2(0, 0.39) * s, Vector2(0.46, 0.095) * s, land)
	_oval(ci, c + Vector2(0, 0.345) * s, Vector2(0.29, 0.055) * s, Color("41361c35"))
	for offset: Vector2 in [Vector2(-0.36, -0.31), Vector2(0.34, -0.18), Vector2(-0.28, -0.4)]:
		var point := c + offset * s
		ci.draw_line(point - Vector2.UP * s * 0.035, point + Vector2.UP * s * 0.035, Color.WHITE, 2.0, true)
		ci.draw_line(point - Vector2.RIGHT * s * 0.025, point + Vector2.RIGHT * s * 0.025, Color.WHITE, 2.0, true)
	match kind:
		"hen":
			_hen(ci, c, s)
		"bun", "bread", "jam", "egg":
			# Match the real market stall. Its illustrations use a 220-unit box.
			ci.draw_set_transform(c, 0, Vector2.ONE * s / 220.0)
			match kind:
				"jam":
					MarketArt._jar(ci, Vector2.ZERO, false)
				"egg":
					MarketArt._egg(ci, Vector2.ZERO, 55, Color("f1c994"), -0.2)
				_:
					MarketArt._bun(ci, Vector2.ZERO)
			ci.draw_set_transform(Vector2.ZERO)
		_:
			Icon.draw(ci, kind, Rect2(c - Vector2.ONE * s * 0.455, Vector2.ONE * s * 0.91))
			_details(ci, kind, c, s * 0.91)


## At card scale the little animal icons have room for expressions and paws.
static func _details(ci: CanvasItem, kind: String, c: Vector2, s: float) -> void:
	var ink := Color("553125")
	match kind:
		"cat", "dog":
			_oval(ci, c + Vector2(0, 0.16) * s, Vector2(0.135, 0.16) * s, Color("ffebcb"))
			for side: float in [-1.0, 1.0]:
				_oval(ci, c + Vector2(side * 0.11, 0.337) * s, Vector2(0.085, 0.044) * s, Color("fff5dd"))
				if kind == "cat":
					_oval(ci, c + Vector2(side * 0.045, -0.105) * s, Vector2(0.057, 0.045) * s, Color("fff5dd"))
					for y in [-0.02, 0.03]:
						ci.draw_line(c + Vector2(side * 0.09, -0.1) * s, c + Vector2(side * 0.235, -0.1 + y) * s, ink, 1.6, true)
				else:
					_oval(ci, c + Vector2(side * 0.043, -0.07) * s, Vector2(0.052, 0.043) * s, Color("e6b887"))
			_oval(ci, c + Vector2(0, -0.13) * s, Vector2(0.038, 0.026) * s, ink)
		"pig":
			_oval(ci, c + Vector2(-0.22, 0) * s, Vector2(0.061, 0.043) * s, Color("dc787a"))
			ci.draw_arc(c + Vector2(-0.307, 0.033) * s, s * 0.043, 0.24, 1.97, 10, ink, 2, true)
		"cow":
			ci.draw_circle(c + Vector2(-0.097, -0.089) * s, s * 0.018, Color.WHITE, true, -1, true)
			for side: float in [-1.0, 1.0]:
				_oval(ci, c + Vector2(side * 0.315, -0.232) * s, Vector2(0.066, 0.027) * s, Color("d99185"), side * -0.43)


## A copper hen with a fan of tail feathers and two little boots.
static func _hen(ci: CanvasItem, c: Vector2, s: float) -> void:
	var gold := Color("d78b2e")
	for x: float in [-0.09, 0.11]:
		var foot := c + Vector2(x, 0.33) * s
		ci.draw_line(foot, foot + Vector2.UP * s * 0.18, gold, s * 0.033, true)
		_oval(ci, foot + Vector2.LEFT * s * 0.02, Vector2(0.06, 0.02) * s, gold)
	for k in 3:
		_oval(ci, c + Vector2(0.275 + k * 0.035, -0.105 + k * 0.064) * s, Vector2(0.145, 0.055) * s, Color("335a50").lightened(0.09 * k), -0.86 + 0.39 * k)
	_oval(ci, c + Vector2(0.015, 0.053) * s, Vector2(0.303, 0.22) * s, Color("aa4c2c"), -0.12)
	_oval(ci, c + Vector2(-0.1, 0.02) * s, Vector2(0.2, 0.19) * s, Color("e28b3d"))
	for k in 3:
		_oval(ci, c + Vector2(-0.245 + k * 0.065, -0.294 + absf(k - 1) * 0.026) * s, Vector2(0.044, 0.074) * s, Color("cd3f32"), k * 0.3)
	_oval(ci, c + Vector2(-0.298, -0.055) * s, Vector2(0.049, 0.076) * s, Color("c3392d"))
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.44, -0.13) * s, c + Vector2(-0.29, -0.21) * s, c + Vector2(-0.28, -0.1) * s]), gold)
	_oval(ci, c + Vector2(-0.184, -0.12) * s, Vector2(0.154, 0.176) * s, Color("f3ae50"))
	var eye := c + Vector2(-0.233, -0.174) * s
	ci.draw_circle(eye, s * 0.033, Color("412d20"), true, -1, true)
	ci.draw_circle(eye + Vector2(-0.009, -0.011) * s, s * 0.01, Color.WHITE)
	for k in 3:
		_oval(ci, c + Vector2(0.055 + k * 0.025, 0.117 - k * 0.049) * s, Vector2(0.143, 0.054) * s, Color("bc5b2c").lightened(k * 0.13), -0.28)


## Naming cards reveal a word by voice or in print. Sequence cards have a caption.
static func picture(ci: CanvasItem, kind: String, r: Rect2, tappable: bool, caption := "") -> void:
	var face := bevel(ci, r, MAPLE, 4, 13)
	var inset := face.size.x * 0.064
	var window := face.grow(-inset)
	if not caption.is_empty():
		window.size.y -= 25
		var font := UiStyle.font()
		var fs := 20
		while fs > 12 and font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > window.size.x:
			fs -= 1
		ci.draw_string(font, Vector2(window.position.x, window.end.y + 14 + fs * 0.32), caption, HORIZONTAL_ALIGNMENT_CENTER, window.size.x, fs, Color("493321"))
	_print(ci, window, kind)
	if tappable:
		var d := face.size.x * 0.24
		var p := Vector2(face.end.x, face.position.y) + Vector2(-0.62, 0.62) * d
		ci.draw_circle(p + Vector2.DOWN * 2, d * 0.51, Color("32594a"), true, -1, true)
		ci.draw_circle(p, d * 0.5, Color("4a8060"), true, -1, true)
		ci.draw_arc(p, d * 0.48, 0, TAU, 32, PAPER, 2.0, true)
		var symbol := "speaker" if AudioService.can_narrate() else "book"
		Icon.draw(ci, symbol, Rect2(p - Vector2.ONE * d * 0.44, Vector2.ONE * d * 0.88), Color.WHITE)
