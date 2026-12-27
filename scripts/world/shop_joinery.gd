extends "res://scripts/world/window_paint.gd"
## Two carved shop signs. The gable, letters and trade emblem face +Z.
## Use the same paint as the shutters so all the fixed trim batches together.

const BRASS := Color("e69d3c")
const APRON := Color("8c3227")
const BLUE := Color("254477")
const WALNUT := Color("623024")


## A lip around a clockwise outline, then the raised face. The profile can
## be scalloped as long as each segment is visible from the centre.
func _carve(at: Vector3, outline: Array, rise: float, tint: Color, taper := .9) -> void:
	var last: Vector2 = outline.back()
	var top := at + Vector3.BACK * rise
	for point: Vector2 in outline:
		var a := Vector3(last.x, last.y, 0)
		var b := Vector3(point.x, point.y, 0)
		var edge := at + a
		var tip := top + a * taper
		_brush.set_normal((tip - edge).cross(b - a).normalized())
		_brush.set_color(tint.darkened(.42))
		_brush.add_vertex(edge)
		_brush.add_vertex(at + b)
		_brush.add_vertex(tip)
		_brush.add_vertex(tip)
		_brush.add_vertex(at + b)
		_brush.add_vertex(top + b * taper)
		last = point
	_brush.set_normal(Vector3.BACK)
	_shape(top, outline, tint, taper)


## Tobias's round, high loaf has a light crust on top and a toasted heel.
## The three split marks are broad enough to see from the fountain.
func _loaf(at: Vector3) -> void:
	var bread := [
		Vector2(-.44, -.02), Vector2(-.39, .13), Vector2(-.23, .235),
		Vector2(-.02, .27), Vector2(.21, .239), Vector2(.37, .147),
		Vector2(.442, .012), Vector2(.427, -.14), Vector2(.33, -.215),
		Vector2(.04, -.242), Vector2(-.29, -.23), Vector2(-.402, -.174)]
	_carve(at, bread, .078, Color("e78426"))
	var crust := at + Vector3(0, .044, .089)
	_shape(crust, bread, Color("ffbd4f"), .8)
	for x: float in [-.196, 0., .196]:
		var cut := crust + Vector3(x, .04 if x == 0. else .007, .014)
		var slash := [Vector2(-.086, -.099), Vector2(-.054, .039),
			Vector2(.078, .121), Vector2(.024, -.028)]
		_shape(cut, slash, Color("a94b1b"))
		_shape(cut + Vector3(.028, .014, .009), slash, CREAM, .82)
	for side: float in [-1., 1.]:
		# A stem tucked behind each shoulder of the pie-crust frame.
		var foot := at + Vector3(side * .47, -.34, -.21)
		var head := at + Vector3(side * .92, .23, -.21)
		_line(foot, head, .039, INK)
		for i in 3:
			var stem := foot.lerp(head, .46 + .21 * i)
			for tilt: float in [.0, 1.]:
				var tip := Vector2(side * (.039 + .099 * tilt), .157 - tilt * .111)
				var wing := tip.orthogonal() * .37
				_shape(stem + Vector3(tip.x, tip.y, .016 + tilt * .014) * .5,
					[-tip * .5, wing, tip * .5, -wing], BRASS if tilt > 0. else Color("d48731"))


## Carve lengths of timber and metal along the two diagonal axes.
func _piece(a: Vector3, b: Vector3, width: float, tint: Color) -> void:
	var d := Vector2(b.x - a.x, b.y - a.y) * .5
	var side := d.orthogonal() * (.5 * width / d.length())
	_carve((a + b) * .5, [d + side, -d + side, -d - side, d - side], .038, tint)


func _tools(at: Vector3) -> void:
	# Silver blade, red grip and brass ferrule on the chisel.
	var chisel := Vector3(-.23, .27, 0)
	_piece(at - chisel * .30, at + chisel * 1.16, .103, Color("a7dfed"))
	_piece(at + chisel * .84 + Vector3.BACK * .006,
		at + chisel * 1.2 + Vector3.BACK * .006, .167, CREAM)
	_piece(at - chisel * .32, at - chisel * 1.14, .173, Color("e0643f"))
	_piece(at - chisel * .28 + Vector3.BACK * .011,
		at - chisel * .49 + Vector3.BACK * .011, .198, HONEY)
	# A maple mallet crosses in front, the striking faces bound in brass.
	var pin := at + Vector3(0, 0, .045)
	var head := pin + Vector3(.171, .178, .03)
	var half := Vector3(.175, -.167, 0)
	_piece(pin - Vector3(.31, .321, 0), pin + Vector3(.28, .283, 0), .122, HONEY)
	_piece(head - half, head + half, .238, Color("ffbf59"))
	for side: float in [-1., 1.]:
		var end := head + Vector3.BACK * .014
		_piece(end + half * side * .78, end + half * side * 1.06, .255, CREAM)


func fit(front: Node3D, sign: Vector3, bakery: bool) -> void:
	# Inlaid name board. Lettering stays at the front on its own label.
	var colour := APRON if bakery else BLUE
	var inlay := [
		Vector2(-1.48, .19), Vector2(-1.39, .28), Vector2(1.39, .28),
		Vector2(1.48, .19), Vector2(1.48, -.19), Vector2(1.39, -.28),
		Vector2(-1.39, -.28), Vector2(-1.48, -.19)]
	_carve(sign + Vector3.BACK * .074, inlay, .036, BRASS, .99)
	_shape(sign + Vector3.BACK * .12, inlay.map(func(v: Vector2) -> Vector2: return v * Vector2(.967, .88)), colour)
	for side: float in [-1., 1.]:
		_shape(sign + Vector3(1.306 * side, 0, .132), Cloth.HEART if bakery else Cloth.STAR, HONEY, .014)

	# A pie crust and a gear. Keep the cut edge clear of the loft windows.
	var middle := Vector3(0, 4.24 if bakery else 5.04, .04)
	var radii := [.615, .669, .69, .669] if bakery else [.62, .71, .71, .62]
	var rim := []
	var disk := []
	for i in 12:
		var turn := -TAU * i / 12.
		for j in 4:
			var ray := Vector2.from_angle(turn - j * TAU / 48.)
			rim.append(ray * float(radii[j]))
		disk.append(Vector2.from_angle(turn))
		disk.append(Vector2.from_angle(turn - TAU / 24.))
	_carve(middle, rim, .152, WALNUT, .975)
	_shape(middle + Vector3.BACK * .162, rim, BRASS, .925)
	_shape(middle + Vector3.BACK * .171, disk, HONEY, .565)
	_shape(middle + Vector3.BACK * .182, disk, Color("245c51") if bakery else BLUE, .51)
	if bakery:
		_loaf(middle + Vector3(0, -.014, .182))
	else:
		_tools(middle + Vector3.BACK * .182)
	_finish(front, Vector3.ZERO)
