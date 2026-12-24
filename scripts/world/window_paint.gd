extends RefCounted
## Painted shutters and little cut-paper silhouettes on shop glass.
## All the cutouts on a facade join its static geometry when the street loads.
const Cloth := preload("res://scripts/world/market_cloth.gd")
const INK := Color("5c3028")
const HONEY := Color("ffd779")
const CREAM := Color("fff1c6")
const RED := Color("9a3132")
var _brush := SurfaceTool.new()


func _init() -> void:
	_brush.begin(Mesh.PRIMITIVE_TRIANGLES)
	_brush.set_normal(Vector3.BACK)


func _finish(parent: Node3D, at: Vector3) -> void:
	var panel := MeshInstance3D.new()
	panel.name = "WindowPaint"
	_brush.index()
	panel.mesh = _brush.commit()
	panel.material_override = Style.material("solid", {"use_vertex_color": true})
	panel.position = at
	parent.add_child(panel)


## All outlines below have a clear line back to the centre. Keep each
## triangle facing the street, including the mirrored leaves.
func _shape(at: Vector3, points: Array, ink: Color, scale := 1.0) -> void:
	var prev: Vector2 = points.back()
	_brush.set_color(ink)
	for point: Vector2 in points:
		var turn := prev.cross(point)
		if not is_zero_approx(turn):
			var a := at + Vector3(prev.x, prev.y, 0) * scale
			var b := at + Vector3(point.x, point.y, 0) * scale
			_brush.add_vertex(at)
			_brush.add_vertex(a if turn < 0 else b)
			_brush.add_vertex(b if turn < 0 else a)
		prev = point


func _line(a: Vector3, b: Vector3, width: float, ink: Color) -> void:
	var d := Vector2(b.x - a.x, b.y - a.y) * 0.5
	var w := d.orthogonal().normalized() * width * 0.5
	_shape((a + b) * 0.5, [d + w, d - w, -d - w, -d + w], ink)


func shutters(wall: Node3D, pane: Vector3, span: float, motif: Array) -> void:
	for side: int in [-1, 1]:
		var middle := Vector3.RIGHT * side * span
		_shape(middle, motif, CREAM, 0.011)
		for end: int in [-1, 1]:
			var tip := middle + Vector3.UP * end * 0.202
			_shape(tip, Cloth.STAR, HONEY, 0.0045)
			for k: int in [-1, 1]:
				var leaf := tip + Vector3(k * 0.052, end * 0.028, 0)
				var axis := Vector2(k * 0.033, end * 0.036)
				var wing := axis.orthogonal() * 0.43
				_shape(leaf, [axis, wing, -axis, -wing], Color("cce39c"))
	_finish(wall, pane + Vector3.BACK * 0.13)


## A miniature coat of arms on a cloth banner. Both gold stitches and
## the emblem are part of the same sheet as the deep-coloured background.
func pennant(post: Node3D, at: Vector3, ink: Color, symbol: Array) -> void:
	_shape(Vector3.ZERO, [Vector2(-.15,.16), Vector2(.15,.16), Vector2(.15,-.10), Vector2(0,-.25), Vector2(-.15,-.10)], ink)
	for side: float in [-1.,1.]:
		var elbow := Vector3(.126 * side, -.092, .005)
		_line(Vector3(.126 * side, .14, .005), elbow, .011, HONEY)
		_line(elbow, Vector3(0, -.216, .005), .011, HONEY)
	_shape(Vector3.BACK * .008, symbol, CREAM, .012)
	_finish(post, at)


## A pair of wheat sheaves framing the heart above Tobias's bread.
func bakery(front: Node3D, middle: Vector3) -> void:
	for side: int in [-1, 1]:
		var tie := Vector3(0.70 * side, 0.19, 0)
		for k: int in [-1, 1]:
			var base := tie + Vector3(k * 0.074, 0, 0)
			_line(base, base + Vector3(k * 0.06, 0.245, 0), 0.014, INK)
			for j in 3:
				var stem := base + Vector3(k * (0.014 + 0.017 * j), 0.084 + 0.067 * j, 0.004)
				for sign_x: int in [-1, 1]:
					var grain := stem + Vector3(sign_x * 0.028, 0.014, 0)
					var axis := Vector2(sign_x * 0.029, 0.036)
					var wing := axis.orthogonal() * 0.51
					_shape(grain, [axis, wing, -axis, -wing], INK)
			_line(base + Vector3(-0.037, 0.024, 0.004), base + Vector3(0.035, 0.024, 0.004), 0.032, RED)
	_shape(Vector3.UP * 0.309, Cloth.HEART, RED, 0.022)
	_shape(Vector3(0, 0.309, 0.005), Cloth.HEART, HONEY, 0.015)
	_finish(front, middle + Vector3.BACK * 0.107)


## A toy boat and stars in the top panes, above the planks by Amos's bench.
func workshop(front: Node3D, middle: Vector3) -> void:
	var hull := Vector3(0.343, 0.224, 0)
	_shape(hull, [Vector2(-0.26, 0.06), Vector2(0.26, 0.06), Vector2(0.16, -0.06), Vector2(-0.14, -0.06)], INK)
	_line(hull + Vector3(-0.18, 0.018, 0.004), hull + Vector3(0.18, 0.018, 0.004), 0.021, HONEY)
	_line(hull + Vector3.UP * 0.06, hull + Vector3.UP * 0.409, 0.018, INK)
	_shape(hull + Vector3(-0.09, 0.184, 0), [Vector2(-0.115, -0.09), Vector2(0.068, 0.186), Vector2(0.068, -0.09)], RED)
	_shape(hull + Vector3(0.093, 0.166, 0), [Vector2(-0.069, -0.072), Vector2(-0.069, 0.14), Vector2(0.132, -0.072)], Color("31667a"))
	_shape(hull + Vector3(0.051, 0.37, 0), [Vector2(-0.04, 0.04), Vector2(0.091, 0), Vector2(-0.04, -0.04)], RED)
	for i in 3:
		var star := Vector3(-0.54 + i * 0.178, 0.40 if i != 1 else 0.276, 0)
		_line(Vector3(star.x, 0.655, 0), star + Vector3.UP * 0.071, 0.013, INK)
		_shape(star, Cloth.STAR, INK, 0.015 if i == 1 else 0.01)
	_finish(front, middle + Vector3.BACK * 0.107)
