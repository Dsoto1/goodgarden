class_name Trimmings
extends RefCounted
## Builds decorations out of many small painted shapes straight into one mesh,
## so a whole square's garlands, bows and presents are a single draw. Each
## shape is prepared once, with its colour in its vertices, and then copied
## into place, which is quick enough to dress the valley at the turn of a
## switch.
##
## A shape also says how much snow may lie on it (`snow`, 0 to 1, kept in the
## colour's alpha): a garland's tips go white, a red bow stays red.

const RED := Color("c8323c")
const DEEP_RED := Color("8f1f2b")
const GOLD := Color("ecbb4a")
const CREAM := Color("fdf5e6")
const SNOW := Color("f1f5fb")
const PINE := Color("2f7049")
const PINE_LIGHT := Color("56a06a")
const PINE_DARK := Color("1f4d37")
const HOLLY := Color("2c7a45")
const BLUE := Color("3f7fc4")
const WOOD := Color("8a5b39")
const WOOD_DARK := Color("5f3d28")
const COAL := Color("2f2a2b")
const CARROT := Color("ee8434")
## The colours of the balls on a tree and the paper round the presents.
const MERRY := [RED, GOLD, BLUE, Color("e9eef7"), Color("7fb56a")]

static var _shapes := {} # what it is -> [points, normals, colours]

var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colours := PackedColorArray()


## The finished mesh, under `parent`. Nothing more can be added afterwards.
func finish(parent: Node3D, title := "Trimmings") -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = title
	if not _points.is_empty():
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _points
		arrays[Mesh.ARRAY_NORMAL] = _normals
		arrays[Mesh.ARRAY_COLOR] = _colours
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.mesh = out
	mesh.material_override = paint()
	parent.add_child(mesh)
	return mesh


func is_empty() -> bool:
	return _points.is_empty()


## Lets go of the prepared shapes once a big round of decorating is done.
static func forget() -> void:
	_shapes.clear()


static var _paint: ShaderMaterial


## The one material every decoration shares.
static func paint() -> ShaderMaterial:
	if _paint == null:
		_paint = Style.material("solid", {"use_vertex_color": true, "snow_in_alpha": true, "wrap": 0.35, "rim_strength": 0.16})
	return _paint


# --- Placing ------------------------------------------------------------------

## Copies a prepared shape into place.
func put(shape: Array, at: Transform3D) -> void:
	_points.append_array(at * (shape[0] as PackedVector3Array))
	_normals.append_array(Transform3D(at.basis.inverse().transposed(), Vector3.ZERO) * (shape[1] as PackedVector3Array))
	_colours.append_array(shape[2])


## A ball with as many `sides` as its size asks for, or as many as you say: a
## part of something small needs few, however big it is within that thing.
func ball(at: Vector3, r: float, colour: Color, squash := Vector3.ONE, snow := 0.0, turn := Basis.IDENTITY, sides := 0) -> void:
	if sides == 0:
		sides = 14 if r > 0.13 else 8
	var key := "ball%d%s%s" % [sides, colour.to_html(false), snow]
	if not _shapes.has(key):
		var m := SphereMesh.new()
		m.radius = 1.0
		m.height = 2.0
		m.radial_segments = sides
		m.rings = sides / 2
		_shapes[key] = _tinted(m, colour, snow)
	put(_shapes[key], Transform3D(_sized(turn, squash * r), at))


func box(at: Vector3, size: Vector3, colour: Color, turn := Basis.IDENTITY, snow := 0.0) -> void:
	var key := "box%s%s" % [colour.to_html(false), snow]
	if not _shapes.has(key):
		_shapes[key] = _tinted(BoxMesh.new(), colour, snow)
	put(_shapes[key], Transform3D(_sized(turn, size), at))


## A round post from `a` to `b`, `r` thick at the foot and `r * taper` at the end.
func stick(a: Vector3, b: Vector3, r: float, colour: Color, taper := 1.0, snow := 0.0, sides := 7) -> void:
	var key := "stick%.2f%d%s%s" % [taper, sides, colour.to_html(false), snow]
	if not _shapes.has(key):
		var m := CylinderMesh.new()
		m.bottom_radius = 1.0
		m.top_radius = maxf(taper, 0.001)
		m.height = 1.0
		m.radial_segments = sides
		m.rings = 0
		_shapes[key] = _tinted(m, colour, snow)
	put(_shapes[key], Transform3D(_sized(along(b - a), Vector3(r, a.distance_to(b), r)), (a + b) / 2.0))


## A turn whose up points along `way`.
static func along(way: Vector3) -> Basis:
	var up := way.normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	return Basis(side, up, side.cross(up))


## `turn`, with the thing itself stretched to `size` first.
static func _sized(turn: Basis, size: Vector3) -> Basis:
	return turn * Basis.from_scale(size)


# --- Decorations ----------------------------------------------------------------

## A pine garland hung through `points` in one bushy rope, `r` thick.
func garland(points: PackedVector3Array, r := 0.1) -> void:
	var link: Array = _made("link", _link)
	var step := r * 1.55
	var turn := 0.0
	for p: Array in walk(points, step):
		turn += 0.9
		put(link, Transform3D(_sized((along(p[1]) * Basis(Vector3.UP, turn)), Vector3(r, r * 2.5, r)), p[0]))


## A curve hanging from `a` to `b`, `sag` lower in the middle.
static func swag(a: Vector3, b: Vector3, sag: float, parts := 10) -> PackedVector3Array:
	var points := PackedVector3Array()
	for i in parts + 1:
		var t := float(i) / parts
		points.append(a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t))
	return points


## Even steps along a line: [[where, which way], ...].
static func walk(points: PackedVector3Array, step: float) -> Array:
	var out := []
	var next := step * 0.5
	var gone := 0.0
	for i in points.size() - 1:
		var length := points[i].distance_to(points[i + 1])
		while next <= gone + length and length > 0.0:
			out.append([points[i].lerp(points[i + 1], (next - gone) / length), points[i + 1] - points[i]])
			next += step
		gone += length
	return out


## A ribbon bow, `size` metres across, facing `turn`'s +Z.
func bow(at: Vector3, size: float, turn := Basis.IDENTITY, colour := RED) -> void:
	var key := "bow" + colour.to_html(false)
	put(_made(key, _bow.bind(colour)), Transform3D(_sized(turn, Vector3.ONE * size), at))


## A door wreath with berries and a bow, facing `turn`'s +Z.
func wreath(at: Vector3, r: float, turn := Basis.IDENTITY) -> void:
	put(_made("wreath", _wreath), Transform3D(_sized(turn, Vector3.ONE * r), at))


## Two holly leaves and three berries, facing `turn`'s +Z.
func holly(at: Vector3, size: float, turn := Basis.IDENTITY) -> void:
	put(_made("holly", _holly), Transform3D(_sized(turn, Vector3.ONE * size), at))


## A striped candy cane standing at `at`, its hook over to `turn`'s +X.
func cane(at: Vector3, height: float, turn := Basis.IDENTITY) -> void:
	put(_made("cane", _cane), Transform3D(_sized(turn, Vector3.ONE * height), at))


## A wrapped present with a ribbon and a bow on top.
func present(at: Vector3, size: Vector3, yaw: float, paper: Color, ribbon: Color) -> void:
	var turn := Basis(Vector3.UP, yaw)
	box(at + Vector3.UP * size.y / 2.0, size, paper, turn)
	box(at + Vector3.UP * size.y / 2.0, Vector3(size.x * 0.2, size.y + 0.012, size.z + 0.012), ribbon, turn)
	box(at + Vector3.UP * size.y / 2.0, Vector3(size.x + 0.012, size.y + 0.012, size.z * 0.2), ribbon, turn)
	bow(at + Vector3.UP * (size.y + 0.05 * size.x), size.x * 0.72, turn * Basis(Vector3.RIGHT, -0.95), ribbon)


## A five-pointed star, `r` to its tips, facing `turn`'s +Z.
func star(at: Vector3, r: float, turn := Basis.IDENTITY, colour := GOLD) -> void:
	put(_made("star" + colour.to_html(false), _star.bind(colour)), Transform3D(_sized(turn, Vector3.ONE * r), at))


func bell(at: Vector3, size: float, colour := GOLD, turn := Basis.IDENTITY) -> void:
	put(_made("bell" + colour.to_html(false), _bell.bind(colour)), Transform3D(_sized(turn, Vector3.ONE * size), at))


## A stocking hanging from its cuff, its toe to `turn`'s +X.
func stocking(at: Vector3, size: float, turn := Basis.IDENTITY, colour := RED) -> void:
	put(_made("stocking" + colour.to_html(false), _stocking.bind(colour)), Transform3D(_sized(turn, Vector3.ONE * size), at))


## A snowman in a scarf, facing `turn`'s +Z. His hat is a shape of its own
## (snowman_hat, put on at the same place), because it may hop (see Snowman).
## While he is being built, `ball` is the one snowball to make: 1 the bottom,
## 2 the middle, 3 the head.
func snowman(at: Vector3, height: float, turn := Basis.IDENTITY, scarf := RED, ball := 0) -> void:
	put(_made("snowman%s%d" % [scarf.to_html(false), ball], _snowman.bind(scarf, ball)), Transform3D(_sized(turn, Vector3.ONE * height), at))


func snowman_hat(at: Vector3, height: float, turn := Basis.IDENTITY, wool := RED, top_hat := true) -> void:
	put(_made("snowman's hat%s%s" % [wool.to_html(false), top_hat], _snowman_hat.bind(wool, top_hat)), Transform3D(_sized(turn, Vector3.ONE * height), at))


## A spruce, `height` tall and `r` wide at the foot, in `tiers` of drooping
## boughs, with snow on their ends out of doors. Its tips (spruce_tips) are
## where lights and balls hang.
func spruce(at: Vector3, height: float, r: float, tiers := 7, sides := 20, snowy := true) -> void:
	var key := "spruce%.2f%d%d%s" % [r / height, tiers, sides, snowy]
	put(_made(key, _spruce.bind(r / height, tiers, sides, snowy)), Transform3D(Basis.from_scale(Vector3.ONE * height), at))


# --- The shapes themselves, about a metre big -------------------------------------

static func _made(key: String, build: Callable) -> Array:
	if not _shapes.has(key):
		var t := Trimmings.new()
		build.call(t)
		_shapes[key] = [t._points, t._normals, t._colours]
	return _shapes[key]


static func _tinted(mesh: PrimitiveMesh, colour: Color, snow: float) -> Array:
	var arrays := mesh.get_mesh_arrays()
	var from: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var out: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	for i: int in arrays[Mesh.ARRAY_INDEX] as PackedInt32Array:
		points.append(from[i])
		normals.append(out[i])
	var colours := PackedColorArray()
	colours.resize(points.size())
	colours.fill(Color(colour, snow))
	return [points, normals, colours]


## One triangle, turned so that it is seen from the side its normals face.
func _face(p: Array, n: Array, c: Array) -> void:
	var order := [0, 1, 2]
	if ((p[1] - p[0]) as Vector3).cross(p[2] - p[0]).dot(n[0] + n[1] + n[2]) > 0.0:
		order = [0, 2, 1]
	for i: int in order:
		_points.append(p[i])
		_normals.append((n[i] as Vector3).normalized())
		_colours.append(c[i])


## A tuft of needles: a spindle with six spikes, one unit long and wide.
static func _link(t: Trimmings) -> void:
	var tip := Color(PINE_LIGHT, 0.95)
	var notch := Color(PINE, 0.35)
	var core := Color(PINE_DARK, 0.2)
	for end: float in [-0.5, 0.5]:
		var hub := Vector3(0, end, 0)
		for k in 12:
			var pair := []
			for j: int in [k, k + 1]:
				var a := TAU * j / 12.0
				var spike := j % 2 == 0
				pair.append([Vector3(cos(a), 0, sin(a)) * (1.0 if spike else 0.56) + Vector3.UP * (0.16 if spike else -0.05), tip if spike else notch])
			var n := (pair[0][0] + pair[1][0]) as Vector3
			t._face([hub, pair[0][0], pair[1][0]], [n * 0.5 + Vector3.UP * end, pair[0][0], pair[1][0]], [core, pair[0][1], pair[1][1]])


static func _bow(t: Trimmings, colour: Color) -> void:
	var dark := colour.darkened(0.3)
	for s: float in [-1.0, 1.0]:
		var lean := Basis(Vector3.BACK, s * 0.32)
		t.ball(Vector3(s * 0.27, 0.075, 0), 0.25, colour, Vector3(1.0, 0.64, 0.42), 0.0, lean, 10)
		t.ball(Vector3(s * 0.31, 0.085, 0.065), 0.15, dark, Vector3(1.0, 0.52, 0.36), 0.0, lean, 8)
		t.box(Vector3(s * 0.13, -0.24, -0.01), Vector3(0.15, 0.44, 0.05), colour, Basis(Vector3.BACK, s * 0.4))
	t.ball(Vector3(0, 0.03, 0.05), 0.1, colour.lightened(0.12), Vector3(1, 1.1, 0.8))


static func _wreath(t: Trimmings) -> void:
	var ring := PackedVector3Array()
	for i in 19:
		ring.append(Vector3(sin(TAU * i / 18.0), cos(TAU * i / 18.0), 0) * 0.84)
	t.garland(ring, 0.33)
	for i in 7:
		var a := TAU * (i + 0.5) / 7.0
		t.ball(Vector3(sin(a) * 0.86, cos(a) * 0.86, 0.29), 0.1, RED if i % 2 == 0 else GOLD, Vector3.ONE, 0.0, Basis.IDENTITY, 6)
	t.bow(Vector3(0, -0.84, 0.36), 1.05)


static func _holly(t: Trimmings) -> void:
	for s: float in [-1.0, 1.0]:
		t.ball(Vector3(s * 0.3, 0.12, 0), 0.32, HOLLY if s < 0 else PINE_LIGHT, Vector3(1.0, 0.46, 0.2), 0.3, Basis(Vector3.BACK, s * 0.5))
	for k in 3:
		var a := TAU * k / 3.0
		t.ball(Vector3(sin(a) * 0.1, cos(a) * 0.1, 0.09), 0.11, RED)


static func _cane(t: Trimmings) -> void:
	const BANDS := 16
	const SIDES := 8
	const R := 0.052
	var rings := []
	for i in BANDS + 1:
		var s := float(i) / BANDS
		var mid: Vector3
		var way: Vector3
		if s < 0.62:
			mid = Vector3(0, s / 0.62 * 0.8, 0)
			way = Vector3.UP
		else:
			var a := (s - 0.62) / 0.38 * PI * 1.06
			mid = Vector3(0.17 - 0.17 * cos(a), 0.8 + 0.17 * sin(a), 0)
			way = Vector3(sin(a), cos(a), 0)
		var side := Vector3(way.y, -way.x, 0)
		var ring := []
		for k in SIDES:
			var b := TAU * k / SIDES
			var out := side * cos(b) + Vector3.BACK * sin(b)
			# Lean each band a little, so the stripes wind round the stick.
			ring.append([mid + out * R + way * R * 0.75 * cos(b), out])
		rings.append(ring)
	for i in BANDS:
		var colour := RED if i % 2 == 0 else CREAM
		for k in SIDES:
			var a: Array = rings[i][k]
			var b: Array = rings[i][(k + 1) % SIDES]
			var c: Array = rings[i + 1][(k + 1) % SIDES]
			var d: Array = rings[i + 1][k]
			t._face([a[0], b[0], c[0]], [a[1], b[1], c[1]], [colour, colour, colour])
			t._face([a[0], c[0], d[0]], [a[1], c[1], d[1]], [colour, colour, colour])
	var last: Array = rings[BANDS]
	t.ball((last[0][0] + last[4][0]) / 2.0, R * 0.98, RED if BANDS % 2 == 1 else CREAM)


static func _star(t: Trimmings, colour: Color) -> void:
	for side: float in [-1.0, 1.0]:
		var middle := Vector3(0, 0, 0.26 * side)
		for k in 10:
			var a := PI / 5.0 * k
			var b := PI / 5.0 * (k + 1)
			var p := Vector3(sin(a), cos(a), 0) * (1.0 if k % 2 == 0 else 0.45)
			var q := Vector3(sin(b), cos(b), 0) * (0.45 if k % 2 == 0 else 1.0)
			var n := (p + q).normalized() * 0.45 + Vector3(0, 0, side)
			var shade := colour if k % 2 == 0 else colour.darkened(0.12)
			t._face([middle, p, q], [n, n, n], [colour.lightened(0.25), shade, shade])


static func _bell(t: Trimmings, colour: Color) -> void:
	t.ball(Vector3(0, -0.3, 0), 0.24, colour, Vector3(1, 0.92, 1))
	t.stick(Vector3(0, -0.62, 0), Vector3(0, -0.3, 0), 0.34, colour, 0.7, 0.0, 12)
	t.stick(Vector3(0, -0.68, 0), Vector3(0, -0.61, 0), 0.39, colour.darkened(0.12), 0.92, 0.0, 12)
	t.ball(Vector3(0, -0.72, 0), 0.1, colour.darkened(0.3))
	t.ball(Vector3(0, -0.04, 0), 0.06, colour)


static func _stocking(t: Trimmings, colour: Color) -> void:
	t.stick(Vector3(0, -0.72, 0), Vector3(0, -0.08, 0), 0.17, colour, 1.06, 0.0, 10)
	t.ball(Vector3(0.02, -0.74, 0), 0.19, colour, Vector3(1.0, 0.9, 0.9))
	t.ball(Vector3(0.23, -0.8, 0), 0.17, colour, Vector3(1.25, 0.82, 0.92))
	t.ball(Vector3(0.36, -0.81, 0), 0.125, CREAM, Vector3(0.95, 0.95, 1.0))
	t.stick(Vector3(0, -0.15, 0), Vector3(0, 0.05, 0), 0.215, CREAM, 1.0, 0.0, 10)


static func _snowman(t: Trimmings, scarf: Color, only: int) -> void:
	if only in [0, 1]:
		t.ball(Vector3(0, 0.22, 0), 0.26, SNOW, Vector3(1, 0.9, 1))
	if only in [0, 2]:
		t.ball(Vector3(0, 0.55, 0), 0.19, SNOW)
	if only in [0, 3]:
		t.ball(Vector3(0, 0.79, 0), 0.145, SNOW)
	if only > 0:
		return
	for s: float in [-1.0, 1.0]:
		t.ball(Vector3(s * 0.052, 0.825, 0.128), 0.019, COAL)
		for k in 2:
			t.ball(Vector3(s * (0.024 + 0.032 * k), 0.742 + 0.013 * k, 0.137 - 0.006 * k), 0.011, COAL)
		var elbow := Vector3(s * 0.31, 0.66, 0.05)
		t.stick(Vector3(s * 0.16, 0.57, 0.02), elbow, 0.014, WOOD_DARK, 0.8, 0.0, 5)
		t.stick(elbow, elbow + Vector3(s * 0.06, 0.11, 0.02), 0.011, WOOD_DARK, 0.6, 0.0, 5)
		t.stick(elbow, elbow + Vector3(s * 0.10, 0.05, 0.01), 0.010, WOOD_DARK, 0.6, 0.0, 5)
	t.stick(Vector3(0, 0.785, 0.13), Vector3(0, 0.775, 0.30), 0.026, CARROT, 0.1, 0.0, 7)
	for k in 3:
		t.ball(Vector3(0, 0.63 - 0.085 * k, 0.176 + (0.012 if k == 1 else 0.0)), 0.018, COAL)
	# The scarf: a thick ring under the chin with one end hanging down.
	t.ball(Vector3(0, 0.69, 0), 0.155, scarf, Vector3(1.0, 0.3, 1.0))
	t.box(Vector3(0.075, 0.6, 0.165), Vector3(0.075, 0.21, 0.03), scarf, Basis(Vector3.BACK, 0.12) * Basis(Vector3.RIGHT, -0.1))
	t.box(Vector3(0.088, 0.505, 0.177), Vector3(0.077, 0.03, 0.034), CREAM, Basis(Vector3.BACK, 0.12) * Basis(Vector3.RIGHT, -0.1))


static func _snowman_hat(t: Trimmings, wool: Color, top_hat: bool) -> void:
	if top_hat:
		t.stick(Vector3(0, 0.895, -0.01), Vector3(0, 0.915, -0.01), 0.17, COAL, 1.0, 0.8, 16)
		t.stick(Vector3(0, 0.91, -0.01), Vector3(0, 1.09, -0.01), 0.105, COAL, 1.08, 0.8, 16)
		t.stick(Vector3(0, 0.916, -0.01), Vector3(0, 0.955, -0.01), 0.112, RED, 1.0, 0.0, 16)
		t.holly(Vector3(0.05, 0.945, 0.105), 0.11, Basis(Vector3.UP, 0.35))
	else:
		_bobble(t, Vector3(0, 0.87, -0.01), 0.135, wool)


## A warm knitted hat with a snowy brim and a bobble, `r` round the head.
static func _bobble(t: Trimmings, at: Vector3, r: float, colour: Color) -> void:
	t.ball(at, r * 1.02, colour, Vector3(1, 1.12, 1))
	t.stick(at + Vector3.DOWN * r * 0.06, at + Vector3.UP * r * 0.32, r * 1.13, CREAM, 0.96, 0.0, 14)
	t.ball(at + Vector3.UP * r * 1.28, r * 0.36, CREAM)


## Where a spruce's tips are, bottom first, on a tree one unit tall:
## [[where, tier, which way round (0 is the front, +Z)], ...].
static func spruce_tips(ratio: float, tiers: int, sides: int) -> Array:
	var out := []
	for i in tiers:
		var ring := _tier(ratio, tiers, sides, i)
		for k in int(ring.count):
			var a: float = ring.turn + TAU * k / ring.count
			var bough := _bough(ring, i, k)
			out.append([Vector3(sin(a) * bough.x, bough.y, cos(a) * bough.x), i, wrapf(a, -PI, PI)])
	return out


## How far out and how high the end of one bough is: no two quite alike.
static func _bough(ring: Dictionary, i: int, k: int) -> Vector2:
	var wild := sin(i * 12.9 + k * 78.2) * 0.5 + sin(k * 4.1 + i * 2.3) * 0.5
	return Vector2(float(ring.r) * (1.0 + 0.075 * wild), float(ring.tip) + 0.011 * wild)


static func _tier(ratio: float, tiers: int, sides: int, i: int) -> Dictionary:
	const FOOT := 0.16
	var u := float(i) / tiers
	var tall := (1.0 - FOOT) / tiers
	var rim := FOOT + (1.0 - FOOT) * pow(u, 0.96)
	var r := ratio * (0.1 + 0.9 * pow(1.0 - u, 0.92))
	return {
		"r": r, "rim": rim, "tip": rim - tall * 0.24,
		"top": minf(rim + tall * (1.7 if i < tiers - 1 else 1.0), 1.0),
		"count": maxi(7, roundi(sides * (0.42 + 0.58 * (1.0 - u)))),
		"turn": 0.37 * i,
	}


static func _spruce(t: Trimmings, ratio: float, tiers: int, sides: int, snowy: bool) -> void:
	var dark := Color(PINE_DARK, 0.0)
	var mid := Color(PINE, 0.3)
	var light := Color(PINE_LIGHT.lerp(SNOW, 0.82) if snowy else PINE_LIGHT, 0.6)
	var fold := Color(PINE.lerp(SNOW, 0.22) if snowy else PINE, 0.2)
	t.stick(Vector3.ZERO, Vector3(0, 0.3, 0), ratio * 0.15, WOOD_DARK, 0.7, 0.0, 9)
	for i in tiers:
		var ring := _tier(ratio, tiers, sides, i)
		var n: int = ring.count
		var r: float = ring.r
		var rim: float = ring.rim
		var top := Vector3(0, ring.top, 0)
		var neck := r * (0.16 if i < tiers - 1 else 0.0)
		var under := Vector3(0, rim + 0.02, 0)
		for k in n:
			var a: float = ring.turn + TAU * k / n
			var half := PI / n
			var out := Vector3(sin(a), 0, cos(a))
			var end := _bough(ring, i, k)
			var tip := Vector3(out.x * end.x, end.y, out.z * end.x)
			# A ridge runs down the middle of each bough and falls to a
			# notch on either side, like folded paper.
			var ridge := Vector3(0, lerpf(rim, top.y, 0.42), 0) + out * r * 0.66
			var root := top + out * neck
			for s: float in [-1.0, 1.0]:
				var aside := Vector3(sin(a + s * half), 0, cos(a + s * half))
				var notch := aside * r * 0.72 + Vector3(0, rim + 0.012, 0)
				var valley := Vector3(0, lerpf(rim, top.y, 0.38), 0) + aside * r * 0.5
				var root_side := top + aside * neck
				var slope := (out * 0.8 + aside * 0.5 + Vector3.UP * 0.62)
				t._face([ridge, tip, notch], [slope + Vector3.UP * 0.5, out + Vector3.UP * 0.9, slope], [mid, light, fold])
				t._face([ridge, notch, valley], [slope + Vector3.UP * 0.5, slope, aside + Vector3.UP * 0.25], [mid, fold, dark])
				t._face([root, ridge, valley], [slope, slope + Vector3.UP * 0.3, aside], [dark, mid, dark])
				t._face([root, valley, root_side], [slope, aside, aside], [dark, dark, dark])
				t._face([under, tip, notch], [Vector3.DOWN, Vector3.DOWN, Vector3.DOWN], [dark, dark, dark])
