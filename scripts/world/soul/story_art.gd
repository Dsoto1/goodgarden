extends Trimmings
## The small things the villagers' stories are told with: plants at every age,
## loaves, sawn timber, shingles. All of it goes into the one painted mesh a
## story draws (Trimmings), so a whole border in flower is a single draw and
## winter's snow lies on it by itself.

const SOIL := Color("5b4030")
const SOIL_DARK := Color("46301f")
const STONE := Color("aeb0a8")
const STONE_DARK := Color("8b8d86")
const MOSS := Color("7a9a52")
const STRAW := Color("dcc277")
const DRY := Color("b09a5c")
const DRY_DARK := Color("8a7446")
const STEM := Color("4f8a3d")
const LEAF := Color("63a64c")
const LEAF_DARK := Color("3f7c3b")
const LEAF_PALE := Color("8fc46a")
const RUSSET := Color("b5622e")
const BRAMBLE := Color("5c4636")
const SEED := Color("6e5236")
const CLAY := Color("bb6a41")
const CRUST := Color("d39a4a")
const CRUST_PALE := Color("e6c48a")
const CRUST_DARK := Color("a2642a")
const FLOUR := Color("f6efdf")
const WHEAT_GREEN := Color("86b552")
const WHEAT_GOLD := Color("e3ba52")
const TIMBER := Color("c79a62") # fresh sawn
const TIMBER_PALE := Color("dfbd87")
const TIMBER_OLD := Color("94704c")
const BARK := Color("6b4c36")
const SHINGLE := Color("9b5a3c")
const SHINGLE_DARK := Color("7e4530")
const SLATE := Color("474d57")
const CHALK := Color("eef1ea")
const ROPE := Color("c9ab77")
const TWINE := Color("e8dcb8")
const QUILT_BLUE := Color("4f79b8")
const QUILT_RED := Color("c5503f")
const PETAL := {
	"pink": Color("ef8fb0"), "blue": Color("5f8fe0"), "red": Color("d9433b"),
	"white": Color("fbf8ee"), "gold": Color("f2c23e"), "purple": Color("8f6cc9"),
	"orange": Color("ee8a3a"),
}

var _rng := RandomNumberGenerator.new()


func seeded(value: int) -> void:
	_rng.seed = value


func rand(from := 0.0, to := 1.0) -> float:
	return _rng.randf_range(from, to)


## A squared timber from `a` to `b`, `wide` across and `deep` the other way.
func beam(a: Vector3, b: Vector3, wide: float, deep: float, colour: Color, snow := 0.0, roll := 0.0) -> void:
	var turn := along(b - a) * Basis(Vector3.UP, roll)
	box((a + b) / 2.0, Vector3(wide, a.distance_to(b), deep), colour, turn, snow)


## A board lying flat between `a` and `b` (its face up), `wide` across.
func plank(a: Vector3, b: Vector3, wide: float, thick: float, colour: Color, snow := 0.0) -> void:
	var way := (b - a).normalized()
	var side := way.cross(Vector3.UP).normalized()
	var turn := Basis(side, side.cross(way), way * -1.0)
	box((a + b) / 2.0, Vector3(wide, thick, a.distance_to(b)), colour, turn, snow)


# --- Growing things -----------------------------------------------------------

## A clump of blades or leaves, `h` tall.
func tuft(at: Vector3, h: float, colour: Color, blades := 5, spread := 0.07, snow := 0.0) -> void:
	for i in blades:
		var a := i * TAU / blades + rand(-0.4, 0.4)
		var out := Vector3(cos(a), 0, sin(a)) * spread * rand(0.5, 1.2)
		stick(at + out * 0.3, at + out * 1.6 + Vector3.UP * h * rand(0.7, 1.0), 0.024, colour, 0.15, snow, 4)


## Two seed leaves just out of the soil.
func sprout(at: Vector3, size := 1.0) -> void:
	var yaw := rand(0, TAU)
	stick(at, at + Vector3.UP * 0.05 * size, 0.008 * size, LEAF_PALE, 1.0, 0.0, 4)
	for s: float in [-1.0, 1.0]:
		var out := Vector3(cos(yaw), 0, sin(yaw)) * s * 0.035 * size
		ball(at + out + Vector3.UP * 0.055 * size, 0.03 * size, LEAF_PALE, Vector3(1.0, 0.35, 0.6), 0.0, Basis(Vector3.UP, -yaw), 6)


## A mound of leaves, the body of a young or bushy plant.
func mound(at: Vector3, r: float, colour: Color, snow := 0.0) -> void:
	ball(at + Vector3.UP * r * 0.45, r, colour, Vector3(1.0, 0.62, 1.0), snow, Basis(Vector3.UP, rand(0, TAU)), 6)
	for i in 2:
		var a := i * PI + rand(0, 1.6)
		ball(at + Vector3(cos(a) * r * 0.75, r * 0.28, sin(a) * r * 0.75), r * 0.5, colour.lightened(0.08), Vector3(1.0, 0.5, 1.0), snow, Basis.IDENTITY, 5)


## One flower on a stem: a round face of petals with a heart.
func daisy(at: Vector3, h: float, petal: Color, heart := GOLD, size := 0.075, snow := 0.0) -> void:
	var lean := Vector3(rand(-0.05, 0.05), 0, rand(-0.02, 0.07))
	var top := at + lean + Vector3.UP * h
	stick(at, top, 0.014, STEM, 0.7, 0.0, 4)
	var face := Basis(Vector3.RIGHT, -0.5 + rand(-0.2, 0.2)) * Basis(Vector3.UP, rand(0, TAU))
	ball(top, size, petal, Vector3(1.0, 0.3, 1.0), snow, face, 6)
	ball(top + face.y * size * 0.24, size * 0.42, heart, Vector3(1.0, 0.6, 1.0), 0.0, face, 5)
	if h > 0.3:
		ball(at.lerp(top, 0.4) + Vector3(0.03, 0, 0.02), 0.04, LEAF, Vector3(1.0, 0.3, 0.55), 0.0, Basis(Vector3.UP, rand(0, TAU)), 5)


## A cup of petals: a poppy, a tulip, a crocus.
func cup(at: Vector3, h: float, petal: Color, size := 0.055) -> void:
	var top := at + Vector3(rand(-0.04, 0.04), h, rand(-0.02, 0.05))
	stick(at, top, 0.01, STEM, 0.7, 0.0, 4)
	ball(top, size, petal, Vector3(1.0, 0.82, 1.0), 0.0, Basis.IDENTITY, 7)
	ball(top + Vector3.UP * size * 0.5, size * 0.5, petal.darkened(0.3), Vector3(1.0, 0.4, 1.0), 0.0, Basis.IDENTITY, 6)


## A tall spire of bells: foxglove, lupin, hollyhock.
func spire(at: Vector3, h: float, petal: Color, snow := 0.0) -> void:
	var top := at + Vector3(rand(-0.05, 0.05), h, rand(-0.03, 0.03))
	stick(at, top, 0.014, STEM, 0.5, 0.0, 5)
	var bells := 6
	for i in bells:
		var t := 0.36 + 0.62 * i / (bells - 1.0)
		var r := lerpf(0.066, 0.026, float(i) / (bells - 1.0))
		var a := i * 2.4
		ball(at.lerp(top, t) + Vector3(cos(a), 0, sin(a)) * r * 0.6, r, petal.lightened(0.12 * (i % 2)), Vector3(1.0, 1.15, 1.0), snow, Basis.IDENTITY, 5)
	for i in 3:
		var a := i * 2.1 + rand(0, 1.0)
		ball(at + Vector3(cos(a) * 0.07, 0.06 + i * 0.05, sin(a) * 0.07), 0.07, LEAF_DARK, Vector3(1.0, 0.3, 0.6), 0.0, Basis(Vector3.UP, -a), 5)


## A flat head of many tiny flowers: yarrow, cow parsley.
func umbel(at: Vector3, h: float, petal: Color, snow := 0.0) -> void:
	var top := at + Vector3(rand(-0.04, 0.04), h, rand(-0.02, 0.04))
	stick(at, top - Vector3.UP * 0.05, 0.011, STEM, 0.8, 0.0, 4)
	for i in 4:
		var a := i * TAU / 4.0 + rand(0, 1.0)
		var head := top + Vector3(cos(a) * 0.06, rand(-0.012, 0.012), sin(a) * 0.06)
		stick(top - Vector3.UP * 0.05, head, 0.007, STEM, 1.0, 0.0, 4)
		ball(head, 0.066, petal, Vector3(1.0, 0.3, 1.0), snow, Basis.IDENTITY, 6)


## What is left standing for the birds: a dry stalk and its head of seed.
func seed_head(at: Vector3, h: float, snow := 0.85) -> void:
	var top := at + Vector3(rand(-0.05, 0.05), h, rand(-0.03, 0.03))
	stick(at, top, 0.01, DRY_DARK, 0.7, 0.0, 4)
	ball(top, 0.038, SEED, Vector3(1.0, 1.1, 1.0), snow, Basis.IDENTITY, 6)


## A half-buried stone.
func stone(at: Vector3, r: float, squash := Vector3(1.0, 0.6, 0.8), yaw := 0.0, colour := STONE, snow := 0.85) -> void:
	ball(at, r, colour, squash, snow, Basis(Vector3.UP, yaw), 7)


## A little stake with a tag, where something has been sown.
func marker(at: Vector3, h := 0.2, tag := CREAM, lean := 0.0) -> void:
	var top := at + Vector3(lean, h, 0)
	stick(at, top, 0.01, TIMBER_OLD, 1.0, 0.0, 4)
	box(top + Vector3(0, -0.035, 0.012), Vector3(0.075, 0.05, 0.012), tag, Basis(Vector3.BACK, -lean * 3.0), 0.5)


## A flowerpot. `tipped` lays it on its side.
func pot(at: Vector3, r := 0.1, tipped := false) -> void:
	var up := Vector3(0.94, 0.34, 0.1).normalized() if tipped else Vector3.UP
	var foot := at + (Vector3.UP * r * 0.85 if tipped else Vector3.ZERO)
	stick(foot + up * r * 1.5, foot, r, CLAY, 0.72, 0.4, 9)
	stick(foot + up * r * 1.5, foot + up * r * 1.25, r * 1.1, CLAY.lightened(0.08), 1.0, 0.6, 9)


# --- Bread and grain ----------------------------------------------------------

## A round or long loaf with its slashes. `flat` is a first try that did not
## rise; `dark` one left in too long.
func loaf(at: Vector3, size: float, yaw := 0.0, long := false, colour := CRUST, flat := 1.0, lean := 0.0) -> void:
	var turn := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, lean)
	var shape := Vector3(1.55, 0.62 * flat, 0.86) if long else Vector3(1.0, 0.68 * flat, 1.0)
	ball(at + Vector3.UP * size * shape.y * 0.82, size, colour, shape, 0.0, turn, 10)
	for i in (3 if long else 2):
		var x := (i - (1.0 if long else 0.5)) * size * 0.56
		var cut := at + turn * Vector3(x, size * shape.y * 1.72 - absf(x) * 0.16, 0)
		box(cut, Vector3(size * 0.09, size * 0.05, size * (0.9 if long else 1.1)), colour.lightened(0.42), turn * Basis(Vector3.UP, 0.45))


## A plaited loaf: three strands crossing.
func plait(at: Vector3, length: float, yaw := 0.0, colour := CRUST) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var knots := 5
	for i in knots:
		var t := (i - (knots - 1) / 2.0) / knots
		var r := length * 0.16 * (1.0 - 1.3 * t * t)
		var side := 1.0 if i % 2 == 0 else -1.0
		ball(at + turn * Vector3(t * length, r * 0.8, side * r * 0.3), r, colour.lightened(0.05 * (i % 2)), Vector3(1.25, 0.8, 1.05), 0.0, turn * Basis(Vector3.UP, side * 0.6), 8)


## The harvest loaf itself: a sheaf of wheat made of bread, lying on a board.
func harvest_loaf(at: Vector3, size: float, yaw := 0.0, colour := CRUST) -> void:
	var turn := Basis(Vector3.UP, yaw)
	# The stalks, bound in the middle, fanning to the ears.
	for i in 7:
		var f := (i - 3) / 3.0
		var foot := at + turn * Vector3(f * size * 0.16, size * 0.05, size * 0.5)
		var head := at + turn * Vector3(f * size * 0.5, size * 0.06, -size * 0.18)
		stick(foot, head, size * 0.045, colour.lightened(0.1), 1.0, 0.0, 5)
		for k in 3:
			var ear := head + turn * Vector3(f * size * 0.07 * k, size * 0.01, -size * (0.06 + 0.1 * k))
			ball(ear, size * 0.075, colour.darkened(0.06 * k), Vector3(0.8, 0.62, 1.25), 0.0, turn * Basis(Vector3.UP, -f * 0.5), 6)
	# The band, and the little bread mouse every harvest loaf hides.
	box(at + turn * Vector3(0, size * 0.09, size * 0.24), Vector3(size * 0.5, size * 0.06, size * 0.1), colour.darkened(0.18), turn)
	ball(at + turn * Vector3(size * 0.3, size * 0.1, size * 0.36), size * 0.06, colour.darkened(0.1), Vector3(1.0, 0.8, 1.5), 0.0, turn, 6)


## One stalk of wheat. `ripe` runs 0 (green blade) to 1 (bowed gold ear).
func wheat(at: Vector3, h: float, ripe: float, ear := true, snow := 0.0) -> void:
	var colour := WHEAT_GREEN.lerp(WHEAT_GOLD, ripe)
	var bow := Vector3(rand(-0.03, 0.03), 0, rand(-0.03, 0.03)) + Vector3(0.05, 0, 0.03) * ripe
	var top := at + bow + Vector3.UP * h
	stick(at, top, 0.008, colour, 0.8, snow, 4)
	if ear:
		ball(top + bow * 0.5 + Vector3.UP * 0.035, 0.03, colour.lightened(0.06), Vector3(0.55, 1.8, 0.55), snow, Basis(Vector3.BACK, -bow.x * 6.0), 5)
	else:
		ball(at.lerp(top, 0.7) + Vector3(0.02, 0, 0), 0.04, colour, Vector3(0.3, 1.2, 0.8), snow, Basis(Vector3.UP, rand(0, TAU)), 5)


## Cut wheat tied round the middle, standing or hung by its band.
func sheaf(at: Vector3, h: float, turn := Basis.IDENTITY, colour := WHEAT_GOLD, snow := 0.0) -> void:
	for i in 9:
		var a := i * TAU / 9.0
		var foot := Vector3(cos(a), 0, sin(a)) * h * 0.2
		var head := Vector3(cos(a + 0.5), 0, sin(a + 0.5)) * h * 0.24 + Vector3.UP * h
		stick(at + turn * foot, at + turn * head, h * 0.022, colour, 1.0, snow, 4)
		ball(at + turn * (head + Vector3.UP * h * 0.06), h * 0.05, colour.lightened(0.05), Vector3(0.6, 1.7, 0.6), snow, turn, 5)
	stick(at + turn * Vector3(0, h * 0.42, 0), at + turn * Vector3(0, h * 0.5, 0), h * 0.12, TWINE, 1.0, 0.0, 8)


## A sack tied at the neck, standing.
func sack(at: Vector3, size: float, colour := FLOUR, band := RED) -> void:
	ball(at + Vector3.UP * size * 0.5, size * 0.42, colour, Vector3(1.0, 1.25, 0.86), 0.0, Basis.IDENTITY, 10)
	stick(at + Vector3.UP * size * 0.92, at + Vector3.UP * size * 1.12, size * 0.14, colour, 1.5, 0.0, 8)
	stick(at + Vector3.UP * size * 0.9, at + Vector3.UP * size * 0.96, size * 0.15, band, 1.0, 0.0, 8)


# --- Timber -------------------------------------------------------------------

## Rows of shingles on one slope of a roof: from `eave` (its middle, at the
## lower edge) up the slope `rise`, `width` across along `across`.
func shingles(eave: Vector3, rise: Vector3, across: Vector3, width: float, rows: int, snow := 0.9) -> void:
	var up := rise.normalized()
	var side := across.normalized()
	var out := side.cross(up).normalized()
	if out.y < 0.0:
		out = -out
	var step := rise.length() / rows
	var turn := Basis(side, out, side.cross(out))
	for row in rows:
		var count := int(width / 0.2)
		var w := width / count
		for i in count + (row % 2):
			var x := (i + 0.5 - (count + (row % 2)) / 2.0) * w
			if absf(x) > width / 2.0 + 0.02:
				continue
			var at := eave + up * (row + 0.5) * step + side * x + out * (0.025 + 0.004 * ((i + row) % 3))
			var tone := SHINGLE if (i * 7 + row * 3) % 4 else SHINGLE_DARK
			box(at, Vector3(w * 0.94, 0.03, step * 1.3), tone.lightened(0.05 * ((i + row) % 2)), turn * Basis(Vector3.RIGHT, 0.09), snow)


## A rope hanging from `a` to `b` with a little sag.
func rope(a: Vector3, b: Vector3, sag := 0.05, r := 0.012, colour := ROPE) -> void:
	var points := swag(a, b, sag, 6)
	for i in points.size() - 1:
		stick(points[i], points[i + 1], r, colour, 1.0, 0.0, 4)
