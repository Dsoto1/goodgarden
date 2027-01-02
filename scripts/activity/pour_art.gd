extends Control
## A painted vessel is also its own touch target.  The measuring window
## inside each one runs from the base to the rim, even on the casks.
## The step tells us about new levels; only the changing glass redraws.

const TableArt := preload("res://scripts/activity/table_art.gd")

## Source illustration, measuring vessel, and the name in the lesson's prompt.
const TABLES := {
	"home_pour_water": ["blue_pitcher", "glass", "jug"],
	"city_bell_glasses": ["blue_pitcher", "bell", "jug"],
	"garden_rain_gauge": ["blue_pitcher", "jar", "jug"],
	"abbey_honey": ["honey_pot", "jar", "pot"],
	"sea_water_casks": ["tin_pail", "cask", "bucket"],
	"grove_bird_feeders": ["seed_jug", "feeder", "jug"],
	"feast_milk": ["milk_pitcher", "cup", "jug"],
	"welcome_travellers": ["milk_pitcher", "cup", "jug"],
	"farm_milk": ["tin_pail", "jug", "pail"],
	"harvest_jugs": ["milk_churn", "jug", "churn"],
	"coast_lighthouse": ["blue_pitcher", "jug", "big jug"],
}
## Local board positions on the painted lip of the 120 x 150 source.
## The original forgiving drag region remains the same for every jug.
const LIPS := {
	"blue_pitcher": Vector2(5, 31), "milk_pitcher": Vector2(5, 40),
	"tin_pail": Vector2(10, 34), "seed_jug": Vector2(5, 39),
	"honey_pot": Vector2(16, 41), "milk_churn": Vector2(24, 16),
}
const INK := Color("315766")
const BRASS := Color("eca644")
const CREAM := Color("fff1c4")
const FLUID := {"grain": Color("de9330"), "milk": Color("fffae6"), "honey": Color("ffa216"), "water": Color("49bbe2")}

var vessel: String
var liquid: String
var mark: float
var words: String
var _level := -1.
var _right := false


func _init(shape: String, contents: String, line: float, label: String) -> void:
	vessel = shape
	liquid = contents
	mark = line
	words = label


## Include the handle and timber in the hit area. Even with four
## vessels these extensions stay well clear of the next one.
func _has_point(point: Vector2) -> bool:
	var bounds := Rect2(Vector2.ZERO, size)
	if vessel in ["cup", "jug"]:
		bounds = bounds.grow_side(SIDE_RIGHT, 30.)
	elif vessel in ["cask", "feeder"]:
		bounds = bounds.grow(15.)
	return bounds.has_point(point)


func display(level: float, right: bool) -> void:
	if _level != level or _right != right:
		_level = level
		_right = right
		queue_redraw()


## A folded linen runner and a low wooden tray.  Draw once, even
## while a finger moves the pitcher from glass to glass.
static func tray(ci: CanvasItem, y: float, painting: String) -> void:
	var linen := Rect2(22, y - 48, 948, 86)
	TableArt.linen(ci, linen, true)
	var timber := Rect2(42, y - 23, 665, 42)
	BoardArt._fill(ci, BoardArt._round_rect(timber, 12), Color("a05a31"))
	BoardArt._fill(ci, BoardArt._round_rect(timber.grow_side(SIDE_BOTTOM, -13), 10), Color("eeb56c"))
	ci.draw_line(Vector2(48, y+6), Vector2(700, y+6), CREAM, 2., true)
	for x in [58, 690]:
		ci.draw_circle(Vector2(x, y+12), 4, Color("72391a"))
		ci.draw_circle(Vector2(x, y+11), 3, BRASS)
	var saucer := Vector2(840, y - (26 if painting == "milk_churn" else 38))
	ci.draw_colored_polygon(BoardArt._ellipse(saucer + Vector2(3, 6), Vector2(80, 20)), Color("63361842"))
	BoardArt._fill(ci, BoardArt._ellipse(saucer, Vector2(80, 20), 40), CREAM)
	ci.draw_colored_polygon(BoardArt._ellipse(saucer, Vector2(74, 16), 40), INK)
	ci.draw_colored_polygon(BoardArt._ellipse(saucer, Vector2(68, 13), 40), CREAM)


func _draw() -> void:
	if _level < 0:
		return
	var rim := Vector2(size.x * .5, 0)
	var base := rim + Vector2.DOWN * size.y
	draw_colored_polygon(BoardArt._ellipse(base + Vector2(4, -1), Vector2(57, 8)), Color("562a184f"))
	var heavy := vessel == "cask" or vessel == "feeder"
	var tint := Color("76acc0") if liquid == "milk" else Color("dbf4f4")
	var edge := Color("804621") if liquid == "honey" else INK
	if vessel in ["cup", "jug"]:
		var handle := Vector2(size.x - 6, 73 if vessel == "cup" else 55)
		for band in [[17., edge], [11., Color("39879b")], [4., tint]]:
			draw_arc(handle, 27, -1.6, 1.6, 18, band[1], band[0], true)
	if vessel == "jug":
		BoardArt._fill(self, PackedVector2Array([Vector2(-13, -5), Vector2(23, 0), Vector2(7, 24)]), tint)
	BoardArt._fill(self, BoardArt._round_rect(Rect2(4, 0, size.x - 8, size.y + 3), 9), edge)
	draw_colored_polygon(BoardArt._round_rect(Rect2(7, 0, size.x - 14, size.y), 6), tint)
	draw_rect(Rect2(size.x - 23, 4, 16, size.y - 8), tint.darkened(.10))
	if vessel == "feeder":
		draw_arc(rim, 35, PI, TAU, 24, Color("714823"), 4., true)
	if _level > 0:
		_fill_glass()
	for a: float in [14., 76.]:
		draw_line(Vector2(a, 14), Vector2(a, size.y - 12), Color("ffffff61"), 5., true)
	draw_line(Vector2(20, 19), Vector2(20, 45), Color("ffffffcc"), 3., true)
	if heavy:
		_timber(base)
	else:
		_glass(rim, base, edge)
	_mark()
	if not words.is_empty():
		var font := UiStyle.font()
		var px := 26
		while px > 14 and font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > 141:
			px -= 1
		draw_string(font, base + Vector2(-73, 69), words, HORIZONTAL_ALIGNMENT_CENTER, 146, px, UiStyle.INK)


func _fill_glass() -> void:
	var ink: Color = FLUID.get(liquid, FLUID.water)
	var height := size.y * _level
	var top := size.y - height
	draw_rect(Rect2(7, top, size.x - 14, height), ink)
	draw_rect(Rect2(size.x - 23, top, 16, height), ink.darkened(.09))
	var at := Vector2(size.x * .5, top)
	draw_colored_polygon(BoardArt._ellipse(at, Vector2(38, minf(5, height))), ink.lightened(.32))
	draw_line(at + Vector2(-38, 0), at + Vector2(38, 0), ink.darkened(.38), 2., true)
	# A few glints in the water, or individual kernels in the birdseed.
	for j in (21 if liquid == "grain" else 5):
		var p := Vector2(22 + (j * 37) % 48, size.y - 11 - (j * 17) % 128)
		if p.y > top + 6:
			if liquid == "grain":
				draw_line(p, p + Vector2(-4 if j % 2 else 4, 5), CREAM if j % 3 else Color("ab591e"), 4., true)
			else:
				draw_circle(p, 1.8 + j % 3, Color("ffffff94"), true, -1., true)


func _timber(base: Vector2) -> void:
	var cask := vessel == "cask"
	var paint := Color("bb6834") if cask else Color("28735d")
	for side: int in [-1, 1]:
		var x := base.x + side * 42
		var curve := PackedVector2Array([Vector2(x, 0), Vector2(x + side * 7, 74), Vector2(x, size.y)])
		draw_polyline(curve, Color("6a3822"), 22, true)
		draw_polyline(curve, paint, 17, true)
		draw_polyline(curve, paint.lightened(.36), 4, true)
		if cask:
			for y in [27, 122]:
				BoardArt._fill(self, BoardArt._round_rect(Rect2(x - 11, y - 6, 22, 12), 2), INK)
				draw_circle(Vector2(x, y), 3, BRASS)
	BoardArt._fill(self, BoardArt._round_rect(Rect2(-11, -9, size.x + 22, 13), 5), paint)
	BoardArt._fill(self, BoardArt._round_rect(Rect2(-12, size.y - 9, size.x + 24, 14), 5), paint)
	draw_line(base + Vector2(-52, -6), base + Vector2(52, -6), BRASS, 3., true)
	if not cask:
		BoardArt._fill(self, BoardArt._ellipse(base - Vector2(0, 21), Vector2(9, 9)), Color("4f3825"))
		draw_line(base + Vector2(-65, -11), base + Vector2(65, -11), Color("8d4c28"), 6., true)


func _glass(rim: Vector2, base: Vector2, edge: Color) -> void:
	if vessel == "jar":
		for y in [-3, 5]:
			BoardArt._fill(self, BoardArt._round_rect(Rect2(7, y, size.x - 14, 9), 4), Color("9dcac9"))
		draw_line(Vector2(2, 14), Vector2(88, 14), Color("91511c"), 8., true)
		draw_line(Vector2(2, 13), Vector2(88, 13), BRASS, 4., true)
		if liquid == "honey":
			_honeycomb(rim + Vector2(0, 13))
		else:
			for j in range(1, 8):
				var tick := Vector2(7, size.y * j / 8.)
				draw_line(tick, tick + Vector2(12 if j%2 else 19, 0), edge, 1.8, true)
	if vessel == "bell":
		BoardArt._fill(self, BoardArt._ellipse(base, Vector2(47, 6)), BRASS)
		for j in 5:
			draw_line(base + Vector2(-22 + j * 11, -11), base + Vector2(-22 + j * 11, -23), Color("ffffffb5"), 3, true)
	var wide := 37 if vessel == "jar" else 45
	draw_colored_polygon(BoardArt._ellipse(rim, Vector2(wide, 7)), edge)
	draw_colored_polygon(BoardArt._ellipse(rim, Vector2(wide - 3, 4)), Color("fbfce1"))
	if vessel in ["jug", "cup", "bell"]:
		draw_line(Vector2(3, 8), Vector2(87, 8), BRASS, 4., true)
		draw_line(base + Vector2(-39, -9), base + Vector2(39, -9), edge, 5., true)
		draw_line(base + Vector2(-38, -4), base + Vector2(38, -4), BRASS, 3., true)


func _honeycomb(at: Vector2) -> void:
	var hex := PackedVector2Array()
	for i in 6:
		hex.append(at + Vector2.from_angle(i * TAU / 6.) * 12)
	BoardArt._fill(self, hex, BRASS)
	draw_circle(at, 5, CREAM, true, -1, true)


func _mark() -> void:
	var y := size.y * (1. - mark)
	var ink := Color("166544") if _right else Color("b53626")
	var a := Vector2(-6, y)
	var b := Vector2(size.x + 6, y)
	draw_line(a, b, Color("fff9d9"), 9., true)
	draw_line(a, b, ink, 5., true)
	if _right:
		draw_circle(b, 17., Color("ffffe9"), true, -1., true)
		draw_circle(b, 15., ink, true, -1., true)
		draw_polyline(PackedVector2Array([b + Vector2(-8, -1), b + Vector2(-2, 6), b + Vector2(9, -7)]), Color.WHITE, 4., true)
	elif _level > mark:
		for k in 3:
			draw_circle(Vector2(size.x + 5, 21 + k * 22), 5., FLUID.get(liquid, FLUID.water), true, -1., true)
