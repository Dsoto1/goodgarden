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

# --- The planting plan ---------------------------------------------------------
# Every plant has a reason to grow where it does (docs/design/ART_DIRECTION.md,
# "Landscape with purpose"). Each row is one group, chosen by hand: x, z, how
# many, how wide. The sun comes over the eastern rock, so that foot is in shade.
# Nothing tall stands close before a path, where it would hide it from the child.

## White lilies like deep soil and a little shelter.
const LILIES := [
	[-2.7, -7.25, 6, 0.42], [-4.1, -6.5, 5, 0.5], # left of the tomb, where the rock keeps the dew
	[4.9, -7.0, 5, 0.42], [6.2, -6.2, 4, 0.45], # and right of the round stone
	[-1.2, 0.2, 4, 0.4], # the one the child waters
	[3.9, -1.7, 4, 0.42], # at the edge of the olive's shade
	[8.3, 1.9, 5, 0.5], [13.2, 3.5, 3, 0.3], # at the foot of the rock, along the way in
	[9.5, 7.9, 4, 0.4], # where the lane's bank comes down
	[-4.35, 2.75, 5, 0.42], # at the end of the bench, for whoever sits there
	[-10.4, 0.8, 5, 0.5], [-10.2, 6.2, 4, 0.4], # by the western stone, and under the western olive
]
## Yellow flowers want sun: the edge of the terrace, and rock that is warm by noon.
const YELLOWS := [
	[2.0, 9.0, 11, 0.75], [3.4, 9.3, 7, 0.55], [6.6, 9.2, 9, 0.7], # along the sunny rim, about the stones
	[-7.6, 8.9, 9, 0.7], [-8.9, 9.0, 6, 0.5],
	[-11.7, -1.6, 9, 0.6], [-10.6, -3.4, 6, 0.45], # the foot of the western rock
	[-5.6, -7.0, 7, 0.45], # and beyond the lilies, by the tomb
	[8.9, 2.9, 6, 0.4], # where the rock opens to the garden
]
## Purple bells keep to the shade: under the olives and along the eastern rock.
const PURPLES := [
	[-9.4, -2.9, 8, 0.55], [-7.5, -4.9, 7, 0.5], [6.6, -4.5, 8, 0.55], [8.3, -3.0, 6, 0.45], [-11.9, 5.0, 8, 0.6],
	[9.3, -1.4, 7, 0.4], [8.6, -5.4, 7, 0.45],
	[11.6, 6.6, 5, 0.3], [16.3, 6.0, 5, 0.3], # the shady side of the lane
]
## Thyme creeps over warm stone, and smells sweet where people sit and pass.
const THYMES := [
	[-3.5, -7.9, 5, 0.42], [-5.4, -7.75, 5, 0.45], [-9.6, -5.5, 5, 0.4], [-12.3, -1.2, 5, 0.4], [-12.4, 1.1, 5, 0.45], # the warm foot of the rock
	[5.7, -7.3, 5, 0.42], [9.9, 0.7, 4, 0.35],
	[14.6, 3.35, 5, 0.34], [17.6, 3.6, 6, 0.36], [18.9, 6.2, 4, 0.3], # beside the steps and the way in
	[-5.1, 3.1, 4, 0.28], # by the bench
	[2.7, 9.6, 5, 0.45], [-9.3, 9.4, 5, 0.45], [9.7, 9.3, 5, 0.42], # about the stones on the rim
]
## Open lawn: x, z, how far. The middle ones to run on and to see the tomb across,
## the southern one so that nothing stands between the child and the path.
const LAWNS := [[-4.2, 0.4, 2.7], [4.6, -3.9, 1.7], [0.6, 6.6, 2.6], [-5.0, 7.4, 1.9], [6.0, 7.0, 1.5], [-1.9, -3.4, 1.7]]
## Longer grass that nobody's feet reach, between the flowers: x, z, how far.
const DRIFTS := [[-11.6, 2.6, 2.0], [-12.0, 7.6, 2.0], [7.6, 0.2, 1.3], [-6.6, -5.9, 1.3], [2.6, -3.3, 0.7], [-0.9, 1.2, 0.8]]

## Old olives give the shade: one by the quiet path, one across from the tomb, one
## to the west, one leaning over the way in, one on the rim, two on the hill.
## Which tree, x, z, size, turn (radians), and how deep its foot stands.
const OLIVES := [
	[0, -8.3, -3.6, 1.25, 0.0, 0.03], [1, 7.4, -3.6, 1.05, 1.0, 0.03], [2, -11.2, 4.2, 1.0, 2.0, 0.03],
	[1, 14.9, 1.2, 1.1, 1.45, 0.12], [0, -3.6, 12.2, 1.0, 1.0, 0.03],
	[1, -5.6, -13.0, 1.1, 0.0, 0.1], [2, 8.5, -11.5, 1.0, 3.0, 0.1],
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


## A low, uneven mat of thyme, sprinkled with tiny flowers. A few grow into one another.
static func thyme() -> ArrayMesh:
	var work := Rock.new(true)
	var rows: Array[PackedVector3Array] = []
	for j in 4:
		var row := PackedVector3Array()
		for i in 10:
			var a := -TAU * (i % 9) / 9.0
			var r: float = [0.25, 0.235, 0.15, 0.0][j] * (0.72 + 0.52 * Rock.chance(i % 9, 9))
			row.append(Vector3(cos(a) * r, [-0.02, 0.03, 0.055, 0.065][j], sin(a) * r))
		rows.append(row)
	work.skin(rows, func(_p: Vector3, j: int, i: int) -> Color: return THYME.darkened(0.16 - 0.07 * j).lerp(BLADE, 0.4 * Rock.chance(i % 9, j, 2)))
	for i in 60:
		var a := i * 2.4
		var r := 0.245 * sqrt((i + 0.5) / 60.0)
		var at := Vector3(cos(a) * r, 0.062 - 0.6 * r * r, sin(a) * r)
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


## How long the grass grows (0..1): by the rock, round trunks and stones and on
## the rim, where nobody walks. On the lawns not at all.
static func wild(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var long := maxf(1.0 - smoothstep(0.5, 1.8, Land.room_at(x, z)), smoothstep(8.2, 9.8, z))
	for t: Array in OLIVES:
		long = maxf(long, 0.9 - 0.9 * smoothstep(0.9, 2.1, p.distance_to(Vector2(t[1], t[2]))))
	for b: Array in BOULDERS:
		long = maxf(long, 1.0 - smoothstep(b[2], b[2] + 0.8, p.distance_to(Vector2(b[0], b[1]))))
	for d: Array in DRIFTS:
		long = maxf(long, 0.8 - 0.8 * smoothstep(d[2] * 0.5, d[2], p.distance_to(Vector2(d[0], d[1]))))
	long = maxf(long, 0.1)
	for l: Array in LAWNS:
		long *= smoothstep(l[2] * 0.75, l[2] * 1.15, p.distance_to(Vector2(l[0], l[1])))
	# Short again beside a path, so its edge is plain to see.
	return long * (1.0 - 0.8 * smoothstep(0.02, 0.2, Land.trodden(x, z)))


static var _sown := {} # density -> where everything grows


## Works out where everything grows, once for each density. (It may take a few
## breaths, see stone_work.gd. Call it through its Callable to have it at once.)
static func sow(density: float) -> Dictionary:
	if _sown.has(density):
		return _sown[density]
	var rng := RandomNumberGenerator.new()
	rng.seed = 2028
	var kinds := {"tuft": [], "yellow": [], "purple": [], "thyme": [], "leaf": [], "lily": []}
	# Grass grows long where nobody walks, in patches, and stays short on the lawns.
	for i in roundi(6400 * density):
		if i % 100 == 0 and Rock.tired():
			await Rock.breath.drawn
		var x := rng.randf_range(-13.5, 21.5)
		var z := rng.randf_range(-8.4, 13.2)
		var turn := rng.randf() * TAU
		var pick := rng.randf()
		var size := rng.randf_range(0.75, 1.3)
		if not _open(x, z):
			continue
		var long := wild(x, z)
		if pick < long * (0.85 + 0.6 * Rock.grain(x * 0.5, 7.0, z * 0.5)):
			kinds.tuft.append(_spot(x, z, size * (0.6 + 0.6 * long), turn, 0.0, 0.01))
	for row: Array in [["yellow", YELLOWS], ["purple", PURPLES], ["thyme", THYMES], ["lily", LILIES]]:
		for g: Array in row[1]:
			# A light tablet has fewer in each group, never fewer groups.
			var many: int = g[2] if row[0] == "lily" else maxi(3, roundi(g[2] * density))
			for i in many:
				var a: float = i * 2.4 + g[0]
				var r: float = g[3] * sqrt((i + 0.4) / float(many))
				var x: float = g[0] + cos(a) * r
				var z: float = g[1] + sin(a) * r
				var size := rng.randf_range(0.8, 1.16)
				var turn := rng.randf() * TAU
				match row[0]:
					"lily":
						kinds.lily.append(_spot(x, z, size, turn, rng.randf_range(-0.08, 0.08), 0.02))
					"thyme":
						kinds.thyme.append(_spot(x, z, size * 1.05, turn, 0.0, 0.01))
					_:
						kinds[row[0]].append(_spot(x, z, size * 1.1, turn))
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
