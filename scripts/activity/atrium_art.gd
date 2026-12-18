extends RefCounted
## Cloth cutouts behind the movable wooden figures. The scenery has no input or
## independent clock. Light changes only as the child turns a page.

const CREAM := Color("fff2c9")
const INK := Color("1a2e48")
const GREEN := Color("78994f")
const HONEY := Color("efb458")
const GOLD := Color("ffd889")
const SAND := Color("d39f6d")
const CYPRESS := Color("27615a")

var canvas: CanvasItem
var story: String
var light: float


func paint(item: CanvasItem, cfg: Dictionary, id: String, value: float) -> void:
	canvas = item
	story = id
	light = value
	_background()
	var road := PackedVector2Array()
	for point: Array in cfg.get("road", []):
		road.append(Vector2(point[0], point[1]))
	if road.size() > 1:
		_road(road)
	for place: Dictionary in cfg.get("places", []):
		var xy: Array = place.get("pos", [0, 0])
		var p := Vector2(xy[0], xy[1])
		var kind: String = place.get("kind", "city")
		match kind:
			"city", "inn", "house": _village(p, kind)
			"field", "rocks", "thorns": _soil(p, kind)
			"hills": _hills(p)
			"fold": _fold(p)
			"pasture": _meadow(p, 146)
			"sea":
				if story == "creation":
					_creation()
				else:
					_lake(p, light if story == "calming_storm" else 0.0)
			"hillside":
				_water(p + Vector2(175, -34), 170, 44, 0)
				_meadow(p + Vector2(-42, 16), 312)
			"tomb": _tomb(p)
		_label(p, kind, str(place.get("label", "")))


func _label(p: Vector2, kind: String, caption: String) -> void:
	if caption.is_empty():
		return
	var text := canvas.tr(caption)
	var y := p.y + 58
	match kind:
		"label": y = p.y + 30
		"inn": y = p.y - 55
		"fold", "pasture": y = p.y + 114
		"hills": y = p.y + 85
		"field", "rocks", "thorns": y = minf(p.y + 80, 362)
		"sea":
			y = p.y - 78
			if story == "fishers":
				p.x -= 67
		"hillside", "tomb": y = p.y - 99
	if story == "noah":
		p.x += 34
		y -= 8
	if story == "leaven":
		y = p.y + 215
	var font := UiStyle.font()
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 8
	var at := Vector2(clampf(p.x - w * 0.5, 36, 964 - w), y)
	canvas.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, w, 19, 5, INK)
	canvas.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, w, 19, CREAM)


# Every patch has a cast shadow, a brighter nap along the top, and a fine cut edge.
func _patch(points: PackedVector2Array, tint: Color, seam := false) -> void:
	var top := points[0].y
	var bottom := top
	for p in points:
		top = minf(top, p.y)
		bottom = maxf(bottom, p.y)
	var colors := PackedColorArray()
	for p in points:
		colors.append(tint.lightened(0.16).lerp(tint.darkened(0.13), inverse_lerp(top, bottom, p.y)))
	canvas.draw_colored_polygon(Transform2D(0, Vector2(1.5, 4)) * points, Color(INK, tint.a * 0.5))
	canvas.draw_polygon(points, colors)
	var loop := points + PackedVector2Array([points[0]])
	canvas.draw_polyline(loop, tint.lightened(0.34), 1.4, true)
	if seam:
		var centroid := Vector2.ZERO
		for v in points:
			centroid += v
		centroid /= points.size()
		var inset := PackedVector2Array()
		for v in loop:
			inset.append(v.move_toward(centroid, 6))
		_stitch(inset, Color(CREAM, tint.a * 0.65))


func _stitch(line: PackedVector2Array, color: Color) -> void:
	var dashes := PackedVector2Array()
	var start := 2.0
	for i in range(1, line.size()):
		var a := line[i - 1]
		var b := line[i]
		var length := a.distance_to(b)
		while start < length:
			dashes.append(a.move_toward(b, start))
			dashes.append(a.move_toward(b, start + 4.5))
			start += 9
		start -= length
	if not dashes.is_empty():
		canvas.draw_multiline(dashes, color, 1.4, true)


func _oval(p: Vector2, rx: float, ry: float, color: Color) -> void:
	canvas.draw_colored_polygon(BoardArt._ellipse(p, Vector2(rx, ry)), color)


func _road(points: PackedVector2Array) -> void:
	canvas.draw_polyline(Transform2D(0, Vector2(1, 4)) * points, Color(INK, 0.52), 40, true)
	canvas.draw_polyline(points, Color("aa7053"), 40, true)
	canvas.draw_polyline(points, Color("deb47d"), 36, true)
	canvas.draw_polyline(points, Color("f3d59d"), 25, true)
	for y: int in [-15, 15]:
		_stitch(Transform2D(0, Vector2(0, y)) * points, CREAM)
	for i in range(1, points.size()):
		var count := floori(points[i - 1].distance_to(points[i]) / 28)
		for j in count:
			var p := points[i - 1].lerp(points[i], (j + 0.4) / count)
			_oval(p + Vector2(0, sin(j * 83.0) * 8), 3.5, 1.6, Color("cea26b"))


func _glow(p: Vector2, radius: float, strength: float) -> void:
	if strength <= 0:
		return
	for k in 24:
		var size := radius * (1 - k / 25.0)
		_oval(p, size, size * 0.62, Color(GOLD, 0.033 * strength))


func _stars(x: float, y: float, width: float, strength := 1.0) -> void:
	for i in 24:
		var p := Vector2(x + (i + 0.5) * width / 24, y + sin(i * 31.99) * 19 + cos(i * 8.0) * 13)
		var col := Color(CREAM if i % 2 else GOLD, strength)
		canvas.draw_circle(p, 1.5, col, true, -1, true)
		if i % 4 == 0:
			canvas.draw_line(p - Vector2(0, 5), p + Vector2(0, 5), col, 1.4, true)
			canvas.draw_line(p - Vector2(3, 0), p + Vector2(3, 0), col, 1.4, true)


func _ridge(base: Vector2, width: float, height: float, color: Color) -> void:
	var edge := PackedVector2Array()
	for j in 49:
		var t := j / 48.0
		var y := -sin(PI * t) * (0.74 + 0.23 * sin(8 * t) + 0.12 * cos(t * 22))
		edge.append(base + Vector2(width * (t - 0.5), height * y))
	for j in range(1, 16):
		var t := j / 16.0
		edge.append(base + Vector2(width * (0.5 - t), sin(t * PI) * height * 0.27))
	_patch(edge, color)


func _trees(p: Vector2, size := 1.0) -> void:
	for i in 3:
		var root := p + Vector2(18 * i, 3 * (i % 2)) * size
		var h := (50 + (i % 2) * 29 - i * 5) * size
		_oval(root, 13 * size, 3 * size, Color(INK, 0.36))
		canvas.draw_line(root, root - Vector2(0, 17 * size), Color("7c553c"), 4 * size)
		var peak := root - Vector2(0, h * 0.56)
		_patch(BoardArt._ellipse(peak, Vector2(11 * size, h * 0.44)), CYPRESS if i != 1 else Color("3e775c"))
		canvas.draw_arc(peak, 6 * size, 2.9, 4.2, 9, Color("9fb976"), 2 * size, true)


func _flowers(p: Vector2, bloom := CREAM) -> void:
	for i in 3:
		var start := p + Vector2(i * 6, 0)
		var tip := start + Vector2(i * 3 - 3, -10 - int(i == 1) * 6)
		canvas.draw_line(start, tip, Color("c2cb76"), 2.1, true)
		if i != 2:
			canvas.draw_circle(tip, 3.4, bloom, true, -1, true)
			canvas.draw_circle(tip, 1.6, HONEY, true, -1, true)


func _background() -> void:
	match story:
		"nativity":
			_stars(179, 80, 766)
			var glory := maxf(0, (light - 0.4) / 0.6)
			_glow(Vector2(470, 243), 93, minf(1, light * 2.5) - 0.42 * glory)
			_glow(Vector2(800, 126), 143, glory)
			for i in 17:
				var ray := Vector2.from_angle(i * TAU / 17.0)
				var p := Vector2(800, 115)
				canvas.draw_line(p + ray * 39, p + ray * (77 - i % 2 * 16), Color(GOLD, 0.78 * glory), 2, true)
		"noah":
			_ridge(Vector2(460, 237), 681, 141, Color("7f8d76"))
			_ridge(Vector2(509, 263), 869, 76, Color("af9c5c"))
			_trees(Vector2(319, 220))
			_flowers(Vector2(287, 243))
		"empty_tomb":
			_glow(Vector2(130, 96), 89, light)
			_ridge(Vector2(328, 216), 530, 112, Color("566e86").lerp(Color("c59273"), light))
			_ridge(Vector2(252, 233), 401, 70, CYPRESS.lerp(GREEN, light))
			_trees(Vector2(300, 217))
			_flowers(Vector2(145, 230))
		"forgiving_father":
			_glow(Vector2(151, 120), 111, light)
		"good_samaritan":
			_ridge(Vector2(559, 164), 413, 56, Color("a57058"))
			_ridge(Vector2(266, 226), 352, 63, SAND)
			_trees(Vector2(653, 167), 0.68)
		"zacchaeus":
			_ridge(Vector2(620, 173), 633, 98, Color("bd895a"))
			_ridge(Vector2(457, 182), 394, 89, Color("aca051"))
			_trees(Vector2(367, 162))
			_flowers(Vector2(671, 171))
		"jesus_and_children":
			_ridge(Vector2(522, 166), 692, 105, Color("698886"))
			_ridge(Vector2(685, 173), 485, 77, GREEN)
			_ridge(Vector2(362, 180), 326, 62, Color("b5aa60"))
			_trees(Vector2(339, 160), 1.17)
			_trees(Vector2(739, 157), 0.8)
			_flowers(Vector2(305, 166))
			_flowers(Vector2(808, 164), Color("ff9285"))
		"mustard_seed":
			_ridge(Vector2(470, 210), 750, 131, Color("ac9b51"))
			for x: int in [247, 703]:
				_ridge(Vector2(x, 222), 369, 94, GREEN)
				_trees(Vector2(x - 22, 194), 1.33)
				_flowers(Vector2(x + 35, 216))
				_flowers(Vector2(x - 75, 212), Color("fc9a78"))
		"good_shepherd", "lost_sheep":
			_ridge(Vector2(458, 198), 672, 123, Color("648883"))
			_ridge(Vector2(418, 220), 622, 104, Color("95a35c"))
			_trees(Vector2(408, 179), 1.12)
			_flowers(Vector2(456, 207))


func _rain(left: int, width: int, y: int, opacity: float) -> void:
	for i in 54:
		var p := Vector2(left + i * width / 54.0, y + 34 * sin(14.61 * i))
		canvas.draw_line(p, p + Vector2(-6, 18), Color("b7e1ff", opacity * 0.47), 1.8, true)


func _water(p: Vector2, rx: float, ry: float, wind: float, opacity := 1.0) -> void:
	var edge := BoardArt._ellipse(p, Vector2(rx, ry), 80)
	for i in edge.size():
		edge[i].y += sin(i * 1.2) * (2 + 4 * wind)
	_patch(edge, Color(Color("3e9faa").lerp(Color("204969"), wind), opacity), true)
	for i in 3:
		var y := (i - 1) * 0.45 * ry
		var pts := PackedVector2Array()
		for j in 97:
			var x := (j / 48.0 - 1.0) * rx * (0.72 if i != 1 else 0.88)
			var crest := 1 - absf(sin(x / 16.0 + i))
			pts.append(p + Vector2(x, y + sin(x / 28 + i) * 3 - crest * (3 + 14 * wind)))
		canvas.draw_polyline(pts, Color(INK, 0.23 * opacity), 5, true)
		_stitch(pts, Color("b1e7dc", 0.9 * opacity))
		for j in range(7 + 4 * i, 94, 23):
			canvas.draw_polyline(pts.slice(j, j + 5), Color(CREAM, 0.81 * opacity), 2.2, true)


func _lake(p: Vector2, wind: float) -> void:
	# The fishers stand on the left shore. The storm happens out on the water.
	var mid := p + Vector2(-67, 22) if story == "fishers" else p
	var sun := mid + Vector2(-214, -87)
	_glow(sun, 75, 1 - wind)
	if story == "calming_storm":
		_stars(mid.x - 157, mid.y - 111, 381, 1 - wind)
	_oval(sun, 24, 24, Color(GOLD, 1 - wind))
	_ridge(mid + Vector2(-176, -39), 418, 61, Color("af8a78").lerp(INK, wind))
	_ridge(mid + Vector2(211, -34), 291, 74, Color("6f8890").lerp(INK, wind))
	_patch(BoardArt._ellipse(mid + Vector2(0, 39), Vector2(396, 57), 56), Color("deaf76").lerp(Color("948378"), wind), true)
	_water(mid, 379, 71, wind)
	for x: int in [-334, 320]:
		var q := mid + Vector2(x, 55)
		for i in 5:
			var tip := q + Vector2((i - 2) * 11, -18 - sin(i * 2.0) * 12)
			canvas.draw_line(q, tip, GREEN, 4, true)
			canvas.draw_line(tip, tip + Vector2(1, -12), GOLD, 4, true)
		_oval(q, 19, 5, SAND)
	if wind > 0:
		_rain(int(mid.x) - 308, 615, int(mid.y) - 98, wind)


func _creation() -> void:
	var dawn := minf(1, light)
	var land := clampf(light - 2, 0, 1)
	_glow(Vector2(120, 128), 82, dawn)
	if light > 1:
		_ridge(Vector2(553, 169), 742, 114, Color("80c3d3", minf(1, light - 1) * 0.71))
	_water(Vector2(493, 199), 399, 75, 1 - dawn)
	if land > 0:
		_ridge(Vector2(752, 257), 361, 149, Color("849b59", land))
		_ridge(Vector2(268, 250), 298, 101, Color("89ae53", land))
	if light > 3:
		_stars(368, 74, 508, light - 3)


func _meadow(p: Vector2, rx: float) -> void:
	var bank := BoardArt._ellipse(p, Vector2(rx, 75), 56)
	for i in bank.size():
		bank[i].y += 6 * sin(i * 0.44)
	_patch(bank, GREEN.lightened(0.08), true)
	_ridge(p + Vector2(-0.29 * rx, -26), rx * 1.38, 64, Color("9daf54"))
	_trees(p + Vector2(-rx * 0.7, -29), 0.85)
	if story != "five_thousand":
		var pool := p + Vector2(rx * 0.65, -32)
		_patch(BoardArt._ellipse(pool, Vector2(38, 15)), Color("529cbe"))
		canvas.draw_arc(pool + Vector2(2, -12), 14, 0.84, 2.2, 10, CREAM, 2, true)
	for i in 14:
		var q := p + Vector2((i - 6.5) * rx * 0.125, 23 * sin(i * 8.45) + 20)
		if i % 3 == 0:
			_flowers(q, GOLD if i == 6 else CREAM)
		else:
			for j in 3:
				canvas.draw_line(q, q + Vector2((j - 1) * 6, -11 + (j % 2) * 4), Color("517340"), 2.5, true)


func _fold(p: Vector2) -> void:
	_patch(BoardArt._ellipse(p, Vector2(107, 63), 44), Color("8c9152"))
	for i in 28:
		var a := TAU * i / 28
		if i in [6, 7, 8]:
			continue
		var at := p + Vector2(cos(a) * 103, sin(a) * 59)
		_patch(BoardArt._round_rect(Rect2(at - Vector2(11, 13), Vector2(21, 17)), 5), Color("d1bea3") if i % 3 else SAND)
	for x: int in [-31, 31]:
		_patch(BoardArt._round_rect(Rect2(p + Vector2(x - 6, 32), Vector2(12, 33)), 3), Color("99603e"))
	_flowers(p + Vector2(-78, 56))


func _hills(p: Vector2) -> void:
	var shade := Color("998471")
	_patch(PackedVector2Array([p + Vector2(-128, 38), p + Vector2(-76, -22), p + Vector2(-53, -42), p + Vector2(-23, -12), p + Vector2(21, -63), p + Vector2(60, -44), p + Vector2(126, 44)]), shade, true)
	_ridge(p + Vector2(-34, 46), 201, 80, SAND)
	_ridge(p + Vector2(46, 52), 184, 57, Color("9b955b"))
	_flowers(p + Vector2(75, 45), GOLD)
	if story == "noah" and light > 0:
		var rain := maxf(0, (light - 0.55) / 0.45)
		_water(Vector2(495, 234 - light * 27), 444, 45 + light * 70, rain, minf(1, light * 1.45))
		_rain(138, 800, 76, rain)


func _soil(p: Vector2, kind: String) -> void:
	var wide := story == "mustard_seed"
	var rx := 157 if wide else 107
	var ry := 39 if story == "forgiving_father" else 53
	_patch(BoardArt._round_rect(Rect2(p - Vector2(rx, ry), Vector2(2 * rx, 2 * ry)), 25), Color("a26341"), true)
	for i in 5:
		var y := p.y + ry * (i - 2) * 0.31
		var row := PackedVector2Array([Vector2(p.x - rx + 15, y), Vector2(p.x + rx - 15, y)])
		canvas.draw_polyline(row, Color("784632"), 5, true)
		_stitch(row, SAND)
	if kind == "rocks":
		for v: Vector3 in [Vector3(-79, 1, 14), Vector3(-56, 18, 21), Vector3(-37, -25, 11), Vector3(45, 15, 20), Vector3(74, -6, 14), Vector3(78, 22, 9)]:
			var rock := p + Vector2(v.x, v.y)
			_patch(BoardArt._ellipse(rock, Vector2(v.z, 0.83 * v.z), 9), Color("ab9784"))
			canvas.draw_arc(rock, v.z * 0.55, 3.31, 4.8, 8, CREAM, 2, true)
	elif kind == "thorns":
		for i in 5:
			var c := p + Vector2(i * 36 - 72, cos(i * PI) * 15 - 4)
			_patch(BoardArt._ellipse(c, Vector2(30, 27), 12), Color("506734"))
			for j in 11:
				var d := Vector2.from_angle(TAU * j / 11 + i)
				canvas.draw_line(c + d * 12, c + d * 37, Color("354631"), 3, true)
				canvas.draw_line(c + d * 24, c + d.rotated(0.3) * 29, Color("354631"), 2, true)
	elif wide:
		_flowers(p + Vector2(rx - 6, 35))
		_flowers(p + Vector2(-rx, 44))


func _arch(p: Vector2, radius: float, height: float, color: Color) -> void:
	canvas.draw_circle(p, radius, color, true, -1, true)
	canvas.draw_rect(Rect2(p - Vector2(radius, 0), Vector2(2 * radius, height)), color)


func _tomb(p: Vector2) -> void:
	_ridge(p + Vector2(0, 46), 301, 144, Color("9b846f"))
	_trees(p + Vector2(-120, 16), 0.92)
	_patch(BoardArt._round_rect(Rect2(p - Vector2(70, 55), Vector2(144, 107)), 35), Color("cbac84"), true)
	# The round stone is centred at p + (0, 25) on the opening page.
	_arch(p + Vector2(0, 20), 30, 25, Color("976b4a"))
	_arch(p + Vector2(0, 23), 18, 15, Color("2b2c3c"))
	_flowers(p + Vector2(-86, 53))
	_flowers(p + Vector2(60, 53))
	_flowers(p + Vector2(96, 45), GOLD)


func _village(p: Vector2, kind: String) -> void:
	if story == "leaven":
		_kitchen(p)
		return
	var city := kind == "city"
	var lamp := light if story == "forgiving_father" else 1.0
	_patch(BoardArt._ellipse(p + Vector2(0, 25), Vector2(62 if city else 83, 13)), Color("b37e4c"))
	if city:
		_oval(p + Vector2(9, -25), 24, 23, Color("52a297"))
		_patch(BoardArt._round_rect(Rect2(p + Vector2(-14, -28), Vector2(47, 50)), 4), Color("e4c092"))
	else:
		_trees(p + Vector2(-68, 19), 0.82)
		_flowers(p + Vector2(47, 30))
	for i in 3:
		if not city and i != 1:
			continue
		var x := (i - 1) * 38
		var w := 69 if not city else (49 if i == 1 else 31)
		var h := 49 if i == 1 else (70 if i == 0 else 59)
		var root := p + Vector2(x, 28)
		var wall := Rect2(root - Vector2(w / 2.0, h), Vector2(w, h))
		_patch(BoardArt._round_rect(wall, 3), Color("ecc995") if i == 1 else Color("d6a776"))
		canvas.draw_rect(Rect2(wall.position, Vector2(w, 6)), Color("b75843"))
		for side: int in [-1, 1]:
			var window := root + Vector2(side * w * 0.21, -h + 18)
			_arch(window, 4, 7, Color("65483e"))
			canvas.draw_circle(window, 2.6, Color(GOLD, lamp))
		if i != 1:
			for k in 3:
				canvas.draw_rect(Rect2(wall.position + Vector2(k * 12, -5), Vector2(7, 6)), Color("edd4ac"))
		else:
			_arch(root - Vector2(0, 12), 10, 12, Color("704130"))
			_arch(root - Vector2(0, 11), 6, 11, Color(HONEY, lamp))
			if not city:
				canvas.draw_rect(Rect2(wall.position + Vector2(-5, -2), Vector2(w + 10, 8)), Color("be6141"))
				for j in 8:
					_oval(wall.position + Vector2(j * 10, 6), 5, 4, Color("e69556") if j % 2 else CREAM)


func _kitchen(p: Vector2) -> void:
	# Clay hearth, bundled grain and a linen cloth for the mixing bowls.
	_patch(BoardArt._round_rect(Rect2(p + Vector2(-226, 104), Vector2(452, 70)), 26), Color("ac634e"), true)
	for x: int in [-183, 171]:
		for k in 3:
			var top := p + Vector2(x + k * 6, 106)
			canvas.draw_line(top, top + Vector2(0, 66), CREAM, 2, true)
	_patch(BoardArt._ellipse(p, Vector2(78, 52)), SAND, true)
	_arch(p + Vector2(0, 3), 42, 32, Color("58392c"))
	_glow(p + Vector2(0, 14), 50, 1)
	for i in 5:
		_oval(p + Vector2(i * 12 - 24, 19), 8, 14 + i % 2 * 12, Color("f58339"))
		_oval(p + Vector2(i * 12 - 24, 25), 6, 8 + i % 2 * 8, GOLD)
	_patch(BoardArt._round_rect(Rect2(p + Vector2(-92, 31), Vector2(184, 15)), 6), Color("b17347"))
	for x: int in [-154, 154]:
		var bottom := p + Vector2(x, 112)
		for i in 7:
			var tip := bottom + Vector2((i - 3) * 8, -104 + abs(i - 3) * 10)
			canvas.draw_line(bottom, tip, HONEY, 3, true)
			for j in 6:
				_oval(tip + Vector2((j % 2) * 6 - 3, j * 4), 3, 4, GOLD)
		_patch(BoardArt._ellipse(bottom - Vector2(0, 25), Vector2(27, 32)), Color("c56545"))
		_oval(bottom - Vector2(0, 51), 24, 6, SAND)
		canvas.draw_arc(bottom - Vector2(0, 46), 28, 0.52, 2.62, 16, CREAM, 3, true)
