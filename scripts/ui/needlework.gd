extends RefCounted
## The things a child sews: a quilt, a scarf, a flag, a pocket, a blanket, a
## pillow and a bookmark. Each has six parts to colour. One set of shapes
## makes the big picture on the sewing table, the page in the scrapbook and
## the real thing in the valley, so all three are always the child's own.
##
## `design` is six numbers into THREAD, or -1 for a part not coloured yet.
## Shapes lie around the middle, y downwards, about two units wide.

## Older gardens only used the first four: never change their order.
const THREAD := [Color("c54343"), Color("347893"), Color("e7aa3c"), Color("46815a"), Color("8b69ab"), Color("e58f9c")]
const NAMES := ["Red", "Blue", "Gold", "Green", "Purple", "Pink"]
const LINEN := Color("fff3d6")
const HEM := Color("f3dca6")
const WOOD := Color("8a5530")
const GOLD := Color("d9a441")
const SEAM := .012
const KINDS := {3: "quilt", 5: "scarf", 24: "flag", 29: "pocket", 33: "blanket", 52: "pillow", 57: "bookmark"}
const MOTIFS := {3: "star", 5: "heart", 24: "boat", 29: "leaf", 33: "bunny", 52: "flower", 57: "leaf"}

static var _made := {}


## {"size": Vector2, "under": [[shape, colour]], "parts": [[shape…] ×6],
##  "layer": [height of each part], "marks": [[middle, radius, part]]}
static func pattern(n: int) -> Dictionary:
	if not _made.has(n):
		var p := {"size": Vector2(2.12, 1.62), "under": [], "parts": [[], [], [], [], [], []], "layer": [0, 0, 0, 0, 0, 0], "marks": []}
		match KINDS[n]:
			"quilt": _quilt(p)
			"scarf": _scarf(p)
			"flag": _flag(p)
			"pocket": _pocket(p)
			"blanket": _blanket(p)
			"pillow": _pillow(p)
			"bookmark": _bookmark(p)
		_made[n] = p
	return _made[n]


## Every patch has its twin on the far side of the quilt, so six choices
## always come out as a pattern.
static func _quilt(p: Dictionary) -> void:
	p.under = [[_box(-1.05, -.8, 1.05, .8), HEM]]
	for k in 12:
		var x := -1.0 + (k % 4) * .5
		var y := -.75 + (k / 4) * .5
		var part := mini(k, 11 - k)
		p.parts[part].append(_box(x, y, x + .5, y + .5))
		if (k % 4 + k / 4) % 2 == 0:
			p.marks.append([Vector2(x + .25, y + .25), .17, part])


static func _blanket(p: Dictionary) -> void:
	p.under = [[_box(-1.0, -.7, 1.0, .7), HEM]]
	for i in 21:
		var x := -.98 + i * .098
		for s: float in [-1.0, 1.0]:
			p.under.append([_box(x - .022, minf(s * .69, s * .8), x + .022, maxf(s * .69, s * .8)), LINEN])
	for i in 6:
		p.parts[i].append(_box(-1.0 + i / 3.0, -.7, -1.0 + (i + 1) / 3.0, .7))
	for k in [[-.5, -.02], [.5, -.02]]:
		p.marks.append([Vector2(k[0], k[1]), .36, 1 if k[0] < 0 else 4])


static func _scarf(p: Dictionary) -> void:
	p.size = Vector2(2.14, 1.16)
	var middle := func(t: float) -> Vector2: return Vector2(-.86 + 1.72 * t, .24 * sin(TAU * t) )
	for i in 6:
		var top := PackedVector2Array()
		var low := PackedVector2Array()
		for k in 7:
			var t := (i + k / 6.0) / 6.0
			var across := Vector2(1.72, .24 * TAU * cos(TAU * t)).normalized().orthogonal() * .21
			top.append(middle.call(t) + across)
			low.append(middle.call(t) - across)
		low.reverse()
		p.parts[i].append(top + low)
		p.marks.append([middle.call((i + .5) / 6.0), .105, i])
	for s: float in [-1.0, 1.0]:
		var at: Vector2 = middle.call(0.0 if s < 0 else 1.0)
		var along := Vector2(1.72, .24 * TAU).normalized() * s
		for k in 5:
			var root := at + along.orthogonal() * (k - 2) * .088
			var side := along.orthogonal() * .024
			p.under.append([PackedVector2Array([root - side - along * .02, root + side - along * .02, root + side + along * .17, root - side + along * .17]), HEM])


static func _flag(p: Dictionary) -> void:
	p.under = [[_box(-1.04, -.8, -.96, .8), WOOD], [_wave(-.97, -.64, 1.0, .6), HEM]]
	for i in 4:
		var x := -.96 + (i % 2) * .98
		var y := -.62 + (i / 2) * .6
		p.parts[i].append(_wave(x, y, x + .98, y + .6))
	p.parts[4] = [_wave(-.1, -.62, .14, .58), _wave(-.96, -.13, 1.0, .09)]
	p.parts[5] = [_round(Vector2(.02, _sway(.02) - .02), .36)]
	p.layer = [0, 0, 0, 0, 1, 2]
	p.marks = [[Vector2(.02, _sway(.02) - .02), .27, 5]]


static func _pocket(p: Dictionary) -> void:
	p.size = Vector2(1.6, 1.62)
	var hem := PackedVector2Array([Vector2(-.72, -.74), Vector2(.72, -.74), Vector2(.72, .4)])
	for i in 9:
		hem.append(Vector2(.37, .4) + Vector2.from_angle(i * PI / 16) * .35)
	for i in 9:
		hem.append(Vector2(-.37, .4) + Vector2.from_angle(PI / 2 + i * PI / 16) * .35)
	p.under = [[hem, HEM]]
	var cloth := Geometry2D.offset_polygon(hem, -.045)[0]
	for i in 4:
		var quarter := _box(-.8 + (i % 2) * .8, -.8 if i < 2 else .04, (i % 2) * .8, .04 if i < 2 else .84)
		p.parts[i].append(Geometry2D.intersect_polygons(cloth, quarter)[0])
	p.parts[4] = [PackedVector2Array([Vector2(-.76, -.78), Vector2(.76, -.78), Vector2(.76, -.5), Vector2(.38, -.3), Vector2(0, -.14), Vector2(-.38, -.3), Vector2(-.76, -.5)])]
	p.parts[5] = [_round(Vector2(0, -.12), .25)]
	p.layer = [0, 0, 0, 0, 1, 2]
	p.marks = [[Vector2(0, -.12), .17, 5], [Vector2(-.36, .32), .15, 2], [Vector2(.36, .32), .15, 3]]


static func _pillow(p: Dictionary) -> void:
	p.size = Vector2(1.9, 1.7)
	for k in 4:
		var corner := Vector2(.8 if k % 2 else -.8, .7 if k > 1 else -.7)
		p.under.append([_round(corner * 1.05, .085), GOLD])
	p.under.append([_box(-.8, -.7, .8, .7), HEM])
	var out := [Vector2(-.78, -.68), Vector2(.78, -.68), Vector2(.78, .68), Vector2(-.78, .68)]
	var inner := out.map(func(v: Vector2) -> Vector2: return v - Vector2(signf(v.x), signf(v.y)) * .16)
	for i in 4:
		var j := (i + 1) % 4
		p.parts[5].append(PackedVector2Array([out[i], out[j], inner[j], inner[i]]))
		p.parts[i].append(PackedVector2Array([inner[i], inner[j], Vector2.ZERO]))
	p.parts[4] = [_round(Vector2.ZERO, .33)]
	p.layer = [0, 0, 0, 0, 1, 0]
	p.marks = [[Vector2.ZERO, .27, 4]]


static func _bookmark(p: Dictionary) -> void:
	p.size = Vector2(2.14, .86)
	p.under = [[PackedVector2Array([Vector2(-.72, -.36), Vector2(1.04, -.36), Vector2(1.04, .36), Vector2(-.72, .36)]), HEM], [_box(-.84, -.02, -.7, .02), GOLD]]
	for i in 5:
		var x := -.69 + i * .34
		p.parts[i].append(_box(x, -.33, x + .34, .33))
		if i % 2 == 0:
			p.marks.append([Vector2(x + .17, 0), .15, i])
	p.parts[5] = [PackedVector2Array([Vector2(-.82, -.05), Vector2(-.82, .05), Vector2(-1.05, .2), Vector2(-1.05, -.2)])]


## The colour of a part, linen while it waits for one.
static func colour(design: Array, part: int) -> Color:
	var c := int(design[part]) if part < design.size() else -1
	return THREAD[c] if c >= 0 and c < THREAD.size() else LINEN


## Where a drawing of `n` fits in `area`: units to pixels.
static func fit(n: int, area: Rect2) -> Transform2D:
	var size: Vector2 = pattern(n).size
	var unit := minf(area.size.x / size.x, area.size.y / size.y)
	return Transform2D(0, Vector2.ONE * unit, 0, area.get_center())


## Which part lies under a finger (in the shapes' own units), or -1.
static func part_at(n: int, at: Vector2) -> int:
	var p := pattern(n)
	var best := -1
	for i in 6:
		if (p.parts[i] as Array).any(func(shape: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(at, shape)):
			if best < 0 or p.layer[i] >= p.layer[best]:
				best = i
	return best


static func paint(c: CanvasItem, n: int, design: Array, area: Rect2, stitched := true) -> void:
	var p := pattern(n)
	var to := fit(n, area)
	var unit := to.x.x
	for row: Array in p.under:
		var shape: PackedVector2Array = to * (row[0] as PackedVector2Array)
		c.draw_colored_polygon(shape, row[1])
		_line(c, shape, (row[1] as Color).darkened(.22), maxf(1.0, unit * .012))
	for layer in 3:
		for i in 6:
			if p.layer[i] != layer:
				continue
			var dye := colour(design, i)
			for shape: PackedVector2Array in p.parts[i]:
				c.draw_colored_polygon(to * shape, dye)
				_line(c, to * shape, HEM if layer == 0 else HEM.lightened(.3), maxf(1.0, unit * .02))
				if stitched:
					_stitch(c, to, shape, Color("fff6dc") if dye != LINEN else Color("d9b77c"), unit)
	for mark: Array in p.marks:
		var dye := colour(design, mark[2])
		for piece: Array in motif(MOTIFS[n]):
			var tint: Color = piece[1]
			if dye == LINEN and tint == LINEN:
				tint = Color("e3c68f")
			c.draw_colored_polygon(to * _moved(piece[0], mark[0], mark[1]), tint)


static func _line(c: CanvasItem, shape: PackedVector2Array, ink: Color, width: float) -> void:
	var round := shape.duplicate()
	round.append(shape[0])
	c.draw_polyline(round, ink, width, true)


static func _stitch(c: CanvasItem, to: Transform2D, shape: PackedVector2Array, ink: Color, unit: float) -> void:
	var inset := Geometry2D.offset_polygon(shape, -.045)
	if inset.is_empty():
		return
	var line: PackedVector2Array = to * inset[0]
	var dash := maxf(3.0, unit * .035)
	var left := 0.0
	var on := true
	for i in line.size():
		var from := line[i]
		var till := line[(i + 1) % line.size()]
		var way := from.direction_to(till)
		var gone := 0.0
		var length := from.distance_to(till)
		while gone < length:
			var step := minf(dash - left, length - gone)
			if on:
				c.draw_line(from + way * gone, from + way * (gone + step), ink, maxf(1.0, unit * .011), true)
			gone += step
			left += step
			if left >= dash - .01:
				left = 0.0
				on = not on


## The little picture sewn on top, one unit in radius: [[shape, colour]].
static func motif(kind: String) -> Array:
	match kind:
		"star":
			var points := PackedVector2Array()
			for i in 10:
				points.append(Vector2.UP.rotated(i * PI / 5) * (1.0 if i % 2 == 0 else .46))
			return [[points, LINEN]]
		"heart":
			var points := PackedVector2Array()
			for i in 24:
				var t := i * TAU / 24
				points.append(Vector2(16 * pow(sin(t), 3), -(13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t))) / 16.5)
			return [[points, LINEN]]
		"leaf":
			var points := PackedVector2Array()
			for i in 17:
				var t := i / 16.0
				points.append(Vector2(-1 + 2 * t, -.52 * sin(PI * t)).rotated(-.7))
			for i in range(1, 16):
				var t := 1 - i / 16.0
				points.append(Vector2(-1 + 2 * t, .52 * sin(PI * t)).rotated(-.7))
			var vein := PackedVector2Array([Vector2(-1.25, -.05), Vector2(.6, -.035), Vector2(.6, .035), Vector2(-1.25, .05)])
			return [[points, LINEN], [Transform2D(-.7, Vector2.ZERO) * vein, GOLD]]
		"boat":
			return [
				[PackedVector2Array([Vector2(-.95, .38), Vector2(.95, .38), Vector2(.62, .86), Vector2(-.62, .86)]), WOOD],
				[PackedVector2Array([Vector2(.07, -.95), Vector2(.82, .25), Vector2(.07, .25)]), LINEN],
				[PackedVector2Array([Vector2(-.07, -.7), Vector2(-.07, .25), Vector2(-.66, .25)]), LINEN]]
		"bunny":
			var out := []
			for s: float in [-1.0, 1.0]:
				out.append([_oval(Vector2(s * .3, -.55), Vector2(.19, .5), s * .2), LINEN])
				out.append([_oval(Vector2(s * .3, -.55), Vector2(.09, .34), s * .2), Color("e8a3a0")])
			out.append([_oval(Vector2(0, .28), Vector2(.62, .56)), LINEN])
			for s: float in [-1.0, 1.0]:
				out.append([_oval(Vector2(s * .25, .2), Vector2(.075, .085)), Color("4a3426")])
			out.append([_oval(Vector2(0, .4), Vector2(.09, .065)), Color("d97f7c")])
			return out
		"flower":
			var out := []
			for i in 6:
				out.append([_oval(Vector2.UP.rotated(i * TAU / 6) * .6, Vector2(.32, .4), i * TAU / 6), LINEN])
			out.append([_round(Vector2.ZERO, .3), GOLD])
			return out
	return []


## The real thing, standing upright and `width` metres wide, as one surface.
static func mesh(n: int, design: Array, width: float) -> ArrayMesh:
	var p := pattern(n)
	var size: Vector2 = p.size
	var unit := width / size.x
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var thick := .034 * unit
	for row: Array in p.under:
		_slab(st, row[0], unit, -thick, thick, row[1])
	var lift := .03 * unit
	for i in 6:
		for shape: PackedVector2Array in p.parts[i]:
			var patch := Geometry2D.offset_polygon(shape, -SEAM)
			if not patch.is_empty():
				var high: float = thick + lift * (p.layer[i] + 1)
				# A scarf and a flag are seen from both sides.
				var low := -high - .004 if n in [5, 24] else thick * .5
				_slab(st, patch[0], unit, low, high, colour(design, i))
	for mark: Array in p.marks:
		var base: float = thick + lift * (p.layer[mark[2]] + 1)
		var up := 0
		for piece: Array in motif(MOTIFS[n]):
			up += 1
			_slab(st, _moved(piece[0], mark[0], mark[1]), unit, base, base + lift * (.5 + .18 * up), piece[1])
	return st.commit()


## A flat shape with a front, a back and an edge all round.
static func _slab(st: SurfaceTool, shape: PackedVector2Array, unit: float, back: float, front: float, c: Color) -> void:
	st.set_color(c)
	st.set_uv(Vector2.ZERO)
	st.set_uv2(Vector2(8, .6)) # woven cloth (see Palette.PATTERNS)
	var order := Geometry2D.triangulate_polygon(shape)
	for face in 2:
		st.set_normal(Vector3.BACK if face == 0 else Vector3.FORWARD)
		for t in range(0, order.size(), 3):
			var a := shape[order[t]]
			var b := shape[order[t + 1]]
			var d := shape[order[t + 2]]
			# Seen from the front with y up, a front face runs clockwise.
			var clockwise := (b - a).cross(d - a) > 0
			for v: Vector2 in [a, b, d] if clockwise == (face == 0) else [a, d, b]:
				st.add_vertex(Vector3(v.x * unit, -v.y * unit, front if face == 0 else back))
	var turn := 1.0 if Geometry2D.is_polygon_clockwise(shape) else -1.0
	for i in shape.size():
		var a := shape[i]
		var b := shape[(i + 1) % shape.size()]
		var out := (b - a).orthogonal().normalized() * -turn
		var lo := Vector3(a.x * unit, -a.y * unit, back)
		var hi := Vector3(b.x * unit, -b.y * unit, back)
		var deep := Vector3.BACK * (front - back)
		var side := Vector3(out.x, -out.y, 0)
		st.set_normal(side)
		var quad := [lo, hi, hi + deep, lo, hi + deep, lo + deep]
		if (hi - lo).cross(deep).dot(side) > 0:
			quad = [lo, hi + deep, hi, lo, lo + deep, hi + deep]
		for v: Vector3 in quad:
			st.add_vertex(v)


static func _moved(shape: PackedVector2Array, at: Vector2, radius: float) -> PackedVector2Array:
	return Transform2D(0, Vector2.ONE * radius, 0, at) * shape


static func _box(x: float, y: float, x2: float, y2: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x, y), Vector2(x2, y), Vector2(x2, y2), Vector2(x, y2)])


static func _oval(at: Vector2, r: Vector2, tilt := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 18:
		out.append(at + (Vector2.from_angle(i * TAU / 18) * r).rotated(tilt))
	return out


static func _round(at: Vector2, r: float) -> PackedVector2Array:
	return _oval(at, Vector2(r, r))


## The wind in the flag, more towards its loose end.
static func _sway(x: float) -> float:
	return .055 * (x + 1.0) * sin(3.4 * (x + 1.0))


static func _wave(x: float, y: float, x2: float, y2: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var steps := maxi(2, roundi((x2 - x) * 7))
	for i in steps + 1:
		var at := lerpf(x, x2, float(i) / steps)
		out.append(Vector2(at, y + _sway(at)))
	for i in steps + 1:
		var at := lerpf(x2, x, float(i) / steps)
		out.append(Vector2(at, y2 + _sway(at)))
	return out
