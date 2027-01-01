extends RefCounted
## A little plaything seen from the path, then up close. Each toy is a
## single opaque mesh with its pivot in the middle so it can roll or spin.
## No bodies, shadows or timers. The companion owns all movement.

const Finds := preload("res://scripts/world/pet_finds.gd")
const CORAL := Color("e94c51")
const HONEY := Color("ffbd29")
const LIME := Color("8ac83e")
const JADE := Color("38874b")
const CREAM := Color("fff3cd")
const TEAL := Color("18a7a1")
const RADIUS := 0.207
static var _meshes := {}
static var _paint: ShaderMaterial


static func make(kind: String) -> MeshInstance3D:
	if not _paint:
		_paint = StaticBatch.baked_material()
		_paint.set_shader_parameter("stays_whole", true)
	var toy := MeshInstance3D.new()
	toy.name = "Plaything"
	toy.mesh = _mesh(kind)
	toy.material_override = _paint
	toy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return toy


static func height(kind: String) -> float:
	return -_mesh(kind).get_aabb().position.y


static func _mesh(kind: String) -> ArrayMesh:
	if _meshes.has(kind):
		return _meshes[kind]
	var arrays: Array
	if kind == "puppy":
		# Lay the very same forked stick flat and leave the mouth mesh untouched.
		arrays = Finds._gift(kind).surface_get_arrays(0)
		var flat := Basis(Vector3.RIGHT, -PI / 2.0)
		arrays[Mesh.ARRAY_VERTEX] = Transform3D(flat.scaled(Vector3.ONE * 1.45), Vector3.ZERO) * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		arrays[Mesh.ARRAY_NORMAL] = Transform3D(flat, Vector3.ZERO) * (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array)
	else:
		var t := Trimmings.new()
		match kind:
			"cat": _wool(t)
			"bunny", "bird": _flower(t, kind == "bird")
			"piglet": _rustle(t)
			"lamb": _garland(t)
			"calf": _patchwork(t)
			"foal": _pennant(t)
			_: return ArrayMesh.new()
		arrays = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = t._points
		arrays[Mesh.ARRAY_NORMAL] = t._normals
		arrays[Mesh.ARRAY_COLOR] = t._colours
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bounds := AABB(points[0], Vector3.ZERO)
	for p in points:
		bounds = bounds.expand(p)
	arrays[Mesh.ARRAY_VERTEX] = Transform3D(Basis.IDENTITY, -bounds.get_center()) * points
	var shape := ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_meshes[kind] = shape
	return shape


## A strip following the curve of a ball. A small change in the outer
## normals catches the light along the rounded edges of the yarn.
static func _band(t: Trimmings, turn: Basis, lat: float, width: float, radius: float, colour: Color) -> void:
	var old := Vector3.RIGHT
	var edge := Vector3.RIGHT
	# Fold the two outside edges into the ball so a turning toy has no
	# sliver of daylight under the yarn.
	var lower := 0.19 if lat < -0.6 else radius
	var upper := 0.19 if lat + width > 0.6 else radius
	for k in 17:
		var angle := TAU * k / 16.0
		var toward := turn * Vector3(cos(angle), 0, sin(angle))
		var a := toward * cos(lat) + turn.y * sin(lat)
		var b := toward * cos(lat + width) + turn.y * sin(lat + width)
		if k:
			var tilt := turn.y * 0.36
			var seam := colour.darkened(.28)
			t._face([old * lower, edge * upper, a * lower], [old - tilt, edge + tilt, a - tilt], [seam, colour, seam])
			t._face([a * lower, edge * upper, b * upper], [a - tilt, edge + tilt, b + tilt], [seam, colour, colour])
		old = a
		edge = b


static func _wool(t: Trimmings) -> void:
	t.ball(Vector3.ZERO, 0.195, Color("e25759"), Vector3.ONE, 0, Basis.IDENTITY, 16)
	var turns := [Basis(Vector3.RIGHT, 0.47), Basis(Vector3.BACK, 0.93), Basis(Vector3.BACK, -0.72) * Basis(Vector3.RIGHT, 0.34)]
	for layer in turns.size():
		for strand in 5:
			var shade := CORAL.lerp(Color("ff9980"), 0.77 if strand % 2 == 0 else 0.36)
			_band(t, turns[layer], -0.65 + strand * 0.26, 0.26, 0.202 + layer * 0.006, shade)


## The coloured gores meet a pair of golden buttons. The cream bands
## stay easy to see as the calf rolls the ball back to the child.
static func _patchwork(t: Trimmings) -> void:
	var colours := [CORAL, CREAM, TEAL]
	var tilt := Basis(Vector3.BACK, -0.36) * Basis(Vector3.RIGHT, -0.32)
	for i in 24:
		var c: Color = colours[i / 4 % colours.size()]
		var left := tilt * Vector3(cos(TAU * i / 24.0), 0, sin(TAU * i / 24.0))
		var right := tilt * Vector3(cos(TAU * (i + 1) / 24.0), 0, sin(TAU * (i + 1) / 24.0))
		var a := left
		var b := right
		for k in 11:
			var angle := (k / 10.0 - 0.5) * 2.66
			var u := left * cos(angle) + tilt.y * sin(angle)
			var v := right * cos(angle) + tilt.y * sin(angle)
			if k:
				t._face([a * RADIUS, b * RADIUS, u * RADIUS], [a, b, u], [c, c, c])
				t._face([u * RADIUS, b * RADIUS, v * RADIUS], [u, b, v], [c, c, c])
			a = u
			b = v
	for side: float in [-1.0, 1.0]:
		t.ball(tilt.y * side * 0.193, 0.06, HONEY, Vector3(1, 0.34, 1), 0, tilt, 10)


## Broad cupped petals and leaves, painted on both sides. The raised
## crease runs from the stem to the tip.
static func _leaf(t: Trimmings, root: Vector3, way: Vector3, span: Vector3, tint: Color, petal := false) -> void:
	var normal := way.cross(span).normalized()
	var ridge := root + way * 0.54 + normal * span.length() * 0.4
	var edge := 0.88 if petal else 0.62
	var rim := [root, root + way * 0.38 + span * 0.84, root + way * edge + span,
		root + way, root + way * edge - span, root + way * 0.38 - span * 0.84]
	var light := tint.lightened(0.22)
	for i in rim.size():
		var vertices := [ridge, rim[i], rim[(i + 1) % rim.size()]]
		var c := [tint, light, light] if petal else [light, tint, tint.darkened(0.14)]
		t._face(vertices, [normal, normal, normal], c)
		t._face(vertices, [-normal, -normal, -normal], c)


static func _bloom(t: Trimmings, at: Vector3, r: float, count: int, petals: Color, eye: Color, tilt: float) -> void:
	var face := Basis(Vector3.RIGHT, -tilt)
	for i in count:
		var turn := face * Basis(Vector3.UP, TAU * i / count)
		var out := turn.x + turn.y * (0.12 if i % 2 else 0.20)
		_leaf(t, at, out * r, -turn.z * r * minf(0.44, 1.86 / count), petals, true)
	t.ball(at + face.y * r * 0.21, r * 0.41, eye, Vector3(1, 0.66, 1), 0, face, 5 if count < 7 else 10)


static func _flower(t: Trimmings, sunflower: bool) -> void:
	var top := Vector3(0.016, 0.42 if sunflower else 0.32, 0)
	t.stick(Vector3.ZERO, top, 0.021, JADE, 0.67)
	for s: float in [-1.0, 1.0]:
		var start := top * (0.26 + s * 0.13)
		_leaf(t, start, Vector3(s * 0.195, 0.083, s * 0.07), Vector3(0.0, 0.04, -s * 0.067), LIME if s > 0 else JADE)
	if sunflower:
		_bloom(t, top, 0.224, 14, HONEY, Color("783e28"), 0.68)
		for i in 7:
			var seed := Vector3(0.06 * cos(TAU * i / 7), 0.087, 0.06 * sin(TAU * i / 7))
			t.ball(top + Basis(Vector3.RIGHT, -0.68) * seed, 0.011, Color("dea440"), Vector3.ONE, 0, Basis.IDENTITY, 4)
	else:
		_bloom(t, top, 0.193, 9, Color("fffbea"), HONEY, 0.54)


static func _rustle(t: Trimmings) -> void:
	var colours := [Color("e8582c"), HONEY, LIME, Color("bc4b2a")]
	for i in 11:
		var turn := Basis(Vector3.UP, i * 2.4)
		var root := Vector3.UP * (0.015 * i)
		var way := turn.x * (0.31 - i * 0.013) + Vector3.UP * (0.022 if i < 9 else 0.10)
		var side := turn.z * 0.083
		_leaf(t, root, way, -side, colours[i % colours.size()])
		var ridge := root + way * 0.54 + way.cross(-side).normalized() * 0.033
		var rib := root + Vector3.UP * .003
		t.stick(rib, ridge, 0.006, HONEY, 0.81, 0, 4)
		t.stick(ridge, rib + way, 0.004, HONEY, 0.32, 0, 4)


static func _garland(t: Trimmings) -> void:
	for i in 7:
		var p := Vector3((i - 3) * 0.134, 0.046, sin(i * PI / 6) * 0.11)
		if i:
			var prev := Vector3((i - 4) * 0.134, 0.046, sin((i - 1) * PI / 6) * 0.11)
			t.stick(prev, p, 0.032, JADE, 1, 0, 5)
		_leaf(t, p, Vector3(0.074, 0.019, 0.117), Vector3(0.062, 0, -0.022), LIME)
		_leaf(t, p, Vector3(-0.064, 0.019, -0.102), Vector3(-0.068, 0, 0.015), JADE)
		_bloom(t, p + Vector3.UP * 0.042, 0.084, 5, [CREAM, CORAL, Color("bb89ee")][i % 3], HONEY, 0.48)


static func _pennant(t: Trimmings) -> void:
	t.stick(Vector3.ZERO, Vector3.UP * 0.64, 0.023, Trimmings.WOOD)
	t.ball(Vector3.UP * 0.65, 0.042, HONEY)
	for k in 7:
		var turn := Basis(Vector3.UP, k * 2.4)
		_leaf(t, Vector3.ZERO, turn.x * 0.11 + Vector3.UP * (0.076 if k % 2 else 0.142), -turn.z * 0.036, JADE if k % 2 else LIME)
	# Waving red pennant edged with a thin stripe of gold.
	var last := []
	for k in 9:
		var u := k / 8.0
		var wave := 0.048 * (u / .375 if k <= 3 else sin(u * TAU - PI / 4))
		var p := Vector3(-0.49 * u, 0.465 + wave, wave)
		var row := []
		for fraction: float in [-1.0, -0.79, 0.79, 1.0]:
			row.append(p + Vector3.UP * fraction * 0.144 * (1.0 - 0.98 * u))
		if k:
			for j in 3:
				var c := CORAL if j == 1 else HONEY
				var along: Vector3 = row[j] - last[j]
				var normal := along.cross(Vector3.UP).normalized()
				for side: Vector3 in [normal, -normal]:
					t._face([last[j], last[j + 1], row[j]], [side, side, side], [c, c, c])
					t._face([last[j + 1], row[j + 1], row[j]], [side, side, side], [c, c, c])
		last = row
	# Sew one ivory star on both sides of the straight part by the pole.
	var edge := Vector3(-0.49 * 0.375, 0, 0.048)
	for n: Vector3 in [Vector3.FORWARD, Vector3.BACK]:
		var centre := edge * .57 + Vector3.UP * .496 + n * .003
		var tip := centre
		for k in 11:
			var angle := TAU * k / 10.0
			var next := centre + (Vector3.UP * cos(angle) + edge.normalized() * sin(angle)) * (.072 if k % 2 == 0 else .035)
			if k:
				t._face([centre, tip, next], [n, n, n], [CREAM, CREAM, CREAM])
			tip = next
