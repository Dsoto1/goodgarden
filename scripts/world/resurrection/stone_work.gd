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

# --- A little at a time -------------------------------------------------------
#
# The large shapes may be made while the child is still walking up. Their makers
# ask `tired()` after each small piece of work, and wait for the next breath:
#
#     if Rock.tired():
#     	await Rock.breath.drawn
#
# Nobody is ever tired outside `breathe`, so the same maker, simply called,
# finishes in one go and hands back its mesh.

class Breath extends RefCounted:
	signal drawn

static var breath := Breath.new()
static var _until := 0 # the clock at which this breath ends, 0 outside of one


## Lets whatever is being made go on for `usec` microseconds. Once a frame.
static func breathe(usec: int) -> void:
	_until = Time.get_ticks_usec() + usec
	breath.drawn.emit()
	_until = 0


static func tired() -> bool:
	return _until > 0 and Time.get_ticks_usec() >= _until


var _st := SurfaceTool.new()
var _soft := false
var faces := 0


func _init(soft := false) -> void:
	_soft = soft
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
		_strip(j, rows[j], rows[j + 1], tints[j], tints[j + 1], flip, keep)


func _strip(j: int, low: PackedVector3Array, high: PackedVector3Array, low_tint: PackedColorArray, high_tint: PackedColorArray, flip: bool, keep: Callable) -> void:
	for i in low.size() - 1:
		if keep.is_valid() and not keep.call(j, i):
			continue
		if flip:
			quad(low[i], low[i + 1], high[i + 1], high[i], low_tint[i], low_tint[i + 1], high_tint[i + 1], high_tint[i])
		else:
			quad(low[i], high[i], high[i + 1], low[i + 1], low_tint[i], high_tint[i], high_tint[i + 1], low_tint[i + 1])


## The same skin for a large shape, row by row: `row_at(j)` gives each of the
## `count` rows when its turn comes.
func skin_slowly(count: int, row_at: Callable, paint: Callable, keep := Callable()) -> void:
	var low := PackedVector3Array()
	var low_tint := PackedColorArray()
	for j in count:
		var row: PackedVector3Array = row_at.call(j)
		var tint := PackedColorArray()
		for i in row.size():
			tint.append(paint.call(row[i], j, i))
		if j > 0:
			_strip(j - 1, low, row, low_tint, tint, false, keep)
		low = row
		low_tint = tint
		if tired():
			await breath.drawn


## One wide, soft skin shared out between `parts` meshes. `part(row, column)`
## says which one a cell belongs to, or -1 for a hole. Every corner is painted
## once, and the light runs on smoothly from one mesh to the next.
static func sheet(rows: Array[PackedVector3Array], paint: Callable, parts: int, part: Callable) -> Array[ArrayMesh]:
	var wide := rows[0].size()
	var points := PackedVector3Array()
	var tints := PackedColorArray()
	var normals := PackedVector3Array()
	var cells: Array[PackedInt32Array] = []
	for k in parts:
		cells.append(PackedInt32Array())
	for j in rows.size():
		points.append_array(rows[j])
		for i in wide:
			tints.append((paint.call(rows[j][i], j, i) as Color).srgb_to_linear())
			normals.append(Vector3.ZERO)
		if tired():
			await breath.drawn
	for j in rows.size() - 1:
		for i in wide - 1:
			var mine: int = part.call(j, i)
			if mine < 0:
				continue
			var a := j * wide + i
			var b := a + wide
			var c := b + 1
			var d := a + 1
			# The shorter way across, as in `quad`.
			var corners := [a, b, c, a, c, d] if points[a].distance_squared_to(points[c]) <= points[b].distance_squared_to(points[d]) else [a, b, d, b, c, d]
			for t: int in [0, 3]:
				var p: int = corners[t]
				var q: int = corners[t + 1]
				var r: int = corners[t + 2]
				var up := (points[p] - points[r]).cross(points[p] - points[q]).normalized()
				normals[p] += up
				normals[q] += up
				normals[r] += up
			cells[mine].append_array(PackedInt32Array(corners))
		if tired():
			await breath.drawn
	var out: Array[ArrayMesh] = []
	for index in cells:
		# Each mesh takes only the corners it uses.
		var place := PackedInt32Array()
		place.resize(points.size())
		place.fill(-1)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		var p := PackedVector3Array()
		var n := PackedVector3Array()
		var c := PackedColorArray()
		for k in index.size():
			var at := index[k]
			if place[at] < 0:
				place[at] = p.size()
				p.append(points[at])
				n.append(normals[at].normalized())
				c.append(tints[at])
			index[k] = place[at]
			if k % 600 == 0 and tired():
				await breath.drawn
		arrays[Mesh.ARRAY_VERTEX] = p
		arrays[Mesh.ARRAY_NORMAL] = n
		arrays[Mesh.ARRAY_COLOR] = c
		arrays[Mesh.ARRAY_INDEX] = index
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, material())
		out.append(mesh)
	return out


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
	if _soft: # flat stones share hardly a corner, and looking for some takes long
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
