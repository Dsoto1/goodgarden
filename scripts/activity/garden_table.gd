extends RefCounted
## A potting bench, with all placements in the board's own units. Plants
## grow by extending the stem. The leaves, flowers and blocks keep their
## proportions at every height.

const Paint := preload("res://scripts/activity/activity_art.gd")
const TEAL := Color("205e59")
const GOLD := Color("efbd60")
const IVORY := Color("fff4d1")
const STEM := Color("36632b")


static func _prop(ci: CanvasItem, kind: String, at: Vector2, w: float, h: float) -> void:
	var box := Vector2(w, h)
	Paint.paint(ci, Paint.picture(kind), Rect2(at - box * .5, box))


static func _shadow(ci: CanvasItem, at: Vector2, w: float) -> void:
	ci.draw_colored_polygon(BoardArt._ellipse(at + Vector2(3, 1), Vector2(w, 8)), Color("64270447"))
	ci.draw_colored_polygon(BoardArt._ellipse(at, Vector2(w * .72, 5)), Color("64270446"))


static func _plaque(ci: CanvasItem, r: Rect2, fill: Color) -> void:
	var edge := BoardArt._round_rect(r, 15)
	BoardArt._fill(ci, edge, fill, 3.)
	ci.draw_polyline(BoardArt._round_rect(r.grow(-5), 11), GOLD, 2., true)


static func _label(ci: CanvasItem, text: String, midpoint: Vector2, width: float) -> void:
	var font := UiStyle.font()
	var px := 27
	while px > 16 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width - 18.:
		px -= 1
	var left := midpoint - Vector2(width * .5, 0)
	_plaque(ci, Rect2(left - Vector2(0, 23), Vector2(width, 46)), TEAL)
	ci.draw_string(font, left + Vector2(0, px * .32), text, HORIZONTAL_ALIGNMENT_CENTER, width, px, IVORY)


## Two roomy rows, even with spares.
static func tray_home(i: int, total: int, mid: float, spacing: float) -> Vector2:
	var per_row := ceili(total * .5)
	var n := per_row if i < per_row else total - per_row
	return Vector2(mid + (i % per_row - (n - 1) * .5) * spacing, 425 if i < per_row else 493)


static func watering_can(ci: CanvasItem, label: String, total: int) -> void:
	_tray(ci, 565, ceili(total * .5) * 75. + 30.)
	_shadow(ci, Vector2(145, 505), 90.)
	_prop(ci, "daisy_can", Vector2(175, 424), 221., 179.)
	_label(ci, label, Vector2(154, 524), 205.)


static func _tray(ci: CanvasItem, mid: float, w: float) -> void:
	var tray := Rect2(mid - w * .5, 379, w, 161)
	_plaque(ci, tray, TEAL)
	BoardArt._fill(ci, BoardArt._round_rect(tray.grow(-11), 10), Color("fdf1cc"))



static func water_plant(ci: CanvasItem, c: Vector2, drinks: int, total: int) -> void:
	_shadow(ci, c + Vector2(0, 57), 62.)
	_prop(ci, "clay_pot", c - Vector2(0, 3), 150., 130.)
	var full := drinks >= total
	var foot := c + Vector2(0, -48)
	var h := 193. if full else (148. if drinks else 119.)
	var shoot := "standing_bean" if full else "thirsty_bean"
	# Centre the curved stem at the lip of the pot.
	var tip := foot + Vector2(0, -h)
	ci.draw_line(foot, tip + Vector2(0, minf(h - 4, 141)), STEM, 7., true)
	_prop(ci, shoot, tip + Vector2(1 if full else 19, minf(h, 150.) * .5), 159. if full else 139., minf(h, 150.))
	if full:
		_prop(ci, "flower_yellow", c + Vector2(54, -36), 40, 40)
	# The dots and the actual water sit on the same strip.
	_plaque(ci, Rect2(c - Vector2(59, 23), Vector2(118, 48)), TEAL if full else Color("704328"))


static func sowing_pot(ci: CanvasItem, c: Vector2) -> void:
	_shadow(ci, c + Vector2(0, 85), 49.)
	_prop(ci, "clay_pot", c + Vector2(0, 34), 122., 108.)
	ci.draw_colored_polygon(BoardArt._ellipse(c, Vector2(55, 37)), Color("ac5029"))
	ci.draw_colored_polygon(BoardArt._ellipse(c, Vector2(51, 34)), Color("422619"))


static func wheat(ci: CanvasItem, c: Vector2) -> void:
	_shadow(ci, c + Vector2(0, 39), 57.)
	_plaque(ci, Rect2(c - Vector2(68, 58), Vector2(136, 102)), TEAL)


static func nursery_tray(ci: CanvasItem, label: String, total: int, sheaves: bool) -> void:
	_tray(ci, 576., ceili(total * .5) * (62 if sheaves else 52) + 35)
	if not sheaves:
		_prop(ci, "trowel", Vector2(112, 430), 105, 105)
		_prop(ci, "garden_gloves", Vector2(78, 465), 86, 86)
	else:
		_prop(ci, "tied_sheaf", Vector2(123, 446), 100, 117)
	_label(ci, label, Vector2(115, 519), 173.)


static func block_tray(ci: CanvasItem, box: Rect2) -> void:
	_plaque(ci, box.grow(5.), TEAL)
	BoardArt._fill(ci, BoardArt._round_rect(box.grow(-6.), 8), Color("efdaa6"))


static func _leaf(ci: CanvasItem, at: Vector2, side: float, edge: float) -> void:
	ci.draw_set_transform(at, side * 1.04)
	_prop(ci, "bean_heart", Vector2(0, -edge * .45), edge, edge)
	ci.draw_set_transform(Vector2.ZERO)


static func _plant(ci: CanvasItem, picture: String, base: Vector2, h: float) -> void:
	var is_tree := picture == "oak_sapling"
	var head := Paint.picture(picture)
	var top := base - Vector2(0, h)
	var bounds := Paint.fit(head.get_size(), Rect2(top.x - 50, top.y, 100, h))
	bounds.position.y = top.y
	var joint := bounds.end.y - (bounds.size.y * .48 if picture == "golden_sun" else 9.)
	var stem := Vector2(base.x, joint)
	var wood := Color("874c28") if is_tree else STEM
	var sunlit := Color("dc9249") if is_tree else Color("94bc36")
	ci.draw_line(base, stem, wood, 10 if is_tree else 7, true)
	ci.draw_line(base - Vector2(1, 0), stem - Vector2(1, 0), sunlit, 3, true)
	if is_tree and base.y - joint > 43.:
		var at := stem + Vector2(0, 31)
		ci.draw_line(at, stem + Vector2(-22, 7), wood, 4., true)
		_leaf(ci, at - Vector2(16, 20), -1., 34)
		if base.y - joint > 90.:
			ci.draw_line(at + Vector2(0, 38), at + Vector2(18, 24), wood, 4., true)
			_leaf(ci, at + Vector2(16, 24), 1., 35)
	elif not is_tree:
		var length := base.y - joint
		var pairs := roundi(length / 55.)
		for k in pairs:
			var at := base.lerp(stem, (k + .62) / (pairs + .62))
			_leaf(ci, at, -1., 43.)
			_leaf(ci, at + Vector2(0, 9), 1., 44.)
	ci.draw_texture_rect(head, bounds, false)


static func measure(ci: CanvasItem, picture: String, base: Vector2, col: DropSlot, unit: float) -> void:
	var top := col.position.y
	var axis := col.center().x
	_shadow(ci, base + Vector2(0, 66), 47)
	_prop(ci, "clay_pot", base + Vector2(0, 27), 99., 87.)
	_plant(ci, picture, base, base.y - top)
	# One baseline and a short sight line across to the flower tip.
	ci.draw_line(Vector2(base.x + 39, base.y), Vector2(axis + unit * .5 + 4, base.y), Color("603817"), 5., true)
	if not col.is_full():
		var lane := Rect2(axis - unit * .5, top, unit, col.size.y)
		ci.draw_rect(lane, Color("ffffe18a"))
		for x: float in [lane.position.x, lane.end.x]:
			ci.draw_dashed_line(Vector2(x, top), Vector2(x, base.y), Color("87532d"), 2., 7.)
		ci.draw_line(Vector2(base.x + 20, top), Vector2(lane.end.x, top), TEAL, 3., true)
	else:
		var at := Vector2(axis, top - 28)
		ci.draw_circle(at, 25., Color("775029"), true, -1., true)
		ci.draw_circle(at, 23., GOLD, true, -1., true)
		ci.draw_circle(at, 20., TEAL, true, -1., true)
		ci.draw_string(UiStyle.font(), at + Vector2(-23, 10), str(col.capacity), HORIZONTAL_ALIGNMENT_CENTER, 46, 32, IVORY)
