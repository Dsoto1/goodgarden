extends RefCounted
## Match the plaything on the path. Draw on the book's existing button,
## only when it changes. No timer, extra viewport or new texture sheet.
const Art := preload("res://scripts/activity/activity_art.gd")
const CORAL := Color("ed5050")
const GOLD := Color("ffc438")
const INK := Color("6f3021")


static func paint(ci: Control, kind: String, at: Vector2, edge: float) -> void:
	if edge < 8:
		return
	ci.draw_set_transform(at, 0, Vector2.ONE * edge / 100.0)
	match kind:
		"cat": _yarn(ci)
		"puppy": _twig(ci)
		"calf": _ball(ci)
		"foal": _flag(ci)
		"piglet":
			_stamp(ci, "leaf", Vector2(15, 6), 60)
			Art.paint(ci, Art.picture("acorn"), Rect2(-44, -39, 75, 78))
		"bunny":
			_stamp(ci, "leaf", Vector2(21, 19), 50)
			Art.paint(ci, Art.picture("pressed_daisy"), Rect2(-45, -45, 77, 77))
		"bird":
			_stamp(ci, "sunflower", Vector2(-7, 7), 70)
			_stamp(ci, "music", Vector2(25, -20), 38)
		"lamb":
			for i in 12:
				ci.draw_circle(Vector2.from_angle(PI + (i + 1.0) * PI / 13.0) * 37.0 + Vector2.DOWN * 3, 1.65, Color("d38a26"), true, -1, true)
			_stamp(ci, "sheep", Vector2(0, -6), 51)
			for i in 5:
				_stamp(ci, ["flower", "lavender", "sweetpea"][i % 3], Vector2(17 * (i - 2), 29 - absi(i - 2) * 3), 23)
	for place: Vector2 in [Vector2(-42, -24), Vector2(42, 5)]:
		_stamp(ci, "star", place, 13)
	ci.draw_set_transform(Vector2.ZERO)


static func _stamp(ci: Control, item: String, at: Vector2, size: float) -> void:
	Icon.draw(ci, item, Rect2(at - Vector2.ONE * size * 0.5, Vector2.ONE * size))


## A forked branch with a cut end, a little knot, and a fresh leaf.
static func _twig(ci: Control) -> void:
	var a := Vector2(-33, 28)
	var b := Vector2(37, -15)
	for layer: Array in [[INK, 13.0, 0], [Color("b96630"), 10.5, 0], [Color("df8e38"), 5.0, -2], [Color("ffe09c"), 1.0, -4]]:
		var up := Vector2.DOWN * float(layer[2])
		ci.draw_line(a + up, b + up, layer[0], layer[1], true)
		ci.draw_line(Vector2(5, 3) + up, Vector2(4, -20), layer[0], layer[1] * 0.58, true)
	ci.draw_circle(b, 6.7, INK, true, -1, true)
	ci.draw_circle(b, 5.3, Color("b96630"), true, -1, true)
	ci.draw_circle(b - Vector2(1.5, 1.5), 2.3, Color("e69746"), true, -1, true)
	ci.draw_circle(a, 6.7, INK, true, -1, true)
	ci.draw_circle(a, 5.3, Color("ffcb71"), true, -1, true)
	ci.draw_circle(a, 3.3, Color("a55828"), false, 0.8, true)
	var knot := Vector2(-9, 13)
	ci.draw_circle(knot, 2.75, INK, true, -1, true)
	ci.draw_circle(knot, 1.7, Color("d18538"), true, -1, true)
	ci.draw_line(Vector2(13, -1), Vector2(26, -8), Color("78361f"), 1.2, true)
	ci.draw_line(Vector2(-28, 28), Vector2(-17, 21), Color("78361f"), 1.2, true)
	_stamp(ci, "leaf", Vector2(14, -24), 37)


static func _flag(ci: Control) -> void:
	var tip := Vector2(-30, -32)
	var base := Vector2(-25, 35)
	for stripe: Array in [[Color("924218"), 1.0], [GOLD, 0.93], [CORAL, 0.74]]:
		var cloth := PackedVector2Array()
		for side in [1, -1]:
			for i in 25:
				var u := (i if side == 1 else 24 - i) / 24.0
				cloth.append(Vector2(-29 + u * 73, -11 - sin(TAU * u) * 7.0 + side * (19 - 18 * u) * float(stripe[1])))
		ci.draw_colored_polygon(cloth, stripe[0])
		ci.draw_polyline(cloth, stripe[0], 1.0, true)
	ci.draw_line(base, tip, INK, 5.5, true)
	ci.draw_line(base, tip, Color("d18538"), 3.5, true)
	ci.draw_circle(tip, 6.0, INK, true, -1, true)
	ci.draw_circle(tip, 5.0, GOLD, true, -1, true)
	ci.draw_circle(tip - Vector2(1.5, 1.5), 2.0, Color.WHITE, true, -1, true)
	_stamp(ci, "star", Vector2(-15, -17), 17)
	_stamp(ci, "leaf", Vector2(-19, 31), 29)


## Six painted panels. The stitching follows a curve over the ball.
static func _ball(ci: Control) -> void:
	var pin := Vector2(-12, -18)
	ci.draw_circle(Vector2.ZERO, 37.5, INK, true, -1, true)
	for i in 6:
		var face := PackedVector2Array()
		var tint: Color = [CORAL, Color("fff3cd"), Color("18a7a1")][i % 3]
		var shades := PackedColorArray()
		for side in 2:
			var rim := Vector2.from_angle((i + side) * TAU / 6.0 - 0.52) * 36.0
			for j in 10:
				var t := j / 10.0 if side == 0 else 1.0 - j / 10.0
				var at := pin.lerp(rim, t) - pin * (0.68 * t * (1.0 - t))
				face.append(at)
				shades.append(tint.lightened(0.22).lerp(tint.darkened(0.21), (at.y + 36.0) / 72))
			if side == 0:
				for k in 12:
					var edge := Vector2.from_angle((i + k / 12.0) * TAU / 6.0 - 0.52)
					face.append(edge * 36.0)
					shades.append(tint.darkened(0.13 + 0.1 * edge.y))
		ci.draw_polygon(face, shades)
		ci.draw_polyline(face.slice(0, 11), Color("8e441887"), 0.95, true)
	ci.draw_circle(pin, 9, Color("b6672d"), true, -1, true)
	ci.draw_circle(pin, 7.8, GOLD, true, -1, true)
	ci.draw_circle(pin - Vector2(2, 3), 3.2, Color("fffad4"), true, -1, true)
	ci.draw_arc(Vector2.ZERO, 31, 3.42, 3.97, 16, Color("ffffff99"), 2.4, true)


## Wind three bands of coral yarn over each other and leave a loose curl.
static func _yarn(ci: Control) -> void:
	var curl := PackedVector2Array()
	for i in 27:
		curl.append(Vector2(-39 + i * 3, 33 + 3.25 * sin(i * 0.41)))
	var center := Vector2(0, -4)
	ci.draw_circle(center, 33.8, Color("91223e"), true, -1, true)
	ci.draw_circle(center, 32.3, CORAL, true, -1, true)
	_strand(ci, curl)
	for p: Vector2 in [curl[0], curl[-1]]:
		ci.draw_circle(p, 3.8, Color("a61f3e"), true, -1, true)
		ci.draw_circle(p, 2.9, CORAL, true, -1, true)
		ci.draw_circle(p, 1.2, Color("ff9c79"), true, -1, true)
	for tilt: float in [0.22, -0.95, 0.76]:
		for i in range(-2, 3):
			var line := PackedVector2Array()
			var offset := 6.7 * i
			var span := sqrt(31.0 * 31.0 - offset * offset)
			for j in 19:
				var u := j / 9.0 - 1.0
				line.append(center + Vector2(span * u, offset + (1.0 - u * u) * 6.0).rotated(tilt))
			_strand(ci, line)


static func _strand(ci: Control, points: PackedVector2Array) -> void:
	ci.draw_polyline(points, Color("a61f3e"), 7.6, true)
	ci.draw_polyline(points, CORAL, 5.7, true)
	ci.draw_polyline(points, Color("ff9c79"), 2.3, true)
