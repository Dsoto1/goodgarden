extends "res://scripts/activity/story_stage.gd"
## Four cloth landscapes. The thread around each miniature stops above the
## box. Each figure keeps its own control, even the lamb on the shoulders.

const CREAM := Color("fff2c9")
const GOLD := Color("ffc960")
const INK := Color("35283a")
const WOOD := Color("855039")
const DARK := Color("392c29")
const LEAF := Color("21534d")
const SHADOW := Color("21213d60")
const FRAME := Rect2(48, 51, 904, 303)


func _illustrate() -> void:
	match story:
		"good_shepherd": _pasture()
		"lost_sheep": _search()
		"good_samaritan": _roadside()
		"forgiving_father": _homecoming()
	var rim := BoardArt._round_rect(FRAME, 32)
	rim.append(rim[0])
	draw_polyline(rim, Color("202841"), 5, true)
	draw_polyline(rim, Color("f6d799"), 2, true)
	for i in 81:
		var x := 94 + i * 10
		draw_line(Vector2(x, 345), Vector2(x + 5, 345), Color("fff3cd94"), 1.6, true)


func _caption(x: float, words: String) -> void:
	var font := UiStyle.font()
	var p := Vector2(x - 100, 332)
	draw_string_outline(font, p, tr(words), HORIZONTAL_ALIGNMENT_CENTER, 200, 20, 5, INK)
	draw_string(font, p, tr(words), HORIZONTAL_ALIGNMENT_CENTER, 200, 20, CREAM)


func _wash(points: PackedVector2Array, high: Color, low: Color, y1: float, y2: float) -> void:
	var colors := PackedColorArray()
	for point in points:
		colors.append(high.lerp(low, smoothstep(y1, y2, point.y)))
	draw_polygon(points, colors)


func _tile(rect: Rect2, radius: float, color: Color) -> void:
	var edge := BoardArt._round_rect(rect, radius)
	_wash(edge, color.lightened(0.18), color.darkened(0.11), rect.position.y, rect.end.y)
	edge.append(edge[0])
	draw_polyline(edge, Color(INK, 0.62), 1.7, true)


func _sky(high: Color, low: Color, stars := 0.0) -> void:
	# A folded lip around the edge and the slight shadow of cloth on felt.
	var edge := BoardArt._round_rect(FRAME, 32)
	draw_colored_polygon(Transform2D(0, Vector2(2, 6)) * edge, SHADOW)
	_wash(edge, high, low, 51, 222)
	if stars > 0.0:
		for i in 35:
			var p := Vector2(97 + i * 23.7, 88 + 24 * sin(i * 20.6))
			var tint := Color(CREAM, stars * (0.75 + 0.24 * sin(1.44 * elapsed + i)))
			draw_circle(p, 1.4, tint, true, -1, true)
			if i % 5 == 1:
				draw_line(p - Vector2(0, 5), p + Vector2(0, 5), tint, 1.8, true)
				draw_line(p - Vector2(3, 0), p + Vector2(3, 0), tint, 1.8, true)


func _crest(x: float, y: float, amplitude: float, phase: float) -> float:
	var a := (x - FRAME.position.x) * 0.16 / 14.125 + phase
	return y + (sin(a) + sin(a * 2.5) * 0.28) * amplitude


func _hill(y: float, amplitude: float, phase: float, tint: Color) -> void:
	var crest := PackedVector2Array()
	for j in 65:
		var x := 48 + j * 14.125
		crest.append(Vector2(x, _crest(x, y, amplitude, phase)))
	var bottom := BoardArt._round_rect(FRAME, 32).slice(14)
	_wash(crest + bottom, tint.lightened(0.11), tint.darkened(0.25), y - amplitude, 352)
	draw_polyline(crest, tint.lightened(0.36), 2.2, true)


func _tree(x: float, y: float, h: float, color := LEAF) -> void:
	var root := Vector2(x, y)
	draw_line(root, root - Vector2(0, h * 0.44), WOOD, h * 0.09, true)
	var p := root - Vector2(0, h * 0.58)
	oval(p, Vector2(h * 0.15, h * 0.42), color.darkened(0.26))
	oval(p - Vector2(h * 0.03, h * 0.03), Vector2(h * 0.11, h * 0.39), color)
	for i in 3:
		var tip := root - Vector2(0, h * (0.32 + 0.13 * i))
		draw_line(tip, tip + Vector2(-0.07, -0.1) * h, color.lightened(0.24), 2.3, true)


func _flowers(x: float, y: float, tint := CREAM) -> void:
	for i in 5:
		var p := Vector2(x + 7 * i, y + sin(i * 5.0) * 3)
		var bud := p + Vector2(3 * (i - 2) + sin(elapsed + x) * 1.5, -14 + cos(i * 11.0) * 5)
		draw_line(p, bud, Color("346140"), 2.3, true)
		if i % 2 == 0:
			draw_circle(bud, 4.1, tint, true, -1, true)
			draw_circle(bud, 1.8, GOLD, true, -1, true)


func _person(id: String, p: Vector2, scale_by: float, lean := 0.0) -> void:
	if staged(id):
		var feet := 37.0
		match id:
			"coins": feet = 27.0
			"donkey", "pigs": feet = 32.0
		oval(p + Vector2(0, feet * scale_by), Vector2(25, 6) * scale_by, SHADOW)
		peg(id, p, scale_by, lean)


# A sleeve follows its elbow, so the father can both hold one son close
# and leave the other room to choose.
func _sleeve(start: Vector2, elbow: Vector2, hand: Vector2, hue: Color) -> void:
	var points := PackedVector2Array([start, elbow, hand])
	for width: int in [20, 16]:
		var tint := WOOD if width == 20 else hue
		draw_polyline(points, tint, width, true)
		draw_circle(elbow, width * 0.5, tint, true, -1, true)
	var cuff := (hand - elbow).normalized()
	draw_line(hand - cuff * 10, hand - cuff * 6, GOLD, 17, true)
	draw_circle(hand, 9, WOOD, true, -1, true)
	draw_circle(hand, 7, Color("f0ba82"), true, -1, true)


func _fold(p: Vector2, size_by: float, opening: float) -> void:
	draw_set_transform(p, 0.0, Vector2.ONE * size_by)
	oval(Vector2.DOWN * 5, Vector2(161, 85), SHADOW)
	oval(Vector2.ZERO, Vector2(156, 83), Color("909750"))
	# The east wall ends in two posts. The gate swings towards the rear one.
	for layer in 2:
		for i in 27:
			var a := lerpf(1.0, TAU - 0.18, i / 26.0)
			var stone := Vector2(cos(a) * 147, sin(a) * 83 - 10 * layer)
			var sand := Color("ead09d") if i % 3 else Color("d3a276")
			_tile(Rect2(stone - Vector2(16, 9), Vector2(32, 18)), 6, sand.darkened(0.22 * (1 - layer)))
	var hinge := Vector2(145, -15)
	var latch := Vector2(79, 70)
	# The gate appears shorter as it swings away, towards the hills.
	var swing := lerpf(2.385, -0.39, opening)
	var bar := Vector2.from_angle(swing) * Vector2(91, 124) * (1.0 - opening * 0.32)
	for h: int in [7, 31]:
		var top := hinge - Vector2(0, h)
		draw_line(top, top + bar, DARK, 11, true)
		draw_line(top, top + bar, WOOD.lightened(0.25), 7, true)
	for j in 5:
		var plank := hinge + bar * ((j + 0.5) / 5)
		_tile(Rect2(plank - Vector2(6, 40), Vector2(12, 45)), 2, Color("b57244"))
		draw_circle(plank - Vector2(0, 31), 2, CREAM)
	for end: Vector2 in [hinge, latch]:
		_tile(Rect2(end - Vector2(9, 52), Vector2(18, 59)), 3, WOOD)
		oval(end - Vector2(0, 52), Vector2(10, 4), Color("eac48a"))
	draw_set_transform(Vector2.ZERO)


# Tufts, ears, a little bell. Heads turn independently of the woolly body.
func _lamb(p: Vector2, size_by: float, face: float, sleepy := false, graze := 0.0, carried := false) -> void:
	draw_set_transform(p, 0, Vector2.ONE * size_by)
	if not carried:
		oval(Vector2(1, 23), Vector2(27, 5), SHADOW)
	for x: int in [-15, 13]:
		draw_line(Vector2(x, 6), Vector2(x, 23), DARK, 6, true)
	for i in 9:
		var point := Vector2.from_angle(i * TAU / 9) * Vector2(18, 10)
		draw_circle(point, 10, Color("c3a786"), true, -1, true)
		draw_circle(point - Vector2(0, 2), 9.4, Color("fff4d9"), true, -1, true)
	oval(Vector2.ZERO, Vector2(21, 14), Color("fff4d9"))
	for i in 3:
		draw_arc(Vector2(8 * i - 8, 4 * sin(i * 4.0)), 4, 0, PI, 9, Color("e4cba7"), 1.7, true)
	var head := Vector2(21 * face, -4 + graze * 17)
	oval(head + Vector2(0, 12), Vector2(5, 6), GOLD)
	for d: int in [-1, 1]:
		oval(head + Vector2(11 * d, -6), Vector2(7, 4), DARK)
	oval(head, Vector2(12, 14), Color("604336"))
	for i in 3:
		draw_circle(head + Vector2(i * 6 - 6, -12), 5, CREAM, true, -1, true)
	for side: int in [-1, 1]:
		var eye := head + Vector2(5 * side, -2)
		if sleepy:
			draw_arc(eye, 2.6, 0, PI, 7, DARK, 1.6, true)
		else:
			draw_circle(eye, 2.5, DARK, true, -1, true)
			draw_circle(eye - Vector2(0.7, 0.9), 1, Color.WHITE)
	oval(head + Vector2(0, 6), Vector2(4, 2.7), Color("e69d82"))
	draw_set_transform(Vector2.ZERO)


func _pasture() -> void:
	var dawn := progress("shepherd_dawn")
	var opened := progress("fold_opens")
	_sky(Color("292d66").lerp(Color("4793ba"), dawn), Color("946782").lerp(Color("fff0ab"), dawn), 1 - dawn)
	var sun := Vector2(675, 150 - 57 * dawn)
	glow(sun, minf(85, sun.y - 52), Color(GOLD, dawn))
	draw_circle(sun, 27, Color(CREAM, dawn), true, -1, true)
	if dawn < 1.0:
		draw_circle(Vector2(310, 89), 20, Color(CREAM, 1.0 - dawn), true, -1, true)
		draw_circle(Vector2(318, 83), 18, Color("36376a", 1.0 - dawn), true, -1, true)
	if dawn > 0.0:
		for i in 3:
			var p := Vector2(758 + 38 * dawn + i * 31, 80 + 9 * i)
			var flap := 0.35 * sin(elapsed * 2.6 + i)
			for side: int in [-1, 1]:
				draw_arc(p + Vector2(7 * side, 3), 8, 3.6 + flap, 5.8 + flap, 12, Color(LEAF, dawn), 2.2, true)
	_hill(143, 22, 1.6, Color("304766").lerp(Color("639895"), dawn))
	_hill(176, 18, 4.2, Color("425573").lerp(Color("a4b96a"), dawn))
	for i in 4:
		var x := 537 + i * 22
		_tree(x, _crest(x, 210, 20, 0) + 1, 75 + 24 * sin(i * 9.0))
	_hill(210, 20, 0.0, Color("395369").lerp(Color("82ad56"), dawn))
	var pool := Vector2(809, 275)
	oval(pool, Vector2(109, 32), Color("d9b276"))
	oval(pool, Vector2(103, 28), Color("479ba0"))
	for j in 9:
		var center := pool + Vector2(sin(j * 23 + elapsed * 1.1) * 56, j * 5 - 20)
		draw_line(center - Vector2(9, 0), center + Vector2(9, 0), Color("b3efe2"), 2, true)
	_fold(Vector2(244, 211), 1.0, opened)
	if dawn < 1.0:
		draw_colored_polygon(BoardArt._round_rect(FRAME, 32), Color("292952", 0.28 * (1 - dawn)))
	_person("shepherd", at("shepherd"), 1.82)
	for i in 5:
		var id := "sheep_%d" % (i + 1)
		var p := at(id)
		var attention := smoothstep(0.11 * i, 0.52 + 0.11 * i, opened)
		var head := lerpf(-0.7 if i % 2 == 0 else 0.0, 0.88, attention)
		if page >= 5:
			head = -0.85 if i in [1, 4] else 0.85
		if claim(id, p + Vector2(4 * head, 1), Vector2(64, 54)):
			var grazing := 0.55 + sin(elapsed * 1.9 + i) * 0.42 if page >= 5 and i in [2, 3] else 0.0
			_lamb(p, 0.88, head, attention < 0.3, grazing)
	for x: int in [82, 388, 541, 605, 882]:
		_flowers(x, 294, Color("ff9273") if x % 2 else CREAM)
	_caption(244, "The sheepfold")
	_caption(772, "Green fields")


func _search() -> void:
	var carry := progress("lamb_lifted")
	var rejoice := progress("sheep_rejoicing")
	_sky(Color("222c53"), Color("bf7977").lerp(Color("ffc77e"), rejoice), 1.0)
	# A high moon and a pass between two slopes.
	glow(Vector2(734, 96), 43, Color("f8f0c8a0"))
	draw_circle(Vector2(734, 96), 24, CREAM, true, -1, true)
	_hill(159, 31, 3.0, Color("705784"))
	for summit: Vector2 in [Vector2(566, 101), Vector2(817, 79), Vector2(734, 134)]:
		var foot := Vector2(summit.x - 149, 248)
		var east := Vector2(summit.x + 124, 249)
		var bend := summit + Vector2(14, 61)
		_wash(PackedVector2Array([foot, summit, east]), Color("c79996"), Color("51667d"), summit.y, 224)
		draw_colored_polygon(PackedVector2Array([summit, east, foot.lerp(east, 0.55), bend]), Color("483d60"))
		draw_line(summit, bend, Color("f7ceb2"), 2, true)
	_hill(185, 11, 0.7, Color("445775"))
	for i in 5:
		var x := 742 + i * 37
		_tree(x, _crest(x, 222, 27, 3.7) + 1, 65 + 25 * sin(i * 8.0), Color("2d425b"))
	_hill(222, 27, 3.7, Color("3b786e"))
	var track := PackedVector2Array()
	for i in 41:
		var u := i / 40.0
		track.append(Vector2(238 + u * 575, 250 + 22 * sin(u * 9.2) - 25 * u))
	draw_polyline(track, Color("614152"), 32, true)
	draw_polyline(track, Color("bf9469"), 28, true)
	for i in range(2, 40, 2):
		oval(track[i], Vector2(6, 3), Color("edd7a6"))
	_tile(Rect2(731, 248, 42, 28), 13, Color("788892"))
	_tile(Rect2(759, 230, 94, 59), 23, Color("9a928b"))
	_tile(Rect2(797, 268, 81, 25), 11, Color("73667b"))
	_flowers(826, 251, Color("edb3cd"))
	_fold(Vector2(197, 211), 0.83, 0)
	if claim("flock", at("flock"), Vector2(167, 99)):
		for i in 11:
			var p := at("flock") + Vector2((i % 4) * 40 - 58 + (20 if i > 7 else 0), (i / 4 - 1) * 26)
			var face := lerpf(0.8 if i % 2 else -0.6, 0.87, rejoice)
			_lamb(p, 0.57, face)
	for friend: String in ["friend_a", "friend_b"]:
		var f := at(friend)
		_person(friend, f, 1.42, -0.1 * rejoice)
		if rejoice > 0.0 and staged(friend):
			var sleeve := Color("659252") if friend == "friend_a" else Color("6689be")
			_sleeve(f + Vector2(-13, -5), f + Vector2(-25, 10 - 10 * rejoice), f + Vector2(-36, 22 - 49 * rejoice), sleeve)
	var together := staged("shepherd") and staged("lost")
	var lifted := smoothstep(0.0, 0.48, carry) if together else 0.0
	var walk := smoothstep(0.43, 1.0, carry)
	var shepherd := at("shepherd") - Vector2(84 * walk, 6 * absf(sin(walk * PI * 3)))
	_person("shepherd", shepherd, 1.93, -0.07 * lifted)
	var lamb := at("lost").lerp(shepherd + Vector2(42, -38), lifted)
	lamb.y -= sin(lifted * PI) * 59
	if claim("lost", lamb, Vector2(83, 63)):
		_lamb(lamb, 1.24, -0.55 + lifted * 1.44, false, 0, lifted > 0.1)
		if lifted > 0.1:
			var hold := shepherd + Vector2(26, -8)
			_sleeve(hold, hold + Vector2(15, 22 - 10 * lifted), hold + Vector2(28, 23 - 30 * lifted), WOOD)
	# The warm colour travels back across the hills, from friend to friend.
	for i in 18:
		var spark := Vector2(137 + i * 37, 105 + 25 * cos(i * 8.1 + elapsed * 0.6))
		var strength := smoothstep(i * 0.025, 0.55 + i * 0.025, rejoice)
		if strength > 0.01:
			glow(spark, 14, Color(GOLD, strength))
			draw_circle(spark, 2.8, Color(CREAM, strength), true, -1, true)
	_caption(199, "The sheepfold")
	_caption(786, "The wild hills")


func _arch(p: Vector2, r: float, h: float, tint: Color) -> void:
	draw_circle(p, r, tint, true, -1, true)
	draw_rect(Rect2(p - Vector2(r, 0), Vector2(r * 2, h)), tint)


func _city(p: Vector2, hue: Color) -> void:
	oval(p, Vector2(60, 9), SHADOW)
	_arch(p - Vector2(0, 44), 22, 20, hue)
	_tile(Rect2(p - Vector2(39, 41), Vector2(78, 39)), 2, Color("f0c890"))
	_arch(p - Vector2(0, 14), 11, 13, DARK)
	for side: int in [-1, 1]:
		var wall := p + Vector2(39 * side, -56 + side * 4)
		_tile(Rect2(wall - Vector2(12, 0), Vector2(24, p.y - wall.y)), 2, Color("d5a371"))
		draw_line(wall - Vector2(13, 1), wall + Vector2(13, -1), WOOD, 5)
		for i in 3:
			draw_rect(Rect2(wall + Vector2(i * 10 - 13, -8), Vector2(6, 8)), CREAM)
		_arch(wall + Vector2(0, 15), 3, 8, DARK)
	for x: int in [-18, 0, 18]:
		_arch(p + Vector2(x, -33), 3, 5, hue)


func _lamp(p: Vector2, lit: float) -> void:
	var amber := Color("b96436").lerp(GOLD, lit)
	glow(p, minf(p.y - 52, 37), Color(GOLD, lit * (0.88 + sin(elapsed * 3.3 + p.x) * 0.1)))
	draw_line(p - Vector2(0, 12), p + Vector2(0, 12), WOOD, 8, true)
	_tile(Rect2(p - Vector2(7, 8), Vector2(14, 16)), 3, amber)
	oval(p, Vector2(3, 6), Color(CREAM, lit))


# An arched doorway, woven awning, and the welcoming pool of light cast
# by the open door. The home and the inn have different rooflines.
func _porch(p: Vector2, lit: float, home := false) -> void:
	oval(p + Vector2(0, 2), Vector2(105, 11), SHADOW)
	_tile(Rect2(p - Vector2(91, 73), Vector2(182, 73)), 3, Color("da9e68"))
	var w := 125 if home else 87
	_tile(Rect2(p - Vector2(w / 2.0, 119), Vector2(w, 119)), 3, Color("efcb93"))
	var tile := Color("b2483b") if home else Color("287174")
	var gable := PackedVector2Array([p + Vector2(-w * 0.5 - 11, -111), p + Vector2(-w * 0.36, -137), p + Vector2(w * 0.36, -137), p + Vector2(w * 0.5 + 11, -111)])
	_wash(gable, tile.lightened(0.13), tile.darkened(0.24), p.y - 137, p.y - 111)
	for i in 13:
		var t := i / 12.0
		draw_line(gable[1].lerp(gable[2], t), gable[0].lerp(gable[3], t), tile.lightened(0.4), 1.7, true)
	for i in 3:
		var window := p + Vector2(-23 + i * 23, -93)
		_arch(window, 7, 15, WOOD)
		_arch(window, 5, 13, Color("4e3544").lerp(CREAM, lit))
		draw_line(window - Vector2(0, 6), window + Vector2(0, 14), WOOD, 1.5)
	for side: int in [-1, 1]:
		var wing := p + Vector2(side * 66, -35)
		_arch(wing, 16, 34, Color("965537"))
		_arch(wing, 12, 34, Color("563239").lerp(GOLD, lit))
		_lamp(wing - Vector2(25 * side, 0), lit)
	_arch(p - Vector2(0, 31), 28, 31, WOOD)
	_arch(p - Vector2(0, 30), 23, 30, Color("462e38").lerp(CREAM, lit))
	for i in 15:
		var strip := p + Vector2(i * 13 - 91, -68)
		_tile(Rect2(strip - Vector2(6.5, 9), Vector2(13, 19)), 4, CREAM if i % 2 else tile)
	if lit > 0:
		var pool := PackedVector2Array([p + Vector2(-23, 0), p + Vector2(23, 0), p + Vector2(78, 86), p + Vector2(-78, 86)])
		_wash(pool, Color(GOLD, 0.8 * lit), Color(CREAM, 0), p.y, p.y + 86)
		glow(p + Vector2(0, -16), 68, Color(GOLD, lit * 0.72))


func _roadside() -> void:
	var kindness := progress("samaritan_kneels")
	var lamp := progress("inn_lamplight")
	var morning := enter if page == 7 else float(page > 7)
	var dusk := lamp * (1.0 - morning)
	_sky(Color("cc7773").lerp(Color("273662"), dusk), Color("ffdf95").lerp(Color("c28070"), dusk), dusk)
	draw_circle(Vector2(250, 104 + 57 * dusk), 30, CREAM, true, -1, true)
	_hill(134, 28, 3.0, Color("bb7061").lerp(Color("57426e"), dusk))
	_hill(178, 26, 5.2, Color("db9d58").lerp(Color("886376"), dusk))
	_hill(225, 26, 0.1, Color("bf7750").lerp(Color("865058"), dusk))
	var track := PackedVector2Array()
	for i in 65:
		var t := i / 64.0
		var y := 150 + 123 * t - 22 * sin(t * 7.3)
		track.append(Vector2(122 + t * 763, lerpf(y, 153, smoothstep(0.76, 1, t))))
	draw_polyline(track, WOOD, 47, true)
	draw_polyline(track, Color("f8cd8a").lerp(Color("dda771"), dusk), 43, true)
	for i in range(2, 64, 2):
		var p := track[i] + Vector2(0, 5 * sin(i * 7.2))
		oval(p, Vector2(4, 2), Color("be7f55"))
	_city(Vector2(119, 156), Color("41898d"))
	_city(Vector2(880, 169), Color("ba5545"))
	_tree(587, 189, 108)
	_tree(606, 192, 85)
	_porch(Vector2(701, 203), lamp)
	for x: int in [121, 274, 888]:
		_flowers(x, 290)
	var recede := enter if page == 6 else float(page > 6)
	_person("priest", at("priest"), 1.07 - recede * 0.3)
	_person("levite", at("levite"), 1.02 - recede * 0.3)
	_person("donkey", at("donkey"), 1.57)
	_person("innkeeper", at("innkeeper"), 1.56)
	var traveler := at("traveler")
	var man := at("samaritan")
	# He crosses to the traveller and bends down to his level.
	var kneel := kindness if page == 5 and staged("traveler") and staged("samaritan") else 0.0
	man += Vector2(-21, 15) * kneel
	if page < 2:
		_person("traveler", traveler, 1.36)
	elif staged("traveler"):
		if page >= 6:
			_tile(Rect2(traveler - Vector2(78, 18), Vector2(156, 44)), 14, Color("723738"))
			_tile(Rect2(traveler + Vector2(27, -23), Vector2(42, 47)), 9, CREAM)
		else:
			oval(traveler + Vector2(0, 19), Vector2(67, 10), SHADOW)
		peg("traveler", traveler, 1.42, PI * 0.5)
		if page >= 6:
			var bandage := traveler + Vector2(37, 0)
			draw_arc(bandage, 15.5, -1.29, 1.14, 14, WOOD, 9, true)
			draw_arc(bandage, 15.5, -1.28, 1.13, 14, CREAM, 7, true)
			_tile(Rect2(traveler - Vector2(68, 22), Vector2(85, 48)), 8, Color("36737b"))
			for i in 3:
				draw_line(traveler + Vector2(-12 + 9 * i, -21), traveler + Vector2(-12 + 9 * i, 25), CREAM, 3)
	_person("samaritan", man, 1.63 - kneel * 0.34, -0.56 * kneel)
	if kneel > 0.01:
		var reach := man.lerp(traveler + Vector2(38, -21), kneel)
		_sleeve(man - Vector2(12, 7), man + Vector2(-37, 17), reach, Color("c55c43"))
	# The two silver pieces pass from one hand to the other, one at a time.
	if page >= 7 and staged("samaritan") and staged("innkeeper"):
		var payment := progress("two_denarii")
		var keeper := at("innkeeper")
		var offer := man + Vector2(56, -8)
		var take := keeper - Vector2(55, 8)
		_sleeve(man + Vector2(16, -4), man + Vector2(33, 9), offer, Color("c55c43"))
		_sleeve(keeper - Vector2(16, 4), keeper + Vector2(-33, 9), take, Color("7e9854"))
		for i in 2:
			var t := smoothstep(i * 0.24, 0.76 + i * 0.24, payment)
			var coin := offer.lerp(take, t) + Vector2(-11 + 22 * i, -17 - 31 * sin(PI * t))
			draw_circle(coin, 11, DARK, true, -1, true)
			draw_circle(coin, 9.5, Color("c7cfdb"), true, -1, true)
			draw_arc(coin, 6.4, 0, TAU, 16, Color("858398"), 1.8, true)
			draw_circle(coin + Vector2(-3, -3), 3, Color.WHITE, true, -1, true)
	_caption(131, "Jerusalem")
	_caption(701, "The inn")
	_caption(875, "Jericho")


func _harvest() -> void:
	# Curved drill rows follow the hill. Only the heads of wheat nod.
	oval(Vector2(632, 274), Vector2(125, 35), Color("975034"))
	for i in 4:
		var furrow := PackedVector2Array()
		for j in 21:
			var u := j * 0.05
			var width := 100 - absf(i - 1.5) * 11
			furrow.append(Vector2(634 + (2 * u - 1) * width, 254 + 11 * i + 13 * sin(u * PI)))
		draw_polyline(furrow, Color("d48b48"), 5, true)
	for i in 19:
		var stem := Vector2(530 + i * 11, 278 + 11 * sin(i * 0.17))
		var head := stem + Vector2(7 * sin(i * 13.5) + 4 * sin(i * 0.28 + elapsed), -42 + 11 * cos(i * 3.4))
		draw_line(stem, head, GOLD, 2.7, true)
		for j in 3:
			var grain := head + Vector2(0, j * 6)
			draw_line(grain, grain - Vector2(5, 6), Color("f8b34d"), 4, true)
			draw_line(grain, grain - Vector2(-5, 6), CREAM, 4, true)


func _festive_table(p: Vector2) -> void:
	if not claim("feast", p, Vector2(153, 93)):
		return
	oval(p + Vector2(0, 32), Vector2(76, 9), SHADOW)
	for side: int in [-1, 1]:
		_tile(Rect2(p + Vector2(side * 51 - 7, 2), Vector2(14, 33)), 3, WOOD)
	_tile(Rect2(p - Vector2(74, 14), Vector2(148, 22)), 7, WOOD)
	_tile(Rect2(p - Vector2(76, 10), Vector2(152, 30)), 6, CREAM)
	for i in 15:
		var stitch := Vector2(-64 + i * 9, 8)
		draw_rect(Rect2(p + stitch, Vector2(5, 5)), Color("b64442"))
	_tile(Rect2(p - Vector2(22, 9), Vector2(44, 37)), 3, Color("a53646"))
	draw_line(p - Vector2(19, -20), p + Vector2(19, 20), GOLD, 3)
	for side: int in [-1, 1]:
		var jug := p + Vector2(side * 54, -29)
		oval(jug, Vector2(11, 17), Color("438581"))
		draw_arc(jug + Vector2(side * 9, -3), 6, 0, TAU, 15, LEAF, 3, true)
		_tile(Rect2(jug - Vector2(8, 24), Vector2(16, 11)), 3, Color("328080"))
		draw_line(jug - Vector2(10, 3), jug + Vector2(10, -3), GOLD, 3)
	oval(p - Vector2(2, 17), Vector2(37, 6), Color("b87743"))
	oval(p - Vector2(9, 23), Vector2(23, 12), Color("e69745"))
	for i in 3:
		draw_line(p + Vector2(-22 + i * 10, -32), p + Vector2(-16 + i * 10, -23), CREAM, 3, true)
	for i in 7:
		var grape := p + Vector2(12 + i % 3 * 8 + i / 3 * 4, -17 - i / 3 * 7)
		draw_circle(grape, 5, Color("663954"), true, -1, true)
		draw_circle(grape - Vector2(1, 1), 2.5, Color("bb6f9a"), true, -1, true)


func _best_robe(p: Vector2, tilt: float) -> void:
	# An embroidered over-robe, with a gold clasp over the red tunic.
	draw_set_transform(p, tilt)
	for side: int in [-1, 1]:
		var panel := PackedVector2Array([
			Vector2(side * 26, -9), Vector2(side * 21, -14),
			Vector2(0, 7), Vector2(side * 16, 55), Vector2(side * 33, 51)
		])
		_wash(panel, Color("ab5972"), Color("642f54"), -14, 55)
		draw_polyline(panel.slice(1), GOLD, 3, true)
		for i in 4:
			draw_circle(Vector2(side * (11 + i * 3), 13 + i * 10), 2.4, CREAM)
	draw_circle(Vector2(0, 7), 7, WOOD, true, -1, true)
	draw_circle(Vector2(0, 7), 5.5, GOLD, true, -1, true)
	draw_circle(Vector2(-1, 5), 2.1, CREAM, true, -1, true)
	draw_set_transform(Vector2.ZERO)


func _homecoming() -> void:
	var hug := progress("father_embraces") if page < 9 and staged("younger") and staged("father") else 0.0
	var music := progress("feast_lanterns")
	var invitation := progress("father_invites")
	_sky(Color("75acbb").lerp(Color("233260"), music), Color("ffe7a0").lerp(Color("e78e75"), music), music)
	var sun := Vector2(451, 102 + music * 55)
	draw_circle(sun, 31, Color(CREAM, 1 - music), true, -1, true)
	_hill(147, 30, 3.4, Color("856480"))
	_hill(185, 35, 0.5, Color("c38054"))
	for i in 7:
		var x := 687 + i * 32
		_tree(x, _crest(x, 211, 22, 1.24) + 1, 87 + 35 * cos(i * 2.4), Color("4d7270"))
	_hill(211, 22, 1.24, Color("c69b51").lerp(Color("90614c"), music))
	var lane := PackedVector2Array()
	for i in 44:
		var width := 17 * (1.0 - smoothstep(25, 44, i))
		var p := Vector2(201 + 17 * i, 226 + 16 * sin(i * 0.16))
		p.y = maxf(p.y, _crest(p.x, 211, 22, 1.24) + width + 2)
		lane.append(p + Vector2(0, width))
		lane.insert(0, p - Vector2(0, width))
	_wash(lane, Color("d9ab70"), Color("ffddae"), 194, 253)
	_tree(336, 202, 101)
	_tree(374, 197, 84)
	_porch(Vector2(205, 225), music, true)
	_harvest()
	# Light the lanterns from the door out towards the field.
	if page >= 9:
		var string := PackedVector2Array()
		for i in 61:
			var t := i / 60.0
			string.append(Vector2(122 + 502 * t, 68 + 27 * sin(PI * t)))
		draw_polyline(string, WOOD, 3, true)
		for i in 9:
			var hook := string[6 * i + 6]
			var shade := smoothstep(0.07 * i, 0.41 + 0.07 * i, music)
			draw_line(hook, hook + Vector2(0, 14), WOOD, 2)
			_lamp(hook + Vector2(0, 19), shade)
	_person("coins", at("coins"), 1.3)
	var far := enter if page == 6 else float(page > 6)
	_person("pigs", at("pigs"), 1.76 - far * 0.6)
	_person("older", at("older"), 1.6)
	var father := at("father") + Vector2(27 * hug + invitation * 26, -6 * sin(hug * PI))
	var son := at("younger") - Vector2(11 * hug, 0)
	_person("father", father, 1.89, hug * 0.12 + invitation * 0.09)
	_person("younger", son, 1.68, -hug * 0.17)
	if page >= 8 and staged("younger"):
		_best_robe(son, -hug * 0.17)
	if hug > 0.0:
		# The two faces come close. His arm settles round his son's shoulders.
		var hand := father + Vector2(27 + hug * 47, 17 - 26 * hug)
		_sleeve(father + Vector2(0, -9), father + Vector2(36, 12 - hug * 17), hand, CREAM)
	if invitation > 0.0 and staged("father"):
		# The older brother remains outside. The father's hand stays open.
		var wrist := father + Vector2(27 + invitation * 40, 28 - 35 * invitation)
		_sleeve(father + Vector2(18, -5), father + Vector2(39, 16), wrist, CREAM)
	_festive_table(at("feast"))
	_flowers(85, 287, Color("f09780"))
	_flowers(475, 306)
	_caption(192, "Home")
	_caption(627, "The field")
	_caption(858, "A far country")
