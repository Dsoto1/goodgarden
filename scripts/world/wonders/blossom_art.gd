extends RefCounted
## The old apple tree between the floor piano and the pond: its low bough, a
## spray of blossom, and one petal. Every mesh has a single painted surface.

const KIND := "grove_a_medium"
const FOOT := Vector3(-22, 0, 2.5)
## Where blossom sits on the outside of its crown: centimetres from its foot,
## before the tree was turned. Well spread, whichever number of them is drawn.
const CROWN := [
	39, 372, -20, 0, 169, -44, 29, 245, 96, 94, 244, -13, 9, 282, -100, 3, 277, 6, 47, 177, 42, 51, 328, 56,
	-90, 207, 43, 53, 305, -46, 13, 361, -87, -88, 317, -54, 10, 238, -47, 81, 252, 50, -4, 325, -41, 22, 220, 9,
	-80, 308, 44, -81, 186, -86, 63, 301, 9, 74, 195, -5, 8, 330, 14, 16, 291, 65, -58, 135, 3, -28, 171, 80,
	50, 259, -31, 14, 220, 58, -69, 246, -23, 58, 213, 71, 33, 259, 36, -47, 258, 100, 50, 352, -59, 62, 289, 75,
	-1, 281, -57, -6, 204, -72, -6, 321, -103, -8, 248, -88, 31, 330, -19, 32, 260, -77, 58, 248, 6, 20, 294, -24,
	23, 314, -80, -91, 185, -19, 66, 347, -13, -40, 243, 35, 81, 222, 29, 17, 364, -48, -49, 138, -61, -34, 191, 5,
	3, 179, -10, 16, 195, 33, 43, 226, 39, -59, 331, -7, 92, 285, 10, -65, 270, -75, 28, 218, -27, -46, 347, -72,
	16, 323, 57, 62, 229, -25, -101, 293, -3, 6, 238, 30, 43, 341, 27, 33, 299, 21, 45, 279, -6, 50, 198, 18]
## The bough, out of the trunk toward the pond, from its foot: places and
## thickness. It bends at the trunk and again at its elbow, the third place.
const LIMB := [Vector3(0.0, 1.22, 0.03), Vector3(-0.40, 1.50, 0.20), Vector3(-0.78, 1.57, 0.36)]
const LIMB_THICK := [0.085, 0.062, 0.046]
const TWIG := [Vector3(-0.78, 1.57, 0.36), Vector3(-1.08, 1.50, 0.47), Vector3(-1.34, 1.31, 0.55)]
const TWIG_THICK := [0.046, 0.030, 0.013]
## Side shoots: where they leave the bough, where they end.
const SHOOTS := [
	[Vector3(-0.46, 1.51, 0.23), Vector3(-0.60, 1.80, 0.40)], [Vector3(-0.60, 1.54, 0.28), Vector3(-0.66, 1.34, 0.58)],
	[Vector3(-0.92, 1.55, 0.41), Vector3(-1.04, 1.76, 0.30)], [Vector3(-1.02, 1.52, 0.45), Vector3(-0.98, 1.24, 0.66)],
	[Vector3(-1.16, 1.45, 0.49), Vector3(-1.42, 1.52, 0.42)]]
## Blossom on the bough: on the limb (true) or beyond the elbow, where, and how big.
const SPRAYS := [
	[true, Vector3(-0.60, 1.82, 0.41), 0.95], [true, Vector3(-0.66, 1.32, 0.60), 1.0], [true, Vector3(-0.34, 1.52, 0.25), 0.75],
	[false, Vector3(-1.04, 1.78, 0.30), 1.0], [false, Vector3(-0.98, 1.21, 0.68), 1.05], [false, Vector3(-1.43, 1.54, 0.42), 0.95],
	[false, Vector3(-1.36, 1.28, 0.56), 1.15], [false, Vector3(-1.10, 1.51, 0.53), 0.8], [false, Vector3(-0.82, 1.62, 0.42), 0.7]]

const PETAL := 0.115 # its length: they fall a little larger than they grew

const BARK := Color("7d5540")
const LEAF := Color("7fb84a")
const HEART := Color("ffeef0")
const EDGE := Color("f590b1")
const BUD := Color("ea6f94")

static var _made := {}


## The wood catches the snow like the rest of the tree. Blossom has none.
static func look(wood := false) -> ShaderMaterial:
	return Style.material("solid", {"use_vertex_color": true, "snow_cover": 1.0 if wood else 0.0, "wrap": 0.75})


static func _once(key: String, build: Callable) -> ArrayMesh:
	if not _made.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		build.call(st)
		st.generate_normals()
		st.index()
		_made[key] = st.commit()
	return _made[key]


## The bough as far as its elbow, or from there on, about its own joint.
static func bough(outer: bool) -> ArrayMesh:
	return _once("twig" if outer else "limb", func(st: SurfaceTool) -> void:
		var line: Array = TWIG if outer else LIMB
		var joint: Vector3 = line[0]
		_tube(st, line, TWIG_THICK if outer else LIMB_THICK, joint)
		for i in SHOOTS.size():
			if (i > 1) != outer:
				continue
			var a: Vector3 = SHOOTS[i][0]
			var b: Vector3 = SHOOTS[i][1]
			_tube(st, [a, a.lerp(b, 0.55) + Vector3.UP * 0.03, b], [0.019, 0.014, 0.007], joint)
			for k in 3:
				var way := (b - a).normalized().rotated(Vector3.UP, 0.9 - k * 0.9)
				_leaf(st, a.lerp(b, 0.45 + k * 0.2) - joint, way * 0.17 + Vector3.UP * 0.05, 0.05)
		if outer:
			for k in 5:
				_leaf(st, (line[1] as Vector3).lerp(line[2], k / 4.0) - joint, Vector3(-0.10, 0.02 + 0.03 * (k % 2), 0.13 if k % 2 else -0.12), 0.048))


## Four open blossoms, two buds and a pair of leaves, growing out along +Y.
static func spray() -> ArrayMesh:
	return _once("spray", func(st: SurfaceTool) -> void:
		_blossom(st, Vector3(0, 0.055, 0), Vector3.UP, 0.066, 0.3)
		for k in 3:
			var out := Vector3(cos(k * 2.1 + 0.5), 0, sin(k * 2.1 + 0.5))
			_blossom(st, out * 0.070 + Vector3.UP * 0.012, (out + Vector3.UP * 0.75).normalized(), 0.058, k * 1.7)
		for k in 2:
			var out := Vector3(cos(k * 3.0 + 1.6), 0, sin(k * 3.0 + 1.6))
			_bud(st, out * 0.082 + Vector3.UP * 0.052, 0.020)
			_leaf(st, out * 0.03 - Vector3.UP * 0.02, out.rotated(Vector3.UP, 0.8) * 0.15 + Vector3.UP * 0.02, 0.042))


## One petal, lying flat with its tip at +Z, painted on both sides.
static func petal() -> ArrayMesh:
	return _once("petal", func(st: SurfaceTool) -> void:
		var rim := _petal_rim(PETAL)
		for under in 2:
			st.set_smooth_group(under)
			for i in range(1, rim.size() - 1):
				var fan := [rim[0], rim[i], rim[i + 1]] if under == 0 else [rim[0], rim[i + 1], rim[i]]
				for p: Vector3 in fan:
					st.set_color(HEART.lerp(EDGE, smoothstep(0.1, 0.95, p.z / PETAL) * (1.0 if under else 0.8)))
					st.add_vertex(p - Vector3(0, 0.002 * under, PETAL / 2.0)))


## Round a petal from its foot: cupped, with a small notch in its lip. The
## front of it faces up.
static func _petal_rim(size: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for q: Vector3 in [Vector3(0, 0, 0.06), Vector3(0.30, 0.10, 0.42), Vector3(0.40, 0.20, 0.72), Vector3(0.20, 0.25, 0.99),
			Vector3(0, 0.20, 0.90), Vector3(-0.20, 0.25, 0.99), Vector3(-0.40, 0.20, 0.72), Vector3(-0.30, 0.10, 0.42)]:
		out.append(q * size)
	return out


static func _blossom(st: SurfaceTool, at: Vector3, up: Vector3, size: float, turned: float) -> void:
	var basis := Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, turned)
	var rim := _petal_rim(size)
	for k in 5:
		var petal := basis * Basis(Vector3.UP, TAU * k / 5.0)
		st.set_smooth_group(k + 10)
		for i in range(1, rim.size() - 1):
			for p: Vector3 in [rim[0], rim[i], rim[i + 1]]:
				st.set_color(HEART.lerp(EDGE, smoothstep(0.2, 1.0, p.z / size) * 0.85))
				st.add_vertex(at + petal * p)
	st.set_smooth_group(30)
	st.set_color(Color("f6cc52"))
	for k in 5: # its yellow heart
		for p: Vector3 in [Vector3.UP * 0.30, Vector3(cos(TAU * (k + 1) / 5.0), 0.12, sin(TAU * (k + 1) / 5.0)) * 0.26 + Vector3.UP * 0.05, Vector3(cos(TAU * k / 5.0), 0.12, sin(TAU * k / 5.0)) * 0.26 + Vector3.UP * 0.05]:
			st.add_vertex(at + basis * (p * size))


static func _bud(st: SurfaceTool, at: Vector3, size: float) -> void:
	st.set_smooth_group(31)
	st.set_color(BUD)
	var round_it := [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD]
	for k in 4:
		for tip: Vector3 in [Vector3.UP * 1.3, Vector3.DOWN]:
			var a: Vector3 = round_it[k]
			var b: Vector3 = round_it[(k + 1) % 4]
			for p: Vector3 in ([tip, a, b] if tip.y < 0.0 else [tip, b, a]):
				st.add_vertex(at + p * size)


## Folded a little along its rib, and seen from both sides.
static func _leaf(st: SurfaceTool, at: Vector3, along: Vector3, wide: float) -> void:
	var side := along.cross(Vector3.UP).normalized() * wide
	for half: float in [-1.0, 1.0]:
		var low := at + along * 0.30 + side * half * 0.88 + Vector3.UP * 0.014
		var high := at + along * 0.68 + side * half * 0.80 + Vector3.UP * 0.012
		for front in 2:
			st.set_smooth_group(40 + front)
			st.set_color(LEAF.lightened(0.10) if half > 0.0 else LEAF.darkened(0.08))
			var fan := [at, low, high, at, high, at + along]
			if (half > 0.0) == (front == 0):
				fan.reverse()
			for p: Vector3 in fan:
				st.add_vertex(p)


static func _tube(st: SurfaceTool, line: Array, thick: Array, about: Vector3) -> void:
	st.set_smooth_group(1)
	var rings := []
	for i in line.size():
		var along: Vector3 = ((line[mini(i + 1, line.size() - 1)] as Vector3) - (line[maxi(i - 1, 0)] as Vector3)).normalized()
		var left := along.cross(Vector3.UP).normalized()
		var up := left.cross(along)
		var ring := PackedVector3Array()
		for k in 7:
			var a := TAU * k / 7.0
			ring.append((line[i] as Vector3) - about + (left * cos(a) + up * sin(a)) * float(thick[i]))
		rings.append(ring)
	for i in line.size() - 1:
		for k in 7:
			var n := (k + 1) % 7
			st.set_color(BARK.lightened(0.10 * maxf(0.0, sin(TAU * k / 7.0))).darkened(0.12 * float(k % 2)))
			for p: Vector3 in [rings[i][k], rings[i + 1][k], rings[i][n], rings[i][n], rings[i + 1][k], rings[i + 1][n]]:
				st.add_vertex(p)
