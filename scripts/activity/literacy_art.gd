extends RefCounted
## The same cream stock and maple edges for picture cards and their labels.

const Paint := preload("res://scripts/activity/activity_art.gd")
const PAPER := Color("fff8e4")
const MAPLE := Color("c58d50")
const Storybook := preload("res://scripts/ui/storybook.gd")
# Full illustrations for large picture clues. Small navigation stamps are
# already complete faces too, so never paint facial features on top.
const PICTURES := {
	"animal_cards": [
		"cat", "dog", "pig", "cow",
		"hen", "sheep", "horse", "fox",
		"pets", "milk", "eggs", "fish",
		"bug", "web", "chick", "bunny",
	],
	"village_cards": [
		"fig", "jam", "nut", "cup",
		"log", "mug", "well", "pot",
		"box", "mill", "hill", "road",
		"sun", "tree", "bun", "egg",
	],
}
static var _pictures := {}


static func illustration(kind: String) -> Texture2D:
	var subject := kind.trim_prefix("sign_")
	if not _pictures.has(subject):
		_pictures[subject] = Paint.picture(subject)
		for sheet: String in PICTURES:
			var index: int = PICTURES[sheet].find(subject)
			if index >= 0:
				_pictures[subject] = Storybook.cell(sheet, index, 4, 4)
				break
	return _pictures[subject]


## Small clues on maps and word tiles use the same pictures as full cards.
static func stamp(ci: CanvasItem, kind: String, rect: Rect2) -> void:
	var image := illustration({"wheat": "sheaf", "stone": "pebble", "bread": "loaf_long",
		"pie": "pie_slice", "seedling": "card_sprout"}.get(kind, kind))
	if image:
		Paint.paint(ci, image, rect)
	else:
		Icon.draw(ci, kind, rect)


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
	if kind == "web":
		sky = Color("235263")
		land = Color("34716f")
	elif kind in ["boat", "anchor", "fish", "flag"]:
		land = Color("83bfcc")
	elif kind == "moon":
		sky = Color("597594")
		land = Color("425f70")
	elif kind in ["egg", "cup", "mug", "sign_eggs", "sign_milk", "pot", "lid", "pan", "jam", "bun", "bread", "fig", "nut", "log", "box", "book", "hammer", "measure", "paint", "note", "plank"]:
		sky = Color("f4e4c7")
		land = Color("dcb28a")
	panel(ci, r, s * 0.1, sky, sky.darkened(0.18))
	# Two overlapping hills, contained in the rounded frame.
	for side: float in [-1.0, 1.0]:
		_oval(ci, c + Vector2(0.19 * side, 0.31) * s, Vector2(0.295, 0.12) * s, land.lightened(0.2 if side < 0 else 0.0))
	_oval(ci, c + Vector2(0, 0.39) * s, Vector2(0.46, 0.095) * s, land)
	if kind not in ["web", "sun", "fish", "hill", "road"]:
		ci.draw_colored_polygon(BoardArt._ellipse(c + Vector2(-.025, .35) * s, Vector2(.29, .045) * s, 28), Color("41361c28"))
	for offset: Vector2 in [Vector2(-0.36, -0.31), Vector2(0.34, -0.18), Vector2(-0.28, -0.4)]:
		var point := c + offset * s
		ci.draw_line(point - Vector2.UP * s * 0.035, point + Vector2.UP * s * 0.035, Color.WHITE, 2.0, true)
		ci.draw_line(point - Vector2.RIGHT * s * 0.025, point + Vector2.RIGHT * s * 0.025, Color.WHITE, 2.0, true)
	var image := illustration(kind)
	if image:
		# Leave the corner book/speaker badge clear of ears and tails.
		var edge := s * .81
		var low := kind in ["log", "nut", "cup", "pot", "bun", "eggs", "sign_eggs"]
		var middle := c + Vector2(-.025, .074 if low else .012) * s
		var rect := Rect2(middle - Vector2.ONE * edge * .5, Vector2.ONE * edge)
		if kind == "web":
			# A fine thread disappears below a pixel on the smaller cards.
			# Trace the spokes and scallops in silver underneath the dew.
			_silk(ci, middle, edge)
		Paint.paint(ci, image, rect)
	else:
		Icon.draw(ci, kind, Rect2(c - Vector2.ONE * s * .455, Vector2.ONE * s * .91))


static func _silk(ci: CanvasItem, c: Vector2, edge: float) -> void:
	var silk := Color("f6f4e4")
	var width := maxf(1.35, edge * .011)
	for i in 8:
		var ray := Vector2.UP.rotated(i * TAU / 8) * edge
		ci.draw_line(c, c + ray * .46, silk, width, true)
		for ring in [.13, .26, .4]:
			var arc := PackedVector2Array([c + ray * ring, c + ray.rotated(TAU / 16) * ring * .84, c + ray.rotated(TAU / 8) * ring])
			ci.draw_polyline(arc, silk, width, true)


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
