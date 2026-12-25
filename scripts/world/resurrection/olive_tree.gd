extends RefCounted
## Old olive trees: a trunk like twisted rope, roots that take hold of the
## ground, crooked arms, and airy layers of narrow leaves, grey-green above and
## silver beneath. One mesh to a tree, so one draw. Three trees are grown from
## three seeds and planted in different sizes and turns.
##
## The leaves use the valley's own foliage shader: they stir in the same wind,
## and a crown between the camera and the child steps aside like any other.

const Rock := preload("res://scripts/world/resurrection/stone_work.gd")

const LEAF_TOP := Color("c6cfa9")
const LEAF_SILVER := Color("e2e7d0")
const LEAF_DEEP := Color("a4ac86")
const BARK := Color("c6baa8")
const BARK_DEEP := Color("94867a")
const BARK_PALE := Color("d8ccb8")
const OLIVE := Color("4c4a3b")

## How far the crown spreads, for the shader and for the shade on the ground.
const REACH := 2.35

var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _index := PackedInt32Array()
var _rng := RandomNumberGenerator.new()
var _wood := Rock.new(true)
var _tips: Array[Vector3] = []


## `lush` thins the leaves on lighter tablets.
static func grow(kind: int, lush := 1.0) -> ArrayMesh:
	var tree := new()
	return await tree._grow(kind, lush)


static func material() -> ShaderMaterial:
	return Rock.leaves("olive", {"sway": 0.55, "crown_reach": REACH, "wrap": 0.5, "root_shade": 0.8})


func _grow(kind: int, lush: float) -> ArrayMesh:
	_rng.seed = 71 + kind * 13
	var high: float = [1.45, 1.2, 1.7][kind]
	var lean: Vector3 = [Vector3(0.28, 0, 0.1), Vector3(-0.42, 0, 0.12), Vector3(0.12, 0, -0.2)][kind]
	var girth: float = [0.40, 0.46, 0.33][kind]
	var top := _trunk(high, lean, girth, kind)
	var arms: int = [4, 3, 4][kind]
	for a in arms:
		var way := TAU * (a + 0.32 * _rng.randf_range(-1, 1)) / arms + kind
		_arm(top + Vector3(cos(way), -0.8, sin(way)) * 0.10, way, 1.25 + 0.4 * _rng.randf(), girth * _rng.randf_range(0.40, 0.52), 0)
	# The middle of the crown stands highest.
	var heart := top + lean * 0.5 + Vector3.UP * 1.0
	_arm(top, kind * 2.0, 0.9, girth * 0.42, 1)
	for a in 5:
		_tips.append(heart + Vector3(cos(a * 1.257) * 0.62, 0.12 * (a % 2), sin(a * 1.257) * 0.62))
	_tips.append(heart + Vector3(0.1, 0.38, 0))
	if Rock.tired():
		await Rock.breath.drawn
	_take_wood()
	for i in _tips.size():
		if Rock.tired():
			await Rock.breath.drawn
		_spray(_tips[i], _rng.randf_range(0.46, 0.66), lush, i)
	return _finish()


func _finish() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_INDEX] = _index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material())
	return mesh


func _bark(p: Vector3, groove: float) -> Color:
	var c := BARK_DEEP.lerp(BARK, clampf(groove, 0.0, 1.0)).lerp(BARK_PALE, clampf(groove - 0.75, 0.0, 0.4))
	return c.lerp(Rock.MOSS, clampf(0.5 - p.y * 1.3, 0.0, 0.25))


## Two or three old stems grown into one, turning round each other.
func _trunk(high: float, lean: Vector3, girth: float, kind: int) -> Vector3:
	var turns := 1.5 + 0.35 * kind
	var ring := func(k: int, a: float) -> Vector3:
		var t := pow(k / 11.0, 1.35)
		var middle := lean * t * t * 1.3 + Vector3(sin(t * 5.0 + kind) * 0.07, t * high, cos(t * 4.2 + kind * 2.0) * 0.07)
		var ropes := 0.5 + 0.5 * cos(3.0 * a + turns * t * 3.0 + kind)
		var roots := pow(0.5 + 0.5 * cos(5.0 * a + kind * 1.7), 3.0)
		var r := girth * (lerpf(1.0, 0.72, t) + 0.12 * smoothstep(0.8, 1.0, t)) * (0.74 + 0.34 * ropes)
		r += girth * exp(-t * high * 8.5) * (0.22 + 1.5 * roots)
		var p := middle + Vector3(cos(a), 0, -sin(a)) * r
		if k == 0:
			p.y = -0.10 - 0.03 * roots
		return p
	_wood.tube(12, 20, ring, func(p: Vector3, k: int, i: int) -> Color:
		var a := TAU * i / 20.0
		return _bark(p, 0.15 + 0.75 * (0.5 + 0.5 * cos(3.0 * a + turns * pow(k / 11.0, 1.35) * 3.0 + kind)) + 0.2 * Rock.grain(p.x * 5.0, p.y * 1.5, p.z * 5.0)))
	return lean * 1.3 + Vector3(sin(5.0 + kind) * 0.07, high, cos(4.2 + kind * 2.0) * 0.07)


## A crooked arm that forks once or twice and carries leaves towards its end.
func _arm(from: Vector3, way: float, long: float, thick: float, depth: int) -> void:
	var rise := _rng.randf_range(0.42, 0.8) if depth == 0 else _rng.randf_range(0.15, 0.7)
	var bend := _rng.randf_range(-0.7, 0.7)
	var line := PackedVector3Array()
	var p := from
	for k in 6:
		line.append(p)
		var t := k / 5.0
		var dir := Vector3(cos(way + bend * t), rise + 0.35 * sin(t * 4.0 + bend * 5.0), -sin(way + bend * t)).normalized()
		p += dir * long / 5.0
	var sides := 7 if depth == 0 else 5
	_wood.tube(6, sides, func(k: int, a: float) -> Vector3:
		var ahead := (line[mini(k + 1, 5)] - line[maxi(k - 1, 0)]).normalized()
		var across := ahead.cross(Vector3.UP).normalized()
		var up := across.cross(ahead)
		var r := thick * lerpf(1.0, 0.34, k / 5.0) * (1.0 + 0.16 * sin(a * 2.0 + k))
		return line[k] + (across * cos(a) + up * sin(a)) * r,
	func(q: Vector3, k: int, i: int) -> Color:
		return _bark(q, 0.5 + 0.35 * sin(i * 2.4 + k)))
	if depth == 0:
		for f in 3:
			_arm(line[2 + f] , way + [0.85, -0.8, 0.25][f] + _rng.randf_range(-0.25, 0.25), long * _rng.randf_range(0.5, 0.68), thick * 0.46, 1)
		_tips.append(line[5])
		_tips.append(line[4] + Vector3(_rng.randf_range(-0.3, 0.3), 0.32, _rng.randf_range(-0.3, 0.3)))
	else:
		_tips.append(line[5])
		_tips.append(line[3] + Vector3(_rng.randf_range(-0.25, 0.25), _rng.randf_range(0.1, 0.34), _rng.randf_range(-0.25, 0.25)))


func _take_wood() -> void:
	var a := _wood.mesh().surface_get_arrays(0)
	_points.append_array(a[Mesh.ARRAY_VERTEX])
	_normals.append_array(a[Mesh.ARRAY_NORMAL])
	_colors.append_array(a[Mesh.ARRAY_COLOR])
	_index.append_array(a[Mesh.ARRAY_INDEX])


## One layer of leaves: a soft dark heart, so the crown has body, with narrow
## leaves standing out all round it.
func _spray(at: Vector3, size: float, lush: float, seed_value: int) -> void:
	var flat := Vector3(1.12, 0.74, 1.12) * size
	var first := _points.size()
	for j in 4:
		for i in 7:
			var a := TAU * (i % 6) / 6.0 + j * 0.5
			var lift := lerpf(-1.25, 1.35, j / 3.0)
			var d := Vector3(cos(a) * cos(lift), sin(lift), sin(a) * cos(lift))
			_points.append(at + d * flat * 0.52 * (0.85 + 0.35 * Rock.chance(seed_value, j, i % 6)))
			_normals.append((d + Vector3.UP * 0.35).normalized())
			_colors.append(LEAF_DEEP.darkened(0.12).lerp(LEAF_TOP, 0.12 + 0.17 * j).srgb_to_linear())
	for j in 3:
		for i in 6:
			var q := first + j * 7 + i
			_index.append_array(PackedInt32Array([q, q + 1, q + 7, q + 1, q + 8, q + 7]))
	var count := roundi(88 * lush * size / 0.56)
	for n in count:
		# Evenly round the layer (a golden-angle spiral), then shaken a little.
		var y := 1.0 - 1.86 * (n + 0.5) / count
		var a := n * 2.39996 + seed_value
		var ring := sqrt(maxf(0.0, 1.0 - y * y))
		var d := Vector3(cos(a) * ring, y, sin(a) * ring)
		var root := at + d * flat * _rng.randf_range(0.55, 0.9)
		var tip_way := (d * Vector3(1, 0.5, 1) + Vector3(_rng.randf_range(-0.7, 0.7), _rng.randf_range(-0.35, 0.55), _rng.randf_range(-0.7, 0.7))).normalized()
		var long := _rng.randf_range(0.15, 0.24)
		var side := tip_way.cross((d + Vector3(0.1, 0.4, 0.05)).normalized())
		if side.length_squared() < 0.01:
			continue
		side = side.normalized() * long * 0.15
		var normal := (d + Vector3.UP * 0.45).normalized()
		var q := _points.size()
		_points.append_array(PackedVector3Array([root, root + tip_way * long * 0.45 + side, root + tip_way * long, root + tip_way * long * 0.45 - side]))
		var pick := _rng.randf()
		var c := LEAF_TOP.lerp(LEAF_DEEP, _rng.randf() * 0.5) if pick < 0.62 else LEAF_SILVER.lerp(LEAF_TOP, _rng.randf() * 0.4)
		c = c.darkened(0.22 * clampf(-d.y, 0.0, 1.0))
		for k in 4:
			_normals.append(normal)
			_colors.append((c.darkened(0.14) if k == 0 else c).srgb_to_linear())
		if side.cross(tip_way).dot(normal) < 0.0:
			_index.append_array(PackedInt32Array([q, q + 1, q + 2, q, q + 2, q + 3]))
		else:
			_index.append_array(PackedInt32Array([q, q + 2, q + 1, q, q + 3, q + 2]))
	# An olive here and there.
	if seed_value % 3 == 0:
		for k in 2:
			_olive(at + Vector3(_rng.randf_range(-0.5, 0.5), -0.42, _rng.randf_range(-0.5, 0.5)) * flat)


func _olive(at: Vector3) -> void:
	var q := _points.size()
	for d: Vector3 in [Vector3.UP * 1.4, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD, Vector3.DOWN * 1.4]:
		_points.append(at + d * 0.028)
		_normals.append(d.normalized())
		_colors.append(OLIVE.srgb_to_linear())
	for k in 4:
		var n := 1 + (k + 1) % 4
		_index.append_array(PackedInt32Array([q, q + n, q + 1 + k, q + 5, q + 1 + k, q + n]))


## A low bough by itself, hanging within a child's reach. It hangs from its
## own origin, where it leaves the tree.
static func bough() -> ArrayMesh:
	var tree := new()
	tree._rng.seed = 5
	var line: Array[Vector3] = [Vector3(-0.9, 0.35, -0.35), Vector3(-0.35, 0.2, -0.1), Vector3(0.1, 0.0, 0.1), Vector3(0.42, -0.25, 0.3)]
	tree._wood.tube(4, 5, func(k: int, a: float) -> Vector3:
		return line[k] + Vector3(cos(a) * 0.3, sin(a), -sin(a) * 0.3) * [0.05, 0.042, 0.03, 0.016][k],
	func(p: Vector3, _k: int, i: int) -> Color: return tree._bark(p + Vector3.UP * 3.0, 0.4 + 0.1 * i))
	tree._take_wood()
	for k in 3:
		tree._spray(line[k + 1] + Vector3(0.05, -0.05, 0.05), [0.30, 0.34, 0.30][k], 0.8, k)
	return tree._finish()


## A dark, slender cypress for the skyline.
static func cypress(seed_value: int) -> ArrayMesh:
	var work := Rock.new()
	work.tube(9, 9, func(k: int, a: float) -> Vector3:
		var t := k / 8.0
		var r: float = [0.10, 0.12, 0.52, 0.62, 0.60, 0.50, 0.36, 0.19, 0.0][k]
		r *= 0.86 + 0.3 * Rock.chance(seed_value, k, roundi(a / TAU * 9.0))
		return Vector3(cos(a) * r, [0.0, 0.35, 0.5, 1.3, 2.3, 3.3, 4.2, 5.0, 5.7][k], -sin(a) * r) + Vector3(sin(t * 3.0), 0, 0) * 0.08,
	func(_p: Vector3, k: int, i: int) -> Color:
		return (BARK_DEEP if k < 2 else Color("7f9470").lerp(Color("a2b488"), Rock.chance(seed_value + 1, k, i % 9))))
	var out := work.mesh()
	out.surface_set_material(0, Rock.leaves("cypress", {"sway": 0.3, "crown_reach": 0.7}))
	return out
