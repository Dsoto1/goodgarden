extends RefCounted
## What a child's pattern becomes out in the world: linen pennants, paper
## flags with a star, city banners, signal flags, a painted book, balanced
## stones and spring flowers. Each creation is worked piece by piece into one
## mesh, painted in its corners like the rest of the valley's crafts, so
## however long the row is, it is a single draw with a material they all share.
##
## Pieces are never copies: every one has a little of its own in the cut, the
## ripple or the lean. What it is, though, is always the child's: `row` holds
## the pieces in the order they were laid on the board.

const Woodland := preload("res://scripts/world/woodland.gd")
## The colours on the activity board.
const DYE := {
	"flag_red": Color("d5443a"), "flag_yellow": Color("f2bd43"), "flag_blue": Color("4f7fcb"), "flag_green": Color("5f9f49"),
	"flower_red": Color("dd4b3f"), "flower_yellow": Color("f6c63f"), "flower_blue": Color("5d82dd"),
}
const LINEN := Color("fff0ce")


## Whether this can be made. A damaged backup or a later version of the game may
## hold pieces this one has no colour for.
static func knows(activity: String, row: Array) -> bool:
	var stones := activity.begins_with("mountain_")
	return not row.is_empty() and row.size() <= 40 and row.all(func(kind: Variant) -> bool: return kind is String and (str(kind).begins_with("stone_") if stones else DYE.has(kind)))


const ROPE := Color("a98253")
const WOOD := Color("7b5338")
const WOOD_LIGHT := Color("ad7c50")
const BRASS := Color("e0b04a")
const IRON := Color("4b4750")
const VELLUM := Color("e3cfa8")
const INK := Color("5b3b30")
const LEAF := Color("4f8f45")
const LEAF_LIGHT := Color("8fb653")
const EARTH := Color("6d4931")
const GRANITE := Color("c9bda6")
const SLATE := Color("a0948a")
const MOSS := Color("7f9150")
## Surface patterns of the storybook shader.
const PLAIN := Vector2.ZERO
const GRAIN := Vector2(1, .8)
const ROCK := Vector2(2, .8)
const SOIL := Vector2(7, 1)
const WEAVE := Vector2(8, .35)
const PARCHMENT := Vector2(5, .7)

var _st := SurfaceTool.new()
var _rng := RandomNumberGenerator.new()


func _init(number := 1) -> void:
	_rng.seed = number
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)


func mesh() -> ArrayMesh:
	return _st.commit()


# --- The eight creations -----------------------------------------------------------

## Bellhaven's market: two strings of linen pennants over the stalls, one
## each side of the way to the gate. `spans` is [[from, to], ...].
static func fair_bunting(row: Array, spans: Array) -> ArrayMesh:
	var art := new(207)
	for span: Array in spans:
		for foot: Vector3 in span:
			var top := foot + Vector3.UP * .16
			art._stick(Vector3(foot.x, 0, foot.z), top, .062, .04, WOOD, GRAIN, 7)
			art._ball(top + Vector3.UP * .07, .085, BRASS, Vector3(1, 1.15, 1))
			art._ribbon(foot + Vector3(0, -.12, .05), DYE[row[0]], DYE[row[row.size() - 1]])
	var shares := split(row.size(), spans.size())
	var i := 0
	for s in spans.size():
		var line := Trimmings.swag(spans[s][0], spans[s][1], .3, 16)
		art._rope(line, .016)
		var gap: float = (spans[s][0] as Vector3).distance_to(spans[s][1]) / shares[s]
		for spot: Array in Trimmings.walk(line, gap):
			if i < row.size():
				art._pennant(spot[0], spot[1], gap * .8, .74, DYE[row[i]], i)
				i += 1
	return art.mesh()


## The village lanterns: folded paper flags with a star pasted on, on a
## string from the lantern's post to the bread stall.
static func paper_flags(row: Array, from: Vector3, to: Vector3) -> ArrayMesh:
	var art := new(106)
	var line := Trimmings.swag(from, to, .11, 14)
	art._rope(line, .011)
	for end: Vector3 in [from, to]:
		art._ball(end, .035, ROPE, Vector3(1.2, .9, 1.2))
	# Bare string at the start, where the stall's awning hangs over it.
	var lead := line.slice(2)
	var gap := lead[0].distance_to(to) / row.size()
	var spots := Trimmings.walk(lead, gap)
	for i in mini(row.size(), spots.size()):
		art._paper(spots[i][0], spots[i][1], gap * .8, .4, DYE[row[i]], i)
	return art.mesh()


## Bellhaven's gate: long swallow-tailed banners on iron arms, stepping up
## over the arch and down again. `arms` says where each hangs from.
static func gate_banners(row: Array) -> ArrayMesh:
	var art := new(178)
	var places := gate_places(row.size())
	for i in row.size():
		var at: Vector3 = places[i][0]
		art._banner(at, places[i][1], places[i][2], DYE[row[i]], i)
	return art.mesh()


## Where the banners hang, left to right as the child laid them: four over the
## gate, the others on the walls beside it. [[middle of the arm, width, drop]]
static func gate_places(count: int) -> Array:
	var out := []
	var over := mini(count, 4)
	var sides := split(count - over, 2)
	for i in sides[0]:
		out.append([Vector3(-3.72 - 1.04 * (sides[0] - 1 - i), 4.72, -17.74), .76, 2.0])
	for i in over:
		out.append([Vector3((i - (over - 1) / 2.0) * 1.26, 6.72, -17.2), .84, 1.7])
	for i in sides[1]:
		out.append([Vector3(3.72 + 1.04 * i, 4.72, -17.74), .76, 2.0])
	return out


## Captain Mara's ship: a hoist of signal flags, the first at the top, run up
## between the yard and the rail on their own halyard.
static func signal_hoist(row: Array, top: Vector3, foot: Vector3) -> ArrayMesh:
	var art := new(215)
	art._rope(PackedVector3Array([top, foot]), .02)
	art._rope(PackedVector3Array([top + Vector3(.09, 0, -.05), foot + Vector3(.16, 0, -.05)]), .013)
	art._ball(top, .07, WOOD, Vector3(1, 1.2, .8))
	art._ball(foot, .06, WOOD, Vector3(1, 1.3, 1))
	var step := (foot - top) / (row.size() + .6)
	for i in row.size():
		art._signal(top + step * (i + .35), step.length() * .8, DYE[row[i]], i)
	return art.mesh()


## Brother Elias's great book, open on its stand. The border runs round both
## pages from the top of the left one, the way the hands of a clock go.
static func painted_book(row: Array) -> ArrayMesh:
	var art := new(197)
	art._stand()
	var slope := Transform3D(Basis(Vector3.RIGHT, -.86), Vector3(0, 1.12, .05))
	art._book(slope)
	var half := Vector2(.82, .5)
	var around := PackedVector3Array()
	for p: Vector2 in [Vector2(-half.x, half.y), Vector2(half.x, half.y), Vector2(half.x, -half.y), Vector2(-half.x, -half.y), Vector2(-half.x, half.y)]:
		around.append(Vector3(p.x, p.y, 0))
	var length := 4.0 * (half.x + half.y)
	var spots := Trimmings.walk(around, length / row.size())
	art._vine(slope, around, spots)
	for i in mini(row.size(), spots.size()):
		var spot: Vector3 = spots[i][0]
		art._painted_flower(slope, Vector2(spot.x, spot.y), .083, DYE[row[i]], i)
	return art.mesh()


## Mr. Silas's cairn: the child's own stones, balanced one on another, the
## first at the bottom, on a bed of loose rock.
static func cairn(row: Array) -> ArrayMesh:
	var art := new(71)
	for k in 11:
		var a := k * 2.4
		var out := .3 + .055 * k
		art._stone(Vector3(cos(a) * out, .05, sin(a) * out * .86), Vector3(.2, .12, .17) * art._rng.randf_range(.8, 1.25), a, SLATE if k % 3 else GRANITE, 6, .5)
	art._stone(Vector3(0, .1, 0), Vector3(.52, .13, .46), .4, SLATE, 9, .35)
	var y := .2
	for i in row.size():
		var big: bool = row[i] == "stone_big"
		var size := Vector3(.4, .168, .34) if big else Vector3(.2, .1, .18)
		size *= Vector3(art._rng.randf_range(.93, 1.08), art._rng.randf_range(.92, 1.1), art._rng.randf_range(.92, 1.1)) * (1.0 - .012 * i)
		var lean := Vector3(sin(i * 2.1 + .6), 0, cos(i * 1.7)) * .035
		art._stone(Vector3(0, y + size.y * .92, 0) + lean, size, i * 1.9, (GRANITE if big else SLATE.lightened(.22)).darkened(art._rng.randf_range(0, .1)), 10 if big else 8, .3 if big else .12, Vector3(lean.z, 0, -lean.x) * 1.7)
		y += size.y * 1.78
	return art.mesh()


## How tall the child's cairn stands.
static func cairn_height(row: Array) -> float:
	var y := .2
	for i in row.size():
		y += (.168 if row[i] == "stone_big" else .1) * 1.78 * (1.0 - .012 * i)
	return y


## The mountain trail: stones set along the path's edge, `spots` in order from
## the bottom. The big ones stand, the small ones lie, each with moss at its foot.
static func trail_stones(row: Array, spots: Array) -> ArrayMesh:
	var art := new(156)
	for i in mini(row.size(), spots.size()):
		var at: Vector3 = spots[i]
		var big: bool = row[i] == "stone_big"
		var size := Vector3(.29, .3, .23) if big else Vector3(.165, .115, .14)
		size *= Vector3(art._rng.randf_range(.92, 1.1), art._rng.randf_range(.9, 1.12), art._rng.randf_range(.9, 1.1))
		art._stone(at + Vector3.UP * size.y * .62, size, i * 2.3, (GRANITE if big else SLATE.lightened(.26)).darkened(art._rng.randf_range(0, .08)), 9 if big else 7, .55 if big else .3, Vector3(art._rng.randf_range(-.12, .12), 0, art._rng.randf_range(-.12, .12)))
		for k in (4 if big else 2):
			var a := i + k * 2.1
			art._stone(at + Vector3(cos(a), .012, sin(a)) * Vector3(size.x * 1.12, 1, size.z * 1.2), Vector3(.055, .035, .045) * art._rng.randf_range(.8, 1.4), a, SLATE, 5, .7)
	return art.mesh()


## The wilderness trail: a border of flowers, `spots` in order along the path.
## In winter only the leaves are there, low on the ground, waiting.
static func flower_border(row: Array, spots: Array, asleep: bool) -> ArrayMesh:
	var brush := Woodland.new()
	brush._start(129)
	for i in mini(row.size(), spots.size()):
		var at: Vector3 = spots[i]
		var rng := brush._rng
		for k in 5: # the turned earth it was planted in
			var a := TAU * k / 5.0 + i
			var rim := func(b: float) -> Vector3: return at + Vector3(cos(b) * .25, .012, sin(b) * .2)
			brush._stroke(at + Vector3.UP * .06, rim.call(a), rim.call(a + TAU / 5.0), EARTH)
		var leaves := 6 if not asleep else 5
		for k in leaves:
			var a := TAU * k / leaves + i * .7
			var reach := Vector3(cos(a), (.42 if not asleep else .16), sin(a)) * rng.randf_range(.2, .26)
			brush._leaf(at + Vector3.UP * .05, reach, .055, LEAF_LIGHT if k % 2 else LEAF)
		if asleep:
			continue
		var tall := rng.randf_range(.43, .52)
		var lean := Vector3(rng.randf_range(-.05, .05), 0, rng.randf_range(-.05, .05))
		var hue: Color = DYE[row[i]]
		var head := at + lean + Vector3.UP * tall
		brush._twig(at + Vector3.UP * .03, head, .021, .013, LEAF, 4)
		brush._leaf(at + lean * .5 + Vector3.UP * tall * .4, Vector3(cos(i * 1.3), .7, sin(i * 1.3)) * .16, .04, LEAF_LIGHT)
		_flower(brush, head, .165, hue, 7, i * .9, FACING + .5 * sin(i * 1.9))
		# A smaller one beside it, still opening, in the same colour.
		var side := Vector3(cos(i * 2.2 + .5), 0, sin(i * 2.2 + .5)) * .14
		var low := at + side + Vector3.UP * tall * .62
		brush._twig(at + Vector3.UP * .03, low, .014, .01, LEAF, 3)
		_flower(brush, low, .085, hue, 5, i, FACING + .8 * sin(i * 2.7))
	return brush._finish(.87)


## Which way the border looks: to whoever comes up the trail from the valley.
const FACING := .95


## An open flower with rounded, cupped petals, paler along the lip, and a
## raised golden heart.
static func _flower(brush: Woodland, at: Vector3, r: float, hue: Color, petals: int, turn: float, yaw: float) -> void:
	var out := Vector3(sin(yaw) * .7, .71, cos(yaw) * .7)
	var x := Vector3.UP.cross(out).normalized()
	var y := out.cross(x)
	for k in petals:
		var a := turn + TAU * k / petals
		var way := x * sin(a) + y * cos(a)
		var side := out.cross(way)
		var wide := r * 2.5 / petals
		var ink := hue.darkened(.09 * (k % 2))
		var last := Vector3.ZERO
		for j in 6:
			var b := lerpf(-1.4, 1.4, j / 5.0)
			var rim := at + way * r * (.6 + .4 * cos(b)) + side * wide * sin(b) * .68 + out * r * (.2 + .1 * cos(b) + .05 * (k % 2))
			if j > 0:
				for c: Array in [[at + out * r * .05, hue.darkened(.3)], [last, ink.lightened(.08)], [rim, ink.lightened(.08)]]:
					brush._point(c[0], out, c[1])
			last = rim
	for k in 7:
		var a := TAU * k / 7.0
		var b := TAU * (k + 1) / 7.0
		for c: Array in [[at + out * r * .38, Color("ffd968")], [at + (x * sin(a) + y * cos(a)) * r * .24 + out * r * .2, Color("e39a2b")], [at + (x * sin(b) + y * cos(b)) * r * .24 + out * r * .2, Color("e39a2b")]]:
			brush._point(c[0], out, c[1])


## `count` shared between `parts`, the first taking what is over.
static func split(count: int, parts: int) -> Array[int]:
	var out: Array[int] = []
	for i in parts:
		out.append(count / parts + (1 if i < count % parts else 0))
	return out


# --- Cloth and paper -----------------------------------------------------------------

## A cut of cloth seen from both sides. `at` turns (across, down) from 0 to 1
## into a place, `ink` into a colour.
func _cloth(cols: int, rows: int, at: Callable, ink: Callable, touch := WEAVE) -> void:
	for i in cols:
		for j in rows:
			var c := [Vector2(i, j), Vector2(i + 1, j), Vector2(i, j + 1), Vector2(i + 1, j + 1)]
			var p := []
			var shade := []
			var n := []
			for uv: Vector2 in c:
				uv /= Vector2(cols, rows)
				p.append(at.call(uv.x, uv.y))
				shade.append(ink.call(clampf(uv.x, .5 / cols, 1.0 - .5 / cols) if cols > 1 else uv.x, uv.y))
				var du: Vector3 = at.call(minf(uv.x + .02, 1.0), uv.y) - at.call(maxf(uv.x - .02, 0.0), uv.y)
				var dv: Vector3 = at.call(uv.x, minf(uv.y + .02, 1.0)) - at.call(uv.x, maxf(uv.y - .02, 0.0))
				n.append(dv.cross(du).normalized() if du.length_squared() > 0.0 and dv.length_squared() > 0.0 else Vector3.BACK)
			for t: Array in [[0, 1, 2], [2, 1, 3]]:
				for side: float in [1.0, -1.0]:
					_face([p[t[0]], p[t[1]], p[t[2]]], [n[t[0]] * side, n[t[1]] * side, n[t[2]] * side], [shade[t[0]], shade[t[1]], shade[t[2]]], touch)


## The turn of something hanging from a string that runs `along`.
static func _hang(along: Vector3) -> Basis:
	var x := Vector3(along.x, 0, along.z).normalized()
	return Basis(x, Vector3.UP, x.cross(Vector3.UP))


## A linen pennant: a folded top, stitches down both sides, a rolled tip.
func _pennant(at: Vector3, along: Vector3, wide: float, tall: float, dye: Color, i: int) -> void:
	var turn := _hang(along)
	wide *= _rng.randf_range(.94, 1.04)
	tall *= _rng.randf_range(.93, 1.05)
	var sway := _rng.randf_range(-.07, .07)
	var place := func(u: float, v: float, lift := 0.0) -> Vector3:
		var half := lerpf(.5, .035, pow(v, 1.12)) * wide
		var x := lerpf(-half, half, u) + sway * v * v
		var z := .055 * sin(PI * (u * 1.5 + v + i * .7)) * (.25 + v) + .05 * v
		return at + turn * Vector3(x, -v * tall, z + lift)
	_cloth(6, 5, func(u: float, v: float) -> Vector3: return place.call(u, v),
		func(u: float, v: float) -> Color: return dye.darkened(.12 * sin(PI * v) * (1.0 - absf(u - .5)) + (.1 if v < .1 else 0.0)))
	# The hem down both sides, and one stitched daisy on each pennant.
	for face: float in [1.0, -1.0]:
		for edge: float in [0.0, 1.0]:
			for j in 5:
				var pts := []
				for v: float in [j / 5.0, (j + 1) / 5.0]:
					for inset: float in [0.0, .1]:
						pts.append(place.call(absf(edge - inset), v, .006 * face))
				_quad(pts[0], pts[1], pts[2], pts[3], turn.z * face, LINEN, WEAVE)
		_stitched(func(p: Vector2) -> Vector3: return place.call(.5 + p.x / (wide * .74), .28 - p.y / tall, .009 * face), turn.z * face, .078, 5, LINEN, dye.darkened(.3))


## A paper flag: two folds down the middle, a fringe cut at the bottom and a
## star of plain paper pasted on both sides.
func _paper(at: Vector3, along: Vector3, wide: float, tall: float, dye: Color, i: int) -> void:
	var turn := _hang(along) * Basis(Vector3.BACK, _rng.randf_range(-.05, .05))
	tall *= _rng.randf_range(.95, 1.06)
	var tilt := _rng.randf_range(-.02, .07)
	var fold := func(u: float) -> float: return .028 * absf(fposmod(u * 2.0 + .5 * (i % 2), 1.0) * 2.0 - 1.0)
	var place := func(u: float, v: float, lift := 0.0) -> Vector3:
		return at + turn * Vector3((u - .5) * wide, .012 - v * tall, fold.call(u) + tilt * v + lift)
	# Six strips; each ends in its own point.
	for k in 6:
		var a := k / 6.0
		var b := (k + 1) / 6.0
		var tip := .97 - .05 * (k % 2)
		var pts := [place.call(a, 0.0), place.call(b, 0.0), place.call(a, .8), place.call(b, .8), place.call((a + b) / 2.0, tip)]
		for side: float in [1.0, -1.0]:
			var n: Vector3 = (pts[2] - pts[0]).cross(pts[1] - pts[0]).normalized() * side
			var top := dye.lightened(.1)
			_face([pts[0], pts[1], pts[2]], [n, n, n], [top, top, dye], PLAIN)
			_face([pts[2], pts[1], pts[3]], [n, n, n], [dye, top, dye], PLAIN)
			_face([pts[2], pts[3], pts[4]], [n, n, n], [dye, dye, dye.darkened(.12)], PLAIN)
	for face: float in [1.0, -1.0]:
		_stitched(func(p: Vector2) -> Vector3: return at + turn * Vector3(p.x, .012 - .41 * tall + p.y, .034 * face + .016 + tilt * .4), turn.z * face, wide * .3, 5, LINEN, Color(0, 0, 0, 0), .45)


## A city banner on an iron arm: gold braid, the bell of Bellhaven, two tails.
func _banner(at: Vector3, wide: float, tall: float, dye: Color, i: int) -> void:
	tall *= _rng.randf_range(.96, 1.05)
	_stick(at + Vector3(-wide * .6, 0, 0), at + Vector3(wide * .6, 0, 0), .035, .035, WOOD, GRAIN, 6)
	for s: float in [-1.0, 1.0]:
		_ball(at + Vector3(wide * .63 * s, 0, 0), .055, BRASS)
		_stick(at + Vector3(wide * .3 * s, .02, 0), at + Vector3(wide * .3 * s, .14, -.42), .018, .022, IRON, PLAIN, 5)
	var phase := i * 1.1
	var place := func(u: float, v: float, lift := 0.0) -> Vector3:
		var tail := v * (tall - .34 * maxf(0.0, 1.0 - absf(u - .5) * 2.0) * smoothstep(.55, 1.0, v))
		return at + Vector3((u - .5) * wide * (1.0 - .05 * v) + .03 * sin(phase + v * 3.0) * v, -.02 - tail, .05 + .06 * sin(TAU * (u * .8 + v * .55) + phase) * v + lift)
	_cloth(6, 6, func(u: float, v: float) -> Vector3: return place.call(u, v),
		func(u: float, v: float) -> Color: return dye.darkened(.05 + .1 * absf(sin(TAU * (u * .8 + v * .55) + phase)) * v))
	for edge: float in [0.0, 1.0]:
		for j in 6:
			var pts := []
			for v: float in [j / 6.0, (j + 1) / 6.0]:
				for inset: float in [.02, .1]:
					pts.append(place.call(absf(edge - inset), v, .008))
			_quad(pts[0], pts[1], pts[2], pts[3], Vector3.BACK, BRASS, PLAIN)
	# The bell, cut from cream felt.
	var bell := [Vector2(-.3, -.3), Vector2(-.2, -.16), Vector2(-.17, .1), Vector2(-.09, .26), Vector2(0, .31), Vector2(.09, .26), Vector2(.17, .1), Vector2(.2, -.16), Vector2(.3, -.3)]
	var on := func(p: Vector2) -> Vector3: return place.call(.5 + p.x, .36 - p.y * wide / tall, .016)
	for k in bell.size() - 1:
		_face([on.call(Vector2(0, -.3)), on.call(bell[k]), on.call(bell[k + 1])], [Vector3.BACK, Vector3.BACK, Vector3.BACK], [LINEN, LINEN, LINEN], WEAVE)
	_ball(on.call(Vector2(0, -.35)), .035, LINEN, Vector3(1, 1, .6), PLAIN, 6)


## A signal flag flying from the halyard at `at`: a linen edge with two
## toggles, the child's colour, and a wave that is never the same twice.
func _signal(at: Vector3, tall: float, dye: Color, i: int) -> void:
	var wide := tall * _rng.randf_range(1.6, 1.74)
	var droop := _rng.randf_range(.05, .13)
	var phase := _rng.randf_range(0, TAU)
	var place := func(u: float, v: float, lift := 0.0) -> Vector3:
		return at + Vector3(-u * wide, -v * tall - droop * u * u * wide, .02 + .085 * sin(phase + u * 5.0 + v * .8) * u + lift)
	_cloth(8, 3, func(u: float, v: float) -> Vector3: return place.call(u, v),
		func(u: float, _v: float) -> Color: return LINEN if u < .1 else dye.darkened(.13 * absf(sin(phase + u * 5.0)) * u))
	for v: float in [.08, .92]:
		_ball(place.call(0.0, v), .032, WOOD, Vector3(1, 1.5, 1), PLAIN, 6)


## A flower or star of `points` cut from cloth, `size` to its tips, `at`
## placing each corner; with a round middle unless `heart` is clear.
func _stitched(at: Callable, n: Vector3, size: float, points: int, ink: Color, heart: Color, waist := .5) -> void:
	var middle: Vector3 = at.call(Vector2.ZERO)
	for k in points * 2:
		var pair := []
		for j: int in [k, k + 1]:
			var a := PI * j / points
			pair.append(at.call(Vector2(sin(a), cos(a)) * size * (1.0 if j % 2 == 0 else waist)))
		_face([middle, pair[0], pair[1]], [n, n, n], [ink, ink, ink], PLAIN)
	if heart.a > 0.0:
		for k in 6:
			var a := TAU * k / 6.0
			var b := TAU * (k + 1) / 6.0
			_face([middle + n * .004, at.call(Vector2(sin(a), cos(a)) * size * .3) + n * .004, at.call(Vector2(sin(b), cos(b)) * size * .3) + n * .004], [n, n, n], [heart, heart, heart], PLAIN)


## Two ends of ribbon tied round a pole.
func _ribbon(at: Vector3, first: Color, second: Color) -> void:
	for k in 2:
		var s := -1.0 if k == 0 else 1.0
		_cloth(2, 5, func(u: float, v: float) -> Vector3: return at + Vector3(s * (.03 + .16 * v) + (u - .5) * .075, -.5 * v, .02 + .035 * sin(v * 5.0 + k)),
			func(_u: float, v: float) -> Color: return (first if k == 0 else second).darkened(.12 * v))
	_ball(at, .045, first, Vector3(1.5, .9, .9))


# --- The book ------------------------------------------------------------------------

## The oak stand: two carved feet, a turned post and a sloping board.
func _stand() -> void:
	for s: float in [-1.0, 1.0]:
		_stick(Vector3(s * .62, .07, 0), Vector3(0, .13, 0), .055, .075, WOOD, GRAIN, 6)
		_stick(Vector3(0, .13, 0), Vector3(0, .07, s * .4), .075, .055, WOOD, GRAIN, 6)
		_ball(Vector3(s * .62, .06, 0), .075, WOOD, Vector3(1.2, .8, 1), GRAIN)
		_ball(Vector3(0, .06, s * .4), .075, WOOD, Vector3(1, .8, 1.2), GRAIN)
		_stick(Vector3(0, .62, 0), Vector3(s * .5, .98, .02), .035, .03, WOOD, GRAIN, 5)
	_stick(Vector3(0, .1, 0), Vector3(0, 1.02, 0), .075, .06, WOOD, GRAIN, 8)
	for y: float in [.3, .56, .9]:
		_ball(Vector3(0, y, 0), .1, WOOD_LIGHT, Vector3(1, .42, 1), GRAIN)


## The open book on `slope`: leather boards, the pages swelling to each side
## of the fold, and what the brothers had already written and painted.
func _book(slope: Transform3D) -> void:
	_slab(slope * Transform3D(Basis.IDENTITY, Vector3(0, 0, -.1)), Vector3(2.02, 1.32, .05), WOOD, GRAIN)
	_slab(slope * Transform3D(Basis.IDENTITY, Vector3(0, -.655, -.03)), Vector3(1.7, .05, .13), WOOD_LIGHT, GRAIN)
	_slab(slope * Transform3D(Basis.IDENTITY, Vector3(0, 0, -.062)), Vector3(1.9, 1.2, .03), Color("7c3a33"), PLAIN)
	for s: float in [-1.0, 1.0]:
		_slab(slope * Transform3D(Basis.IDENTITY, Vector3(s * .465, 0, -.035)), Vector3(.93, 1.16, .03), VELLUM.darkened(.2), PLAIN)
		for t: float in [-1.0, 1.0]:
			_ball(slope * Vector3(s * .93, t * .58, -.04), .034, BRASS, Vector3.ONE, PLAIN, 6)
	for i in 24:
		var u0 := i / 24.0
		var u1 := (i + 1) / 24.0
		var a := (u0 * 2.0 - 1.0) * .935
		var b := (u1 * 2.0 - 1.0) * .935
		var ink := VELLUM.darkened(.42 * exp(-absf(a + b) * 6.0) + .1 * smoothstep(1.5, 1.87, absf(a + b)))
		_quad(slope * Vector3(a, .57, page(a)), slope * Vector3(b, .57, page(b)), slope * Vector3(a, -.57, page(a)), slope * Vector3(b, -.57, page(b)), slope.basis * Vector3(-(page(b) - page(a)) / (b - a), 0, 1), ink, PARCHMENT)
	# Lines of the brothers' writing, never quite the same length.
	for s: float in [-1.0, 1.0]:
		for j in 6:
			var from := s * .435 - .235 + (.17 if s < 0 and j < 2 else 0.0)
			var to := s * .435 + .235 - _rng.randf_range(0, .06) - (.13 if j == 5 else 0.0)
			if s > 0 and j < 3:
				continue # the picture is here
			var y := .235 - j * .092
			while from < to - .02:
				var word := minf(_rng.randf_range(.045, .1), to - from)
				_ink(slope, Vector2(from, y - .012), Vector2(from + word, y + .013), INK)
				from += word + .022
	# A gilded letter, and a small painting of the hills with the sun coming up.
	_ink(slope, Vector2(-.69, .115), Vector2(-.55, .265), Color("b7862d"), .003)
	_ink(slope, Vector2(-.677, .128), Vector2(-.563, .252), Color("3e67a8"), .005)
	for k in 8:
		var a := TAU * k / 8.0
		_mark(slope, Vector2(-.62, .19), .046, a, TAU / 8.0, BRASS, .028, .007)
	_ink(slope, Vector2(.2, .02), Vector2(.67, .285), BRASS.darkened(.12), .004)
	_ink(slope, Vector2(.215, .035), Vector2(.655, .27), Color("93bbdb"), .008)
	for k in 9:
		_mark(slope, Vector2(.52, .15), .075, TAU * k / 9.0, TAU / 9.0, Color("f7cd5a"), 0.0, .011)
	for hill: Array in [[.33, .115, Color("7fae66")], [.55, .095, Color("5c9152")], [.42, .07, Color("9cc06b")]]:
		for k in 6:
			var x0: float = clampf(hill[0] - .15 + .05 * k, .215, .655)
			var x1: float = clampf(hill[0] - .1 + .05 * k, .215, .655)
			var h0: float = .035 + hill[1] * sin(PI * k / 6.0)
			var h1: float = .035 + hill[1] * sin(PI * (k + 1) / 6.0)
			_quad(_on_page(slope, Vector2(x0, h0), .014), _on_page(slope, Vector2(x1, h1), .014), _on_page(slope, Vector2(x0, .035), .014), _on_page(slope, Vector2(x1, .035), .014), slope.basis.z, hill[2], PLAIN)
	# A silk ribbon keeps the place.
	var drop := func(u: float, v: float) -> Vector3: return slope * Vector3(.02 + (u - .5) * .045 + .05 * v, -.5 - .3 * v, .03 + .05 * sin(v * PI))
	_cloth(1, 5, drop, func(_u: float, _v: float) -> Color: return Color("a8323a"))


## How high the page stands at `x` across the open book.
static func page(x: float) -> float:
	var u := absf(x)
	return .062 * sin(PI * pow(clampf(u / .95, 0.0, 1.0), .55)) + .004


static func _on_page(slope: Transform3D, p: Vector2, lift := .004) -> Vector3:
	return slope * Vector3(p.x, p.y, page(p.x) + lift)


func _ink(slope: Transform3D, a: Vector2, b: Vector2, colour: Color, lift := .004) -> void:
	var parts := ceili((b.x - a.x) / .06) # it follows the swell of the page
	for k in parts:
		var x0 := lerpf(a.x, b.x, float(k) / parts)
		var x1 := lerpf(a.x, b.x, (k + 1.0) / parts)
		_quad(_on_page(slope, Vector2(x0, b.y), lift), _on_page(slope, Vector2(x1, b.y), lift), _on_page(slope, Vector2(x0, a.y), lift), _on_page(slope, Vector2(x1, a.y), lift), slope.basis.z, colour, PLAIN)


## One wedge of a painted rosette; `bite` cuts its middle out.
func _mark(slope: Transform3D, middle: Vector2, r: float, a: float, wide: float, colour: Color, bite: float, lift: float) -> void:
	var p := func(angle: float, far: float) -> Vector3: return _on_page(slope, middle + Vector2(sin(angle), cos(angle)) * far, lift)
	_quad(p.call(a, r), p.call(a + wide, r), p.call(a, bite), p.call(a + wide, bite), slope.basis.z, colour, PLAIN)


## The stem of the border, winding from flower to flower with leaves of green
## and gold.
func _vine(slope: Transform3D, around: PackedVector3Array, spots: Array) -> void:
	var beads := Trimmings.walk(around, .055)
	var last := Vector2.INF
	for k in beads.size() + 1:
		var bead: Array = beads[k % beads.size()]
		var way := Vector2(bead[1].x, bead[1].y).normalized()
		var side := Vector2(way.y, -way.x)
		var p := Vector2(bead[0].x, bead[0].y) + side * .017 * sin(k * .95)
		if last != Vector2.INF:
			var across := (p - last).normalized().orthogonal() * .0085
			_quad(_on_page(slope, last - across, .006), _on_page(slope, p - across, .006), _on_page(slope, last + across, .006), _on_page(slope, p + across, .006), slope.basis.z, LEAF, PLAIN)
		if k % 2 == 0:
			var free := true
			for spot: Array in spots:
				free = free and Vector2(spot[0].x, spot[0].y).distance_to(p) > .1
			if free:
				_painted_leaf(slope, p, way.rotated((.9 if k % 4 else -.9)), .062, BRASS if k % 6 == 0 else LEAF_LIGHT)
		last = p


func _painted_leaf(slope: Transform3D, root: Vector2, way: Vector2, size: float, colour: Color) -> void:
	var wide := way.orthogonal() * size * .3
	_quad(_on_page(slope, root, .008), _on_page(slope, root + way * size * .5 + wide, .008), _on_page(slope, root + way * size * .5 - wide, .008), _on_page(slope, root + way * size, .008), slope.basis.z, colour, PLAIN)


func _painted_flower(slope: Transform3D, at: Vector2, r: float, dye: Color, i: int) -> void:
	r *= _rng.randf_range(.94, 1.07)
	var turn := _rng.randf_range(0, TAU)
	for k in 5:
		var a := turn + TAU * k / 5.0
		var way := Vector2(sin(a), cos(a))
		var wide := way.orthogonal()
		# A rounded petal in five strokes, paler at its lip.
		var rim := []
		for j in 6:
			var b := lerpf(-1.25, 1.25, j / 5.0)
			rim.append(at + way * r * (.52 + .48 * cos(b)) + wide * r * .4 * sin(b))
		var middle := _on_page(slope, at + way * r * .12, .011)
		for j in 5:
			_face([middle, _on_page(slope, rim[j], .012), _on_page(slope, rim[j + 1], .012)], [slope.basis.z, slope.basis.z, slope.basis.z], [dye.darkened(.2), dye.lightened(.06), dye.lightened(.06)], PLAIN)
	_ball(_on_page(slope, at, .012), r * .27, BRASS if i % 2 else BRASS.lightened(.15), Vector3(1, 1, 1), PLAIN, 7)


# --- Stone, wood and rope --------------------------------------------------------------

## A worn stone: rounded, a little lopsided, with moss where the rain runs.
func _stone(at: Vector3, size: Vector3, yaw: float, colour: Color, sides: int, moss: float, lean := Vector3.ZERO) -> void:
	var turn := Basis.from_euler(Vector3(lean.x, yaw, lean.z))
	var rings := [[0.0, -1.0], [.66, -.92], [.95, -.5], [1.0, .05], [.92, .55], [.6, .9], [0.0, .98]]
	var bumps := []
	for k in sides:
		bumps.append(Vector2(_rng.randf_range(.88, 1.1), _rng.randf_range(-.1, .1)))
	var p := []
	for ring: Array in rings:
		var line := []
		for k in sides:
			var a := TAU * k / sides
			line.append(turn * (Vector3(cos(a) * ring[0] * bumps[k].x, ring[1] + bumps[k].y * float(ring[0]), sin(a) * ring[0] * bumps[k].x) * size))
		p.append(line)
	var normal := func(v: Vector3) -> Vector3: return (turn * ((turn.inverse() * v) / (size * size))).normalized()
	var stain := func(v: Vector3, n: Vector3) -> Color:
		var damp := clampf(moss * (.35 + .9 * n.y + .5 * sin(v.x * 9.0 + v.z * 7.0 + yaw)), 0.0, moss)
		return colour.darkened(.2 * clampf(-v.y / size.y, 0.0, 1.0)).lerp(MOSS, damp * .75)
	for j in rings.size() - 1:
		for k in sides:
			var m := (k + 1) % sides
			for t: Array in [[p[j][k], p[j + 1][k], p[j][m]], [p[j][m], p[j + 1][k], p[j + 1][m]]]:
				if (t[0] as Vector3).is_equal_approx(t[1]) or (t[0] as Vector3).is_equal_approx(t[2]) or (t[1] as Vector3).is_equal_approx(t[2]):
					continue
				# Half facet, half round: chipped faces with soft edges.
				var flat := ((t[1] - t[0]) as Vector3).cross(t[2] - t[0]).normalized()
				if flat.dot(t[0] + t[1] + t[2]) < 0.0:
					flat = -flat
				var n := []
				var c := []
				for v: Vector3 in t:
					n.append((flat + normal.call(v)).normalized())
					c.append(stain.call(v, n[-1]))
				_face([at + t[0], at + t[1], at + t[2]], n, c, ROCK)


func _stick(a: Vector3, b: Vector3, r0: float, r1: float, colour: Color, touch := PLAIN, sides := 6) -> void:
	var turn := Trimmings.along(b - a)
	for k in sides:
		var u := turn * Vector3(cos(TAU * k / sides), 0, sin(TAU * k / sides))
		var v := turn * Vector3(cos(TAU * (k + 1) / sides), 0, sin(TAU * (k + 1) / sides))
		_face([a + u * r0, a + v * r0, b + u * r1], [u, v, u], [colour, colour, colour], touch)
		_face([b + u * r1, a + v * r0, b + v * r1], [u, v, v], [colour, colour, colour], touch)


## Rope along `line`: light and dark strands by turns.
func _rope(line: PackedVector3Array, r: float) -> void:
	for i in line.size() - 1:
		_stick(line[i], line[i + 1], r, r, ROPE if i % 2 else ROPE.darkened(.1), PLAIN, 5)


func _ball(at: Vector3, r: float, colour: Color, squash := Vector3.ONE, touch := PLAIN, sides := 8) -> void:
	var rows := maxi(sides / 2, 3)
	var p := func(j: int, k: int) -> Vector3:
		var up := PI * j / rows
		var a := TAU * k / sides
		return Vector3(sin(up) * cos(a), cos(up), sin(up) * sin(a))
	for j in rows:
		for k in sides:
			var q := [p.call(j, k), p.call(j, k + 1), p.call(j + 1, k), p.call(j + 1, k + 1)]
			for t: Array in [[0, 1, 2], [2, 1, 3]]:
				if (j == 0 and t[1] == 1 and t[0] == 0) or (j == rows - 1 and t[0] == 2):
					continue
				_face([at + q[t[0]] * squash * r, at + q[t[1]] * squash * r, at + q[t[2]] * squash * r], [q[t[0]], q[t[1]], q[t[2]]], [colour, colour, colour], touch)


## A flat board, its size along the axes of `at`.
func _slab(at: Transform3D, size: Vector3, colour: Color, touch: Vector2) -> void:
	for axis in 3:
		for s: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = s
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = 1.0
			var v := Vector3.ZERO
			v[(axis + 2) % 3] = 1.0
			var h := size / 2.0
			_quad(at * ((n - u - v) * h), at * ((n + u - v) * h), at * ((n - u + v) * h), at * ((n + u + v) * h), at.basis * n, colour if s > 0 else colour.darkened(.1), touch)


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, colour: Color, touch: Vector2) -> void:
	_face([a, b, c], [n, n, n], [colour, colour, colour], touch)
	_face([c, b, d], [n, n, n], [colour, colour, colour], touch)


## One triangle, turned so that it is seen from the side its normals face.
func _face(p: Array, n: Array, c: Array, touch: Vector2) -> void:
	var order := [0, 1, 2]
	if ((p[1] - p[0]) as Vector3).cross(p[2] - p[0]).dot(n[0] + n[1] + n[2]) > 0.0:
		order = [0, 2, 1]
	for i: int in order:
		_st.set_normal((n[i] as Vector3).normalized())
		_st.set_color(c[i])
		_st.set_uv2(touch)
		_st.add_vertex(p[i])
