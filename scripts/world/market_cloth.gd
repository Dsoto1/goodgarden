extends RefCounted
## The counter can be seen from either side. The two faces of the cloth
## share an edge, including the hem. Everything is sewn into one static mesh.
const PANELS := 9
const BRAID := Color("efb457")
# Clockwise outlines. A child can tell the counters apart by shape or colour.
const STAR := [
	Vector2(0, 8), Vector2(2, 2), Vector2(8, 0), Vector2(2, -2),
	Vector2(0, -8), Vector2(-2, -2), Vector2(-8, 0), Vector2(-2, 2),
]
const HEART := [
	Vector2(0, 4), Vector2(3, 7), Vector2(7, 6), Vector2(8, 2), Vector2(6, -2),
	Vector2(0, -8), Vector2(-6, -2), Vector2(-8, 2), Vector2(-7, 6), Vector2(-3, 7),
]
const LEAF := [
	Vector2(-6, -7), Vector2(-6, 0), Vector2(-3, 4), Vector2(7, 8), Vector2(6, 0), Vector2(2, -5),
]
const DESIGNS := {"cloth_blue": STAR, "cloth_green": LEAF, "cloth_red": HEART}
var _brush := SurfaceTool.new()


func hang(parent: Node3D, at: Vector3, width: float, reach: float, slope: float, paint: String) -> void:
	_brush.begin(Mesh.PRIMITIVE_TRIANGLES)
	var run := Vector3(0, -sin(slope), cos(slope)) * reach
	var step := width / PANELS
	var dye := Palette.color(paint).lerp(Color("8e2639") if paint == "cloth_red" else Color("12445d"), 0.28)
	# A little belly between the poles and a sunlit fold at the lip.
	var low := run * 0.55 + Vector3.DOWN * 0.054
	var edge := run * 0.955
	for i in PANELS:
		var ink := dye if i % 2 == 0 else Color("fff0ce")
		var left := Vector3.RIGHT * (i * step - width * 0.5)
		var right := left + Vector3.RIGHT * step
		_band(left, right, Vector3.ZERO, low, ink, ink.darkened(0.14))
		_band(left, right, low, edge, ink.darkened(0.14), ink.lightened(0.12))
		_band(left, right, edge, run, ink.lightened(0.12), ink)
		_scallop(left + run, step, ink)
		if i % 2 == 0:
			_embroider(left + run + Vector3(step * 0.5, -0.11, 0.014), DESIGNS[paint])
	_brush.index()
	var cloth := MeshInstance3D.new()
	cloth.name = "ScallopedCloth"
	cloth.mesh = _brush.commit()
	cloth.material_override = Style.material("solid", {"use_vertex_color": true})
	cloth.position = at
	parent.add_child(cloth)


func _band(left: Vector3, right: Vector3, start: Vector3, end: Vector3, a: Color, b: Color) -> void:
	var normal := (end - start).cross(Vector3.RIGHT).normalized()
	_strip(left + start, right + start, left + end, right + end, normal, a, b)


func _scallop(at: Vector3, span: float, ink: Color) -> void:
	var top := at
	var bottom := at + Vector3.DOWN * 0.089
	var hem := Vector3.DOWN * 0.027
	# The scallop and its piping meet along the same curved seam, so their
	# colours never fight for the same pixels when seen across the square.
	for j in range(1, 7):
		var next := at + Vector3.RIGHT * (span * j / 6.0)
		var t := j / 3.0 - 1.0
		var tip := next + Vector3.DOWN * (0.089 + 0.128 * sqrt(1.0 - t * t))
		_strip(top, next, bottom, tip, Vector3.BACK, ink.darkened(0.33), ink)
		_strip(bottom, tip, bottom + hem, tip + hem, Vector3.BACK, BRAID, BRAID)
		top = next
		bottom = tip


func _embroider(center: Vector3, shape: Array) -> void:
	_brush.set_normal(Vector3.BACK)
	var last: Vector2 = shape.back()
	for point: Vector2 in shape:
		_brush.set_color(Color("fff0b0") if point.y >= last.y else Color("ffd277"))
		_brush.add_vertex(center)
		_brush.add_vertex(center + Vector3(last.x, last.y, 0) * 0.0085)
		_brush.add_vertex(center + Vector3(point.x, point.y, 0) * 0.0085)
		last = point


func _strip(a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, start: Color, end: Color) -> void:
	_brush.set_normal(normal)
	_brush.set_color(start)
	_brush.add_vertex(a)
	_brush.add_vertex(b)
	_brush.set_color(end)
	_brush.add_vertex(c)
	_brush.add_vertex(c)
	_brush.set_color(start)
	_brush.add_vertex(b)
	_brush.set_color(end)
	_brush.add_vertex(d)
	_brush.set_color(start.darkened(0.23))
	_brush.set_normal(-normal)
	for p: Vector3 in [a, c, b, c, d, b]:
		_brush.add_vertex(p)
