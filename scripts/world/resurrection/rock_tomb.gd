extends Node3D
## A tomb cut into the limestone, with a chamber a child can walk into: a worn
## recess in the hillside, a low doorway, a shallow channel for the round stone,
## and one quiet room with a ledge along the back wall. It is empty. It is never
## dark: warm light comes in as the stone rolls away.
##
## This is a storybook tomb in the manner of rock-cut tombs of the first
## century. It is not a claim about what the garden near Jerusalem looked like.
##
## While the child is inside, `lift(true)` takes the hillside off like the lid
## of a doll's house, so that the play camera can look in.

const Rock := preload("res://scripts/world/resurrection/stone_work.gd")
const Land := preload("res://scripts/world/resurrection/garden_land.gd")

const DOOR_HALF := 0.56
const DOOR_HIGH := 1.56
const PANEL_Z := -9.22 # the smoothed rock the stone rests against
const INNER_Z := -9.8 # where the passage opens into the chamber
const WALL_Z := -12.5
const LEDGE_Z := -13.35
const LEDGE_HIGH := 0.54
## The room inside, on the ground (x and z).
const ROOM := Rect2(-2.1, -12.45, 4.0, 2.65)
const AROUND := 44
## The mouth of the recess, wide enough for the stone at rest on either side.
const RECESS: Array[Vector3] = [
	Vector3(-1.62, -0.32, 0), Vector3(-1.74, 0.8, 0), Vector3(-1.5, 1.85, 0), Vector3(-0.7, 2.58, 0), Vector3(0.7, 2.88, 0),
	Vector3(2.3, 2.76, 0), Vector3(3.45, 2.4, 0), Vector3(3.98, 1.5, 0), Vector3(4.08, 0.6, 0), Vector3(4.02, -0.32, 0),
]

## Everything that lifts away while the child is inside, and what is seen instead.
var outside: Array[GeometryInstance3D] = []
var inside: Array[GeometryInstance3D] = []
var linen: Node3D

var _cast := {} # each lifted piece's own shadow setting


## `cut(name, maker)` hands over a finished mesh (see resurrection_garden.gd).
func build(cut: Callable, lid: Mesh) -> void:
	name = "RockTomb"
	outside = [Rock.show(self, cut.call("tomb_face", _face), "Face"), Rock.show(self, lid, "HillAbove")]
	Rock.show(self, cut.call("tomb_chamber", _chamber), "Chamber", false)
	Rock.show(self, cut.call("tomb_step", _forecourt), "Forecourt", false)
	var section := Rock.show(self, cut.call("tomb_section", _section), "Section", false)
	section.hide()
	inside = [section]
	linen = Rock.show(self, cut.call("linen", _linen), "FoldedLinen", false)


## Lifts the hillside off, or lays it back. Its shadow stays either way, so the
## chamber keeps its own light.
func lift(off: bool) -> void:
	for piece in outside:
		if not _cast.has(piece):
			_cast[piece] = piece.cast_shadow
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if off else _cast[piece]
	for piece in inside:
		piece.visible = off


# --- Shapes ---------------------------------------------------------------

static func recess() -> PackedVector3Array:
	return _even(Rock.flow(RECESS, 0.2))


static func arch(half: float, high: float, middle: float) -> PackedVector3Array:
	var line := PackedVector3Array([Vector3(middle - half, -0.05, 0)])
	var spring := high - half * 0.72
	for i in 25:
		var a := PI * i / 24.0
		line.append(Vector3(middle - cos(a) * half, spring + sin(a) * (high - spring), 0))
	line.append(Vector3(middle + half, -0.05, 0))
	return _even(line)


## The same line in AROUND + 1 equal steps, so any two of them can be joined.
static func _even(line: PackedVector3Array) -> PackedVector3Array:
	var total := 0.0
	for i in line.size() - 1:
		total += line[i].distance_to(line[i + 1])
	var out := PackedVector3Array([line[0]])
	var gone := 0.0
	var next := total / AROUND
	for i in line.size() - 1:
		var long := line[i].distance_to(line[i + 1])
		while out.size() < AROUND and gone + long >= next * out.size():
			out.append(line[i].lerp(line[i + 1], (next * out.size() - gone) / long))
		gone += long
	out.append(line[-1])
	return out


static func _ring(line: PackedVector3Array, z: float, grow := 1.0, rough := 0.03) -> PackedVector3Array:
	var middle := Vector3((line[0].x + line[-1].x) * 0.5, 0.9, 0)
	var out := PackedVector3Array()
	for i in line.size():
		var p := middle + (line[i] - middle) * grow
		if i == 0 or i == line.size() - 1:
			p.y = line[i].y
		p.z = z
		out.append(p + Vector3(Rock.grain(p.x * 1.9, p.y * 1.9, z * 1.3), Rock.grain(p.y * 1.7, z * 1.6, p.x * 1.7 + 30.0), Rock.grain(p.y * 2.1, p.x * 2.1, z + 60.0)) * rough)
	return out


static func _between(a: PackedVector3Array, b: PackedVector3Array, t: float, z: float, rough: float) -> PackedVector3Array:
	var mixed := PackedVector3Array()
	for i in a.size():
		mixed.append(a[i].lerp(b[i], t))
	return _ring(mixed, z, 1.0, rough)


## The straight stretch of the hill round the recess: the natural rock bends
## into the carved mouth, and the mouth into the smooth wall with its doorway.
static func _face() -> ArrayMesh:
	var whole := Land.hill_line()
	# Only the columns that belong to the tomb, and the one that closes them.
	var first := 0
	while not tomb_column(whole, first):
		first += 1
	var last := first
	while tomb_column(whole, last):
		last += 1
	var mouth := recess()
	var edge := PackedVector2Array()
	for p in mouth:
		edge.append(Vector2(p.x, p.y))
	var closed := edge.duplicate()
	# Hand-dressed near the mouth, wild further off.
	var rows: Array[PackedVector3Array] = []
	var inside_mouth: Array[PackedByteArray] = []
	for j in Land.CLIFF_ROWS:
		rows.append(Land.cliff_row(j, whole, _dressed, first, last + 1))
		var hit := PackedByteArray()
		for i in rows[j].size():
			var p := rows[j][i]
			var at := Vector2(p.x, p.y)
			var in_it := p.z < -8.0 and Geometry2D.is_point_in_polygon(at, closed)
			hit.append(1 if in_it else 0)
			if in_it:
				var near := INF
				var to := at
				for k in edge.size() - 1:
					var q := Geometry2D.get_closest_point_to_segment(at, edge[k], edge[k + 1])
					if q.distance_squared_to(at) < near:
						near = q.distance_squared_to(at)
						to = q
				rows[j][i] = Vector3(to.x, to.y, p.z)
		inside_mouth.append(hit)
		if Rock.tired():
			await Rock.breath.drawn
	var work := Rock.new()
	await work.skin_slowly(rows.size(), func(j: int) -> PackedVector3Array: return rows[j], Land.paint_cliff, func(j: int, i: int) -> bool:
		return not (inside_mouth[j][i] and inside_mouth[j + 1][i] and inside_mouth[j][i + 1] and inside_mouth[j + 1][i + 1]))
	# From just behind the rock face, round the lip, back to the smooth wall.
	var rings: Array[PackedVector3Array] = []
	var lip := _ring(mouth, 0.0, 1.03, 0.0)
	for i in lip.size():
		lip[i].z = Land.TOMB_Z - Land.LEAN * maxf(lip[i].y, 0.0) - 0.05
	rings.append(lip)
	var middle := _ring(mouth, 0.0, 0.985, 0.05)
	for i in middle.size():
		middle[i].z = lerpf(lip[i].z, PANEL_Z, 0.5)
	rings.append(middle)
	rings.append(_ring(mouth, PANEL_Z + 0.03, 0.965, 0.03))
	var door := arch(DOOR_HALF, DOOR_HIGH, 0.0)
	for t: float in [0.3, 0.6, 0.86]:
		rings.append(_between(mouth, door, t, PANEL_Z, 0.035))
	rings.append(_ring(door, PANEL_Z - 0.01, 1.07, 0.01))
	rings.append(_ring(door, PANEL_Z - 0.09, 1.0, 0.012))
	rings.append(_ring(door, INNER_Z, 1.0, 0.02))
	work.skin(rings, func(p: Vector3, j: int, _i: int) -> Color:
		var c := Rock.rock(p, 0.35 if j == 6 else 0.0)
		if j in [1, 2]:
			c = c.darkened(0.10)
		if p.y < 0.5 and j < 4:
			c = c.lerp(Rock.MOSS, 0.32 * clampf(1.0 - p.y * 2.0, 0.0, 1.0) * (0.6 + Rock.grain(p.x * 1.4, 2.0)))
		return c.lerp(Rock.LIME_PALE, 0.16 if j > 2 else 0.0), true)
	return work.mesh()


## Whether this column of the hill's face belongs to the tomb.
static func tomb_column(line: PackedVector3Array, i: int) -> bool:
	return line[i].x >= Land.TOMB_FROM - 0.01 and i + 1 < line.size() and line[i + 1].x <= Land.TOMB_TO + 0.01 and line[i].z < -8.0


static func _dressed(x: float, y: float) -> float:
	if x < -4.0 or x > 6.0:
		return 0.0
	var away := Vector2(maxf(maxf(-1.7 - x, x - 4.05), 0.0), maxf(y - 2.75, 0.0)).length()
	return 1.0 - smoothstep(0.15, 0.8, away)


static func _chamber() -> ArrayMesh:
	var work := Rock.new()
	var door := arch(DOOR_HALF, DOOR_HIGH, 0.0)
	var vault := arch(2.0, 2.12, -0.1)
	var bed := arch(1.36, 1.62, -0.1)
	var rings: Array[PackedVector3Array] = [
		_ring(door, INNER_Z - 0.0, 1.0, 0.02), _ring(vault, INNER_Z - 0.03, 0.94, 0.03), _ring(vault, INNER_Z - 0.35, 1.0, 0.05),
		_ring(vault, -11.2, 1.02, 0.06), _ring(vault, -12.1, 1.0, 0.05), _ring(vault, WALL_Z, 0.95, 0.03),
		_ring(bed, WALL_Z - 0.0, 1.06, 0.015), _ring(bed, WALL_Z - 0.1, 1.0, 0.02), _ring(bed, LEDGE_Z + 0.12, 0.97, 0.03),
	]
	for shrink: float in [0.72, 0.4, 0.0]: # closed, with no chink of daylight
		rings.append(_ring(bed, LEDGE_Z - 0.05, shrink, 0.02))
	work.skin(rings, func(p: Vector3, j: int, _i: int) -> Color:
		var c := Rock.rock(p * 0.8 + Vector3(9, 0, 4), 0.3 if j == 6 else 0.0).lerp(Color("ecd3a6"), 0.38)
		return c.darkened(0.05 * clampf(p.y - 1.4, 0.0, 1.0)), true)
	# The floor, worn paler where people walked.
	var rows: Array[PackedVector3Array] = []
	for j in 15:
		var row := PackedVector3Array()
		for i in 15:
			var p := Vector3(-2.35 + 0.322 * i, 0, PANEL_Z + 0.02 - 0.3 * j)
			p.y = 0.015 + 0.02 * Rock.grain(p.x * 1.4, 4.0, p.z * 1.4)
			row.append(p)
		rows.append(row)
	work.skin(rows, func(p: Vector3, _j: int, _i: int) -> Color:
		var worn := 1.0 - smoothstep(0.3, 1.5, absf(p.x))
		return Rock.rock(p + Vector3(3, 0, 0)).lerp(Rock.LIME_PALE if worn > 0.5 else Rock.LIME_WARM, 0.35))
	# The ledge, cut from the same rock.
	rows = []
	for step: Vector2 in [Vector2(-0.05, WALL_Z + 0.03), Vector2(0.2, WALL_Z + 0.06), Vector2(LEDGE_HIGH - 0.06, WALL_Z + 0.08), Vector2(LEDGE_HIGH, WALL_Z + 0.02), Vector2(LEDGE_HIGH - 0.02, WALL_Z - 0.4), Vector2(LEDGE_HIGH, LEDGE_Z - 0.06)]:
		var row := PackedVector3Array()
		for i in 13:
			var x := -1.53 + 2.86 * i / 12.0
			var in_wall := 0.12 if i in [0, 12] else 0.0
			row.append(Vector3(x, step.x + 0.014 * Rock.grain(x * 2.2, step.y * 2.0), step.y - in_wall + 0.02 * Rock.grain(x * 1.9, step.x * 3.0, 7.0)))
		rows.append(row)
	work.skin(rows, func(p: Vector3, j: int, _i: int) -> Color:
		return Rock.rock(p + Vector3(5, 0, 0), 0.6 if j > 2 else 0.0).lerp(Color("ecd3a6"), 0.3))
	return work.mesh()


## The dressed floor before the door, with the stone's channel along the wall.
## The kerb in front of the channel is worn away at the doorway.
const CHANNEL_FROM := -1.42
const CHANNEL_TO := 3.86
const CHANNEL_DEEP := 0.07
const CHANNEL_Z := -8.9


static func _forecourt() -> ArrayMesh:
	var work := Rock.new()
	var lines := [-7.02, -7.12, -7.7, -8.3, -8.36, -8.58, -8.64, -9.12, -9.17, -9.45]
	var rows: Array[PackedVector3Array] = []
	for j in lines.size():
		var row := PackedVector3Array()
		for i in 31:
			var x := -3.35 + 0.29 * i
			var y := 0.012 + 0.012 * Rock.grain(x * 1.1, 6.0, lines[j] * 1.1)
			var along := smoothstep(CHANNEL_FROM - 0.1, CHANNEL_FROM + 0.12, x) * (1.0 - smoothstep(CHANNEL_TO - 0.12, CHANNEL_TO + 0.1, x))
			if j in [6, 7]:
				y = lerpf(y, -CHANNEL_DEEP, along)
			elif j in [4, 5]:
				y += 0.075 * along * smoothstep(0.62, 0.95, absf(x)) * (0.8 + 0.3 * Rock.grain(x * 1.3, 8.0))
			var z: float = lines[j]
			if j <= 1: # an uneven edge that sinks into the grass
				z += 0.42 * Rock.grain(x * 0.55, 1.0) + 0.05 * (x - 1.0)
				y = [-0.10, 0.008][j]
			row.append(Vector3(x, y, z))
		rows.append(row)
	work.skin(rows, func(p: Vector3, j: int, i: int) -> Color:
		var c := Rock.rock(p, 0.35).lerp(Rock.EARTH, 0.2 + 0.25 * maxf(Rock.grain(p.x * 0.8, 3.0, p.z * 0.8), 0.0))
		if j in [6, 7]:
			c = c.darkened(0.12)
		# Earth and grass creep in over the outer edge.
		var far := maxf([1.0, 0.92, 0.35, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0][j], smoothstep(2.6, 3.5, absf(p.x - 1.0) - 0.9))
		return c.darkened(0.05 * Rock.chance(j, i)).lerp(Land.turf(p, 0.0), far))
	return work.mesh()


## What is seen of the hill when its lid is off: the rock all round the room,
## cut level just above the walls and low along the front.
static func _section() -> ArrayMesh:
	var work := Rock.new()
	const TOP := 2.2
	var far := Land.TOMB_CUT.position.y
	for block: Array in [
		[Vector3(-3, 0, far), Vector3(-2.12, TOP, INNER_Z)], [Vector3(1.92, 0, far), Vector3(5, TOP, INNER_Z)],
		[Vector3(-2.12, 0, far), Vector3(1.92, TOP, LEDGE_Z)],
		[Vector3(-2.12, 0, LEDGE_Z), Vector3(-1.46, TOP, WALL_Z)], [Vector3(1.26, 0, LEDGE_Z), Vector3(1.92, TOP, WALL_Z)],
		[Vector3(-3, 0, INNER_Z), Vector3(-DOOR_HALF - 0.04, 0.26, PANEL_Z)], [Vector3(DOOR_HALF + 0.04, 0, INNER_Z), Vector3(5, 0.26, PANEL_Z)],
	]:
		_block(work, block[0], block[1])
	# The sides of the hill that still stands on either hand.
	for side: float in [Land.TOMB_CUT.position.x, Land.TOMB_CUT.end.x]:
		var rows: Array[PackedVector3Array] = []
		for j in 5:
			var row := PackedVector3Array()
			for i in 13:
				var z := lerpf(far, Land.TOMB_Z + 0.1, i / 12.0)
				row.append(Vector3(side, lerpf(-0.1, maxf(Land.land_at(side, z), 0.2 if z > PANEL_Z else 3.6), j / 4.0), z))
			rows.append(row)
		work.skin(rows, _cut_rock, side < 0.0)
	var back: Array[PackedVector3Array] = []
	for j in 3:
		var row := PackedVector3Array()
		for i in 9:
			var x := lerpf(Land.TOMB_CUT.position.x, Land.TOMB_CUT.end.x, i / 8.0)
			row.append(Vector3(x, lerpf(TOP - 0.1, Land.land_at(x, far), j / 2.0), far))
		back.append(row)
	work.skin(back, _cut_rock)
	return work.mesh()


static func _cut_rock(p: Vector3, _j := 0, _i := 0) -> Color:
	return Rock.rock(p).lerp(Color("e6d3b2"), 0.65)


static func _block(work: Rock, a: Vector3, b: Vector3) -> void:
	var nx := maxi(1, roundi((b.x - a.x) / 0.7))
	var nz := maxi(1, roundi((b.z - a.z) / 0.7))
	var top: Array[PackedVector3Array] = []
	for j in nz + 1:
		var row := PackedVector3Array()
		for i in nx + 1:
			row.append(Vector3(lerpf(a.x, b.x, float(i) / nx), b.y, lerpf(b.z, a.z, float(j) / nz)))
		top.append(row)
	work.skin(top, func(p: Vector3, _j: int, _i: int) -> Color: return _cut_rock(p).lightened(0.08))
	var front: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
	var left: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
	var right: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
	for k in 2:
		for i in nx + 1:
			front[k].append(Vector3(lerpf(a.x, b.x, float(i) / nx), [a.y, b.y][k], b.z))
		for i in nz + 1:
			left[k].append(Vector3(a.x, [a.y, b.y][k], lerpf(a.z, b.z, float(i) / nz)))
			right[k].append(Vector3(b.x, [a.y, b.y][k], lerpf(b.z, a.z, float(i) / nz)))
	for face: Array[PackedVector3Array] in [front, left, right]:
		work.skin(face, _cut_rock)


## Folded linen on the ledge, left tidy: long wrappings laid together, and a
## smaller cloth folded by itself. (For Astra's Scripture review: the node is
## called FoldedLinen, and can simply be hidden.)
static func _linen() -> ArrayMesh:
	var work := Rock.new(true)
	var y := LEDGE_HIGH
	for fold in 3:
		_cloth(work, Vector3(-0.74 + 0.03 * fold, y + 0.012 + 0.05 * fold, LEDGE_Z + 0.42 - 0.012 * fold), Vector2(0.80 - 0.07 * fold, 0.42 - 0.03 * fold), 0.05, 0.05 - 0.07 * fold, fold)
	for fold in 2:
		_cloth(work, Vector3(0.62, y + 0.012 + 0.045 * fold, LEDGE_Z + 0.44), Vector2(0.36 - 0.03 * fold, 0.30 - 0.02 * fold), 0.045, -0.22 + 0.09 * fold, 7 + fold)
	return work.mesh()


## One soft fold of cloth: rounded at its edges, a little uneven on top.
static func _cloth(work: Rock, at: Vector3, size: Vector2, thick: float, turn: float, seed_value: int) -> void:
	var rows: Array[PackedVector3Array] = []
	var profile := [[-0.5, 0.0], [-0.53, 0.45], [-0.47, 0.95], [-0.2, 1.12], [0.12, 1.02], [0.46, 0.98], [0.53, 0.5], [0.5, 0.0]]
	for step: Array in profile:
		var row := PackedVector3Array()
		for i in 11:
			var u := (i / 10.0 - 0.5) * 1.02
			var edge := 0.25 if i in [0, 10] else 1.0
			var p := Vector3(u * size.x, (step[1] * edge) * thick * (1.0 + 0.22 * sin(i * 1.7 + seed_value + step[0] * 3.0)), -float(step[0]) * size.y * (0.985 + 0.02 * sin(i * 2.1 + seed_value)))
			row.append(at + p.rotated(Vector3.UP, turn))
		rows.append(row)
	work.skin(rows, func(p: Vector3, j: int, i: int) -> Color:
		var c := Color("f7f0e0").darkened(0.06 * Rock.chance(seed_value, j, i / 2))
		return c.darkened(0.14 if j in [0, 7] else 0.0))
