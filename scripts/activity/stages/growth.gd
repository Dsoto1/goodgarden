extends "res://scripts/activity/story_stage.gd"
## Three parables with different scales of growth, from bubbles inside dough
## to the wide branches of a mustard plant. All motion follows the reading.

const CREAM := Color("fff1c8")
const HONEY := Color("ffcf51")
const STEM := Color("395839")
const UMBER := Color("653b2f")
const SHADE := Color("25193670")
const INK := Color("26394a")


func _illustrate() -> void:
	match story:
		"leaven": _kitchen()
		"sower": _sowing()
		"mustard_seed": _mustard()


func _cut(points: PackedVector2Array, tint: Color, edge: Color, width := 2.2) -> void:
	draw_colored_polygon(points, tint)
	draw_polyline(points + PackedVector2Array([points[0]]), edge, width, true)


func _dot(p: Vector2, r: float, tint: Color) -> void:
	draw_circle(p, r, tint, true, -1, true)


func _curve(a: Vector2, b: Vector2, c: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for j in 13:
		var t := j / 12.0
		points.append(a.lerp(b, t).lerp(b.lerp(c, t), t))
	return points


func _leaf(root: Vector2, vector: Vector2, width: float, tint: Color) -> void:
	if width < 0.8:
		return
	var n := vector.normalized().orthogonal() * width
	var p := root + vector * 0.42
	var tip := root + vector
	var outline := _curve(root, p + n * 1.9, tip)
	outline.append_array(_curve(tip, p - n * 1.6, root).slice(1, 12))
	_cut(outline, tint, tint.darkened(0.34), 1.4)
	draw_line(root, p + vector * 0.36, tint.lightened(0.41), 1.5, true)


func _person(id: String, factor: float, lean := 0.0) -> void:
	if staged(id):
		oval(at(id) + Vector2(3, 38) * factor, Vector2(29, 6) * factor, SHADE)
		peg(id, at(id), factor, lean)


func _sleeve(start: Vector2, hand: Vector2, cloth: Color, radius: float, open := false) -> void:
	var dir := (hand - start).normalized()
	var cuff := hand - dir * radius * 1.45
	var across := dir.orthogonal() * radius
	draw_line(start, hand, cloth.darkened(0.48), radius * 2.3, true)
	draw_line(start, hand, cloth, radius * 1.95, true)
	draw_line(cuff - across, cuff + across, CREAM, radius * 0.53, true)
	var size := Vector2(1.75, 0.72) if open else Vector2(1.1, 1.0)
	_cut(BoardArt._ellipse(hand, size * radius), Color("edb074"), UMBER)
	oval(hand - Vector2(0.1, 0.3) * radius, size * radius * 0.39, Color("ffd296"))


# The leaven. Copper pans and the blue window flank the little clay oven.
func _kitchen() -> void:
	var fire := Vector2(500, 119)
	glow(fire, 94 + 4 * sin(4.1 * elapsed), Color("ff993551"))
	for i in 5:
		var t := fmod(elapsed * 0.55 + i * 0.23, 1.0)
		_dot(fire + Vector2(21 * cos(i * 9 + t), 10 - t * 53), 2.4, Color(HONEY, 1.0 - t))
	# Kitchen shelf, hooks and burnished pans.
	for i in 3:
		var p := Vector2(153 + i * 58, 146 - (i % 2) * 25)
		draw_line(p, Vector2(p.x, 75), UMBER, 9, true)
		draw_line(p, Vector2(p.x, 75), Color("e39e5e"), 4, true)
		_dot(p + Vector2(4, 4), 27, SHADE)
		_dot(p, 27, UMBER)
		_dot(p, 24, Color("e0985a"))
		_dot(p, 19, Color("af5e3c"))
		draw_arc(p, 21, 3.4, 4.98, 12, CREAM, 3, true)
	_cut(BoardArt._round_rect(Rect2(110, 65, 203, 16), 6), Color("b87248"), UMBER)
	for x in [152, 211, 270]:
		_dot(Vector2(x, 74), 3, HONEY)
	var pane := Rect2(728, 52, 138, 158)
	_cut(BoardArt._round_rect(pane.grow(10), 54), Color("bf784a"), UMBER)
	_cut(BoardArt._round_rect(pane, 44), Color("81bfcb"), UMBER)
	_dot(Vector2(817, 101), 22, CREAM)
	oval(Vector2(774, 131), Vector2(44, 8), Color("d8f3df"))
	draw_line(Vector2(797, 49), Vector2(797, 207), UMBER, 9)
	draw_line(Vector2(725, 117), Vector2(869, 117), UMBER, 8)
	draw_polygon(PackedVector2Array([Vector2(734, 89), Vector2(846, 112), Vector2(703, 217), Vector2(481, 237)]),
			PackedColorArray([Color("fff0aa55"), Color("fff1bd40"), Color("ffe7a500"), Color("fff6b900")]))
	# The woven runner and the flour scattered on the worktop.
	_cut(BoardArt._round_rect(Rect2(95, 206, 810, 95), 27), Color("9c5438"), UMBER)
	_cut(BoardArt._round_rect(Rect2(94, 191, 812, 91), 27), Color("d79960"), UMBER)
	for i in 4:
		draw_line(Vector2(118, 208 + i * 19), Vector2(884, 208 + i * 19), Color("aa613d95"), 2, true)
	_cut(BoardArt._round_rect(Rect2(244, 200, 518, 88), 12), Color("b64e3f"), Color("873d35"))
	for x in [257, 265, 741, 749]:
		draw_line(Vector2(x, 202), Vector2(x, 287), CREAM, 3)
	for i in 46:
		_dot(Vector2(561 + 270 * sin(i * 41), 238 + 34 * cos(i * 20)), 1.2 + i % 3, Color("fff0cf9d"))
	var fold := sin(PI * minf(1, age / 3.0)) * sin(age * 5) if page == 3 and staged("woman") else 0.0
	_person("woman", 1.91, 0.09 * fold)
	if claim("leaven", at("leaven"), Vector2(97, 68)):
		var p := at("leaven")
		oval(p + Vector2(3, 15), Vector2(54, 15), SHADE)
		oval(p + Vector2(0, 7), Vector2(51, 14), UMBER)
		oval(p + Vector2(0, 3), Vector2(51, 13), HONEY)
		_cut(BoardArt._ellipse(p, Vector2(25, 17)), Color("e2b072"), Color("b97943"))
		oval(p - Vector2(7, 7), Vector2(8, 3), CREAM)
	var bowl := "dough" if page == 5 else "flour"
	var rise := progress("dough_rises")
	if claim(bowl, Vector2(603, 228 - rise * 35), Vector2(250, 126 + rise * 82)):
		_mixing_bowl(Vector2(603, 204), fold, rise)


func _dome(p: Vector2, r: Vector2) -> PackedVector2Array:
	var curve := PackedVector2Array()
	for i in 25:
		curve.append(p + Vector2.from_angle(PI + i * PI / 24) * r)
	curve.append_array(_curve(p + Vector2(r.x, 1), p + Vector2(0, 40), p - Vector2(r.x, -1)))
	return curve


func _mixing_bowl(p: Vector2, fold: float, rise: float) -> void:
	var pour := progress("flour_falls")
	oval(p + Vector2(7, 74), Vector2(95, 14), SHADE)
	oval(p, Vector2(130, 22), INK)
	oval(p, Vector2(122, 17), Color("205b66"))
	if page == 2:
		for i in 3:
			var size := 0.44 + 0.56 * smoothstep(i * 0.25, 0.47 + i * 0.25, pour)
			oval(p + Vector2((i - 1) * 57, -3), Vector2(51, 34 - abs(i - 1) * 12) * size, Color("fff6de"))
		if pour > 0 and pour < 1:
			# A stream descends from the wooden scoop. The last dust settles.
			var start := p + Vector2(100, -105)
			var amount := sin(PI * pour)
			for i in 62:
				var t := fmod(pour * 3.5 + i * 0.271, 1.0)
				var drop := Vector2(100 - 83 * t + sin(i * 8) * 29 * t, -99 + 88 * t * t)
				_dot(p + drop, 1.3 + i % 4, Color(CREAM, amount))
			draw_set_transform(start, -0.24 - amount * 0.43)
			draw_line(Vector2.ZERO, Vector2(102, 0), Color(UMBER, amount), 15, true)
			oval(Vector2.ZERO, Vector2(41, 17), Color(Color("b97045"), amount))
			oval(Vector2(-5, -7), Vector2(38, 12), Color(CREAM, amount))
			draw_set_transform(Vector2.ZERO)
	else:
		# Expanding air pockets stay within the dough's changing silhouette.
		var dough := p + Vector2(15 * fold, 0)
		var r := Vector2(99 + 19 * rise, 31 + 89 * rise - 8 * absf(fold))
		_cut(_dome(dough, r), Color("f4cf91"), Color("b97943"), 2.5)
		draw_colored_polygon(_dome(dough - r * Vector2(0.1, 0.0), r * Vector2(0.87, 0.95)), Color("f9dfb2"))
		oval(dough - r * Vector2(0.37, 0.49), r * Vector2(0.25, 0.14), CREAM)
		if page >= 4:
			for i in 26:
				var x := sin(i * 17) * 0.85
				var t := fmod(elapsed * 0.26 + i * 0.319, 1.0)
				var center := p + Vector2(r.x * x, -r.y * (0.05 + 0.83 * t) * sqrt(1.0 - x * x))
				var bubble := (3.0 + i % 6) * sin(t * PI) * (0.54 + rise * 0.6)
				if bubble > 1.0:
					_dot(center, bubble, Color("d6995f9d"))
					draw_arc(center, bubble, 3.7, 5.62, 8, Color("fff5d4"), 1.5, true)
		if page == 3:
			var handle := dough + Vector2(-111, -82 + fold * 12)
			draw_line(handle, dough, UMBER, 12, true)
			draw_line(handle, dough, Color("edab63"), 7, true)
			_dot(handle, 10, UMBER)
			_dot(handle, 7, Color("edab63"))
			_dot(handle, 3, UMBER)
			if staged("woman"):
				_sleeve(at("woman") + Vector2(24, -1), handle.lerp(dough, 0.19), Color("866494"), 15)
			oval(dough + Vector2(-3, -5), Vector2(18, 8), UMBER)
			oval(dough + Vector2(-4, -5), Vector2(15, 6), Color("edab63"))
			oval(dough + Vector2(1, 2), Vector2(29, 7), Color("f9dfb2"))
	# The front lip hides the base of the dough and holds the glaze pattern.
	var body := _curve(p + Vector2(-125, 0), p + Vector2(0, 31), p + Vector2(125, 0))
	body.append_array(_curve(p + Vector2(124, 8), p + Vector2(106, 83), p + Vector2(0, 78)))
	body.append_array(_curve(p + Vector2(-1, 78), p + Vector2(-106, 83), p + Vector2(-124, 8)))
	_cut(body, Color("368e91"), INK, 3)
	var rim := _curve(p + Vector2(-127, 0), p + Vector2(0, 35), p + Vector2(127, 0))
	draw_polyline(rim, INK, 12, true)
	draw_polyline(rim, Color("81d3be"), 7, true)
	draw_polyline(_curve(p + Vector2(-94, 49), p + Vector2(0, 80), p + Vector2(94, 49)), HONEY, 4, true)
	for i in range(-4, 5):
		var c := p + Vector2(i * 22, 42 - i * i * 0.63)
		_cut(PackedVector2Array([c + Vector2(-9, 0), c + Vector2(0, -9), c + Vector2(9, 0), c + Vector2(0, 9)]), CREAM if i % 2 else HONEY, Color("225963"), 1.5)


func _sun(disk: Vector2, strength: float) -> void:
	glow(disk, 72, Color("ffbf56", strength * 0.5))
	for i in 12:
		var axis := Vector2.from_angle(i * TAU / 12.0 + elapsed * 0.03)
		draw_line(disk + axis * 29, disk + axis * 35, Color(HONEY, strength), 3.0, true)
	_dot(disk, 23, Color(HONEY, strength))
	_dot(disk - Vector2(3, 3), 18, Color(CREAM, strength))


func _herbs(p: Vector2, hue: Color) -> void:
	oval(p, Vector2(36, 7), SHADE)
	for i in range(-2, 3):
		var tip := p + Vector2(i * 13 + 2 * sin(elapsed + i), -48 + 6 * i * i)
		var stem := _curve(p, p + Vector2(i * 8, -24), tip)
		draw_polyline(stem, Color("9db65c"), 3.3, true)
		for j: int in [5, 9]:
			var dir := 1 if (i % 2 == 0) == (j == 5) else -1
			_leaf(stem[j], Vector2(14 * dir, -7), 5, Color("92b65d"))
		for j in 3:
			_dot(tip + Vector2.from_angle(j * TAU / 3) * 4.2, 4, hue)
		_dot(tip, 2.5, HONEY)


# The sower. Follow one handful across the sewn strips of ground.
func _sowing() -> void:
	_water_edge()
	_herbs(Vector2(86, 289), Color("ff9974"))
	_herbs(Vector2(915, 289), CREAM)
	var farmer := at("sower")
	var scatter := progress("seed_scatter")
	var peck := progress("birds_peck")
	var sun := smoothstep(0.7, 2.0, age) if page == 5 and not reduced else float(page >= 5)
	if sun > 0:
		_sun(Vector2(152, 99 - sun * 32), sun)
	_person("sower", 1.37, sin(scatter * PI) * 0.12)
	if staged("sower"):
		var bag := farmer + Vector2(24, 23)
		oval(bag, Vector2(21, 17), UMBER)
		oval(bag - Vector2(0, 1), Vector2(18, 15), Color("af5b37"))
		oval(bag - Vector2(0, 8), Vector2(19, 9), HONEY)
		for i in 7:
			_dot(bag + Vector2(13 * cos(i * 73), -10 + i % 3 * 2), 3.1, CREAM)
	var hand := Vector2(206, 114)
	if page == 2 and staged("sower") and staged("seed"):
		var sweep := sin(PI * scatter)
		_sleeve(farmer + Vector2(11, 1), hand + Vector2(28 * sweep, -42 * sweep), Color("c79e6f"), 9)
	var seeds := hand.lerp(Vector2(282, 113), scatter) - Vector2(0, 49 * sin(scatter * PI))
	if claim("seed", seeds, Vector2(85, 54)) or (page == 3 and peck < 1):
		for i in 13:
			var t := smoothstep(0.015 * i, 0.8 + 0.015 * i, scatter)
			var landing := Vector2(258 + i * 4, 109 + 7 * cos(i * 9))
			var grain := hand.lerp(landing, t) - Vector2(0, (29 + i * 2.2) * sin(t * PI))
			if peck < (i + 1) / 13.0:
				oval(grain, Vector2(5, 3.6), UMBER)
				oval(grain - Vector2(0, 1), Vector2(4, 2.6), HONEY)
	if staged("bird"):
		var dive := absf(sin(peck * PI * 3.0))
		var flight := 1.0 - smoothstep(0, 0.32, peck)
		var center := at("bird") + Vector2(2 + 14 * peck, -7 + 7 * dive) + Vector2(92, -33) * flight
		_bird("bird", center, 1.0, 0.76, flight, -dive * 0.51)
	if staged("rocky"):
		_shoot("rocky", Vector2(228, 270), 1.0, sun)
	if staged("thorny"):
		var t := smoothstep(1.3, 3.0, age) if page == 6 and not reduced else 1.0
		_shoot("thorny", Vector2(501, 278), 1.0, 0.76 * t)
		_briars(t)
	if staged("wheat"):
		_harvest(progress("heavy_grain"))


func _briars(growth: float) -> void:
	# Two arching runners cross the shoot as they grow.
	if growth < 0.04:
		return
	for k: float in [-1.0, 1.0]:
		var start := Vector2(500 - 58 * k, 279)
		var runner := _curve(start, start + Vector2(37 * k, -73) * growth, start + Vector2(110 * k, -96 + k * 13) * growth)
		for i in range(2, 12, 2):
			var p := runner[i]
			var tangent := (runner[i] - runner[i - 1]).normalized()
			var spur := (tangent.orthogonal() * (18 if i % 4 else -13) - tangent * 3) * growth
			_cut(PackedVector2Array([runner[i - 1], p + spur, p]), Color("988256"), Color("3d3429"), 2)
		draw_polyline(runner, Color("3d3429"), 7, true)
		draw_polyline(runner, Color("918155"), 3, true)


func _water_edge() -> void:
	# Jesus teaches from a boat on the lake above the path.
	var sea := Vector2(681, 89)
	oval(sea, Vector2(169, 21), Color("4196aa"))
	for i in 14:
		var t := elapsed * 0.8 + i * 41
		var p := sea + Vector2(129 * sin(i * 54) + sin(t) * 5, cos(i * 1.27) * 9)
		draw_line(p, p + Vector2(19, 0), Color("a4e4d8"), 2, true)
	# The audience returns to the foreground for Jesus' closing words.
	if page == 0 or page == 8:
		oval(Vector2(579, 93), Vector2(66, 12), Color("d6af6b"))
		var cloth := ["cloth_purple", "cloth_blue", "cloth_tan", "cloth_cream", "cloth_brown"]
		for i in 9:
			var origin := Vector2(521 + (i % 5) * 22, 44 + 2 * sin(i * 2))
			if i >= 5:
				origin += Vector2(10, 12)
			draw_set_transform(origin)
			PieceArt.draw(self, "figure:listener", Vector2(29, 41), false, {"color": cloth[(i * 3) % 5]})
		draw_set_transform(Vector2.ZERO)
	var boat := sea + Vector2(35, -8 + 2 * sin(elapsed * 2))
	draw_set_transform(boat + Vector2(-18, -46), 0.023 * sin(elapsed * 2))
	PieceArt.draw(self, "figure:jesus", Vector2(36, 50), false, {"color": "cloth_cream"})
	draw_set_transform(boat, 0.023 * sin(elapsed * 2))
	var hull := PackedVector2Array([Vector2(-65, -13), Vector2(0, -5), Vector2(65, -13), Vector2(45, 10), Vector2(-43, 10)])
	_cut(hull, Color("ad5d39"), UMBER, 3)
	draw_polyline(_curve(Vector2(-56, -6), Vector2(0, 6), Vector2(56, -6)), HONEY, 3, true)
	draw_set_transform(Vector2.ZERO)


func _shoot(id: String, foot: Vector2, growth: float, droop: float) -> void:
	var size := 0.16 + growth * 0.84
	var end := foot + Vector2(51 * droop, -85 + 69 * droop) * size
	if not claim(id, foot.lerp(end, 0.5), Vector2(109, (foot.y - end.y) + 38)):
		return
	oval(foot, Vector2(40, 9), SHADE)
	var tint := Color("74ae45").lerp(Color("d89b45"), droop)
	var stem := _curve(foot, foot + Vector2(0, -74) * size, end)
	draw_polyline(stem, STEM, 9 * size, true)
	draw_polyline(stem, tint, 5 * size, true)
	for i in 3:
		var side := -1 if i % 2 else 1
		var from := stem[6 + i * 3]
		var branch := Vector2(side * (33 - droop * 10), 46 * droop - 15) * size
		_leaf(from, branch, 12 * size, tint.lightened(0.07 * i))


func _harvest(full: float) -> void:
	var base := Vector2(775, 286)
	if not claim("wheat", base - Vector2(0, 28 + 62 * full), Vector2(238, 71 + 130 * full)):
		return
	oval(base, Vector2(112, 14), SHADE)
	glow(base - Vector2(0, 74), 136 * full, Color("ffd25a44"))
	for i in 13:
		var t := smoothstep((i % 4) * 0.068, 0.77, full)
		var ripe := smoothstep(0.41 + (i % 3) * 0.06, 1.0, full)
		var wind := sin(elapsed * 1.63 + i * 0.29)
		var foot := base + Vector2((i - 6) * 13 - 10, (i % 3) * 5 - 8)
		var tip := foot + Vector2((i - 6) * 2 + wind * 6, -31 - (81 + 19 * sin(i * 46)) * t)
		var bend := Vector2((13 + wind * 4) * ripe, 23 * ripe)
		var stalk := _curve(foot, foot.lerp(tip, 0.63) - bend * 0.7, tip + bend)
		var straw := Color("94bd52").lerp(Color("f9c34f"), ripe)
		draw_polyline(stalk, Color("79512d"), 5.7, true)
		draw_polyline(stalk, straw, 3.3, true)
		_leaf(stalk[4], Vector2(-18 + wind * 4, -8 - t * 18), 4.5, straw)
		if i % 2:
			_leaf(stalk[3], Vector2(16 + wind * 4, -6 - t * 18), 4, straw.darkened(0.08))
		if ripe < 0.04:
			continue
		# Each pair of kernels tips the upright ear a little further.
		var angle := (0.73 + 0.22 * cos(i * 4)) * ripe + 0.1 * wind
		draw_set_transform(stalk[12], angle, Vector2.ONE * ripe)
		draw_line(Vector2.ZERO, Vector2(0, -48), Color("d89730"), 3, true)
		for j in 8:
			var side := 1.0 if j % 2 else -1.0
			var grain := Vector2(4 * side, -j * 4 - 3)
			draw_line(grain, grain + Vector2(6 * side, -20), HONEY, 1.4, true)
			oval(grain, Vector2(5.4, 8), Color("a36625"))
			oval(grain - Vector2(0.9, 1), Vector2(4.2, 6.4), CREAM if i % 3 else HONEY)
		draw_set_transform(Vector2.ZERO)


# The mustard seed. The shadow spreads with the branches. Both birds travel
# to a fork, flutter into the shade and settle on the lip of a woven nest.
func _mustard() -> void:
	var root := Vector2(545, 263)
	var spread := progress("mustard_spreads")
	var rest := progress("birds_nest")
	var breeze := sin(elapsed * 1.7) * 3.0
	_sun(Vector2(219, 71), 0.88)
	_herbs(Vector2(185, 262), Color("ffd489"))
	_herbs(Vector2(792, 265), Color("ff9c63"))
	_herbs(Vector2(850, 251), Color("fff7cc"))
	_person("sower", 1.74)
	if claim("seed", at("seed"), Vector2(77, 65)):
		var center := at("seed")
		if page == 1 and staged("sower"):
			_sleeve(at("sower") + Vector2(24, 10), center + Vector2(0, 15), Color("c79e6f"), 13, true)
		glow(center, 49, Color("ffe486bf"))
		oval(center + Vector2(0, 7), Vector2(18, 5), SHADE)
		_dot(center, 8, UMBER)
		_dot(center - Vector2(2, 2), 3, Color("ecad56"))
		for i in range(4, 10) if page == 1 else range(9):
			var d := Vector2.from_angle(i * TAU / 9)
			draw_line(center + d * 16, center + d * 23, CREAM, 1.7, true)
	if staged("sprout"):
		_shoot("sprout", root, progress("seed_sprouts"), 0.0)
	if staged("bush"):
		var height := 88 + 116 * spread
		claim("bush", root - Vector2(0, height * 0.5), Vector2(95 + 280 * spread, height + 46))
		oval(root, Vector2(36 + 153 * spread, 14 + 17 * spread), Color("30263880"))
		for i in range(-4, 5):
			var side := i / 4.0
			var offset := 179 * spread * side
			var tip := Vector2(offset + breeze, -height + 70 * absf(side) + 8 * sin(i * 54)) + root
			var fork := Vector2(root.x + offset * 0.23, tip.y + 21)
			if i != 0 and spread < 0.04:
				continue
			var branch := _curve(root, fork, tip)
			draw_polyline(branch, Color("29462e"), 9 if i else 14, true)
			draw_polyline(branch, Color("78a842"), 5 if i else 9, true)
			for j in range(3, 12, 2):
				var dir := -1 if (i + j) % 4 < 2 else 1
				var size := 0.57 + 0.43 * spread if i == 0 else spread
				var tint := Color("79af4c") if (i + j) % 3 else Color("498e54")
				var leaf := Vector2((44 - j) * dir, -14 + 8 * cos(i * 7 + j) + breeze)
				_leaf(branch[j], leaf * size, (15 - j * 0.46) * size, tint)
			var bloom := smoothstep(0.4 + (i + 4) * 0.038, 1.0, spread)
			if bloom > 0.02:
				_flowers(tip, bloom, i)
		if rest > 0:
			_nest(root + Vector2(4, -85), rest)
	for k in 2:
		var id := "bird_a" if k == 0 else "bird_b"
		if not staged(id):
			continue
		var t := smoothstep(0.09 * k, 0.87 + 0.13 * k, rest)
		var perch := at(id) + Vector2(26 if not k else -35, 3)
		var flight := Vector2(121 if not k else 857, 96)
		var current := flight.lerp(perch, t) - Vector2(0, 52 * sin(t * PI))
		current.y += (1 - t) * sin(elapsed * 3 + k) * 8
		_bird(id, current, -1.0 if k == 0 else 1.0, 1.06, 1.0 - t, 0.0)
	if spread > 0.9:
		for i in 22:
			var t := fmod(i * 0.137 + elapsed * 0.115, 1.0)
			var point := root + Vector2(cos(i * 63 + t) * 182, -7 - 211 * t)
			_dot(point, 2.2, Color(HONEY, sin(PI * t) * 0.64))


func _flowers(tip: Vector2, amount: float, index: int) -> void:
	for k in 6:
		var offset := Vector2.from_angle(index + k * 2.4) * sqrt(k) * 11 * amount
		var center := tip + offset
		for j in 4:
			var d := Vector2.from_angle(j * PI * 0.5 + k * 0.82)
			_dot(center + d * (5.2 * amount), 5.1 * amount, Color("ffdc32") if k % 2 else Color("ffef75"))
		_dot(center, 3.1 * amount, Color("dc8b25"))


func _nest(p: Vector2, amount: float) -> void:
	var woven := smoothstep(0.0, 0.65, amount)
	if woven < 0.04:
		return
	draw_set_transform(p, 0, Vector2.ONE * woven)
	oval(Vector2(0, 8), Vector2(61, 22), UMBER)
	for i in 10:
		var a := Vector2(-57 + 2 * i, i * 2)
		var b := Vector2(62 - 3 * i, 16 - i)
		var twig := _curve(a, Vector2(8 * sin(i), 15 + i * 3), b)
		draw_polyline(twig, Color("9a592a") if i % 2 else Color("eab15f"), 4, true)
	oval(Vector2.ZERO, Vector2(55, 11), Color("57392b"))
	for i in range(-1, 2):
		oval(Vector2(17 * i, -2 + 4 * abs(i)), Vector2(8, 11), Color("bde4d7"))
		_dot(Vector2(17 * i - 3, -4), 2.3, Color("749999"))
	draw_polyline(_curve(Vector2(-58, -3), Vector2(0, 22), Vector2(58, -3)), Color("ffd389"), 5, true)
	draw_set_transform(Vector2.ZERO)


func _bird(id: String, center: Vector2, direction: float, size: float, airborne: float, tilt: float) -> void:
	if not claim(id, center, Vector2(99, 81) * size):
		return
	var blue := id != "bird_b"
	var coat := Color("5cb0cc") if blue else Color("f2b647")
	var wing := Color("356b99") if blue else Color("bf5d35")
	draw_set_transform(center, tilt, Vector2(direction, 1) * size)
	for x: float in [-6.0, 5.0]:
		draw_line(Vector2(x, 13), Vector2(x + 1, 26), UMBER, 2.7, true)
		draw_line(Vector2(x + 2, 26), Vector2(x - 6, 26), UMBER, 2.7, true)
	_cut(PackedVector2Array([Vector2(20, 7), Vector2(52, -9), Vector2(49, 3), Vector2(54, 7), Vector2(20, 15)]), wing, INK)
	_cut(BoardArt._ellipse(Vector2(2, 1), Vector2(30, 21)), coat, INK)
	oval(Vector2(-4, 9), Vector2(21, 11), CREAM)
	_dot(Vector2(-20, -13), 17, INK)
	_dot(Vector2(-20, -13), 15, coat)
	_dot(Vector2(-25, -17), 5.6, INK)
	_dot(Vector2(-27, -19), 2, Color.WHITE)
	_cut(PackedVector2Array([Vector2(-34, -13), Vector2(-49, -8), Vector2(-32, -5)]), HONEY, UMBER, 1.5)
	var flap := (0.91 + 0.79 * sin(elapsed * 15)) * airborne
	draw_set_transform(center, tilt - flap * direction, Vector2(direction, 1) * size)
	_leaf(Vector2(-5, -1), Vector2(34, 8), 13, wing)
	draw_set_transform(Vector2.ZERO)
