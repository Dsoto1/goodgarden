extends RefCounted
## The stall keeper's wares and equipment. Draw these behind the movable
## coins, in the same board coordinates as the places that accept them.

const INK := Color("513322")
const BLUE := Color("356479")
const CREAM := Color("fff2d1")
const SHADOW := Color("342016", 0.24)


static func _oval(ci: CanvasItem, at: Vector2, rx: float, ry: float, color: Color, tilt := 0.0) -> void:
	var pts := Transform2D(tilt, at) * BoardArt._ellipse(Vector2.ZERO, Vector2(rx, ry), 32)
	ci.draw_colored_polygon(pts, color)
	if color.a == 1.0:
		ci.draw_polyline(pts + PackedVector2Array([pts[0]]), color, 1.0, true)


static func _panel(ci: CanvasItem, r: Rect2, radius: float, color: Color) -> void:
	ci.draw_colored_polygon(BoardArt._round_rect(r, radius), color)


## A turned stoneware dish with a painted blue border and a warm ivory well.
static func dish(ci: CanvasItem, c: Vector2, r: float) -> void:
	ci.draw_circle(c + Vector2(8, 12), r + 3, SHADOW)
	ci.draw_circle(c + Vector2(0, 4), r + 2, Color("364849"))
	ci.draw_circle(c + Vector2(0, 3), r, Color("78908b"))
	ci.draw_circle(c, r, BLUE)
	ci.draw_circle(c, r - 5, Color("fbf1d5"))
	ci.draw_arc(c, r - 2, PI, 1.55 * PI, 30, Color("aaccca"), 2.5, true)
	ci.draw_arc(c, r - 25, 0, TAU, 80, BLUE, 2.5, true)
	# The leaves follow the curve of the lip.
	for i in 12:
		var a := TAU * i / 12
		var out := Vector2.from_angle(a)
		var at := c + out * (r - 15)
		ci.draw_circle(at, 3.4, Color("ce7847"))
		for side in [-1, 1]:
			_oval(ci, at + out.orthogonal() * 12 * side, 8, 3.2, BLUE, a + PI / 2 - side * 0.38)
	ci.draw_circle(c, r - 29, Color("d3c5aa"))
	ci.draw_circle(c + Vector2(1, 4), r - 33, Color("ede1c4"))
	ci.draw_circle(c + Vector2(2, 6), r - 37, Color("f9edcf"))
	ci.draw_arc(c, r - 30, 0.12 * PI, 0.69 * PI, 24, Color("fff9e3"), 4, true)


## The coins rest on deep green felt in a shallow oak tray.
static func tray(ci: CanvasItem, r: Rect2) -> void:
	_panel(ci, Rect2(r.position + Vector2(7, 11), r.size).grow(9), 16, SHADOW)
	BoardArt._fill(ci, BoardArt._round_rect(r.grow(9), 16), Color("7b492b"), 3)
	_panel(ci, Rect2(r.position - Vector2(0, 3), r.size).grow(6), 13, Color("db995b"))
	_panel(ci, r.grow(-4), 10, Color("784227"))
	_panel(ci, r.grow(-8), 9, Color("274e48"))
	_panel(ci, Rect2(r.position + Vector2(10, 14), r.size - Vector2(20, 23)), 8, Color("38685b"))
	for y in [r.position.y - 5, r.end.y - 2]:
		ci.draw_line(Vector2(r.position.x + 12, y), Vector2(r.end.x - 12, y), Color("ffcc87"), 2)
		for x in [r.position.x + 4, r.end.x - 4]:
			ci.draw_circle(Vector2(x, y + 3), 4, INK)
			ci.draw_circle(Vector2(x, y + 2), 2.8, Color("f5c16c"))
	for y in [r.position.y + 19, r.end.y - 16]:
		ci.draw_dashed_line(Vector2(r.position.x + 22, y), Vector2(r.end.x - 22, y), Color("87ad8d"), 1.8, 6)


## A stitched linen square keeps each food separate from the work area.
static func display(ci: CanvasItem, item: Dictionary) -> void:
	if item.is_empty():
		return
	var cloth := Rect2(64, 53, 386, 300)
	_panel(ci, Rect2(cloth.position + Vector2(5, 8), cloth.size), 18, SHADOW)
	BoardArt._fill(ci, BoardArt._round_rect(cloth, 18), Color("fff3d6"))
	for side in [cloth.position.x + 21, cloth.end.x - 21]:
		for offset in [-7, 7]:
			ci.draw_line(Vector2(side + offset, 57), Vector2(side + offset, 349), Color("c47660"), 3)
		ci.draw_line(Vector2(side, 55), Vector2(side, 351), Color("b75c4c"), 6)
	for y in [66, 340]:
		ci.draw_dashed_line(Vector2(98, y), Vector2(416, y), Color("bb896a"), 2, 6)
	var name := str(item["item"])
	var icon := str(item.get("icon", name))
	var center := Vector2(200, 180)
	_oval(ci, center + Vector2(4, 72), 83, 15, Color("673811", 0.14))
	match icon:
		"bun":
			_bun(ci, center)
		"egg":
			if name == "egg":
				_egg(ci, center, 55, Color("f1c994"), -0.2)
			else:
				_eggs(ci, center, name == "basket of eggs")
		"jam":
			_jar(ci, center, name.contains("honey"))
		"fish":
			_fish(ci, center, name)
		"flag", "box":
			_textiles(ci, center, name)
		"seedling", "nut":
			_produce(ci, center, name)
		"pie":
			_cake(ci, center, name == "whole cake")
		_:
			# Use the same produce as the food boards when available.
			var food := "loaf_long" if icon == "bread" else icon
			if name == "pretzel":
				food = "pretzel"
			var rect := Rect2(center - Vector2(76, 76), Vector2(152, 152))
			if PieceArt.sprite(food):
				PieceArt.draw_at(ci, food, rect)
			else:
				Icon.draw(ci, icon, rect)
	_price_tag(ci, int(item["price"]))
	ci.draw_string(UiStyle.font(), Vector2(94, 314), TranslationServer.translate(name), HORIZONTAL_ALIGNMENT_CENTER, 326, 34, INK)


## A tied price ticket. The dots stay grouped in fives for beginning readers.
static func _price_tag(ci: CanvasItem, price: int) -> void:
	var tag := Rect2(306, 113, 104, 148)
	_panel(ci, Rect2(tag.position + Vector2(4, 6), tag.size), 10, SHADOW)
	BoardArt._fill(ci, BoardArt._round_rect(tag, 10), Color("eac887"))
	_panel(ci, tag.grow(-5), 7, Color("fffaf0"))
	ci.draw_circle(Vector2(358, 130), 8, Color("cf9954"))
	ci.draw_circle(Vector2(358, 130), 5, INK)
	ci.draw_arc(Vector2(342, 107), 26, PI * 0.28, PI * 2.1, 28, INK, 5, true)
	ci.draw_arc(Vector2(342, 106), 26, PI * 0.28, PI * 2.1, 28, Color("dba75d"), 2.5, true)
	ci.draw_string(UiStyle.font(), Vector2(306, 202), str(price), HORIZONTAL_ALIGNMENT_CENTER, tag.size.x, 68, INK)
	for k in price:
		var row := k / 5
		var count := mini(price - row * 5, 5)
		var p := Vector2(358 + (k % 5 - (count - 1) * 0.5) * 17, 221 + row * 16)
		ci.draw_circle(p, 5.8, Color("ac352a"))


## Baked crust, three floury scores, and sesame seeds.
static func _bun(ci: CanvasItem, c: Vector2) -> void:
	_oval(ci, c + Vector2(2, 29), 87, 50, SHADOW)
	_oval(ci, c + Vector2(0, 14), 91, 62, INK)
	_oval(ci, c + Vector2(0, 14), 88, 59, Color("a94d1e"))
	_oval(ci, c + Vector2(-2, 8), 86, 59, Color("d67529"))
	_oval(ci, c + Vector2(-5, 2), 82, 56, Color("ed9a37"))
	_oval(ci, c + Vector2(-10, -8), 71, 43, Color("f5b44c"))
	_oval(ci, c + Vector2(-21, -20), 52, 28, Color("ffd77e"))
	for i in 3:
		var p := c + Vector2((i - 1) * 39, -7 + abs(i - 1) * 6)
		var length := 43 if i == 1 else 31
		_oval(ci, p, 11, length, Color("b9521e"), 0.54)
		_oval(ci, p + Vector2(3, 3), 9, length - 2, Color("fff0b9"), 0.54)
		_oval(ci, p + Vector2(6, 5), 5, length - 7, Color("eaa244"), 0.54)
	for p in [Vector2(-69, -8), Vector2(-60, -20), Vector2(-48, -25), Vector2(21, 31), Vector2(-17, 39), Vector2(54, 16), Vector2(65, 8), Vector2(56, 28)]:
		_oval(ci, c + p, 4, 2.4, Color("fff1b9"), p.x * 0.07)


## A preserve jar with a gingham cap, paper label and reflected light.
static func _jar(ci: CanvasItem, c: Vector2, honey: bool) -> void:
	var glass := Rect2(c - Vector2(62, 57), Vector2(124, 142))
	BoardArt._fill(ci, BoardArt._round_rect(glass, 22), Color("c4d4c9"), 3)
	_panel(ci, glass.grow(-5), 18, Color("a05715" if honey else "751c31"))
	_panel(ci, Rect2(c - Vector2(54, 44), Vector2(94, 111)), 16, Color("ed9a1d" if honey else "bd3042"))
	_oval(ci, c + Vector2(-47, 7), 5, 49, Color("fffafa", 0.53))
	_oval(ci, c + Vector2(-38, -30), 2, 13, Color("fffafa", 0.76))
	_oval(ci, c + Vector2(47, 29), 3, 26, Color("fffafa", 0.25))
	_oval(ci, c + Vector2(0, 23), 40, 33, Color("dda057"))
	_oval(ci, c + Vector2(0, 23), 37, 30, CREAM)
	if honey:
		_oval(ci, c + Vector2(0, 23), 20, 14, Color("f1b72f"))
		for x in [-8, 5]:
			ci.draw_line(c + Vector2(x, 10), c + Vector2(x, 36), INK, 5, true)
		for x in [-9, 9]:
			_oval(ci, c + Vector2(x, 7), 6, 10, BLUE, x * 0.07)
	else:
		for x in [-9, 9]:
			var berry := c + Vector2(x, 28 - x * 0.25)
			_oval(ci, berry, 12, 13, Color("962333"))
			ci.draw_circle(berry - Vector2(2, 3), 9, Color("dc3840"))
			ci.draw_circle(berry - Vector2(6, 5), 3, Color("ffd4bc"))
			_oval(ci, c + Vector2(x, 9), 10, 5, Color("537445"), -x * 0.07)
	var lid := Rect2(c - Vector2(68, 84), Vector2(136, 43))
	BoardArt._fill(ci, BoardArt._round_rect(lid, 12), Color("fff0ce"))
	var check := Color("bf3633", 0.57)
	for x in range(-56, 65, 20):
		ci.draw_line(c + Vector2(x, -82), c + Vector2(x, -42), check, 10)
	for y in [-74, -52]:
		ci.draw_line(c + Vector2(-66, y), c + Vector2(66, y), check, 11)
	ci.draw_line(c + Vector2(-69, -60), c + Vector2(69, -60), INK, 6)
	ci.draw_line(c + Vector2(-69, -61), c + Vector2(69, -61), Color("ffd48c"), 3)


static func _egg(ci: CanvasItem, c: Vector2, r: float, color: Color, angle: float) -> void:
	# Narrow towards the top, full at the base.
	var shell := PackedVector2Array()
	for k in 40:
		var a := TAU * k / 40.0
		shell.append(c + Vector2(cos(a) * (1.0 + 0.14 * sin(a)), sin(a) * 1.42).rotated(angle) * r)
	BoardArt._fill(ci, shell, color.darkened(0.15))
	_oval(ci, c - Vector2(0.12, 0.16) * r, r * 0.83, r * 1.15, color, angle)
	_oval(ci, c - Vector2(0.33, 0.68) * r, r * 0.26, r * 0.42, Color("fffcef", 0.66), angle + 0.28)
	for p in [Vector2(0.45, 0.37), Vector2(0.24, 0.62), Vector2(0.56, 0.68), Vector2(-0.59, -0.22)]:
		ci.draw_circle(c + p * r, r * 0.052, Color("925332", 0.55))


## A little sage pulp carton or a wicker market basket.
static func _eggs(ci: CanvasItem, c: Vector2, basket: bool) -> void:
	var box := Rect2(c + Vector2(-91, -10), Vector2(182, 82))
	if basket:
		ci.draw_arc(c, 74, PI, TAU, 36, INK, 13, true)
		ci.draw_arc(c, 74, PI, TAU, 36, Color("e5a15e"), 8, true)
		BoardArt.basket(ci, Rect2(c - Vector2(95, 38), Vector2(190, 120)))
	else:
		var lid := Rect2(c - Vector2(89, 71), Vector2(178, 100))
		BoardArt._fill(ci, BoardArt._round_rect(lid, 19), Color("abc3ab"))
		_panel(ci, lid.grow(-10), 12, Color("789482"))
		_panel(ci, Rect2(lid.position + Vector2(13, 15), lid.size - Vector2(26, 30)), 11, Color("92ae97"))
		BoardArt._fill(ci, BoardArt._round_rect(box, 10), Color("527563"))
	for row in 2:
		for col in 3:
			var p := c + Vector2((col - 1) * (50 + row * 6), -21 + row * 28)
			_egg(ci, p, 26, Color("f5cf98" if (col + row) % 2 else "fff2d5"), (p.x - c.x) * 0.005)
	if basket:
		_oval(ci, c + Vector2(0, 25), 90, 14, Color("ae6737"))
		_oval(ci, c + Vector2(0, 21), 91, 9, Color("dda15f"))
	else:
		BoardArt._fill(ci, BoardArt._round_rect(Rect2(box.position + Vector2(-3, 27), Vector2(188, 20)), 6), Color("c6d8b9"))
		for x in [-58, 0, 58]:
			_panel(ci, Rect2(c + Vector2(x - 25, 30), Vector2(50, 40)), 9, Color("93b399"))
			_panel(ci, Rect2(c + Vector2(x - 21, 32), Vector2(8, 33)), 4, Color("bed4ac"))


## Keep a pair distinct from the single fish. The harbour stall also
## sells a whole catch in a woven basket and a smaller smoked fish.
static func _fish(ci: CanvasItem, c: Vector2, name: String) -> void:
	var basket := name == "basket of fish"
	var count := 3 if basket else (2 if name == "two fish" else 1)
	var scale := 0.72 if name == "little fish" else (1.08 if name == "big fish" else 0.95)
	var back := Color("ba602b") if name == "smoked fish" else BLUE
	if basket:
		BoardArt.basket(ci, Rect2(c + Vector2(-94, 0), Vector2(188, 87)))
	for i in count:
		var p := c + Vector2(-12, -62 + i * 32 if basket else (i - (count - 1) * 0.5) * 66)
		var tail := PackedVector2Array([Vector2(46, 0), Vector2(90, -25), Vector2(83, 0), Vector2(90, 25)])
		BoardArt._fill(ci, Transform2D(0.0, Vector2.ONE * scale, 0.0, p) * tail, back)
		_oval(ci, p - Vector2(0, 22) * scale, 21 * scale, 9 * scale, back, 0.25)
		_oval(ci, p, 69 * scale, 28 * scale, back)
		_oval(ci, p + Vector2(-2, 5) * scale, 64 * scale, 21 * scale, Color("efb870" if name == "smoked fish" else "8ec5bc"))
		_oval(ci, p + Vector2(-5, 13) * scale, 50 * scale, 11 * scale, CREAM)
		_oval(ci, p + Vector2(0, 7) * scale, 15 * scale, 6 * scale, back, 0.3)
		var eye := p - Vector2(44, 6) * scale
		ci.draw_circle(eye, 8 * scale, CREAM)
		ci.draw_circle(eye, 5 * scale, INK)
		ci.draw_circle(eye - Vector2(1, 1), 1.6, Color.WHITE)
		for k in 5:
			ci.draw_arc(p + Vector2(k * 11 - 19, -7) * scale, 7 * scale, -1.1, 1.1, 9, CREAM, 1.7, true)
	if basket:
		_oval(ci, c + Vector2(0, 23), 92, 9, Color("d8954e"))


static func _textiles(ci: CanvasItem, c: Vector2, name: String) -> void:
	if name == "rope":
		for i in 4:
			var p := c + Vector2(-14 + i * 10, -11 + i * 8)
			ci.draw_arc(p, 58, 0, TAU, 50, INK, 16, true)
			ci.draw_arc(p, 58, 0, TAU, 50, Color("d99a50"), 12, true)
			for k in 20:
				var axis := Vector2.from_angle(k * TAU / 20.0)
				ci.draw_line(p + axis * 52, p + axis.rotated(0.12) * 64, Color("f8cd86"), 3, true)
		_panel(ci, Rect2(c + Vector2(-5, -78), Vector2(25, 49)), 7, BLUE)
		return
	if name == "ribbon":
		for side in [-1, 1]:
			var offset := Vector2(side * 43, -19)
			ci.draw_line(c, c + Vector2(side * 36, 64), Color("a02f3d"), 29, true)
			_oval(ci, c + offset, 46, 31, Color("c74144"), -side * 0.32)
			_oval(ci, c + offset + Vector2(0, 11), 35, 17, Color("8a2838"), -side * 0.25)
		_panel(ci, Rect2(c - Vector2(20, 27), Vector2(40, 45)), 11, Color("e3654c"))
		return
	var scarf := name == "warm scarf"
	var dye := Color("a33438") if scarf else BLUE
	for row in 3:
		var at := c + Vector2(-78 + row * 3, 21 - row * 34)
		BoardArt._fill(ci, BoardArt._round_rect(Rect2(at, Vector2(156, 44)), 15), dye.lightened(row * 0.12))
		for x in [20, 30, 125, 135]:
			ci.draw_line(at + Vector2(x, 0), at + Vector2(x, 44), CREAM, 4)
	if scarf:
		for n in 8:
			ci.draw_line(c + Vector2(74, n * 5 - 41), c + Vector2(92, n * 6 - 36), dye, 4, true)


static func _produce(ci: CanvasItem, c: Vector2, name: String) -> void:
	if name == "tray of seedlings":
		for x in [-56, 0, 56]:
			var stem := c + Vector2(x, -58 + abs(x) * 0.4)
			ci.draw_line(stem, c + Vector2(x, 20), Color("3e6541"), 5)
			for side in [-1, 1]:
				_oval(ci, stem + Vector2(15 * side, 0), 21, 10, Color("6e9a48"), 0.64 * side)
			BoardArt.pot(ci, Rect2(c + Vector2(x - 27, -12), Vector2(54, 75)))
		BoardArt.wood_box(ci, Rect2(c + Vector2(-80, 38), Vector2(160, 24)))
		return
	BoardArt.sack(ci, Rect2(c - Vector2(73, 58), Vector2(146, 134)))
	_oval(ci, c - Vector2(0, 34), 64, 17, Color("7a4327"))
	if name == "spice":
		_oval(ci, c - Vector2(0, 44), 57, 25, Color("c35f25"))
		_oval(ci, c - Vector2(8, 53), 41, 15, Color("e99732"))
	else:
		for i in 5:
			var at := c + Vector2((i - 2) * 20, -46 - (i % 2) * 17)
			_oval(ci, at, 16, 22, Color("874523"), -0.4)
			_oval(ci, at - Vector2(1, 2), 13, 19, Color("c87b3d"), -0.4)
	_oval(ci, c + Vector2(0, 12), 31, 23, BLUE)
	for side in [-1, 1]:
		_oval(ci, c + Vector2(11 * side, 11), 13, 6, CREAM, side * -0.68)


static func _cake(ci: CanvasItem, c: Vector2, whole: bool) -> void:
	if whole:
		PieceArt.draw_at(ci, "cake", Rect2(c - Vector2(73, 73), Vector2(146, 146)))
		return
	var side := Rect2(c + Vector2(-73, -14), Vector2(146, 80))
	BoardArt._fill(ci, BoardArt._round_rect(side, 8), Color("d79550"))
	for y in [0, 32]:
		ci.draw_rect(Rect2(c + Vector2(-73, y), Vector2(146, 19)), Color("ffdc96"))
		ci.draw_rect(Rect2(c + Vector2(-73, y + 19), Vector2(146, 9)), Color("bc3a4a"))
	BoardArt._fill(ci, PackedVector2Array([c + Vector2(-76, -12), c + Vector2(61, -55), c + Vector2(75, -12)]), CREAM)
	ci.draw_circle(c + Vector2(41, -49), 19, Color("a52135"))
	ci.draw_circle(c + Vector2(34, -56), 5, Color("fc9581"))
	_oval(ci, c + Vector2(26, -73), 19, 8, Color("537445"), 0.44)
