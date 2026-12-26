extends RefCounted
## What grows and lies about in the garden: white lilies, small purple and
## yellow wildflowers, low thyme, dry grass, fallen olive leaves, pebbles and
## boulders. Each kind is one small mesh, repeated by a MultiMesh, so a whole
## meadow costs one or two draws.

const Rock := preload("res://scripts/world/resurrection/stone_work.gd")
const Land := preload("res://scripts/world/resurrection/garden_land.gd")

const STALK := Color("9db17c")
const BLADE := Color("b9c68e")
const STRAW := Color("dcd3a4")
const WHITE := Color("fbf8ee")
const THYME := Color("c2c596")
const MAUVE := Color("c5aede")
const PURPLE := Color("a88fd0")
const YELLOW := Color("f7dc76")

## Lilies stand together, a few to a clump: x, z, how many, how wide.
const LILIES := [
	[-2.7, -7.25, 6, 0.42], [-4.1, -6.5, 5, 0.5], [4.9, -7.0, 5, 0.42], [6.2, -6.2, 4, 0.45],
	[-1.2, 0.2, 4, 0.4], [3.9, -1.7, 4, 0.42], [8.3, 1.9, 5, 0.5], [-7.7, 4.9, 4, 0.4],
	[-4.6, 5.8, 5, 0.45], [-10.4, 0.8, 5, 0.5], [7.6, 6.1, 4, 0.45], [13.2, 3.5, 3, 0.3],
]

## Where nothing may stand: the seat, and the place beside the open stone.
const KEEP_FREE := [Rect2(-7.4, 2.9, 2.2, 2.2), Rect2(-1.9, -8.6, 6.4, 1.9)]


## One flower for a whole MultiMesh. `parts` are drawn by the same foliage
## shader; the material says how they stir.
static func _petals(work: Rock, at: Vector3, size: float, count: int, tint: Color, heart: Color) -> void:
	for i in count:
		var a := TAU * i / count
		var out := Vector3(cos(a), 0.35, sin(a)) * size
		var side := Vector3(-sin(a), 0, cos(a)) * size * 0.42
		work.tri(at, at + out * 0.62 + side, at + out, heart, tint, tint)
		work.tri(at, at + out, at + out * 0.62 - side, heart, tint, tint)


static func _blade(work: Rock, root: Vector3, way: float, high: float, lean: float, wide: float, foot: Color, tip: Color) -> void:
	var out := Vector3(cos(way), 0, sin(way))
	var side := Vector3(-sin(way), 0, cos(way)) * wide
	var knee := root + out * lean * 0.35 + Vector3.UP * high * 0.6
	var end := root + out * lean + Vector3.UP * high
	work.tri(root - side, knee, root + side, foot, foot.lerp(tip, 0.6), foot)
	work.tri(knee - side * 0.7, end, knee + side * 0.7, foot.lerp(tip, 0.6), tip, foot.lerp(tip, 0.6))


## `open` is how far the flowers are, from a closed bud (0) to a trumpet (1). The
## corners are always the same ones in the same order, unless `shared` lets the
## mesh join them, so easter_lilies.gd can turn one into the other.
static func lily(open := 1.0, shared := true) -> ArrayMesh:
	var work := Rock.new(true)
	work._soft = shared
	var high := 0.66
	work.tube(3, 4, func(k: int, a: float) -> Vector3:
		var t := k / 2.0
		return Vector3(cos(a) * 0.011 + 0.03 * t * t, high * t, -sin(a) * 0.011), func(_p: Vector3, _k: int, _i: int) -> Color: return STALK)
	for i in 9:
		var t := 0.06 + 0.075 * i
		_blade(work, Vector3(0.03 * t * t, high * t, 0), i * 2.4, 0.13 - 0.05 * t, 0.19 - 0.12 * t, 0.02, STALK.darkened(0.1), BLADE.lightened(0.1))
	for i in 3:
		var way := TAU * i / 3.0 + 0.5
		_trumpet(work, Vector3(0.03, high - 0.015 * i, 0), (Vector3(cos(way), lerpf(1.7, 0.16, open) + 0.2 * i, sin(way))).normalized(), lerpf(0.145, 0.17, open), open)
	return work.mesh()


## A white trumpet: narrow at the stalk, six petals curling back at its mouth.
static func _trumpet(work: Rock, at: Vector3, way: Vector3, long: float, open := 1.0) -> void:
	var across := way.cross(Vector3.UP).normalized()
	var up := across.cross(way)
	var rows: Array[PackedVector3Array] = []
	var shut := [0.05, 0.135, 0.105, 0.035]
	var wide := [0.05, 0.13, 0.24, 0.46]
	for j in 4:
		var far: float = [0.0, 0.45, 0.82, 1.0][j]
		var row := PackedVector3Array()
		for i in 13:
			var a := TAU * (i % 12) / 12.0
			var petal := 1.0 if i % 2 == 0 else (0.62 if far > 0.9 else 0.94)
			var back := 0.12 * open if far > 0.9 and i % 2 == 0 else 0.0
			row.append(at + (way * (far - back) + (across * cos(a) + up * sin(a)) * lerpf(shut[j], wide[j], open) * petal) * long)
		rows.append(row)
	work.skin(rows, func(_p: Vector3, j: int, i: int) -> Color:
		var tint: Color = [Color("dfe6b8"), WHITE.darkened(0.05), WHITE.darkened(0.03 if i % 2 else 0.0), WHITE][j]
		return tint.lerp(Color("e3ebc6"), (1.0 - open) * (0.75 if i % 2 else 0.3)))
	# Gold inside.
	for k in 3:
		var a := TAU * k / 3.0
		var end := at + (way * lerpf(0.8, 0.98, open) + (across * cos(a) + up * sin(a)) * lerpf(0.04, 0.12, open)) * long
		work.tri(at + way * long * 0.55, end + across * 0.006, end - across * 0.006, Color("d9c46a"), YELLOW, YELLOW)


static func tuft() -> ArrayMesh:
	var work := Rock.new(true)
	for i in 13:
		var a := i * 2.4
		var tall := 0.13 + 0.15 * Rock.chance(i, 3)
		_blade(work, Vector3(cos(a), 0, sin(a)) * 0.05 * Rock.chance(i, 4), a + 0.6 * Rock.chance(i, 6), tall, 0.05 + 0.10 * Rock.chance(i, 5), 0.014, BLADE.darkened(0.1), BLADE.lerp(STRAW, 0.25 + 0.75 * Rock.chance(i, 7)))
	return work.mesh()


static func flowers(kind: int) -> ArrayMesh:
	var work := Rock.new(true)
	for i in 5:
		var a := i * 2.4 + kind
		var foot := Vector3(cos(a), 0, sin(a)) * (0.03 + 0.05 * i * 0.5)
		var top := foot * 1.5 + Vector3(0, 0.13 + 0.11 * Rock.chance(i, kind), 0)
		_blade(work, foot, a, top.y, 0.02, 0.006, STALK, STALK)
		_blade(work, foot, a + 1.7, 0.09, 0.07, 0.013, STALK.darkened(0.1), BLADE)
		if kind == 0:
			_petals(work, top, 0.048, 5, YELLOW, Color("e8b455"))
		else:
			for k in 3: # a small spike of bells
				_petals(work, top + Vector3(0.008 * k, -0.034 * k, 0), 0.030 + 0.006 * k, 4, MAUVE.lerp(PURPLE, k * 0.45), PURPLE)
	return work.mesh()


## A low cushion of thyme, sprinkled with tiny flowers.
static func thyme() -> ArrayMesh:
	var work := Rock.new(true)
	var rows: Array[PackedVector3Array] = []
	for j in 4:
		var row := PackedVector3Array()
		for i in 10:
			var a := -TAU * (i % 9) / 9.0
			var r: float = [0.25, 0.235, 0.15, 0.0][j] * (0.86 + 0.3 * Rock.chance(i % 9, j, 9))
			row.append(Vector3(cos(a) * r, [-0.02, 0.045, 0.085, 0.10][j], sin(a) * r))
		rows.append(row)
	work.skin(rows, func(_p: Vector3, j: int, i: int) -> Color: return THYME.darkened(0.16 - 0.07 * j).lerp(BLADE, 0.4 * Rock.chance(i % 9, j, 2)))
	for i in 60:
		var a := i * 2.4
		var r := 0.245 * sqrt((i + 0.5) / 60.0)
		var at := Vector3(cos(a) * r, 0.096 - 0.95 * r * r, sin(a) * r)
		if i % 4 == 0:
			_petals(work, at + Vector3.UP * 0.02, 0.022, 4, MAUVE.lightened(0.12), PURPLE)
		else:
			_blade(work, at, a, 0.075, 0.045, 0.013, THYME.darkened(0.12 * Rock.chance(i, 8)), BLADE.lightened(0.14 * Rock.chance(i, 9)))
	return work.mesh()


static func fallen_leaf() -> ArrayMesh:
	var work := Rock.new(true)
	work.quad(Vector3(-0.055, 0.004, 0), Vector3(0, 0.014, -0.014), Vector3(0.055, 0.005, 0), Vector3(0, 0.008, 0.014), Color("8f9468"), Color("a5a67a"), Color("b5ac80"), Color("8d8d62"))
	return work.mesh()


## Plants one kind. Each spot is a Transform3D. In two halves, west and east,
## so the half behind the camera costs nothing.
static func plant(parent: Node3D, called: String, shape: Mesh, look: ShaderMaterial, spots: Array[Transform3D], shadow := false, reach := 0.0) -> Array[MultiMeshInstance3D]:
	var halves: Array = [[], []]
	for t in spots:
		halves[0 if t.origin.x < 1.0 else 1].append(t)
	var out: Array[MultiMeshInstance3D] = []
	for h in 2:
		if halves[h].is_empty():
			continue
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = shape
		many.instance_count = halves[h].size()
		for i in halves[h].size():
			many.set_instance_transform(i, halves[h][i])
		var mi := MultiMeshInstance3D.new()
		mi.name = called + ("West" if h == 0 else "East")
		mi.multimesh = many
		mi.material_override = look
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = reach
		parent.add_child(mi)
		out.append(mi)
	return out


static func _spot(x: float, z: float, size: float, turn: float, tip := 0.0, sink := 0.0) -> Transform3D:
	var b := Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, tip)
	return Transform3D(b.scaled(Vector3.ONE * size), Vector3(x, Land.floor_at(x, z) - sink, z))


## Open ground on the terrace: not on a path, in the rock or in a kept place.
static func _open(x: float, z: float, room := 0.25) -> bool:
	if x < -13.6 or x > 22.0 or z > 13.5:
		return false
	for r: Rect2 in KEEP_FREE:
		if r.has_point(Vector2(x, z)):
			return false
	return Land.room_at(x, z) > room + 0.15 and Land.trodden(x, z) < 0.22


static var _sown := {} # density -> where everything grows


## Works out where everything grows, once for each density. (It may take a few
## breaths, see stone_work.gd. Call it through its Callable to have it at once.)
static func sow(density: float) -> Dictionary:
	if _sown.has(density):
		return _sown[density]
	var rng := RandomNumberGenerator.new()
	rng.seed = 2028
	var kinds := {"tuft": [], "yellow": [], "purple": [], "thyme": [], "leaf": [], "lily": []}
	# Meadows gather where the noise is high, as real ones do.
	for i in roundi(6400 * density):
		if i % 100 == 0 and Rock.tired():
			await Rock.breath.drawn
		var x := rng.randf_range(-13.5, 21.5)
		var z := rng.randf_range(-8.4, 13.2)
		var turn := rng.randf() * TAU
		var pick := rng.randf()
		var size := rng.randf_range(0.75, 1.3)
		var patch := 0.5 + 0.5 * Rock.grain(x * 0.22, 7.0, z * 0.22)
		if patch < 0.24 or not _open(x, z):
			continue
		if pick < 0.80 or patch < 0.45:
			kinds.tuft.append(_spot(x, z, size * (0.7 + 0.6 * patch), turn, 0.0, 0.01))
		elif pick < 0.88:
			kinds["yellow" if Rock.grain(x * 0.3, 2.0, z * 0.3) > 0.0 else "purple"].append(_spot(x, z, size, turn))
		elif pick < 0.92:
			kinds.thyme.append(_spot(x, z, size * 1.15, turn, 0.0, 0.01))
	# Thyme likes the warm foot of the rock.
	for side: PackedVector3Array in [Land.hill_line(), Land.bank_line()]:
		for i in range(6, side.size() - 6):
			if side[i].x > -2.6 and side[i].x < 4.9 and side[i].z < -7.0:
				continue
			var p := side[i] + Land._out(side, i) * rng.randf_range(0.42, 0.75)
			if rng.randf() < 0.34 and Land.trodden(p.x, p.z) < 0.35:
				kinds.thyme.append(_spot(p.x, p.z, rng.randf_range(1.0, 1.9), rng.randf() * TAU, 0.0, 0.02))
	for clump: Array in LILIES:
		for i in int(clump[2]):
			var a: float = i * 2.4 + clump[0]
			var r: float = clump[3] * sqrt((i + 0.4) / float(clump[2]))
			kinds.lily.append(_spot(clump[0] + cos(a) * r, clump[1] + sin(a) * r, rng.randf_range(0.8, 1.16), rng.randf() * TAU, rng.randf_range(-0.08, 0.08), 0.02))
	for i in 130:
		var x := rng.randf_range(-11.0, 12.0)
		var z := rng.randf_range(-7.0, 9.0)
		if Land.room_at(x, z) > 0.6:
			kinds.leaf.append(_spot(x, z, rng.randf_range(0.8, 1.35), rng.randf() * TAU, rng.randf_range(-0.2, 0.2)))
	_sown[density] = kinds
	return kinds


static func fill(parent: Node3D, cut: Callable, density: float) -> void:
	var low := Rock.leaves("low", {"sway": 0.25, "up_normals": true, "root_shade": 0.95})
	var tall := Rock.leaves("lily", {"sway": 5.0, "root_shade": 0.8, "wrap": 0.7})
	var kinds: Dictionary = sow.call(density)
	for id: String in kinds:
		var spots: Array[Transform3D] = []
		spots.assign(kinds[id])
		var shape: Mesh = cut.call(id, {"tuft": tuft, "yellow": flowers.bind(0), "purple": flowers.bind(1), "thyme": thyme, "leaf": fallen_leaf, "lily": lily}[id])
		plant(parent, id.capitalize(), shape, tall if id == "lily" else low, spots, id == "lily" and Quality.value("small_shadows"))


## Boulders at the foot of the rock, pebbles along the paths, and stepping
## stones down the lane, all in one piece.
const BOULDERS := [
	[-3.6, -7.75, 0.42], [-3.05, -7.95, 0.24], [5.45, -7.75, 0.46], [6.05, -7.45, 0.25], [-9.9, -4.9, 0.6], [-9.2, -5.6, 0.34],
	[9.35, -3.6, 0.5], [9.75, -4.4, 0.3], [-12.5, 0.4, 0.55], [10.0, 0.9, 0.36], [10.0, 9.6, 0.5], [11.0, 10.6, 0.32], [-13.0, 6.5, 0.5],
	[8.6, 9.9, 0.28], [2.6, 9.9, 0.4], [-9.4, 9.8, 0.46], [15.4, 3.75, 0.22], [18.6, 5.95, 0.26],
]
## The broad steps down the lane, on its shady side; the way beside them is smooth.
const STEPS := [15.35, 14.45, 13.55, 12.65, 11.75, 10.85]


static func stones() -> ArrayMesh:
	var work := Rock.new()
	for i in BOULDERS.size():
		var b: Array = BOULDERS[i]
		var at := Vector3(b[0], Land.floor_at(b[0], b[1]) + b[2] * 0.42, b[1])
		work.pebble(at, Vector3(b[2] * 1.15, b[2] * 0.8, b[2]), i * 1.9, i, Rock.LIME.lerp(Rock.LIME_SHADE, 0.35 * Rock.chance(i, 1)))
		work.pebble(at + Vector3(b[2] * 1.2, -b[2] * 0.3, b[2] * 0.5).rotated(Vector3.UP, i * 2.2), Vector3.ONE * b[2] * 0.32, i, i + 40, Rock.LIME)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in 420:
		if Rock.tired():
			await Rock.breath.drawn
		var x := rng.randf_range(-10.5, 21.0)
		var z := rng.randf_range(-7.0, 7.2)
		var worn := Land.trodden(x, z)
		var size := rng.randf_range(0.022, 0.06)
		if worn < 0.08 or worn > 0.9 and rng.randf() < 0.6 or Land.room_at(x, z) < 0.4:
			continue
		work.pebble(Vector3(x, Land.floor_at(x, z) + size * 0.25, z), Vector3(size * 1.3, size * 0.7, size), x * 9.0, i, Rock.LIME_PALE.lerp(Rock.LIME_WARM, rng.randf() * 0.7))
	for i in STEPS.size():
		_step(work, STEPS[i], i)
	return work.mesh()


## One long worn slab across the northern half of the lane.
static func _step(work: Rock, x: float, seed_value: int) -> void:
	var y := Land.floor_at(x, 4.0)
	var rows: Array[PackedVector3Array] = []
	for step: Vector2 in [Vector2(-0.46, -0.12), Vector2(-0.44, 0.045), Vector2(-0.38, 0.068), Vector2(0.40, 0.066), Vector2(0.52, -0.05)]:
		var row := PackedVector3Array()
		for i in 8:
			var z := 3.55 + 0.2 * i
			var wear := -0.02 * (1.0 - absf(i - 3.5) / 3.5)
			var ragged := 0.09 * Rock.grain(z * 1.4, seed_value * 3.0, step.x)
			row.append(Vector3(x + step.x + ragged, y + step.y + (wear if step.y > 0.05 else 0.0) - (0.09 if i in [0, 7] else 0.0), z))
		rows.append(row)
	# The step's nose looks west, down the lane.
	work.skin(rows, func(p: Vector3, j: int, i: int) -> Color:
		return Rock.rock(p, 0.5 if j in [2, 3] else 0.1).darkened(0.04 * Rock.chance(seed_value, j, i)))


## A bench of two worn stones and a slab, facing the tomb.
static func bench() -> ArrayMesh:
	var work := Rock.new()
	work.pebble(Vector3(-0.5, 0.12, 0.02), Vector3(0.24, 0.24, 0.24), 0.4, 3, Rock.LIME)
	work.pebble(Vector3(0.52, 0.12, 0.0), Vector3(0.22, 0.24, 0.25), 1.9, 8, Rock.LIME)
	var rows: Array[PackedVector3Array] = []
	for step: Vector2 in [Vector2(-0.14, 0.27), Vector2(-0.26, 0.285), Vector2(-0.285, 0.33), Vector2(-0.235, 0.372), Vector2(0.0, 0.366), Vector2(0.23, 0.374), Vector2(0.28, 0.33), Vector2(0.255, 0.285), Vector2(0.14, 0.27)]:
		var row := PackedVector3Array()
		for i in 12:
			var u := i / 11.0 * 2.0 - 1.0
			var narrow := 1.0 - 0.12 * u * u if i not in [0, 11] else 0.62
			row.append(Vector3(u * 0.86, step.y - (0.03 if i in [0, 11] and step.y > 0.33 else 0.0) + 0.008 * Rock.grain(u * 4.0, step.x * 6.0), -step.x * narrow + 0.02 * Rock.grain(u * 3.0, step.x)))
		rows.append(row)
	work.skin(rows, func(p: Vector3, j: int, _i: int) -> Color:
		return Rock.rock(p * 1.6 + Vector3(2, 0, 0), 0.75 if j in [3, 4, 5] else 0.0).lerp(Rock.MOSS, clampf(0.35 * Rock.grain(p.x * 3.0, 1.0, p.z * 3.0), 0.0, 0.3)))
	return work.mesh()
