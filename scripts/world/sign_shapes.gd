class_name SignShapes
extends RefCounted
## The flat wooden cut-outs that stand on the pens' signs (PenSign): a hen, a
## sheep, a pig, a cow, a horse, eggs, a milk can, and a heart with a paw.
## Each is a few hand-drawn outlines in plain colours, one laid on another
## over a dark wooden back, so it reads from across the yard. The same
## outlines draw the picture on the mending board (Icon), so the child looks
## for the sounds of the very animal that stands on the sign.
##
## Points are in a drawing one unit high: x to the right of the middle, y up
## from the feet. Animals look to the left.

const KINDS := ["hen", "sheep", "pig", "cow", "horse", "eggs", "milk", "pets"]
## The wooden back shows this far round the drawing, like a dark outline.
const RIM := 0.035
const DEPTH := 0.09 # of the back, front to rear
const LAYER := 0.014 # each piece lies this far in front of what is under it
const INK := Color("553522")

const _CREAM := Color("fbf3df")
const _WOOL := Color("f8efdc")
const _FACE := Color("4b3b34")
const _RED := Color("cf4636")
const _GOLD := Color("eeb03c")
const _PINK := Color("f2a7a5")
const _ROSE := Color("dd7f86")
const _BROWN := Color("a4683c")
const _DARK := Color("5d3a26")
const _STRAW := Color("d9a951")
const _BLUE := Color("5d8fb4")

static var _drawn := {} # kind -> its pieces, back to front
static var _backs := {} # kind -> the outline of the wooden back
static var _meshes := {}


## The pieces of a drawing, back to front: [colour, outline].
static func pieces(kind: String) -> Array:
	if not _drawn.has(kind):
		_drawn[kind] = _draw_kind(kind)
	return _drawn[kind]


static func _draw_kind(kind: String) -> Array:
	match kind:
		"hen":
			return [
				[_GOLD, _box(-0.09, 0.0, -0.03, 0.24)], [_GOLD, _box(0.10, 0.0, 0.16, 0.24)],
				[_GOLD, _box(-0.19, 0.0, 0.0, 0.05)], [_GOLD, _box(0.0, 0.0, 0.19, 0.05)],
				[_RED, _curve([-0.43, 0.84, -0.46, 0.97, -0.38, 0.95, -0.34, 1.05, -0.28, 0.96, -0.20, 1.01, -0.18, 0.86])],
				[_GOLD, _lines([-0.41, 0.85, -0.60, 0.75, -0.41, 0.70])],
				[_RED, _oval(-0.41, 0.655, 0.055, 0.085)],
				[_CREAM, _curve([-0.31, 0.93, -0.19, 0.88, -0.14, 0.74, -0.04, 0.60, 0.12, 0.55, 0.27, 0.66, 0.40, 0.90, 0.55, 0.92, 0.57, 0.68, 0.49, 0.43, 0.34, 0.24, 0.10, 0.16, -0.16, 0.18, -0.35, 0.30, -0.43, 0.48, -0.42, 0.66, -0.44, 0.80, -0.39, 0.90])],
				[Color("e3c79a"), _curve([-0.15, 0.50, 0.04, 0.50, 0.24, 0.46, 0.34, 0.52, 0.27, 0.36, 0.10, 0.27, -0.07, 0.31])],
				[_FACE, _oval(-0.325, 0.79, 0.032, 0.036)],
			]
		"sheep":
			return [
				[_FACE, _box(-0.22, 0.0, -0.11, 0.34)], [_FACE, _box(0.20, 0.0, 0.31, 0.34)],
				[_WOOL, _wool(0.07, 0.53, 0.42, 0.29, 10)],
				[_FACE, _curve([-0.40, 0.80, -0.28, 0.76, -0.27, 0.60, -0.37, 0.44, -0.47, 0.45, -0.53, 0.60, -0.50, 0.75])],
				[_FACE, _curve([-0.30, 0.74, -0.18, 0.75, -0.13, 0.67, -0.23, 0.65, -0.31, 0.67])],
				[_WOOL, _wool(-0.37, 0.82, 0.13, 0.075, 5)],
				[_CREAM, _oval(-0.42, 0.64, 0.036, 0.042)],
				[INK, _oval(-0.427, 0.635, 0.017, 0.021)],
			]
		"pig":
			return [
				[_ROSE, _curve([0.44, 0.62, 0.55, 0.70, 0.63, 0.62, 0.58, 0.52, 0.51, 0.57, 0.56, 0.62, 0.53, 0.64, 0.47, 0.56])],
				[_PINK, _box(-0.24, 0.0, -0.10, 0.30)], [_PINK, _box(0.19, 0.0, 0.33, 0.30)],
				[_PINK, _curve([-0.20, 0.70, 0.06, 0.76, 0.32, 0.72, 0.48, 0.56, 0.48, 0.36, 0.34, 0.21, 0.06, 0.16, -0.20, 0.20, -0.35, 0.28, -0.48, 0.34, -0.54, 0.48, -0.47, 0.64, -0.34, 0.72])],
				[_ROSE, _curve([-0.57, 0.57, -0.47, 0.55, -0.46, 0.40, -0.56, 0.36, -0.61, 0.46])],
				[_ROSE, _lines([-0.36, 0.86, -0.14, 0.73, -0.24, 0.55, -0.35, 0.66])],
				[_FACE, _oval(-0.40, 0.60, 0.030, 0.036)],
				[_FACE, _oval(-0.555, 0.495, 0.015, 0.024)], [_FACE, _oval(-0.535, 0.42, 0.015, 0.022)],
			]
		"cow":
			return [
				[_DARK, _curve([0.44, 0.74, 0.55, 0.70, 0.575, 0.48, 0.60, 0.27, 0.53, 0.24, 0.51, 0.44, 0.48, 0.62])],
				[_STRAW, _curve([-0.50, 0.86, -0.56, 0.97, -0.48, 1.02, -0.43, 0.90])], [_STRAW, _curve([-0.28, 0.88, -0.22, 1.0, -0.15, 0.96, -0.21, 0.84])],
				[_CREAM, _lines([-0.24, 0.0, -0.11, 0.0, -0.09, 0.32, 0.26, 0.32, 0.31, 0.0, 0.45, 0.0, 0.49, 0.42, 0.50, 0.68, 0.43, 0.78, 0.10, 0.76, -0.16, 0.80, -0.30, 0.70, -0.31, 0.48, -0.25, 0.34])],
				[_PINK, _curve([0.12, 0.33, 0.27, 0.34, 0.25, 0.24, 0.16, 0.22])],
				[_DARK, _curve([0.02, 0.76, 0.24, 0.77, 0.25, 0.60, 0.14, 0.48, 0.0, 0.55])],
				[_DARK, _curve([0.36, 0.60, 0.49, 0.64, 0.49, 0.42, 0.40, 0.36, 0.34, 0.46])],
				[_DARK, _curve([-0.27, 0.50, -0.15, 0.52, -0.11, 0.38, -0.20, 0.33, -0.27, 0.38])],
				[_DARK, _box(-0.24, 0.0, -0.11, 0.055)], [_DARK, _box(0.31, 0.0, 0.45, 0.055)],
				[_DARK, _curve([-0.22, 0.86, -0.08, 0.88, -0.06, 0.78, -0.20, 0.76])],
				[_CREAM, _curve([-0.46, 0.92, -0.30, 0.92, -0.20, 0.80, -0.22, 0.62, -0.32, 0.50, -0.48, 0.48, -0.57, 0.60, -0.56, 0.80])],
				[_DARK, _curve([-0.34, 0.92, -0.21, 0.84, -0.20, 0.68, -0.29, 0.64, -0.36, 0.76])],
				[_PINK, _curve([-0.60, 0.62, -0.46, 0.65, -0.32, 0.60, -0.31, 0.49, -0.44, 0.43, -0.58, 0.48])],
				[_FACE, _oval(-0.52, 0.54, 0.018, 0.026)], [_FACE, _oval(-0.40, 0.535, 0.018, 0.026)],
				[_FACE, _oval(-0.47, 0.76, 0.028, 0.036)], [_CREAM, _oval(-0.285, 0.76, 0.034, 0.042)], [_FACE, _oval(-0.29, 0.755, 0.022, 0.030)],
			]
		"horse":
			return [
				[_DARK, _curve([0.41, 0.66, 0.54, 0.62, 0.63, 0.42, 0.61, 0.16, 0.54, 0.22, 0.51, 0.40, 0.43, 0.50])],
				[_DARK, _curve([-0.33, 1.0, -0.20, 1.0, -0.08, 0.86, 0.0, 0.70, 0.02, 0.58, -0.14, 0.60, -0.26, 0.80])],
				[_BROWN, _lines([-0.42, 0.92, -0.385, 1.09, -0.29, 0.96])],
				[_BROWN, _curve([-0.36, 0.98, -0.25, 0.90, -0.15, 0.74, -0.02, 0.66, 0.18, 0.65, 0.36, 0.69, 0.47, 0.60, 0.47, 0.44, 0.40, 0.33, 0.20, 0.33, -0.02, 0.32, -0.20, 0.34, -0.30, 0.48, -0.32, 0.66, -0.42, 0.68, -0.54, 0.61, -0.61, 0.68, -0.56, 0.80, -0.45, 0.93])],
				[_BROWN, _lines([-0.22, 0.42, -0.21, 0.0, -0.10, 0.0, -0.07, 0.42])], [_BROWN, _lines([0.28, 0.42, 0.34, 0.22, 0.32, 0.0, 0.43, 0.0, 0.46, 0.24, 0.46, 0.46])],
				[_CREAM, _lines([-0.215, 0.13, -0.21, 0.0, -0.10, 0.0, -0.093, 0.13])], [_CREAM, _lines([0.33, 0.13, 0.32, 0.0, 0.43, 0.0, 0.446, 0.13])],
				[_FACE, _box(-0.22, 0.0, -0.09, 0.055)], [_FACE, _box(0.31, 0.0, 0.44, 0.055)],
				[_CREAM, _curve([-0.49, 0.85, -0.44, 0.84, -0.51, 0.71, -0.57, 0.70])],
				[_DARK, _curve([-0.37, 0.99, -0.28, 0.97, -0.31, 0.86, -0.41, 0.83])],
				[_FACE, _oval(-0.395, 0.80, 0.027, 0.034)], [_FACE, _oval(-0.565, 0.69, 0.014, 0.020)],
			]
		"eggs":
			return [
				[_CREAM, _egg(-0.25, 0.26, 0.21, 0.24)], [_CREAM, _egg(0.27, 0.26, 0.21, 0.36)],
				[Color("e2b07c"), _egg(0.0, 0.27, 0.25, 0.0)],
				[_CREAM, _oval(-0.08, 0.72, 0.035, 0.06)],
				[_STRAW, _curve([-0.56, 0.42, -0.44, 0.36, -0.30, 0.43, -0.16, 0.36, 0.0, 0.42, 0.16, 0.36, 0.30, 0.43, 0.44, 0.36, 0.56, 0.42, 0.47, 0.17, 0.30, 0.03, 0.0, 0.0, -0.30, 0.03, -0.47, 0.17])],
				[Color("b07f35"), _curve([-0.44, 0.24, -0.2, 0.17, 0.10, 0.18, 0.40, 0.25, 0.10, 0.14, -0.2, 0.13])],
				[Color("b07f35"), _curve([-0.30, 0.12, 0.0, 0.07, 0.28, 0.13, 0.0, 0.04])],
			]
		"milk":
			return [
				[_BLUE, _ring(-0.35, 0.60, 0.13, 0.055)], [_BLUE, _ring(0.35, 0.60, 0.13, 0.055)],
				[_CREAM, _lines([-0.33, 0.0, 0.33, 0.0, 0.33, 0.54, 0.29, 0.62, 0.17, 0.72, 0.17, 0.86, -0.17, 0.86, -0.17, 0.72, -0.29, 0.62, -0.33, 0.54])],
				[_BLUE, _box(-0.33, 0.0, 0.33, 0.075)], [_BLUE, _box(-0.33, 0.47, 0.33, 0.55)],
				[_BLUE, _curve([-0.25, 0.84, -0.27, 0.95, -0.14, 1.02, 0.14, 1.02, 0.27, 0.95, 0.25, 0.84])],
				[_BLUE, _curve([0.0, 0.42, 0.065, 0.31, 0.085, 0.22, 0.0, 0.14, -0.085, 0.22, -0.065, 0.31])],
			]
		"pets":
			return [
				[_RED, _curve([0.0, 0.80, 0.13, 0.95, 0.32, 0.99, 0.48, 0.87, 0.51, 0.66, 0.41, 0.42, 0.21, 0.19, 0.03, 0.03, -0.03, 0.03, -0.21, 0.19, -0.41, 0.42, -0.51, 0.66, -0.48, 0.87, -0.32, 0.99, -0.13, 0.95])],
				[_CREAM, _curve([0.0, 0.58, 0.12, 0.50, 0.18, 0.37, 0.09, 0.30, 0.0, 0.33, -0.09, 0.30, -0.18, 0.37, -0.12, 0.50])],
				[_CREAM, _oval(-0.235, 0.58, 0.062, 0.085)], [_CREAM, _oval(-0.09, 0.70, 0.062, 0.09)],
				[_CREAM, _oval(0.09, 0.70, 0.062, 0.09)], [_CREAM, _oval(0.235, 0.58, 0.062, 0.085)],
			]
	return []


static func _lines(numbers: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in numbers.size() / 2:
		out.append(Vector2(numbers[i * 2], numbers[i * 2 + 1]))
	return out


static func _box(x0: float, y0: float, x1: float, y1: float) -> PackedVector2Array:
	return _lines([x0, y0, x1, y0, x1, y1, x0, y1])


## A smooth closed curve through the points.
static func _curve(numbers: Array) -> PackedVector2Array:
	var p := _lines(numbers)
	var n := p.size()
	var out := PackedVector2Array()
	for i in n:
		for k in 3:
			out.append(p[i].cubic_interpolate(p[(i + 1) % n], p[(i + n - 1) % n], p[(i + 2) % n], k / 3.0))
	return out


static func _oval(x: float, y: float, rx: float, ry: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 10:
		var a := TAU * k / 10.0
		out.append(Vector2(x + cos(a) * rx, y + sin(a) * ry))
	return out


## A woolly outline: little round lumps all the way round.
static func _wool(x: float, y: float, rx: float, ry: float, lumps: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in lumps * 4:
		var a := TAU * k / (lumps * 4)
		var r := 0.86 + 0.22 * absf(sin(a * lumps / 2.0))
		out.append(Vector2(x + cos(a) * rx * r, y + sin(a) * ry * r))
	return out


## An egg standing at (x, y), leaning over by `lean`.
static func _egg(x: float, y: float, r: float, lean: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 20:
		var a := TAU * k / 20.0
		var tall := 1.75 if sin(a) > 0.0 else 1.05
		out.append(Vector2(cos(a) * r, sin(a) * r * tall).rotated(-lean) + Vector2(x, y + r * 0.6))
	return out


## A round handle, open in the middle on one side so it stays one outline.
static func _ring(x: float, y: float, r: float, wide: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 13:
		var a := -0.62 * PI + 1.24 * PI * k / 12.0
		out.append(Vector2(x + cos(a) * r * signf(x), y + sin(a) * r))
	for k in 13:
		var a := 0.62 * PI - 1.24 * PI * k / 12.0
		out.append(Vector2(x + cos(a) * (r - wide) * signf(x), y + sin(a) * (r - wide)))
	return out


## The outline of the wooden back: all the pieces together, a little larger.
static func back(kind: String) -> PackedVector2Array:
	if not _backs.has(kind):
		var left: Array[PackedVector2Array] = []
		for piece: Array in pieces(kind):
			left.append(_largest(Geometry2D.offset_polygon(_round_the_same_way(piece[1]), RIM, Geometry2D.JOIN_ROUND)))
		# From the largest piece outwards: whatever touches it joins it, until
		# nothing is left over.
		var whole := _largest(left)
		left.erase(whole)
		var joined := true
		while joined:
			joined = false
			for p: PackedVector2Array in left.duplicate():
				if Geometry2D.intersect_polygons(whole, p).is_empty():
					continue
				whole = _largest(Geometry2D.merge_polygons(whole, p))
				left.erase(p)
				joined = true
		# Points closer than a hair only cost triangles.
		var out := PackedVector2Array()
		for p in whole:
			if out.is_empty() or out[-1].distance_to(p) > 0.02:
				out.append(p)
		_backs[kind] = out
	return _backs[kind]


static func _round_the_same_way(p: PackedVector2Array) -> PackedVector2Array:
	var out := p.duplicate()
	if Geometry2D.is_polygon_clockwise(out):
		out.reverse()
	return out


static func _largest(polygons: Array) -> PackedVector2Array:
	var best := PackedVector2Array()
	var most := -1.0
	for p: PackedVector2Array in polygons:
		var box := Rect2(p[0], Vector2.ZERO)
		for q in p:
			box = box.expand(q)
		if box.get_area() > most:
			most = box.get_area()
			best = p
	return best


## The cut-out as one mesh, a unit high, its colours in the vertices: the
## wooden back with an edge all round, and each piece in front of those it
## covers.
static func mesh(kind: String) -> ArrayMesh:
	if _meshes.has(kind):
		return _meshes[kind]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim := back(kind)
	var front := DEPTH / 2.0
	_face(st, rim, front, INK, false)
	_face(st, rim, -front, INK, true)
	for i in rim.size():
		var a := rim[i]
		var b := rim[(i + 1) % rim.size()]
		var out := Vector3(b.y - a.y, a.x - b.x, 0.0).normalized()
		if Geometry2D.is_polygon_clockwise(rim):
			out = -out
		var quad := [Vector3(a.x, a.y, front), Vector3(b.x, b.y, front), Vector3(b.x, b.y, -front), Vector3(a.x, a.y, -front)]
		for t: Array in [[0, 1, 2], [0, 2, 3]]:
			_triangle(st, quad[t[0]], quad[t[1]], quad[t[2]], out, INK)
	var laid := [] # [outline, how many pieces deep it lies]
	for piece: Array in pieces(kind):
		var deep := 1
		for under: Array in laid:
			if under[1] >= deep and not Geometry2D.intersect_polygons(under[0], piece[1]).is_empty():
				deep = under[1] + 1
		laid.append([piece[1], deep])
		_face(st, piece[1], front + LAYER * deep, piece[0], false)
	st.index()
	_meshes[kind] = st.commit()
	return _meshes[kind]


static func _face(st: SurfaceTool, outline: PackedVector2Array, z: float, colour: Color, rear: bool) -> void:
	var tris := Geometry2D.triangulate_polygon(outline)
	for i in tris.size() / 3:
		var a := outline[tris[i * 3]]
		var b := outline[tris[i * 3 + 1]]
		var c := outline[tris[i * 3 + 2]]
		_triangle(st, Vector3(a.x, a.y, z), Vector3(b.x, b.y, z), Vector3(c.x, c.y, z), Vector3(0, 0, -1.0 if rear else 1.0), colour)


## A triangle seen from the side `normal` points to, whichever way round its
## corners come.
static func _triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, normal: Vector3, colour: Color) -> void:
	var corners := [a, b, c] if (b - a).cross(c - a).dot(normal) < 0.0 else [a, c, b]
	for p: Vector3 in corners:
		st.set_color(colour)
		st.set_normal(normal)
		st.add_vertex(p)


## The same drawing flat on a page, filling `r`.
static func draw(ci: CanvasItem, kind: String, r: Rect2) -> void:
	var s := minf(r.size.x / 1.34, r.size.y / 1.16)
	var place := Transform2D(Vector2(s, 0), Vector2(0, -s), Vector2(r.get_center().x, r.get_center().y + s * 0.51))
	var rim := place * back(kind)
	ci.draw_colored_polygon(rim, INK)
	for piece: Array in pieces(kind):
		ci.draw_colored_polygon(place * (piece[1] as PackedVector2Array), piece[0])
