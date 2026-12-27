extends RefCounted
## Painted solids small enough to read on a shop counter. Work in metres,
## with the counter at y=0, the customer at +Z. Each little arrangement
## is measured for the evening cloth before the village batches the paint.

const CREAM := Color("ffe9ac")
const INK := Color("85432b")
const WICKER := Color("d58b40")
const GOLD := Color("ffb642")
const LEAF := Color("579534")
const MINT := Color("abcc47")

var _brush := SurfaceTool.new()


func start() -> void:
	_brush.begin(Mesh.PRIMITIVE_TRIANGLES)


func piece(parent: Node3D, title: String) -> MeshInstance3D:
	_brush.index()
	var shape := MeshInstance3D.new()
	shape.name = title
	shape.mesh = _brush.commit()
	shape.material_override = Style.material("solid", {"use_vertex_color": true})
	shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(shape)
	start()
	return shape


func tri(a: Vector3, b: Vector3, c: Vector3, ink: Color) -> void:
	var normal := (c - a).cross(b - a).normalized()
	_brush.set_normal(normal)
	_brush.set_color(ink)
	_brush.add_vertex(a)
	_brush.add_vertex(b)
	_brush.add_vertex(c)


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, ink: Color) -> void:
	tri(a, b, c, ink)
	tri(a, c, d, ink)


## Turn a profile of (radius, height) pairs around the stem. Painted bands
## run bottom to top. Use a zero radius to close either end with a fan.
func turn(p: Vector3, size: Vector3, profile: Array, dyes: Array, sides := 9,
		basis := Basis.IDENTITY) -> void:
	var previous := Vector3.ZERO
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		var left := Vector3(cos(a), 0, sin(a))
		var right := Vector3(cos(b), 0, sin(b))
		var edge := Vector3.ZERO
		for j in profile.size():
			var r: Vector2 = profile[j]
			var l := p + basis * ((left * r.x + Vector3.UP * r.y) * size)
			var h := p + basis * ((right * r.x + Vector3.UP * r.y) * size)
			if j > 0:
				var dye: Color = dyes[(j - 1) % dyes.size()]
				if profile[j - 1].x > 0:
					tri(previous, edge, h, dye)
				if r.x > 0:
					tri(previous, h, l, dye)
			previous = l
			edge = h


func roundel(p: Vector3, radius: Vector3, dye: Color, sides := 8, basis := Basis.IDENTITY) -> void:
	turn(p, radius, [Vector2(0, -1), Vector2(.84, -.59), Vector2(1, .14), Vector2(.72, .77), Vector2(0, 1)],
		[dye.darkened(.29), dye.darkened(.09), dye, dye.lightened(.1)], sides, basis)


func stroke(a: Vector3, b: Vector3, r: float, dye: Color, end := -1.) -> void:
	var arm := b - a
	turn(a, Vector3.ONE, [Vector2(r, 0), Vector2(r if end < 0 else end, arm.length()), Vector2(0, arm.length())],
		[dye, dye.lightened(.1)], 5, Basis(Quaternion(Vector3.UP, arm.normalized())))


func leaf(p: Vector3, tip: Vector3, w: float, ink: Color) -> void:
	var edge := Vector3(-tip.z, 0, tip.x).normalized() * w
	var mid := p + tip * .47 + Vector3.UP * w * .58
	var a := mid - edge - Vector3.UP * w * .43
	var b := a + edge * 2
	for pair in [[a, b], [b, a]]:
		tri(p, pair[0], mid, ink)
		tri(mid, pair[0], p + tip, ink)
		tri(mid, pair[1], p, ink.darkened(.18))
		tri(mid, p + tip, pair[1], ink.darkened(.18))


func basket(p: Vector3, radius: float, height: float, paint := WICKER) -> void:
	var size := Vector3(radius, height, radius)
	turn(p, size, [Vector2(.72, 0), Vector2(.83, .18), Vector2(.92, .54), Vector2(.97, .82),
		Vector2(1.04, .91), Vector2(1, 1), Vector2(.89, 1), Vector2(.85, .72), Vector2(0, .69)],
		[INK, paint, paint.darkened(.23), INK, paint, CREAM, INK, Color("643127")], 14)
	for i in 14:
		var d := Vector3.RIGHT.rotated(Vector3.UP, i * TAU/14)
		var across := d.cross(Vector3.UP) * .066
		var base := p + (d * .82 + Vector3.UP * .12) * size
		var rim := p + (d * .995 + Vector3.UP * .88) * size
		quad(base - across * radius, base + across * radius, rim + across * radius, rim - across * radius, paint.lightened(.38))


## The checkered cloth on the jar lid is gathered at the neck.
func preserve(p: Vector3, r: float, jam: Color, cap: Color) -> void:
	turn(p, Vector3.ONE * r, [Vector2(.83, 0), Vector2(.97, .14), Vector2(1, 1.15), Vector2(.8, 1.42), Vector2(.78, 1.57)],
		[jam.darkened(.3), jam, jam.lightened(.13), INK], 12)
	for j in 16:
		var a := TAU * j / 16.
		var b := TAU * (j + 1) / 16.
		var l := Vector3(cos(a), 0, sin(a)) * r
		var h := Vector3(cos(b), 0, sin(b)) * r
		var neck := p + Vector3.UP * r * 1.52
		var top := p + Vector3.UP * r * 1.77
		var red := cap if j % 2 else CREAM
		quad(neck + l * 1.23 - Vector3.UP * (.31 if j % 2 else .22) * r,
			neck + h * 1.23 - Vector3.UP * (.22 if j % 2 else .31) * r,
			neck + h * .84, neck + l * .84, red)
		quad(neck + l * .84, neck + h * .84, top + h, top + l, red.darkened(.18))
		quad(top + l, top + h, top + h * .62, top + l * .62, red)
		tri(top + l * .62, top + h * .62, top, cap.lightened(.38))
	turn(p, Vector3.ONE * r, [Vector2(.89, 1.47), Vector2(.91, 1.56)], [INK], 16)
	# A paper seal with a berry at its centre and a painted glint on the glass.
	roundel(p + Vector3(0, .67, 1.01) * r, Vector3(.54, .39, .045) * r, CREAM)
	roundel(p + Vector3(0, .64, 1.058) * r, Vector3(.2, .21, .035) * r, jam, 6)
	stroke(p + Vector3(-.69, .75, .71) * r, p + Vector3(-.69, 1.08, .71) * r, .06 * r, Color("fff9e1"))
