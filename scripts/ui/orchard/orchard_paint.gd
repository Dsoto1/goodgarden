extends RefCounted
## The strokes the orchard is painted with: boughs, leaves, grass, garlands,
## buds. Each one paints onto the item it is given, from the game's own
## paintings, and only when that item is drawn anew. Nothing here moves.

const Art := preload("res://scripts/activity/activity_art.gd")
const Book := preload("res://scripts/ui/storybook.gd")

const BARK := Color("8a5c36")
const BARK_DARK := Color("4f3220")
const BARK_LIGHT := Color("b98a55")
const MIST := Color("e4f0ea")
## How much paler a place further along is.
const FAR := 0.3
const LEAF_TINTS := [Color("ffffff"), Color("dff0b8"), Color("c4e39a"), Color("f3f7cf")]
const LEAVES := ["leaf_bay", "leaf_mint", "leaf_bay", "leaf_sage"]
const GRASS := [Color("5f8f2e"), Color("7fae3a"), Color("a3c653"), Color("4c7a28")]

static var _puff: GradientTexture2D


## A stamp or a painting by its name.
static func picture(what: String) -> Texture2D:
	var stamp := Icon.stamp(what)
	return stamp if stamp else Art.picture(what)


static func dice(words: Variant) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(words)
	return rng


static func curve(a: Vector2, b: Vector2, lean := 0.0) -> PackedVector2Array:
	var bend := Vector2((b.x - a.x) * 0.12 + lean, (b.y - a.y) * 0.55)
	var c := a + bend
	var d := b - Vector2((b.x - a.x) * 0.30, (b.y - a.y) * 0.30) + Vector2(lean, 0)
	var out := PackedVector2Array()
	for n in 17:
		out.append(a.bezier_interpolate(c, d, b, n / 16.0))
	return out


## `foot` is a bough that rises from the ground and spreads into the grass.
static func bough(ci: CanvasItem, a: Vector2, b: Vector2, from: float, to: float, far: float, foot: bool, rng: RandomNumberGenerator) -> void:
	var way := curve(a, b, 10.0 if foot else 0.0)
	for layer: Array in [[4.0, BARK_DARK, 0.0], [0.0, BARK, 0.0], [-0.55, BARK_LIGHT, 0.6]]:
		var left := PackedVector2Array()
		var right := PackedVector2Array()
		for n in way.size():
			var t := n / float(way.size() - 1)
			var along := (way[mini(n + 1, way.size() - 1)] - way[maxi(n - 1, 0)]).normalized()
			var side := along.orthogonal()
			var wide := lerpf(from, to, t) * 0.5
			if foot:
				wide += pow(maxf(0.0, 1.0 - t / 0.34), 2.0) * 0.62 * from
			# The light comes from the upper left, whichever way a bough grows.
			var at: Vector2 = way[n] + side * wide * float(layer[2]) * side.dot(Vector2(-0.6, -0.8))
			wide = wide + layer[0] if layer[0] >= 0.0 else wide * -layer[0] * 0.5
			left.append(at + side * wide)
			right.append(at - side * wide)
		var tint := (layer[1] as Color).lerp(MIST, far)
		if layer[0] > 0.0: # smooth edges on every screen
			ci.draw_polyline(left, tint, 3.0, true)
			ci.draw_polyline(right, tint, 3.0, true)
		right.reverse()
		ci.draw_colored_polygon(left + right, tint)
	if not foot:
		for n in range(4, way.size() - 2, 2):
			for side: float in [-1.0, 1.0]:
				leaf(ci, way[n] + Vector2(rng.randf_range(-16, 16), side * rng.randf_range(10, 30)), rng.randf_range(34, 50), rng, far)


static func leaf(ci: CanvasItem, at: Vector2, long: float, rng: RandomNumberGenerator, far := 0.0, turn := INF, solid := 1.0) -> void:
	var tint: Color = LEAF_TINTS[rng.randi() % LEAF_TINTS.size()]
	# Pointing outwards, as leaves do.
	var angle := (turn if turn < INF else rng.randf() * TAU) + PI / 2.0 + rng.randf_range(-0.6, 0.6)
	ci.draw_set_transform(at, angle, Vector2.ONE)
	ci.draw_texture_rect(Art.picture(LEAVES[rng.randi() % 4]), Rect2(Vector2(-long, -long) * 0.5, Vector2(long, long)), false, Color(tint.lerp(MIST, far * 0.75), solid * (1.0 - far * 0.45)))
	ci.draw_set_transform(Vector2.ZERO)


## The crown behind a place: a soft green shade with leaves in it.
static func crown(ci: CanvasItem, at: Vector2, far: float, rng: RandomNumberGenerator) -> void:
	var shade := Color("6f9a3c").lerp(MIST, far)
	for part: Vector2 in [Vector2(-60, 10), Vector2(56, -26), Vector2(4, 40)]:
		soft(ci, at + part, Vector2(400, 310), Color(shade, 0.62 - far * 0.35))
	for n in 26:
		# More of them near the middle than at the edge.
		var turn := rng.randf() * TAU
		var out := sqrt(rng.randf_range(0.2, 1.0))
		leaf(ci, at + Vector2(cos(turn) * 176.0, sin(turn) * 136.0) * out, rng.randf_range(54, 80), rng, far, turn, 0.92 - out * 0.3)


static func soft(ci: CanvasItem, at: Vector2, wide: Vector2, tint: Color) -> void:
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
	ci.draw_texture_rect(_puff, Rect2(at - wide / 2.0, wide), false, tint)


## Grass and daisies over the foot of a trunk, so that it grows out of the meadow.
static func grass(ci: CanvasItem, at: Vector2, wide: float, rng: RandomNumberGenerator, blades := 44) -> void:
	for n in blades:
		var x := rng.randf_range(-1.0, 1.0)
		var root := at + Vector2(x * wide, rng.randf_range(-6, 22) - absf(x) * 10.0)
		var tip := root + Vector2(rng.randf_range(-20, 20), -rng.randf_range(34, 74) * (1.15 - absf(x) * 0.5))
		var bend := root.lerp(tip, 0.55) + Vector2(rng.randf_range(-7, 7), 0)
		ci.draw_polyline(PackedVector2Array([root, bend, tip]), GRASS[n % 4], rng.randf_range(4.0, 7.0), true)
	for n in 4:
		stamp(ci, "flower_yellow" if n % 2 else "flower_blue", at + Vector2(rng.randf_range(-0.9, 0.9) * wide, rng.randf_range(-24, 14)), rng.randf_range(20, 32))


static func stamp(ci: CanvasItem, what: String, at: Vector2, edge: float, tint := Color.WHITE) -> void:
	Art.paint(ci, picture(what), Rect2(at - Vector2.ONE * edge / 2.0, Vector2.ONE * edge), tint)


## A closed flower on its stalk, pointing where `way` does.
static func bud(ci: CanvasItem, at: Vector2, way: float, long: float) -> void:
	ci.draw_set_transform(at, way + PI / 2.0, Vector2.ONE * long / 30.0)
	ci.draw_polyline(PackedVector2Array([Vector2(0, 16), Vector2(0, 2)]), Color("6f8f3a"), 3.4, true)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-7.5, 1), Vector2(-7, -8), Vector2(-3, -15), Vector2(0, -18), Vector2(3, -15), Vector2(7, -8), Vector2(7.5, 1), Vector2(0, 6)]), Color("f0a9b8"))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-3, -15), Vector2(0, -18), Vector2(1, -10), Vector2(-1, 0), Vector2(-5, 0), Vector2(-6, -7)]), Color("ffd6dc"))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-8.5, -2), Vector2(-4, 1), Vector2(0, -6), Vector2(4, 1), Vector2(8.5, -2), Vector2(5, 8), Vector2(-5, 8)]), Color("7da142"))
	ci.draw_set_transform(Vector2.ZERO)


static func swag(a: Vector2, b: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var low := (a + b) * 0.5 + Vector2(0, 30 + a.distance_to(b) * 0.06)
	for n in 25:
		var t := n / 24.0
		out.append(a.lerp(low, t).lerp(low.lerp(b, t), t))
	return out


## A line with a small flower every so often.
static func garland(ci: CanvasItem, way: PackedVector2Array, tint: Color, flower := "flower_yellow", every := 62.0, wide := 5.0) -> void:
	ci.draw_polyline(way, Color(1, 1, 1, 0.6), wide + 3.0, true)
	ci.draw_polyline(way, tint, wide, true)
	var walked := 0.0
	var due := every * 0.5
	for n in range(1, way.size()):
		var step := way[n].distance_to(way[n - 1])
		while due <= walked + step:
			stamp(ci, flower, way[n - 1].lerp(way[n], (due - walked) / step), 26.0)
			due += every
		walked += step


## A ribbon tied in a bow, for a whole piece of learning finished.
static func bow(ci: CanvasItem, at: Vector2, wide: float, tint: Color) -> void:
	var dark := tint.darkened(0.28)
	ci.draw_set_transform(at, 0.0, Vector2.ONE * wide / 100.0)
	for side: float in [-1.0, 1.0]:
		ci.draw_colored_polygon(PackedVector2Array([Vector2(0, 4), Vector2(side * 12, 4), Vector2(side * 40, 64), Vector2(side * 26, 60), Vector2(side * 20, 72)]), dark)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(side * 24, -25), Vector2(side * 46, -27), Vector2(side * 51, -4), Vector2(side * 45, 18), Vector2(side * 24, 16)]), tint)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(side * 8, -3), Vector2(side * 30, -14), Vector2(side * 40, -5), Vector2(side * 30, 7)]), dark)
		ci.draw_polyline(PackedVector2Array([Vector2(side * 6, -8), Vector2(side * 25, -23), Vector2(side * 44, -25)]), tint.lightened(0.35), 2.5, true)
	ci.draw_circle(Vector2.ZERO, 11.5, dark, true, -1, true)
	ci.draw_circle(Vector2(-0.8, -0.8), 9.5, tint.lightened(0.1), true, -1, true)
	ci.draw_set_transform(Vector2.ZERO)


## A plate of wood with words on it, its middle at `at`.
static func name_board(ci: CanvasItem, at: Vector2, words: String, points: int, most: float) -> void:
	var font := UiStyle.font()
	var how := TextServer.BREAK_WORD_BOUND | TextServer.BREAK_MANDATORY
	var wide := minf(font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x + 8.0, most - 40.0)
	var lines := maxi(1, roundi(font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_CENTER, wide, points, -1, how).y / font.get_height(points)))
	var box := Rect2(at - Vector2(wide / 2.0 + 18.0, 0), Vector2(wide + 36.0, lines * points * 1.36 + 14.0))
	box.position.y -= box.size.y / 2.0
	var board := StyleBoxFlat.new()
	board.bg_color = Color("a87443")
	board.border_color = Color("5a3a22")
	board.set_border_width_all(4)
	board.set_corner_radius_all(12)
	board.shadow_color = Color(0.15, 0.09, 0.04, 0.3)
	board.shadow_size = 5
	ci.draw_style_box(board, box)
	ci.draw_multiline_string(font, box.position + Vector2(18, 7 + font.get_ascent(points) - (font.get_height(points) - points * 1.36) / 2.0), words, HORIZONTAL_ALIGNMENT_CENTER, wide, points, -1, Color("fff6df"), how)
