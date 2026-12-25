extends RefCounted
## Turns rows of points into limestone, earth and carved walls for the Garden of
## the Resurrection. Everything is plain geometry with colour in its corners:
## no picture is loaded, and one shared material draws it all.

const LIME_PALE := Color("ebe4d3")
const LIME := Color("d0c5b0")
const LIME_WARM := Color("c8ae8a")
const LIME_SHADE := Color("978d7e")
const MOSS := Color("8b925c")
const TURF := Color("93a067")
const TURF_DRY := Color("aeac7c")
const EARTH := Color("b59a79")
const GRAVEL := Color("dfd6c2")

static var _noise: FastNoiseLite
static var _mats := {}

var _st := SurfaceTool.new()
var faces := 0


func _init(soft := false) -> void:
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st.set_smooth_group(0 if soft else -1)


## The same grain for every rock, so neighbouring pieces belong together.
static func grain(x: float, y: float, z := 0.0) -> float:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.seed = 28
		_noise.frequency = 1.0
		_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	return _noise.get_noise_3d(x, y, z)


## A number from 0 to 1 that is always the same for the same place.
static func chance(a: int, b := 0, c := 0) -> float:
	return float(hash(Vector3i(a, b, c)) & 0xffff) / 65535.0


## The colour of the rock at `p`: level bands, pale worn edges and warm stains.
## `up` is how far the surface looks at the sky.
static func rock(p: Vector3, up := 0.0) -> Color:
	var band := 0.5 + 0.5 * sin(p.y * 7.3 + 1.6 * grain(p.x * 0.16, p.y * 0.3, p.z * 0.16))
	var c := LIME.lerp(LIME_PALE, 0.25 + 0.45 * band)
	c = c.lerp(LIME_WARM, clampf(0.12 + 0.55 * grain(p.x * 0.3 + 7.0, p.y * 0.55, p.z * 0.3), 0.0, 0.5))
	c = c.lerp(LIME_SHADE, clampf(0.8 * grain(p.x * 0.75, p.y * 1.1, p.z * 0.75) - 0.12, 0.0, 0.4))
	return c.lerp(LIME_PALE.lightened(0.12), clampf(up, 0.0, 1.0) * 0.45)


func tri(a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	if (b - a).cross(c - a).length_squared() < 1e-9:
		return
	_st.set_color(ca.srgb_to_linear())
	_st.add_vertex(a)
	_st.set_color(cb.srgb_to_linear())
	_st.add_vertex(b)
	_st.set_color(cc.srgb_to_linear())
	_st.add_vertex(c)
	faces += 1


## Four corners seen clockwise from the front.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, ca: Color, cb: Color, cc: Color, cd: Color) -> void:
	# Split along the shorter side, so a ledge never folds the wrong way.
	if a.distance_squared_to(c) <= b.distance_squared_to(d):
		tri(a, b, c, ca, cb, cc)
		tri(a, c, d, ca, cc, cd)
	else:
		tri(a, b, d, ca, cb, cd)
		tri(b, c, d, cb, cc, cd)


## A skin over rows of points. Rows run left to right and climb upwards, as
## they are seen from the front (`flip` turns the skin inside out).
## `keep(row, column)` may leave a cell open.
func skin(rows: Array[PackedVector3Array], paint: Callable, flip := false, keep := Callable()) -> void:
	var tints: Array[PackedColorArray] = []
	for j in rows.size():
		var line := PackedColorArray()
		for i in rows[j].size():
			line.append(paint.call(rows[j][i], j, i))
		tints.append(line)
	for j in rows.size() - 1:
		for i in rows[j].size() - 1:
			if keep.is_valid() and not keep.call(j, i):
				continue
			var a := rows[j][i]
			var b := rows[j + 1][i]
			var c := rows[j + 1][i + 1]
			var d := rows[j][i + 1]
			if flip:
				quad(a, d, c, b, tints[j][i], tints[j][i + 1], tints[j + 1][i + 1], tints[j + 1][i])
			else:
				quad(a, b, c, d, tints[j][i], tints[j + 1][i], tints[j + 1][i + 1], tints[j][i + 1])


## A tube through `centres`, each ring given by `ring(k, angle) -> Vector3`.
func tube(count: int, sides: int, ring: Callable, paint: Callable, flip := false) -> void:
	var rows: Array[PackedVector3Array] = []
	for k in count:
		var row := PackedVector3Array()
		for i in sides + 1:
			row.append(ring.call(k, TAU * (i % sides) / sides))
		rows.append(row)
	skin(rows, paint, flip)


## A loose stone: a rounded lump, flattened and turned a little.
func pebble(at: Vector3, size: Vector3, turn: float, seed_value: int, tint: Color) -> void:
	var rows: Array[PackedVector3Array] = []
	const SIDES := 7
	for j in 5:
		var row := PackedVector3Array()
		var lift := -PI * 0.42 + PI * 0.92 * j / 4.0
		for i in SIDES + 1:
			var a := TAU * (i % SIDES) / SIDES
			var wild := 0.82 + 0.36 * chance(seed_value, j, i % SIDES) if j < 4 else 0.0
			var p := Vector3(cos(a) * cos(lift) * wild, sin(lift), sin(a) * cos(lift) * wild)
			row.append(at + (p * size).rotated(Vector3.UP, turn))
		rows.append(row)
	skin(rows, func(_p: Vector3, j: int, i: int) -> Color:
		return tint.lerp(LIME_PALE, 0.12 * j).darkened(0.16 * chance(seed_value + 5, j, i % SIDES) + (0.12 if j == 0 else 0.0)), true)


func mesh() -> ArrayMesh:
	_st.generate_normals()
	_st.index()
	var out := _st.commit()
	if out.get_surface_count():
		out.surface_set_material(0, material())
	return out


## Every piece of rock and earth shares this one material.
static func material() -> ShaderMaterial:
	if not _mats.has("rock"):
		_mats["rock"] = Style.material("solid", {"use_vertex_color": true, "tailored": true, "wrap": 0.16, "rim_strength": 0.05})
	return _mats["rock"]


## Leaves, grass and flowers. `reach` is a tree's crown, which steps out of the
## play camera's way; low plants brush aside for the child's feet instead.
static func leaves(kind: String, params: Dictionary) -> ShaderMaterial:
	if not _mats.has(kind):
		var all := {"use_vertex_color": true, "alpha_cut": 0.0, "snow_cover": 0.0, "wrap": 0.55}
		all.merge(params, true)
		_mats[kind] = Style.material("foliage", all)
	return _mats[kind]


static func show(parent: Node3D, shape: Mesh, called: String, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = called
	mi.mesh = shape
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## A smooth line through `points`, `per` steps between each pair.
static func flow(points: Array[Vector3], step: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in points.size() - 1:
		var p0 := points[maxi(i - 1, 0)]
		var p3 := points[mini(i + 2, points.size() - 1)]
		var n := maxi(1, roundi(Vector2(points[i].x - points[i + 1].x, points[i].z - points[i + 1].z).length() / step))
		for k in n:
			out.append(points[i].cubic_interpolate(points[i + 1], p0, p3, float(k) / n))
	out.append(points[-1])
	return out
