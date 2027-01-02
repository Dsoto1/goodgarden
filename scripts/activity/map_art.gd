extends RefCounted
## A cloth-bound field atlas. Nothing on the page needs to move while
## fingers are dragging. The traveller and the greeting draw separately.
const Paint := preload("res://scripts/activity/activity_art.gd")
const Letter := preload("res://scripts/activity/literacy_art.gd")
const Book := preload("res://scripts/ui/storybook.gd")
const Story := preload("res://scripts/activity/story_paint.gd")

const CENTER := Vector2(368, 280)
const DIAL := Vector2(846, 166)
const CARD := Vector2(846, 392)
const GOLD := Color("edb75d")
const LIGHT := Color("fff5cd")
const TEAL := Color("164951")
const OAK := Color("703f28")
# Captions are tiny map keys. Keep full, grammatical place names for
# the spoken arrival. A clipped "the shepherd's hut by the road" won't fit.
const KEYS := {
	"the shepherd's hut by the road": "hut", "the shepherd's hut": "hut",
	"shepherd's hut": "hut", "Widow Rose's cottage": "cottage", "Bellhaven road": "road",
	"the mountain meadow": "meadow", "the stone bridge": "bridge", "the swans' island": "island",
	"mountain spring": "spring", "flower meadow": "flowers", "great waterfall": "waterfall",
	"the great waterfall": "waterfall", "the sheep pens": "pens", "fishing grounds": "fishing",
	"the lone pine": "pine",
	"the pine wood": "pines", "wilderness": "wilds", "great square": "square",
	"the deep pool": "pool", "the first flag": "flag",
	"our valley": "valley", "your village": "village", "your house": "house",
	"the wilderness": "wilds", "the old oak": "old oak", "the spring": "spring",
}


static func page(ci: CanvasItem, map: Rect2, grid: Vector2i, side: float, sea: bool, subject: String) -> void:
	var leaf := Rect2(23, 16, 690, 528)
	ci.draw_rect(leaf.grow(6), OAK, false, 4.)
	ci.draw_rect(leaf.grow(3), TEAL, false, 6.)
	var scene: Texture2D
	match subject:
		"coast_chart":
			scene = Paint.picture("home_port")
		"lake_regatta", "wild_trail", "wild_waterfall":
			scene = Paint.picture("stepping_pool")
		"lantern_night":
			scene = Paint.picture("lantern_square")
		_:
			scene = Book.art("meadow")
	Paint.cover(ci, scene, leaf)
	ci.draw_rect(leaf, GOLD, false, 3)
	var wash := Color("fff3cfee")
	var ruling := Color("9e895d")
	if sea:
		wash = Color("d0f4f8df")
		ruling = Color("528995")
	elif subject == "lantern_night":
		wash = Color("fff0def0")
		ruling = Color("907781")
	elif subject in ["winter_baskets", "mountain_summit", "mountain_trail", "mtn_wool_trail"]:
		wash = Color("f0f5f2eb")
		ruling = Color("7b9194")
	# Wash the one painting behind the grid. Hollow rims keep the
	# tablet from filling the whole page twice for each layer.
	ci.draw_rect(map.grow(9), OAK, false, 4.)
	ci.draw_rect(map.grow(4), LIGHT, false, 8.)
	ci.draw_rect(map, wash)
	for x in range(1, grid.x, 2):
		ci.draw_rect(Rect2(map.position + Vector2(x * side, 0), Vector2(side, map.size.y)), Color("af864212"))
	for x in grid.x + 1:
		ci.draw_line(map.position + Vector2(x * side, 0), map.position + Vector2(x * side, map.size.y), ruling, 2.)
	for y in grid.y + 1:
		ci.draw_line(map.position + Vector2(0, y * side), map.position + Vector2(map.size.x, y * side), ruling, 2.)
	ci.draw_rect(map, OAK if not sea else TEAL, false, 3.)


static func route(ci: CanvasItem, start: Vector2, end: Vector2) -> void:
	ci.draw_dashed_line(start, end, Color("b5462c"), 5., 8.)


static func landmark(ci: CanvasItem, center: Vector2, place: Dictionary, occupied: bool) -> void:
	var name := str(place.get("name", ""))
	var label := ci.tr(str(KEYS.get(name, name.trim_prefix("the "))))
	if not occupied:
		Letter.stamp(ci, str(place.icon), Rect2(center - Vector2(27, 39), Vector2(54, 54)))
	if label.is_empty():
		return
	var font := UiStyle.font()
	var pts := 19
	while pts > 12 and font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, pts).x > 76.:
		pts -= 1
	# The route can run vertically through a name. Leave a little
	# paper clear of ink there, even when the walker moves on.
	var baseline := center + Vector2(-39, 35)
	ci.draw_string_outline(font, baseline, label, HORIZONTAL_ALIGNMENT_CENTER, 78., pts, 3, Color("fff8e3"))
	ci.draw_string(font, baseline, label, HORIZONTAL_ALIGNMENT_CENTER, 78., pts, Color("38251d"))


static func traveller(piece: DragPiece, sea: bool) -> void:
	var p := piece.size * .5 - Vector2(0, 10)
	piece.draw_circle(p + Vector2(0, 2), 29, OAK, true, -1., true)
	piece.draw_circle(p, 28, GOLD, true, -1., true)
	piece.draw_circle(p, 25, Color("993922") if not sea else TEAL, true, -1., true)
	if sea:
		Paint.paint(piece, Paint.picture("boat"), Rect2(p - Vector2.ONE * 25, Vector2.ONE * 50))
	else:
		Story.tile(piece, &"figures", Story.actor("child", "cloth_red"), 6, 6, Rect2(p - Vector2(20, 27), Vector2(40, 55)))


static func compass(ci: CanvasItem) -> void:
	# A brass bezel with a two-tone enamel needle. Never give away the
	# requested direction on a reading map, even when the voice is on.
	ci.draw_circle(DIAL + Vector2(3, 6), 113, Color("401e1966"), true, -1., true)
	ci.draw_circle(DIAL, 112, OAK, true, -1., true)
	ci.draw_circle(DIAL, 109, GOLD, true, -1., true)
	ci.draw_circle(DIAL, 103, LIGHT, true, -1., true)
	ci.draw_circle(DIAL, 101, TEAL, true, -1., true)
	for offset in 4:
		var point := DIAL + Vector2.UP.rotated((offset + .5) * PI * .5) * 82.
		ci.draw_circle(point, 4., GOLD, true, -1., true)
	ci.draw_circle(DIAL, 61, GOLD, true, -1., true)
	ci.draw_circle(DIAL, 58, LIGHT, true, -1., true)
	Icon.dashes(ci, DIAL, 54, 32, .13, [OAK], 5)
	for i in 8:
		var d := Vector2.UP.rotated(i * TAU / 8.)
		var w := d.orthogonal() * (11 if i % 2 == 0 else 6)
		var tip := DIAL + d * (54 if i % 2 == 0 else 38)
		var tint := Color("cd3d2c") if i == 0 else (TEAL if i % 2 == 0 else GOLD)
		for sign_x: int in [-1, 1]:
			ci.draw_colored_polygon(PackedVector2Array([DIAL, DIAL + w * sign_x, tip]), tint if sign_x > 0 else tint.lightened(.3))
		if i % 2 == 0:
			var mark := DIAL + d * 81 - Vector2(18, -10)
			ci.draw_string(UiStyle.font(), mark, "NESW"[i / 2], HORIZONTAL_ALIGNMENT_CENTER, 36, 30, LIGHT)
	ci.draw_circle(DIAL, 10, OAK, true, -1., true)
	ci.draw_circle(DIAL, 7, GOLD, true, -1., true)
	ci.draw_circle(DIAL - Vector2(2, 2), 3, LIGHT, true, -1., true)


static func instruction(ci: CanvasItem, d: Vector2, n: int) -> void:
	Letter.bevel(ci, Rect2(CARD - Vector2(104, 96), Vector2(208, 198)), GOLD, 5., 16.)
	var center := CARD - Vector2(0, 28)
	var wing := d.orthogonal()
	var arrow := PackedVector2Array([
		center + d * 50, center - d * 4 + wing * 39, center - d * 4 + wing * 15,
		center - d * 50 + wing * 15, center - d * 50 - wing * 15,
		center - d * 4 - wing * 15, center - d * 4 - wing * 39,
	])
	BoardArt._fill(ci, arrow, Color("257861"))
	for i in n:
		var count := mini(5, n - (i / 5) * 5)
		var spot := CARD + Vector2((i % 5 - (count - 1) * .5) * 35, (60 if n <= 5 else 43) + (i / 5) * 34)
		ci.draw_circle(spot, 13, Color("9e3627"), true, -1., true)
		ci.draw_circle(spot + Vector2(-2, -2), 9, Color("dc5946"), true, -1., true)


static func arrived(ci: CanvasItem, icon: String) -> void:
	Letter.bevel(ci, Rect2(CARD - Vector2(96, 86), Vector2(192, 170)), GOLD, 5., 16.)
	if not icon.is_empty():
		Letter.stamp(ci, icon, Rect2(CARD - Vector2.ONE * 52, Vector2.ONE * 104))
	Icon.draw(ci, "yes", Rect2(CARD + Vector2(44, 23), Vector2.ONE * 71))


static func journal(ci: CanvasItem, sea: bool) -> void:
	Icon.draw(ci, "map", Rect2(CARD - Vector2(81, 82), Vector2.ONE * 137))
	Letter.stamp(ci, "anchor" if sea else "walk", Rect2(CARD + Vector2(0, -6), Vector2.ONE * 99))
