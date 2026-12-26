extends Control
## What stands in the orchard: one tree, and the arbour for the book. Drawn once
## from the game's own paintings, and drawn again only when a branch comes into
## fruit. The meadow behind it belongs to the page, which stretches it to any
## screen. Nothing here moves or takes a tap.
##
## Everything about the look is in this folder, and nothing about learning is.
## PLACES says where a skill sits; one that isn't listed finds a place of its
## own by how far along its branch it is.

const Art := preload("res://scripts/activity/activity_art.gd")

const LAND := Vector2(2800, 1575)
const FOOT := Vector2(955, 1500)
const PLACES := {
	"math.number.one_by_one": Vector2(960, 1150),
	"math.number.read_numerals": Vector2(705, 1085),
	"math.number.count_out": Vector2(520, 890),
	"math.groups.equal_groups": Vector2(425, 618),
	"math.groups.skip_count": Vector2(515, 345),
	"math.groups.times": Vector2(750, 440),
	"math.groups.times_facts": Vector2(985, 285),
	"math.groups.fair_shares": Vector2(1165, 962),
	"math.groups.left_over": Vector2(905, 745),
	"math.fractions.parts_of_whole": Vector2(1200, 662),
	"math.measure.pour_to_mark": Vector2(1560, 1140),
	"math.fractions.half_quarter": Vector2(1540, 865),
	"math.fractions.compare": Vector2(1400, 395),
}
## Roots of their own stand on their own stem.
const STEMS := {"math.number.one_by_one": FOOT, "math.measure.pour_to_mark": Vector2(1575, 1470)}
const STORIES := [Vector2(1915, 1170), Vector2(2070, 835), Vector2(2275, 1175), Vector2(2465, 830), Vector2(2625, 1170)]
const SHELF := Vector2(2268, 598)
## Where a topic hangs between the tree and the arbour, and the skill its
## garland is tied to.
const TOPICS := {"seeds": [Vector2(1700, 590), "math.groups.fair_shares"], "sea": [Vector2(1740, 920), "math.measure.pour_to_mark"]}
const BEAMS := [675.0, 1306.0]

const BARK := Color("8a5c36")
const BARK_DARK := Color("4f3220")
const BARK_LIGHT := Color("b98a55")
const MIST := Color("dceaf2")
## How much paler a place further along the branch is.
const FAR := 0.42
const LEAF_TINTS := [Color("ffffff"), Color("dff0b8"), Color("c4e39a"), Color("f3f7cf")]

var boughs := [] # [[from, to]]
var looks := {} # skill -> how it stands (orchard_branch.gd)
var places := {} # skill -> Vector2
var garlands := [] # [[PackedVector2Array, tint]]
var vine := PackedVector2Array()
var _puff: GradientTexture2D


func _init() -> void:
	size = LAND
	custom_minimum_size = LAND
	mouse_filter = MOUSE_FILTER_IGNORE


static func place_of(skill: String, map: Curriculum) -> Vector2:
	if PLACES.has(skill):
		return PLACES[skill]
	# A fan above the trunk: further along is higher, and beside its neighbours.
	var turn := fposmod(hash(skill) * 0.000001, 1.0)
	return Vector2(lerpf(420, 1480, turn), clampf(1400.0 - map.depth(skill) * 170.0, 260.0, 1230.0))


func _draw() -> void:
	for skill: String in looks:
		_crown(places.get(skill, FOOT), looks[skill], hash(skill))
	_arbour()
	for garland: Array in garlands:
		_garland(garland[0], garland[1])
	for skill: String in STEMS:
		if looks.has(skill):
			_bough(STEMS[skill], places[skill], 104.0 if STEMS[skill] == FOOT else 50.0, 72.0 if STEMS[skill] == FOOT else 30.0, 0.0, skill)
	for pair: Array in boughs:
		var b: Vector2 = places.get(pair[1], FOOT)
		var high := clampf((1150.0 - b.y) / 860.0, 0.0, 1.0)
		_bough(places.get(pair[0], FOOT), b, lerpf(58, 24, high), lerpf(42, 15, high), FAR if looks.get(pair[1]) == "ahead" else 0.0, pair[0] + pair[1])
	for skill: String in STEMS:
		if looks.has(skill):
			_grass(STEMS[skill], 190.0 if STEMS[skill] == FOOT else 105.0)
	for skill: String in looks:
		_sprig(places.get(skill, FOOT), looks[skill], hash(skill))


# --- The tree -------------------------------------------------------------------------

static func curve(a: Vector2, b: Vector2, lean := 0.0) -> PackedVector2Array:
	var bend := Vector2((b.x - a.x) * 0.12 + lean, (b.y - a.y) * 0.55)
	var c := a + bend
	var d := b - Vector2((b.x - a.x) * 0.30, (b.y - a.y) * 0.30) + Vector2(lean, 0)
	var out := PackedVector2Array()
	for n in 17:
		out.append(a.bezier_interpolate(c, d, b, n / 16.0))
	return out


func _bough(a: Vector2, b: Vector2, from: float, to: float, far: float, seed_words: String) -> void:
	var way := curve(a, b)
	if a.y > 1400: # the foot spreads into the grass
		way = curve(a, b, 10.0)
	for layer: Array in [[4.0, BARK_DARK, 0.0], [0.0, BARK, 0.0], [-0.55, BARK_LIGHT, 0.6]]:
		var left := PackedVector2Array()
		var right := PackedVector2Array()
		for n in way.size():
			var t := n / float(way.size() - 1)
			var along := (way[mini(n + 1, way.size() - 1)] - way[maxi(n - 1, 0)]).normalized()
			var side := along.orthogonal()
			var wide := lerpf(from, to, t) * 0.5
			if a.y > 1400:
				wide += pow(maxf(0.0, 1.0 - t / 0.34), 2.0) * 0.62 * from
			# The light comes from the upper left, whichever way a bough grows.
			var at: Vector2 = way[n] + side * wide * float(layer[2]) * side.dot(Vector2(-0.6, -0.8))
			wide = wide + layer[0] if layer[0] >= 0.0 else wide * -layer[0] * 0.5
			left.append(at + side * wide)
			right.append(at - side * wide)
		var tint := (layer[1] as Color).lerp(MIST, far)
		if layer[0] > 0.0: # smooth edges on every screen
			draw_polyline(left, tint, 3.0, true)
			draw_polyline(right, tint, 3.0, true)
		right.reverse()
		draw_colored_polygon(left + right, tint)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(seed_words)
	if a.y < 1400:
		for n in range(3, way.size() - 2):
			for side: float in [-1.0, 1.0]:
				_leaf(way[n] + Vector2(rng.randf_range(-16, 16), side * rng.randf_range(10, 30)), rng.randf_range(30, 46), rng, far)


## Grass and daisies over the foot of a trunk, so that it grows out of the meadow.
func _grass(at: Vector2, wide: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(at.x)
	for n in 70:
		var x := rng.randf_range(-1.0, 1.0)
		var root := at + Vector2(x * wide, rng.randf_range(-6, 22) - absf(x) * 10.0)
		var tip := root + Vector2(rng.randf_range(-20, 20), -rng.randf_range(34, 74) * (1.15 - absf(x) * 0.5))
		var bend := root.lerp(tip, 0.55) + Vector2(rng.randf_range(-7, 7), 0)
		draw_polyline(PackedVector2Array([root, bend, tip]), [Color("5f8f2e"), Color("7fae3a"), Color("a3c653"), Color("4c7a28")][n % 4], rng.randf_range(4.0, 7.0), true)
	for n in 5:
		var edge := rng.randf_range(20, 32)
		draw_texture_rect(Art.picture("flower_yellow" if n % 2 else "flower_blue"), Rect2(at + Vector2(rng.randf_range(-0.9, 0.9) * wide, rng.randf_range(-24, 14)) - Vector2.ONE * edge / 2.0, Vector2.ONE * edge), false)


## The tree's crown behind a place: a soft green shade with leaves in it. One
## further along keeps all its leaves: it is only paler, as hills are.
func _crown(at: Vector2, look: String, seed_of: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_of
	var far := FAR if look == "ahead" else 0.0
	var shade := Color("6f9a3c").lerp(MIST, far)
	for part: Vector2 in [Vector2(-74, 10), Vector2(70, -26), Vector2(4, 44)]:
		_soft(at + part, Vector2(430, 330), Color(shade, 0.62 - far * 0.35))
	for n in 46:
		# More of them near the middle than at the edge.
		var turn := rng.randf() * TAU
		var out := sqrt(rng.randf_range(0.18, 1.0))
		_leaf(at + Vector2(cos(turn) * 196.0, sin(turn) * 146.0) * out, rng.randf_range(44, 66), rng, far, turn, 0.92 - out * 0.3)


## A few leaves over the bough, so that a place sits in the tree and not on it.
func _sprig(at: Vector2, look: String, seed_of: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_of + 1
	var far := FAR if look == "ahead" else 0.0
	for n in 12:
		var turn := TAU * n / 12.0 + rng.randf_range(-0.2, 0.2)
		_leaf(at + Vector2(cos(turn), sin(turn)) * rng.randf_range(80, 98), rng.randf_range(46, 60), rng, far, turn)
	if look == "ahead":
		for part: Vector2 in [Vector2(-60, 18), Vector2(52, -22), Vector2(6, 44)]:
			_soft(at + part, Vector2(285, 205), Color(MIST.lightened(0.4), 0.5))
	elif look == "fruit":
		for n in 5: # a few small flowers stay among the leaves
			var turn := rng.randf() * TAU
			var wide := rng.randf_range(20, 28)
			draw_texture_rect(Art.picture("flower_yellow" if n % 2 else "flower_red"), Rect2(at + Vector2(cos(turn) * 122, sin(turn) * 104) - Vector2.ONE * wide * 0.5, Vector2.ONE * wide), false)


func _leaf(at: Vector2, long: float, rng: RandomNumberGenerator, far: float, turn := INF, solid := 1.0) -> void:
	var kind := Art.picture(["leaf_bay", "leaf_mint", "leaf_bay", "leaf_sage"][rng.randi() % 4])
	var tint: Color = LEAF_TINTS[rng.randi() % LEAF_TINTS.size()]
	# Pointing outwards, as leaves do.
	var angle := (turn if turn < INF else rng.randf() * TAU) + PI / 2.0 + rng.randf_range(-0.6, 0.6)
	draw_set_transform(at, angle, Vector2.ONE)
	draw_texture_rect(kind, Rect2(Vector2(-long, -long) * 0.5, Vector2(long, long)), false, Color(tint.lerp(MIST, far * 0.75), solid * (1.0 - far * 0.45)))
	draw_set_transform(Vector2.ZERO)


func _soft(at: Vector2, wide: Vector2, tint: Color) -> void:
	if _puff == null:
		_puff = GradientTexture2D.new()
		_puff.width = 96
		_puff.height = 96
		_puff.fill = GradientTexture2D.FILL_RADIAL
		_puff.fill_from = Vector2(0.5, 0.5)
		_puff.fill_to = Vector2(1.0, 0.5)
		_puff.gradient = Gradient.new()
		_puff.gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
		_puff.gradient.colors = PackedColorArray([Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.42), Color(1, 1, 1, 0)])
	draw_texture_rect(_puff, Rect2(at - wide / 2.0, wide), false, tint)


# --- The book's arbour ------------------------------------------------------------------

func _arbour() -> void:
	if vine.size() < 2:
		return
	var left := vine[0].x - 70.0
	var right := minf(vine[vine.size() - 1].x + 140.0, LAND.x - 24.0)
	for x: float in [left, lerpf(left, right, 0.5), right]:
		var post := Rect2(x - 13, BEAMS[0] - 3, 26, 1470 - BEAMS[0])
		draw_rect(post.grow(3), BARK_DARK)
		draw_rect(post, BARK)
		draw_rect(Rect2(x - 9, BEAMS[0] - 3, 6, 1470 - BEAMS[0]), BARK_LIGHT)
	for y: float in BEAMS:
		var beam := Rect2(left - 40, y, right - left + 80, 20)
		draw_rect(beam.grow(3), BARK_DARK)
		draw_rect(beam, BARK)
		draw_rect(Rect2(beam.position + Vector2(0, 3), Vector2(beam.size.x, 5)), BARK_LIGHT)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	draw_polyline(vine, BARK_DARK, 13, true)
	draw_polyline(vine, Color("6f7f3a"), 8, true)
	for n in range(0, vine.size() - 1, 2):
		for side: float in [-1.0, 1.0]:
			_leaf(vine[n] + Vector2(rng.randf_range(-20, 20), side * rng.randf_range(14, 34)), rng.randf_range(38, 58), rng, 0.0)
		if n % 12 == 6:
			var grapes := Art.picture("grapes")
			draw_texture_rect(grapes, Rect2(vine[n] + Vector2(-27, 10), Vector2(54, 54)), false)


# --- Garlands ------------------------------------------------------------------------------

func _garland(way: PackedVector2Array, tint: Color) -> void:
	draw_polyline(way, Color(1, 1, 1, 0.75), 9, true)
	draw_polyline(way, tint, 5, true)
	var walked := 0.0
	var due := 26.0
	var flower := Art.picture("flower_yellow")
	for n in range(1, way.size()):
		walked += way[n].distance_to(way[n - 1])
		if walked >= due:
			due += 62.0
			draw_texture_rect(flower, Rect2(way[n] - Vector2(15, 15), Vector2(30, 30)), false)


static func swag(a: Vector2, b: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var low := (a + b) * 0.5 + Vector2(0, 30 + a.distance_to(b) * 0.06)
	for n in 33:
		var t := n / 32.0
		out.append(a.lerp(low, t).lerp(low.lerp(b, t), t))
	return out
