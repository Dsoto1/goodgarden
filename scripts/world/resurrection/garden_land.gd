extends RefCounted
## The lie of the land in the Garden of the Resurrection: a sunny terrace held
## in the arm of a limestone hill. A lane comes in from the east between two
## rock walls; the tomb is cut into the hill on the north side; the west and
## south look out over far hills. Everything else asks here how high it stands.
##
## Local metres: x east, z south. The doorway of the tomb is at x 0.

const Rock := preload("res://scripts/world/resurrection/stone_work.gd")

## The foot of the hill, seen from the garden, left to right: x, height, z.
## Between TOMB_FROM and TOMB_TO it runs straight, for the carved front.
const HILL: Array[Vector3] = [
	Vector3(-21, 0.0, 13), Vector3(-17.4, 1.0, 8.2), Vector3(-15.2, 1.7, 3.4), Vector3(-13.6, 2.7, -1.2),
	Vector3(-11.6, 3.7, -4.9), Vector3(-8.2, 4.4, -7.4), Vector3(-5.0, 4.8, -8.4),
	Vector3(-3.0, 4.9, -8.6), Vector3(-2.2, 4.9, -8.6), Vector3(4.4, 4.7, -8.6), Vector3(5.2, 4.7, -8.6),
	Vector3(7.6, 4.4, -7.9), Vector3(9.8, 3.9, -5.6), Vector3(10.6, 3.4, -2.2), Vector3(11.0, 2.9, 0.8),
	Vector3(12.8, 2.7, 2.6), Vector3(16.2, 2.6, 3.0), Vector3(20.2, 2.3, 2.7), Vector3(25, 1.6, 1.6), Vector3(31, 0.0, -1.0),
]
## The bank on the other side of the lane, seen from the lane, left to right.
const BANK: Array[Vector3] = [
	Vector3(30, 0.0, 11.0), Vector3(25, 0.9, 8.6), Vector3(20.6, 1.5, 7.0), Vector3(16.6, 1.8, 6.4),
	Vector3(13.4, 1.45, 6.5), Vector3(11.4, 0.85, 7.3), Vector3(10.5, 0.4, 8.8), Vector3(10.3, 0.0, 10.8),
]
const TOMB_FROM := -3.0
const TOMB_TO := 5.2
const TOMB_Z := -8.6
const LEAN := 0.12
## Where the land is left open for the tomb's own rock (see rock_tomb.gd).
const TOMB_CUT := Rect2(-3.0, -14.5, 8.0, 6.0)

const LANE_HIGH := 0.75
## The way from the lane to the doorway, and the quieter paths off it.
const WAYS: Array = [
	[Vector3(27, 0, 5.2), Vector3(21, 0, 4.8), Vector3(15.5, 0, 4.7), Vector3(10.6, 0, 4.9), Vector3(6.6, 0, 3.9), Vector3(3.2, 0, 1.3), Vector3(1.0, 0, -2.6), Vector3(0.2, 0, -5.4), Vector3(0, 0, -7.6)],
	[Vector3(4.2, 0, 2.2), Vector3(0.4, 0, 3.5), Vector3(-3.4, 0, 4.6), Vector3(-6.3, 0, 4.5)],
	[Vector3(-6.3, 0, 4.5), Vector3(-9.0, 0, 2.2), Vector3(-8.6, 0, -0.8), Vector3(-5.2, 0, -3.4), Vector3(-1.4, 0, -5.6)],
]
const WAY_WIDE := [1.75, 1.25, 1.05]

static var _hill: PackedVector3Array
static var _bank: PackedVector3Array
static var _ways: Array[PackedVector3Array] = []


static func hill_line() -> PackedVector3Array:
	if _hill.is_empty():
		_hill = Rock.flow(HILL, 0.45)
	return _hill


static func bank_line() -> PackedVector3Array:
	if _bank.is_empty():
		_bank = Rock.flow(BANK, 0.45)
	return _bank


## The ground a foot stands on. (The rock beside it is only for the eye.)
static func floor_at(x: float, z: float) -> float:
	z = maxf(z, -7.5) # level under the rock, right through to the chamber
	var y := LANE_HIGH * smoothstep(9.8, 15.6, x)
	y += 0.55 * smoothstep(-9.5, -15.0, x)
	var calm := smoothstep(2.0, 6.5, Vector2(x * 0.7, z + 7.5).length())
	y += calm * 0.09 * Rock.grain(x * 0.11, 3.0, z * 0.11)
	# The terrace falls away to the south, towards the far hills.
	return y - 2.6 * smoothstep(11.0, 34.0, z) - 1.8 * smoothstep(-17.0, -40.0, x)


## How far `p` lies behind a rock face (negative: in front), and how high the
## rock is there.
static func _behind(line: PackedVector3Array, p: Vector2) -> Vector2:
	var best := INF
	var side := -1.0
	var clear := 0.0
	var high := 0.0
	var a := Vector2(line[0].x, line[0].z)
	for i in line.size() - 1:
		var b := Vector2(line[i + 1].x, line[i + 1].z)
		var ab := b - a
		var from := p - a
		var t := clampf(from.dot(ab) / ab.length_squared(), 0.0, 1.0)
		var d := (from - ab * t).length_squared()
		if d < best + 0.0001:
			# At a corner two stretches are equally near. The one that `p` stands
			# more squarely beside knows which side of the rock it is on.
			var cross := ab.cross(from)
			var square := absf(cross) / ab.length()
			if d < best - 0.0001 or square > clear:
				best = d
				clear = square
				side = 1.0 if cross < 0.0 else -1.0
				high = lerpf(line[i].y, line[i + 1].y, t)
		a = b
	return Vector2(side * sqrt(best), high)


# --- The survey: what every square half-metre of the terrace is like ----------

## Measured once, and then only looked up: the land and all the plants ask.
const FROM := Vector2(-16, -15)
const CELL := 0.5
const ACROSS := 79
const DOWN := 57

static var _rock := PackedVector2Array() # how far behind the hill, how high it is
static var _ridge := PackedVector2Array() # the same for the bank
static var _worn := PackedFloat32Array() # how trodden
static var _coarse: Array[PackedVector3Array] = []


## Measures the next `rows` rows. True once the survey is finished.
static func survey(rows := DOWN) -> bool:
	if _coarse.is_empty():
		_coarse = [Rock.flow(HILL, 1.3), Rock.flow(BANK, 1.3)]
	while rows > 0 and _rock.size() < ACROSS * DOWN:
		rows -= 1
		var z := FROM.y + CELL * (_rock.size() / ACROSS)
		for i in ACROSS:
			var p := Vector2(FROM.x + CELL * i, z)
			_rock.append(_behind(_coarse[0], p))
			_ridge.append(_behind(_coarse[1], p) if p.x > 8.0 and z > 4.0 else Vector2(-20, 0))
			_worn.append(_trodden(p.x, z) if z > -9.0 and z < 11.0 else 0.0)
	return _rock.size() >= ACROSS * DOWN


## The survey's index for a corner that lies exactly on it, or -1.
static func _peg(x: float, z: float) -> int:
	var i := (x - FROM.x) / CELL
	var j := (z - FROM.y) / CELL
	if i < 0.0 or j < 0.0 or i > ACROSS - 1 or j > DOWN - 1 or i != floorf(i) or j != floorf(j):
		return -1
	return int(j) * ACROSS + int(i)


## Metres in front of the nearest rock (0 and less: in it).
static func room_at(x: float, z: float) -> float:
	survey()
	var i := clampi(roundi((x - FROM.x) / CELL), 0, ACROSS - 1)
	var j := clampi(roundi((z - FROM.y) / CELL), 0, DOWN - 1)
	return -maxf(_rock[j * ACROSS + i].x, _ridge[j * ACROSS + i].x)


## 1 in the middle of a path, 0 on the grass.
static func trodden(x: float, z: float) -> float:
	survey()
	var u := clampf((x - FROM.x) / CELL, 0.0, ACROSS - 1.001)
	var v := clampf((z - FROM.y) / CELL, 0.0, DOWN - 1.001)
	var at := int(v) * ACROSS + int(u)
	return lerpf(lerpf(_worn[at], _worn[at + 1], fposmod(u, 1.0)), lerpf(_worn[at + ACROSS], _worn[at + ACROSS + 1], fposmod(u, 1.0)), fposmod(v, 1.0))


## The land as it is seen: the terrace, and the hill behind its rock face.
static func land_at(x: float, z: float) -> float:
	survey(0)
	var y := floor_at(x, z)
	var p := Vector2(x, z)
	var peg := _peg(x, z)
	if peg >= _rock.size():
		peg = -1
	var hill := _rock[peg] if peg >= 0 else _behind(_coarse[0], p)
	if hill.x > 0.0:
		var top := y * 0.35 + hill.y + 2.3 * minf(hill.y / 2.5, 1.0) * smoothstep(1.0, 11.0, hill.x) - 5.5 * smoothstep(13.0, 34.0, hill.x)
		top += 0.35 * Rock.grain(x * 0.09, 0.0, z * 0.09)
		y = lerpf(y - 0.3, top, smoothstep(0.55, 1.25, hill.x))
	if x > 8.0 and z > 5.0:
		var bank := _ridge[peg] if peg >= 0 else _behind(_coarse[1], p)
		if bank.x > 0.0:
			y = lerpf(y - 0.2, y + bank.y * (1.0 - smoothstep(2.0, 7.0, bank.x)), smoothstep(0.4, 0.95, bank.x))
	return y


## How worn the ground is, with an uneven edge.
static func _trodden(x: float, z: float) -> float:
	if _ways.is_empty():
		for way: Array in WAYS:
			var points: Array[Vector3] = []
			points.assign(way)
			_ways.append(Rock.flow(points, 1.1))
	var most := 0.0
	var p := Vector2(x, z)
	for w in _ways.size():
		var line := _ways[w]
		var near := INF
		for i in line.size() - 1:
			near = minf(near, Geometry2D.get_closest_point_to_segment(p, Vector2(line[i].x, line[i].z), Vector2(line[i + 1].x, line[i + 1].z)).distance_squared_to(p))
		var half: float = WAY_WIDE[w] * 0.5 + 0.22 * Rock.grain(x * 0.5, 9.0, z * 0.5)
		most = maxf(most, 1.0 - smoothstep(half - 0.12, half + 0.5, sqrt(near)))
	return most


## Fine squares where the child walks, wide ones where nobody will.
static func _spacing(from: float, to: float, step: float, before: Array, after: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array(before)
	var x := from
	while x < to + 0.01:
		out.append(x)
		x += step
	out.append_array(PackedFloat32Array(after))
	return out


static var _xs := PackedFloat32Array()
static var _zs := PackedFloat32Array()
static var _rows: Array[PackedVector3Array] = [] # from the front (south) to the back


## Raises the next `rows` rows of the land.
static func raise(rows: int) -> void:
	survey()
	if _xs.is_empty():
		_xs = _spacing(-16.0, 23.0, 0.5, [-95, -62, -44, -34, -28, -24, -21, -19, -17.5], [24.5, 26.5, 29, 33, 39, 48, 62, 85])
		_zs = _spacing(-15.0, 13.0, 0.5, [-80, -52, -38, -30, -25, -21, -18, -16.3], [14.5, 16.5, 19, 23, 28, 35, 45, 62, 85])
	while rows > 0 and _rows.size() < _zs.size():
		rows -= 1
		var z := _zs[_zs.size() - 1 - _rows.size()]
		var row := PackedVector3Array()
		for x in _xs:
			row.append(Vector3(x, land_at(x, z), z))
		_rows.append(row)


## The whole land in one piece, and the part over the tomb by itself, which
## lifts away while the child is inside.
static func ground() -> Array[ArrayMesh]:
	raise(1000)
	var rows := _rows
	var xs := _xs
	var over := func(j: int, i: int) -> bool:
		var p := rows[j + 1][i] + Vector3(0.1, 0, 0.1)
		return TOMB_CUT.has_point(Vector2(p.x, p.z))
	var paint := func(p: Vector3, j: int, i: int) -> Color:
		var slope := 0.0
		if j > 0 and j < rows.size() - 1 and i > 0 and i < xs.size() - 1:
			slope = absf(rows[j][i + 1].y - rows[j][i - 1].y) / (xs[i + 1] - xs[i - 1]) + absf(rows[j + 1][i].y - rows[j - 1][i].y) / maxf(0.1, absf(rows[j + 1][i].z - rows[j - 1][i].z))
		return turf(p, slope)
	var land := Rock.new(true)
	land.skin(rows, paint, false, func(j: int, i: int) -> bool: return not over.call(j, i))
	var lid := Rock.new(true)
	lid.skin(rows, paint, false, func(j: int, i: int) -> bool: return over.call(j, i) and rows[j][i].z <= TOMB_Z - 0.7)
	return [land.mesh(), lid.mesh()]


static func turf(p: Vector3, slope: float) -> Color:
	var drift := Rock.grain(p.x * 0.13, 1.0, p.z * 0.13)
	var c := Rock.TURF.lerp(Rock.TURF_DRY, clampf(0.42 + 0.75 * drift, 0.0, 1.0))
	c = c.lerp(Rock.EARTH, clampf(0.55 * Rock.grain(p.x * 0.34, 5.0, p.z * 0.34) - 0.1, 0.0, 0.35))
	if p.x > -16.0 and p.x < 23.0 and p.z > -9.0 and p.z < 11.0:
		var walked := trodden(p.x, p.z)
		var way := Rock.EARTH.lerp(Rock.GRAVEL, clampf(0.62 + 0.6 * Rock.grain(p.x * 0.6, 2.0, p.z * 0.6), 0.2, 1.0))
		c = c.lerp(way, walked)
	return c.lerp(Rock.rock(p), smoothstep(0.7, 1.6, slope))


## Blue ridges a long way off: a soft line for the eye to rest on.
static func far_hills() -> ArrayMesh:
	var work := Rock.new(true)
	for ridge in 3:
		var away: float = [78.0, 118.0, 175.0][ridge]
		var high: float = [6.5, 14.0, 25.0][ridge]
		var hue: Color = [Color("9aa583"), Color("93a1a0"), Color("9fa9bf")][ridge]
		var rows: Array[PackedVector3Array] = []
		for j in 4:
			var row := PackedVector3Array()
			for i in 49:
				var a := TAU * (i % 48) / 48.0
				var crest := high * (0.55 + 0.55 * Rock.grain(cos(a) * 2.3 + ridge * 9.0, ridge, sin(a) * 2.3)) + 1.5
				var lift: float = [0.0, 0.5, 0.86, 1.0][j]
				# The skin faces the garden in the middle.
				row.append(Vector3(cos(a) * (away + 13.0 * j), -7.0 + (crest + 7.0) * lift, sin(a) * (away + 13.0 * j)))
			rows.append(row)
		work.skin(rows, func(_p: Vector3, j: int, i: int) -> Color:
			return hue.lightened(0.05 * j).darkened(0.07 * Rock.chance(ridge, j, i % 48)))
	return work.mesh()


## The beds of the limestone, in metres from the foot: each juts out or sinks
## back a little, as weather leaves them.
const BEDS := [-0.35, 0.42, 0.78, 1.36, 1.66, 2.3, 2.62, 3.3, 3.62, 4.3, 5.4]


## A point on a rock face: `i` along its line, `y` up from its foot.
## `calm` (0..1) smooths it, near the carved front.
static func face_at(line: PackedVector3Array, i: int, y: float, bed: int, calm := 0.0) -> Vector3:
	var a := line[maxi(i - 1, 0)]
	var b := line[mini(i + 1, line.size() - 1)]
	var along := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	var out := Vector3(-along.z, 0, along.x)
	# Upright joints break each bed into blocks of different widths.
	var wide := 0.24 + 0.16 * Rock.chance(bed, 11)
	var block := floori(i * wide + bed * 0.63)
	var jut := (0.15 if bed % 2 else -0.05) + 0.42 * (Rock.chance(block, bed, 3) - 0.5) + 0.2 * Rock.grain(i * 0.17, bed * 3.0)
	if block != floori((i - 1) * wide + bed * 0.63) and Rock.chance(block, bed, 5) > 0.3:
		jut -= 0.17
	jut += 0.34 * Rock.grain(i * 0.085, 20.0 + bed * 0.12)
	jut *= (1.0 - calm) * smoothstep(0.25, 1.2, line[i].y)
	jut += 0.05 * Rock.grain(line[i].x * 0.9, y * 1.3, line[i].z * 0.9)
	var p := line[i] + out * (jut - LEAN * maxf(y, 0.0))
	p.y = floor_at(line[i].x, line[i].z) + y
	return p


## The weathered face of a hill or a bank, standing in front of the land.
static func cliff(line: PackedVector3Array, back_to_ground := 0.0, skip := Callable()) -> ArrayMesh:
	var work := Rock.new()
	var rows := cliff_rows(line, back_to_ground)
	work.skin(rows, paint_cliff.bind(rows), false, skip)
	return work.mesh()


static func cliff_rows(line: PackedVector3Array, _back := 0.0, calm := Callable()) -> Array[PackedVector3Array]:
	var rows: Array[PackedVector3Array] = []
	for bed in BEDS.size() - 1:
		for edge in 3:
			var row := PackedVector3Array()
			for i in line.size():
				var wave := 0.24 * Rock.grain(line[i].x * 0.2, bed * 0.7, line[i].z * 0.2)
				var y0: float = BEDS[bed] + (wave if bed > 0 else 0.0)
				var y1: float = BEDS[bed + 1] + wave
				var y := minf([y0 + 0.035, lerpf(y0, y1, 0.55), y1 - 0.035][edge], line[i].y)
				var still: float = calm.call(line[i].x, y) if calm.is_valid() else 0.0
				row.append(face_at(line, i, y, bed, still) - (_out(line, i) * 0.05 if edge != 1 else Vector3.ZERO))
			rows.append(row)
	# Over the rim and down behind the turf.
	for step in 3:
		var row := PackedVector3Array()
		for i in line.size():
			var h := line[i].y
			var p: Vector3 = line[i] - _out(line, i) * (LEAN * h + [0.35, 0.95, 1.55][step] * smoothstep(0.0, 1.0, h))
			p.y = floor_at(line[i].x, line[i].z) + h + [0.07, 0.10, -0.45][step] + 0.08 * Rock.grain(i * 0.4, step)
			row.append(p)
		rows.append(row)
	return rows


static func _out(line: PackedVector3Array, i: int) -> Vector3:
	var a := line[maxi(i - 1, 0)]
	var b := line[mini(i + 1, line.size() - 1)]
	var along := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	return Vector3(-along.z, 0, along.x)


static func paint_cliff(p: Vector3, j: int, i: int, rows: Array[PackedVector3Array]) -> Color:
	var top := rows.size() - 3
	var c := Rock.rock(p, 0.4 if j % 3 == 2 else 0.0)
	if j % 3 == 0 and j < top:
		c = c.darkened(0.13) # the shadowed joint between two beds
	var low := 1.0 - smoothstep(0.1, 0.9, p.y - floor_at(p.x, p.z))
	var damp := clampf(1.4 * Rock.grain(p.x * 0.32, 4.0 + p.y * 0.4, p.z * 0.32) + 0.25 * low - 0.18, 0.0, 0.7)
	c = c.lerp(Rock.MOSS, damp * (0.4 + 0.6 * low))
	if j >= top:
		c = c.lerp(Rock.TURF, [0.25, 0.85, 1.0][j - top])
	return c
