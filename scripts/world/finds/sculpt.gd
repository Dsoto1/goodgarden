extends RefCounted
## Small animals with one smooth skin instead of a heap of balls: a skin is
## drawn round a line of rings, its colours run into each other, and feathers
## or spines grow out of it. Everything of one moving part ends up in a single
## mesh with the valley's shared vertex-colour paint (Trimmings.paint).

var _p := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()


## A line of rings, each [middle, half width, half height], and the way that
## counts as "up" in them.
class Shape:
	var rings: Array
	var up: Vector3

	func _init(from: Array, above := Vector3.UP) -> void:
		rings = from
		up = above

	func _ring(v: float) -> Array:
		var x := clampf(v, 0.0, 1.0) * (rings.size() - 1)
		var i := mini(int(x), rings.size() - 2)
		var f := x - i
		var a: Array = rings[maxi(i - 1, 0)]
		var b: Array = rings[i]
		var c: Array = rings[i + 1]
		var d: Array = rings[mini(i + 2, rings.size() - 1)]
		return [(b[0] as Vector3).cubic_interpolate(c[0], a[0], d[0], f), maxf(0.0005, cubic_interpolate(b[1], c[1], a[1], d[1], f)), maxf(0.0005, cubic_interpolate(b[2], c[2], a[2], d[2], f))]

	## The place at `v` along it (0 to 1) and `a` round it (0 is up).
	func at(v: float, a: float) -> Vector3:
		var ring := _ring(v)
		var way: Vector3 = (_ring(v + 0.02)[0] - _ring(v - 0.02)[0]).normalized()
		var side := up.cross(way).normalized()
		return ring[0] + side * sin(a) * ring[1] + way.cross(side) * cos(a) * ring[2]

	func out(v: float, a: float) -> Vector3:
		var along := at(minf(v + 0.02, 1.0), a) - at(maxf(v - 0.02, 0.0), a)
		var round := at(v, a + 0.08) - at(v, a - 0.08)
		var normal := along.cross(round)
		if normal.length_squared() < 0.0000000001:
			return (_ring(1.0)[0] - _ring(0.9)[0] if v > 0.5 else _ring(0.0)[0] - _ring(0.1)[0]).normalized()
		normal = normal.normalized()
		return normal if normal.dot(at(v, a) - _ring(v)[0]) >= 0.0 else -normal


func tri(p: Array, n: Array, c: Array) -> void:
	var order := [0, 1, 2]
	if ((p[1] - p[0]) as Vector3).cross(p[2] - p[0]).dot(n[0] + n[1] + n[2]) > 0.0:
		order = [0, 2, 1]
	for i: int in order:
		_p.append(p[i])
		_n.append(n[i])
		_c.append(Color(c[i], 0.0))


## `dye` says the colour at (v, a).
func skin(what: Shape, dye: Callable, long := 14, round := 14) -> Shape:
	var points := []
	var normals := []
	var colours := []
	for i in long + 1:
		for k in round:
			var v := float(i) / long
			var a := TAU * k / round
			points.append(what.at(v, a))
			normals.append(what.out(v, a))
			colours.append(dye.call(v, wrapf(a, -PI, PI)))
	for i in long:
		for k in round:
			var q := [i * round + k, i * round + (k + 1) % round, (i + 1) * round + (k + 1) % round, (i + 1) * round + k]
			for t: Array in [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]:
				tri([points[t[0]], points[t[1]], points[t[2]]], [normals[t[0]], normals[t[1]], normals[t[2]]], [colours[t[0]], colours[t[1]], colours[t[2]]])
	return what


## A leg or a toe along `line`.
func limb(line: Array, thick: Array, colour: Color, round := 8, up := Vector3.UP, fine := 3) -> void:
	var rings := []
	for i in line.size():
		rings.append([line[i], thick[i], thick[i]])
	skin(Shape.new(rings, up), func(_v: float, _a: float) -> Color: return colour, (line.size() - 1) * fine, round)


func ball(at: Vector3, size: Vector3, colour: Color, round := 10, turn := Basis.IDENTITY) -> void:
	var flat := maxi(4, round / 2)
	var place := func(i: int, k: int) -> Vector3:
		var up := PI * i / flat
		var a := TAU * k / round
		return Vector3(sin(up) * sin(a), cos(up), sin(up) * cos(a))
	for i in flat:
		for k in round:
			var q := [place.call(i, k), place.call(i, k + 1), place.call(i + 1, k + 1), place.call(i + 1, k)]
			for t: Array in [[0, 1, 2], [0, 2, 3]]:
				if i == 0 and t[1] == 1 or i == flat - 1 and t[1] == 2:
					continue # nothing at the poles
				var p := []
				var n := []
				for j: int in t:
					p.append(at + turn * (q[j] * size))
					n.append((turn * (q[j] / size)).normalized())
				tri(p, n, [colour, colour, colour])


## A feather lying on a skin: its root at `at`, pointing `way`, a little off
## the skin at its tip.
func feather(at: Vector3, out: Vector3, way: Vector3, long: float, wide: float, colour: Color, tip: Color, lift := 0.16) -> void:
	way = (way - out * way.dot(out)).normalized()
	var side := out.cross(way)
	var rim := [[0.0, 0.35], [0.45, 1.0], [0.8, 0.72], [1.0, 0.0]]
	var last := []
	for each: Array in rim:
		var middle: Vector3 = at + way * long * each[0] + out * (0.003 + long * lift * each[0])
		var shade := colour.lerp(tip, smoothstep(0.55, 0.9, each[0]))
		var now := [middle + side * wide * 0.5 * each[1] - out * wide * 0.10 * each[1], middle + out * wide * 0.06, middle - side * wide * 0.5 * each[1] - out * wide * 0.10 * each[1], shade]
		if not last.is_empty():
			for s in 2:
				var n := (out + side * (0.4 if s == 0 else -0.4)).normalized()
				tri([last[s], last[s + 1], now[s + 1]], [n, n, n], [last[3], last[3], now[3]])
				if each[1] > 0.0:
					tri([last[s], now[s + 1], now[s]], [n, n, n], [last[3], now[3], now[3]])
		last = now


## A spine, dark where it grows and pale at the tip.
func spine(at: Vector3, way: Vector3, long: float, thick: float, colour: Color, tip: Color) -> void:
	way = way.normalized()
	var side := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized()
	var other := way.cross(side)
	var feet := []
	for k in 3:
		feet.append((side * cos(TAU * k / 3.0) + other * sin(TAU * k / 3.0)))
	for k in 3:
		var a: Vector3 = feet[k]
		var b: Vector3 = feet[(k + 1) % 3]
		var n := (a + b).normalized()
		var mid := colour.lerp(tip, 0.55)
		var p := [at + a * thick, at + b * thick, at + b * thick * 0.75 + way * long * 0.5, at + a * thick * 0.75 + way * long * 0.5, at + way * long]
		tri([p[0], p[1], p[2]], [a, b, b], [colour, colour, mid])
		tri([p[0], p[2], p[3]], [a, b, a], [colour, mid, mid])
		tri([p[3], p[2], p[4]], [a, b, n], [mid, mid, tip])


func mesh() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _p
	arrays[Mesh.ARRAY_NORMAL] = _n
	arrays[Mesh.ARRAY_COLOR] = _c
	var tool := SurfaceTool.new()
	tool.create_from_arrays(arrays)
	tool.index()
	return tool.commit()


func finish(parent: Node3D, title := "Skin") -> MeshInstance3D:
	return _show(parent, mesh(), title)


static func _show(parent: Node3D, what: Mesh, title: String) -> MeshInstance3D:
	var shown := MeshInstance3D.new()
	shown.name = title
	shown.mesh = what
	shown.material_override = Trimmings.paint()
	parent.add_child(shown)
	return shown


# --- Made once, for good --------------------------------------------------------
# Drawing a whole owl takes far longer than a frame, and it always comes out the
# same. So the animals, and the washing on the lines, are drawn ahead
# (tools/bake_sculpts.tscn) and only looked up. After a change to one of them
# bake again; tests/little_touches.gd notices.

const BAKED := "res://assets/sculpts.res"

static var _made := {}
static var _library: MeshLibrary


## The mesh called `key`; `make` draws it, should it not have been baked.
static func kept(key: String, make: Callable) -> Mesh:
	if not _made.has(key):
		if _library == null and ResourceLoader.exists(BAKED):
			_library = load(BAKED)
		var item := _library.find_item_by_name(key) if _library else -1
		_made[key] = _library.get_item_mesh(item) if item >= 0 else make.call()
	return _made[key]


## Shows the piece called `key`; `make` returns its Sculpt.
static func place(parent: Node3D, key: String, make: Callable) -> MeshInstance3D:
	return _show(parent, kept(key, func() -> Mesh: return (make.call() as RefCounted).mesh()), "Skin")
