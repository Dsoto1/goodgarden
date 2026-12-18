extends "res://scripts/activity/story_stage.gd"
## Four settings for the Gospel pieces. All motion follows the reading clock.
## A figure taken out of the scene keeps its usual pose, label and drag target.

const INK := Color("51332a")
const WOOD := Color("ad6138")
const HONEY := Color("e5a754")
const PALE := Color("ffedba")
const GOLD := Color("ffcd67")
const JADE := Color("2f7161")
const SEA := Color("275368")
const FOAM := Color("dbf4da")
const EARTH := Color("5a372d55")


func _illustrate() -> void:
	match story:
		"fishers": _fishers()
		"five_thousand": _hillside()
		"jesus_and_children": _children()
		"zacchaeus": _jericho()


func _patch(points: PackedVector2Array, color: Color, edge: Color, width := 2.0) -> void:
	draw_colored_polygon(points, color)
	var loop := points.duplicate()
	loop.append(points[0])
	draw_polyline(loop, edge, width, true)


func _stroke(a: Vector2, b: Vector2, color: Color, weight := 2.0) -> void:
	draw_line(a, b, color, weight, true)


func _dot(p: Vector2, radius: float, color: Color) -> void:
	draw_circle(p, radius, color, true, -1, true)


func _person(id: String, factor: float, rise := 0.0, lean := 0.0) -> void:
	if staged(id):
		var p := at(id)
		oval(p + Vector2(1, 36 * factor), Vector2(25, 6) * factor, EARTH)
		peg(id, p + Vector2(0, rise), factor, lean)


## A silver fish, used in the water and on the boy's dish.
func _fish(p: Vector2, length: float, angle: float, tint: Color) -> void:
	draw_set_transform(p, angle, Vector2.ONE * length / 62)
	_patch(PackedVector2Array([Vector2(13, 0), Vector2(33, -10), Vector2(30, 0), Vector2(33, 10)]), tint.darkened(0.16), SEA)
	oval(Vector2(-3, 0), Vector2(26, 11.5), SEA)
	oval(Vector2(-3, 0), Vector2(24.5, 10), tint)
	oval(Vector2(-6, 3), Vector2(20, 6), tint.lightened(0.42))
	draw_arc(Vector2(-24, -1), 11, -0.8, 1, 12, SEA, 1.6, true)
	_dot(Vector2(-20, -2), 3.2, FOAM)
	_dot(Vector2(-20, -2), 1.9, SEA)
	for k in 4:
		draw_arc(Vector2(-8 + k * 6, 0), 3, -0.95, 1.2, 7, Color(FOAM, 0.8), 1.6, true)
	draw_set_transform(Vector2.ZERO)


func _fishers() -> void:
	# A crescent of sand, with pieces of sea glass along the strand.
	var strand := PackedVector2Array()
	for i in 64:
		var a := TAU * i / 64
		strand.append(Vector2(362 + 279 * cos(a), 253 + 49 * sin(a) - 17 * cos(2 * a)))
	_patch(strand, Color("d9a866"), Color("efc78c"), 3.5)
	for i in 28:
		var spot := Vector2(139 + i * 16, 284 - pow((i - 14) / 14.0, 2) * 28 + 8 * cos(i * 5))
		oval(spot, Vector2(4 + i % 4, 2.3), [PALE, Color("9f6d4b"), Color("739b92")][i % 3])
	for j in 3:
		var gull := Vector2(161 + j * 37 + 22 * sin(elapsed * 0.68), 95 + sin(j * 3.7 + elapsed) * 10 - j * 12)
		for side: int in [-1, 1]:
			var wing := Vector2(12 * side, -5 - 3 * sin(elapsed * 2.6 + j))
			draw_polyline(_curve(gull, gull + Vector2(6 * side, -10), gull + wing), FOAM, 2.4, true)
	for j in 7:
		var reed := Vector2(116 + 7 * j, 244 + j * 4)
		_leaf(reed, Vector2(j * 5 - 19, -18 - 20 * sin(j * 0.5)), JADE if j % 2 else Color("689a57"))
	var cast := progress("cast_net")
	var leave := progress("leave_nets")
	if staged("net"):
		var center := at("net") + Vector2(-37 * (1 - cast), 10 * leave)
		var rx := lerpf(52, 129, cast) - 19 * leave
		if claim("net", center, Vector2(rx * 2, 88)):
			_net(center, Vector2(rx, 25 + 21 * cast), cast, leave)
	var afloat := staged("boat")
	var boat := at("boat") + Vector2(0, 2 * sin(elapsed * 2.3))
	if afloat:
		claim("boat", boat + Vector2(0, 10), Vector2(231, 51))
		oval(boat + Vector2(0, 35), Vector2(100, 8), Color("12344a62"))
		oval(boat, Vector2(113, 15), INK)
		# A short mast with the sail furled over the spar.
		_stroke(boat, boat - Vector2(0, 99), INK, 10)
		_stroke(boat, boat - Vector2(0, 99), WOOD, 6)
		var top := boat - Vector2(0, 90)
		for side: int in [-1, 1]:
			_stroke(top, boat + Vector2(side * 104, -4), INK, 2.4)
		_stroke(top - Vector2(66, -6), top + Vector2(66, -6), INK, 16)
		_stroke(top - Vector2(65, -6), top + Vector2(65, -6), PALE, 12)
		for i in 7:
			var knot := top + Vector2((i - 3) * 19, (3 - i) * 1.7)
			_stroke(knot + Vector2(-3, -7), knot + Vector2(3, 7), WOOD, 3)
	for id: String in ["jesus", "simon", "andrew", "james", "john"]:
		var seated := afloat and page == 4 and id in ["james", "john"]
		var step := 0.0 if reduced or page < 3 or seated else sin(PI * enter)
		_person(id, 1.12 if seated else 1.48 if id == "jesus" else 1.27, -step * 6, step * -0.07)
	if afloat:
		_skiff(boat)


func _net(p: Vector2, r: Vector2, cast: float, leave: float) -> void:
	var pulse := sin(elapsed * 2.6)
	for i in 4:
		var rise := sin(cast * PI) * (18 + i * 4) + sin(leave * PI) * (28 + i * 5)
		var at_fish := p + Vector2((i - 1.5) * 46 - leave * 153, sin(i * 4 + elapsed * 1.8) * 10 - rise)
		_fish(at_fish, 45, 0.12 * sin(i + elapsed * 2.0), Color("e3a158") if i == 1 else Color("7db3be"))
	oval(p, r, Color("16425c39"))
	# Opposing diagonals clipped analytically to an ellipse, like knotted linen.
	for tilt: float in [-1.0, 1.0]:
		var along := Vector2(0.46, 0.89 * tilt).normalized()
		for j in range(-6, 7):
			var offset := along.orthogonal() * j / 7.0
			var chord := along * sqrt(1 - offset.length_squared())
			_stroke(p + (offset - chord) * r, p + (offset + chord) * r, Color("ffe0a979"), 1.4)
	var rim := PackedVector2Array()
	for i in 49:
		rim.append(p + Vector2.from_angle(i * TAU / 48) * r)
	draw_polyline(rim, INK, 4.2, true)
	draw_polyline(rim, HONEY, 2.4, true)
	for i in 16:
		var cork := rim[i * 3]
		_dot(cork, 5.2, INK)
		_dot(cork, 4.1, Color("e07b46") if i % 2 else PALE)
		_dot(cork - Vector2(1, 1), 1.8, PALE)
	for id: String in ["simon", "andrew"]:
		if staged(id) and page < 3:
			var hand := at(id) + Vector2(22, 5)
			var end := rim[21 if id == "simon" else 15]
			_stroke(hand, end, INK, 3.5)
			_stroke(hand, end, PALE, 1.6)
			_dot(hand, 6, INK)
			_dot(hand, 4.5, HONEY)
	for j in 3:
		var drop := p + Vector2((j - 1) * 62, 25 + j * 6 + pulse * 2)
		draw_arc(drop, 14 + pulse * 3, 0.35, 2.75, 12, Color(FOAM, 0.8), 2.3, true)
	if cast > 0 and cast < 1:
		for i in 12:
			var splash := p + Vector2.from_angle(i * TAU / 12) * r * 1.08
			_dot(splash - Vector2(0, 21 * sin(PI * cast)), 3 * sin(PI * cast), FOAM)


func _skiff(p: Vector2) -> void:
	draw_set_transform(p)
	_patch(PackedVector2Array([Vector2(-121, -17), Vector2(0, -4), Vector2(121, -17), Vector2(99, 12), Vector2(73, 29), Vector2(-78, 29), Vector2(-103, 13)]), WOOD, INK, 3)
	var rim := PackedVector2Array([Vector2(-120, -15), Vector2(0, -1), Vector2(120, -15)])
	draw_polyline(rim, HONEY, 6, true)
	for h in [6, 16]:
		draw_polyline(PackedVector2Array([Vector2(h - 110, h), Vector2(0, h + 9), Vector2(110 - h, h)]), Color("7c392c"), 2.2, true)
	for i in 4:
		_dot(Vector2(-75 + i * 49, 13), 3.0, GOLD)
	for i in 7:
		var x := -48 + i * 12
		_stroke(Vector2(x, -8), Vector2(x + 20, 24), PALE, 1.6)
		_stroke(Vector2(-x, -8), Vector2(-x - 20, 24), PALE, 1.6)
	draw_arc(Vector2(0, -11), 40, 0.6, 2.54, 18, HONEY, 3.0, true)
	draw_set_transform(Vector2.ZERO)


func _hillside() -> void:
	var grass := Vector2(516, 219)
	oval(grass, Vector2(376, 75), Color("5f8348"))
	oval(grass - Vector2(0, 7), Vector2(374, 71), Color("98ae58"))
	for j in 19:
		var root := Vector2(199 + 35 * j, 259 - 18 * pow((j - 9) / 9.0, 2) + 8 * sin(j * 4))
		for side: int in [-1, 1]:
			_leaf(root, Vector2(side * 8, -9 - 3 * sin(j + elapsed)), Color("557d41"))
	if page >= 3:
		_linen()
	if claim("crowd", at("crowd"), Vector2(292, 127)):
		_crowd(at("crowd"), 4, 9, progress("sit_on_grass"))
	for id: String in ["philip", "andrew", "boy", "jesus"]:
		_person(id, 1.72 if id == "jesus" else 1.37)
	var count := progress("count_gifts")
	if claim("loaves", at("loaves"), Vector2(145, 82)):
		var p := at("loaves")
		glow(p, 103, Color(GOLD, count * 0.46))
		oval(p + Vector2(0, 6), Vector2(74, 34), EARTH)
		oval(p, Vector2(74, 33), INK)
		oval(p, Vector2(71, 30), Color("bc6d43"))
		oval(p, Vector2(66, 26), Color("6e4132"))
		for k in 5:
			var loaf := p + Vector2((k - 0.5) * 47 if k < 2 else (k - 3) * 43, -15 if k < 2 else 8)
			_bread(loaf, 1, _gift_lift(loaf, count, k))
	if claim("fish", at("fish"), Vector2(128, 72)):
		var p := at("fish")
		glow(p, 95, Color(GOLD, count * 0.46))
		oval(p + Vector2(1, 7), Vector2(65, 33), EARTH)
		oval(p, Vector2(66, 35), SEA)
		oval(p, Vector2(62, 31), Color("e7ecde"))
		oval(p, Vector2(57, 27), Color("4d9695"))
		for k in 2:
			var fish := p + Vector2(6 - 12 * k, k * 26 - 13)
			_fish(fish - Vector2(0, _gift_lift(fish, count, 5 + k)), 76, k * PI, Color("a7c4c1"))
	if claim("baskets", at("baskets"), Vector2(499, 116)):
		var full := progress("twelve_baskets")
		for i in 12:
			var p := at("baskets") + Vector2((i % 6 - 2.5) * 79 + (i / 6) * 17, -23 + (i / 6) * 50)
			var filled := smoothstep(i / 15.0, (i + 4) / 15.0, full)
			_hamper(p, filled)


func _linen() -> void:
	# A spread of linen on the grass. The edging leaves room to count the food.
	var spread := enter if page == 3 else 1.0
	if spread < 0.01:
		return
	var mat := Vector2.ZERO
	draw_set_transform(Vector2(510, 290), 0, Vector2(spread, 1))
	oval(mat + Vector2(1, 5), Vector2(365, 65), EARTH)
	oval(mat, Vector2(365, 65), Color("dfb775"))
	oval(mat - Vector2(0, 3), Vector2(359, 61), Color("f6dfad"))
	for i in 72:
		var stitch := Vector2.from_angle(TAU * i / 72)
		var along := stitch.rotated(PI / 2)
		var p := mat + stitch * Vector2(346, 54)
		_stroke(p - along * 4, p + along * 4, Color("b96843"), 2.0)
	draw_set_transform(Vector2.ZERO)


## A little lift and glint move from loaf to loaf, then from fish to fish.
func _gift_lift(p: Vector2, value: float, index: int) -> float:
	var pulse := sin(PI * smoothstep(index / 9.0, (index + 3) / 9.0, value))
	glow(p - Vector2(0, 9), 33, Color(GOLD, 0.9 * pulse))
	return pulse * 13


func _bread(p: Vector2, factor: float, lift: float) -> void:
	var center := p - Vector2(0, lift)
	oval(center + Vector2(0, 1), Vector2(22, 15) * factor, INK)
	oval(center, Vector2(20, 14) * factor, Color("bf7034"))
	oval(center - Vector2(0, 3) * factor, Vector2(19, 11) * factor, HONEY)
	for k in 3:
		var cut := center + Vector2((k - 1) * 8, -4) * factor
		_stroke(cut + Vector2(4, -5) * factor, cut + Vector2(-2, 4) * factor, PALE, 3 * factor)


func _hamper(p: Vector2, full: float) -> void:
	oval(p + Vector2(0, 18), Vector2(32, 5), EARTH)
	draw_arc(p + Vector2(0, 4), 28, PI, TAU, 24, INK, 6, true)
	draw_arc(p + Vector2(0, 4), 28, PI, TAU, 24, HONEY, 3, true)
	oval(p - Vector2(0, 6), Vector2(32, 9), INK)
	if full > 0.05:
		_bread(p - Vector2(1, 9), 0.59 * full, 5 * full + 23 * sin(PI * full))
		for side: int in [-1, 1]:
			_bread(p + Vector2(side * 14, -2), 0.57 * full, full * 6 + 12 * sin(PI * full))
	_patch(PackedVector2Array([p + Vector2(-33, -5), p + Vector2(33, -5), p + Vector2(24, 17), p + Vector2(-24, 17)]), Color("a8582b"), INK)
	for j in 3:
		var w := 29.0 - j * 2
		_stroke(p + Vector2(-w, j * 6), p + Vector2(w, j * 6), HONEY, 3)
	for j in range(-3, 4):
		_stroke(p + Vector2(j * 9, -3), p + Vector2(j * 7, 15), PALE, 1.4)
	glow(p - Vector2(0, 12), 45, Color(GOLD, 0.9 * sin(PI * full)))


func _crowd(p: Vector2, rows: int, columns: int, sit := 0.0) -> void:
	var cloth := [Color("508896"), Color("c76f52"), Color("d3a143"), Color("9177a4"), Color("6b925b"), Color("c0a069")]
	for row in rows:
		var r := 8.0 + row * 1.1
		for i in columns:
			var index := 5 * row + i * 7
			var lower := smoothstep(0.1 * row, 0.66 + 0.1 * row, sit)
			var q := p + Vector2((i - (columns - 1) * 0.5) * (3 * r) + (row % 2) * 9, (row - (rows - 1) * 0.5) * 25 + 4 * sin(index) + 12 * lower)
			var color: Color = cloth[index % cloth.size()]
			oval(q + Vector2(0, 17), Vector2(14, 5), EARTH)
			oval(q + Vector2(0, 5), Vector2(r + 3 * lower, r * (1.55 - 0.55 * lower)), color.darkened(0.4))
			oval(q + Vector2(-1, 3), Vector2(r * 0.86 + 3 * lower, r * (1.34 - 0.55 * lower)), color)
			_stroke(q + Vector2(-r * 0.8, 6), q + Vector2(r * 0.8, 6), PALE, 1.5)
			var head := q - Vector2(0, r * 1.18)
			_dot(head, r * 0.95, INK if index % 3 else color.lightened(0.42))
			_dot(head + Vector2(0, 1.6), r * 0.7, HONEY.lerp(Color("f3c697"), (index % 4) / 3.0))
			if index % 3 == 1:
				_stroke(head + Vector2(-r, -2), head + Vector2(r, -3), PALE, 2)


func _children() -> void:
	var welcome := progress("open_arms")
	var bless := progress("bless_children")
	var center := at("jesus")
	oval(Vector2(504, 256), Vector2(401, 63), Color("4b664a"))
	oval(Vector2(504, 251), Vector2(400, 62), Color("869d55"))
	oval(Vector2(504, 240), Vector2(378, 49), Color("b3b966"))
	# Two flowering branches frame the open way to Jesus.
	for side: int in [-1, 1]:
		var root := Vector2(500 + side * 407, 268)
		var bend := Vector2(500 + side * 472, 56)
		var tip := Vector2(500 + side * 139, 68)
		var bough := _curve(root, bend, tip)
		draw_polyline(bough, INK, 10, true)
		draw_polyline(bough, WOOD, 6, true)
		for j in 9:
			var stem := bough[j * 2 + 4]
			var angle := side * (0.52 + j * 0.188) - PI / 2
			var direction := Vector2.from_angle(angle)
			var end := stem + direction * (34 + 7 * sin(j))
			_stroke(stem, end, WOOD, 3.0)
			for turn: int in [-1, 1]:
				_leaf(stem + direction * 10, direction.rotated(turn * 0.99) * 26, JADE)
			_blossom(end, 5 + j % 3)
			_blossom(stem + direction * 15, 4.0)
		for j in 7:
			var plant := root + Vector2(-side * (13 + j * 38), 7 + 16 * sin(j * 0.36))
			_stroke(plant, plant - Vector2(6, 15), JADE, 2.5)
			_blossom(plant - Vector2(6, 15), 4 + j % 2)
	# Petals follow the invitation, then come to rest among the children.
	if welcome > 0 and staged("jesus"):
		for j in 21:
			var drift := smoothstep(j * 0.014, 0.71 + j * 0.014, welcome)
			var start := Vector2(243 + j * 6, 90 + sin(j * 2.4) * 38)
			var end := center + Vector2(cos(j * 2.4) * 158, 47 + sin(j * 2.4) * 91)
			var petal := start.lerp(end, drift) - Vector2(0, 57 * sin(PI * drift))
			petal.y += 6 * sin(elapsed * 1.4 + j) + bless * (center.y + 120 - end.y)
			oval(petal, Vector2(5, 2.9), Color("ffd3ac") if j % 2 else PALE)
	for id: String in ["disciple_a", "disciple_b", "mother"]:
		_person(id, 1.39)
	var hands := PackedVector2Array()
	if staged("jesus"):
		glow(center - Vector2(0, 38), 120, Color(GOLD, welcome * 0.45))
		for side: int in [-1, 1]:
			var shoulder := center + Vector2(side * 26, 0)
			var elbow := center + Vector2(side * lerpf(59, 82, welcome), 54 - 25 * welcome)
			var hand := center + Vector2(side * lerpf(38, 119, welcome), 47 - 42 * welcome)
			hand = hand.lerp(center + Vector2(side * 65, 26), bless)
			_sleeve(shoulder, elbow, hand)
			hands.append(hand)
		_person("jesus", 2.12)
	for id: String in ["child_a", "child_b", "child_c"]:
		_person(id, 1.42)
	for hand in hands:
		_dot(hand, 11.5, INK)
		_dot(hand, 9.6, Color("e7b57d"))
		draw_arc(hand, 6.5, PI, PI * 1.5, 9, PALE, 2, true)


func _curve(a: Vector2, b: Vector2, c: Vector2) -> PackedVector2Array:
	var path := PackedVector2Array()
	for i in 21:
		var u := i / 20.0
		path.append(a.lerp(b, u).lerp(b.lerp(c, u), u))
	return path


func _sleeve(start: Vector2, elbow: Vector2, hand: Vector2) -> void:
	var arm := _curve(start, elbow, hand)
	draw_polyline(arm, Color("76523e"), 30, true)
	draw_polyline(arm, Color("e2c691"), 26, true)
	draw_polyline(arm, Color("f6e6c3"), 19, true)
	var cross := (hand - elbow).normalized().orthogonal() * 13
	var cuff := arm[17]
	_stroke(cuff - cross, cuff + cross, Color("a34c3b"), 8)
	_stroke(cuff - cross, cuff + cross, GOLD, 2)


func _leaf(p: Vector2, axis: Vector2, tint: Color) -> void:
	var normal := axis.orthogonal() * 0.24
	var points := PackedVector2Array([p, p + axis * 0.35 + normal, p + axis * 0.75 + normal * 0.8, p + axis, p + axis * 0.61 - normal, p + axis * 0.28 - normal * 0.9])
	_patch(points, tint, tint.darkened(0.3), 1.3)
	_stroke(p, p + axis * 0.75, tint.lightened(0.41), 1.4)


func _blossom(p: Vector2, r: float) -> void:
	for j in 5:
		var petal := p + Vector2.from_angle(j * TAU / 5) * r
		_dot(petal, r * 0.83, Color("ffe5c9") if j % 2 else Color("ffb096"))
	_dot(p, r * 0.68, GOLD)


func _jericho() -> void:
	var rustle := progress("rustling_figs")
	var welcome := progress("open_door")
	# A date palm above the road, behind the house at the edge of town.
	var crown := Vector2(886, 86)
	draw_polyline(_curve(crown, Vector2(935, 114), Vector2(914, 201)), INK, 12, true)
	draw_polyline(_curve(crown, Vector2(935, 114), Vector2(914, 201)), WOOD, 8, true)
	for i in 7:
		var angle := -3.65 + i * 0.67 + 0.05 * sin(elapsed + i)
		_leaf(crown, Vector2.from_angle(angle) * (43 + 12 * sin(i * 2.0)), JADE if i % 2 else Color("719848"))
	for k in 5:
		_dot(crown + Vector2(k * 4 - 8, sin(k) * 5 + 4), 4.5, HONEY)
	# A terraced street in Jericho. The sycamore casts a pool of shade.
	oval(Vector2(511, 272), Vector2(412, 54), Color("ab6b43"))
	oval(Vector2(511, 266), Vector2(411, 54), Color("d99a5d"))
	for i in 32:
		var p := Vector2(166 + i * 22, 297 - 19 * pow((i - 16) / 16.0, 2) + 7 * sin(i * 5))
		oval(p, Vector2(3 + i % 5, 2), Color("ffe4a57a"))
	if claim("tree", at("tree"), Vector2(264, 196)):
		_sycamore(at("tree"), rustle)
	if claim("house", at("house"), Vector2(173, 142)):
		_house(at("house"), welcome)
	if claim("crowd", at("crowd"), Vector2(129, 100)):
		_crowd(at("crowd"), 3, 4)
	if staged("zacchaeus") and page in [2, 3]:
		peg("zacchaeus", at("zacchaeus"), 1.29, 0.12 * sin(PI * rustle))
	else:
		_person("zacchaeus", 1.4)
	_person("jesus", 1.54, 0, 0.08 * sin(PI * rustle))
	if claim("coins", at("coins"), Vector2(83, 73)):
		_purse(at("coins"), progress("give_back"))


func _sycamore(p: Vector2, rustle: float) -> void:
	var wave := sin(PI * rustle)
	var foot := p + Vector2(0, 90)
	oval(foot, Vector2(148, 20), Color("62402c52"))
	for i in 7:
		var crown := p + Vector2((i - 3) * 38, -79 + (i - 3) * (i - 3) * 5 + sin(5 * i) * 6)
		var shade := JADE.lerp(Color("758d43"), (i % 3) * 0.23)
		_dot(crown + Vector2(0, 6), 52, JADE.darkened(0.38))
		_dot(crown, 51, shade)
		_dot(crown - Vector2(7, 11), 36, shade.lightened(0.14))
	var trunk := PackedVector2Array([Vector2(-53, 92), Vector2(-23, 74), Vector2(-20, 34), Vector2(-47, -12), Vector2(-100, -18), Vector2(-132, -42), Vector2(-101, -31), Vector2(-57, -33), Vector2(-72, -56), Vector2(-37, -34), Vector2(-9, -5), Vector2(7, -62), Vector2(0, -97), Vector2(21, -75), Vector2(27, -41), Vector2(77, -59), Vector2(91, -87), Vector2(90, -59), Vector2(127, -66), Vector2(99, -46), Vector2(40, -26), Vector2(17, 24), Vector2(23, 69), Vector2(59, 92), Vector2(17, 87), Vector2(4, 96), Vector2(-15, 88)])
	_patch(Transform2D(0, p) * trunk, Color("845032"), INK, 2.5)
	draw_polyline(_curve(foot - Vector2(27, 6), p + Vector2(1, 42), p - Vector2(42, 25)), Color("c4884d"), 8.5, true)
	draw_polyline(_curve(foot + Vector2(6, 0), p - Vector2(22, 36), p + Vector2(79, -49)), Color("5c3429"), 5, true)
	draw_arc(p + Vector2(2, 43), 8, -1.3, 3.9, 19, Color("512f24"), 3, true)
	for j in 18:
		var angle := PI + PI * j / 17
		var tip := p + Vector2(137 * cos(angle), -23 + sin(angle) * 81)
		tip += Vector2(sin(j * 6.72), cos(j * 3.8)) * (8 + j % 4)
		var breeze := (sin(elapsed * 1.6 + j) + 4 * wave * sin(j + 8 * rustle)) * 0.04
		var axis := Vector2.from_angle(angle + breeze + 0.31 * sin(j * 2.5))
		for k in 3:
			_leaf(tip, axis.rotated(k * 0.94 - 0.94) * (25 + 4 * sin(j)), Color("91ad50") if k == 1 else Color("619142"))
		if j % 2 and j != 5:
			for k in 2:
				var fig := tip + Vector2(k * 8, 9 + k * 4)
				_dot(fig, 6, Color("632f37"))
				_dot(fig - Vector2(1, 1), 4.9, Color("b95643"))
				_dot(fig - Vector2(2, 2), 1.8, GOLD)
	# Released leaves spiral down beside the man in the branches.
	if rustle > 0:
		for k in 9:
			var fall := smoothstep(k / 14.0, (k + 6) / 14.0, rustle)
			var leaf := p + Vector2(26 + k * 12 + 27 * sin(6 * fall + k), -56 + 154 * fall + 9 * sin(k))
			_leaf(leaf, Vector2.from_angle(fall * 5 + k) * 15, HONEY)


func _house(p: Vector2, welcome: float) -> void:
	draw_set_transform(p)
	oval(Vector2(0, 65), Vector2(101, 11), EARTH)
	draw_rect(Rect2(-84, -34, 170, 99), Color("cc8f59"))
	draw_rect(Rect2(-82, -34, 145, 99), Color("f5dcaa"))
	draw_rect(Rect2(-53, -62, 90, 43), Color("e7b77c"))
	for roof: Rect2 in [Rect2(-57, -69, 101, 11), Rect2(-90, -43, 181, 14)]:
		draw_rect(roof, WOOD)
		draw_rect(roof, INK, false, 2)
		for k in int(roof.size.x / 12):
			_stroke(roof.position + Vector2(k * 12 + 7, 1), roof.position + Vector2(k * 12 + 6, 8), HONEY, 4)
	for side: int in [-1, 1]:
		var x := side * 52
		draw_rect(Rect2(x - 15, -6, 30, 35), INK)
		draw_rect(Rect2(x - 12, -3, 24, 28), Color("458686").lerp(GOLD, welcome))
		_stroke(Vector2(x, -3), Vector2(x, 25), INK, 2.5)
		_stroke(Vector2(x - 17, 30), Vector2(x + 17, 30), WOOD, 5)
	var inside := Color("925333").lerp(Color("ffe497"), welcome)
	_dot(Vector2(0, 15), 25, INK)
	draw_rect(Rect2(-25, 15, 50, 50), INK)
	_dot(Vector2(0, 15), 22, inside)
	draw_rect(Rect2(-22, 15, 44, 48), inside)
	var edge := lerpf(21, -39, welcome)
	if absf(edge + 22) > 1:
		_patch(PackedVector2Array([Vector2(-22, 12), Vector2(edge, 12 - 9 * welcome), Vector2(edge, 63 + 5 * welcome), Vector2(-22, 63)]), Color("985030"), INK)
		_dot(Vector2(lerpf(-22, edge, 0.81), 39), 3.5, GOLD)
	glow(Vector2(0, 37), 78, Color(GOLD, welcome * 0.58))
	draw_set_transform(Vector2.ZERO)


func _purse(p: Vector2, give: float) -> void:
	var bag := p + Vector2(-9, 0)
	oval(p + Vector2(1, 21), Vector2(39, 8), EARTH)
	_dot(bag, 25, INK)
	_dot(bag - Vector2(1, 1), 22, WOOD)
	_dot(bag - Vector2(5, 6), 14, Color("c78144"))
	_patch(PackedVector2Array([bag - Vector2(9, 16), bag - Vector2(17, 33), bag + Vector2(14, -35), bag + Vector2(8, -16)]), WOOD, INK)
	_stroke(bag - Vector2(13, 20), bag + Vector2(12, -20), GOLD, 5)
	for i in 8:
		var share := smoothstep(i / 12.0, (i + 5) / 12.0, give)
		var from := p + Vector2(20 + (i % 3) * 8, 15 - i * 4)
		var coin := from.lerp(Vector2(260 + i * 15, 288 + 6 * sin(i)), share)
		coin.y -= sin(PI * share) * 32
		oval(coin, Vector2(9, 6), INK)
		oval(coin - Vector2(0, 1), Vector2(8, 4), GOLD)
		oval(coin - Vector2(2, 2), Vector2(4, 1.6), PALE)
