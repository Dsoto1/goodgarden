class_name PieceArt
extends RefCounted
## Draws every manipulative and its matching outline ("shadow") from code, so
## pieces and outlines always agree. Shapes are distinct in silhouette, not
## only in colour, so matching never depends on colour vision alone.

const OUTLINE := Color(0.25, 0.18, 0.12, 0.55)
const INK := Color("3b3430")
## Every "shape" a story figure may have ("" is the plain peg figure). Keep in
## step with _figure() and _parable_shape(); the content validator checks
## stories against this list.
const FIGURE_SHAPES := ["", "child", "angel", "donkey", "building", "seed", "sprout", "bush", "bird", "flour", "leaven", "sheep", "flock", "dough", "loaves", "fish", "crowd", "baskets", "net", "boat", "light", "sky", "tree", "sun", "moon", "fishes", "animals", "pairs", "ark", "waves", "dove", "rainbow", "manger", "wheat", "stone_round", "coins", "pigs", "feast", "short"]


## Draws `kind` filling `r` (for samples pinned to a bin or label).
static func draw_at(ci: CanvasItem, kind: String, r: Rect2, outline := false) -> void:
	ci.draw_set_transform(r.position)
	draw(ci, kind, r.size, outline)
	ci.draw_set_transform(Vector2.ZERO)


## Pieces photographed from the 3D food models (tools/piece_sprites.tscn), so
## the bread and fish on a board look like the ones on the market stall.
const SPRITES := "res://assets/pieces/%s.png"
static var _sprites := {}


static func sprite(kind: String) -> Texture2D:
	if not _sprites.has(kind):
		var path := SPRITES % kind
		_sprites[kind] = load(path) if ResourceLoader.exists(path) else null
	return _sprites[kind]


static func draw(ci: CanvasItem, kind: String, size: Vector2, outline: bool, data: Dictionary = {}) -> void:
	var c := size / 2.0
	var tex := sprite(kind)
	if tex:
		# The picture fills the piece's place, keeping its shape; as an outline
		# it is the piece's own soft shadow, so piece and place always agree.
		var fit := minf(size.x / tex.get_width(), size.y / tex.get_height()) * 1.2
		var drawn := Vector2(tex.get_width(), tex.get_height()) * fit
		ci.draw_texture_rect(tex, Rect2(c - drawn / 2.0, drawn), false, Color(0.36, 0.26, 0.17, 0.4) if outline else Color.WHITE)
		return
	if kind.begins_with("figure:"):
		_figure(ci, size, outline, data, kind.trim_prefix("figure:"))
		return
	if kind.begins_with("letter:"):
		_letter_tile(ci, kind.substr(7), size, outline)
		return
	if kind.begins_with("word:"):
		_word_card(ci, kind.substr(5), size, outline, data)
		return
	if kind.begins_with("card_icon:"):
		# A picture card showing a step of some work, drawn from the icon set.
		var r := Rect2(Vector2(4, 4), size - Vector2(8, 8))
		if outline:
			LiteracyArt.blank(ci, r)
		else:
			LiteracyArt.picture(ci, kind.substr(10), r, false, str(data.get("label", "")))
		return
	if kind.begins_with("card_plank_"):
		# A plank stood on end on a card; plank N is N steps tall (1 to 8).
		var steps := int(kind.substr(11))
		_shape(ci, _rect(Rect2(Vector2(4, 4), size - Vector2(8, 8))), Color("fbf3dc"), outline)
		if not outline:
			var ground := size.y - 14
			var h := (size.y - 30) * steps / 8.0
			ci.draw_rect(Rect2(c.x - 13, ground - h, 26, h), Color("c79a62"))
			ci.draw_rect(Rect2(c.x - 13, ground - h, 26, h), Color("8a5a3a"), false, 2.0)
			for k in steps:
				ci.draw_line(Vector2(c.x - 13, ground - h + h * (k + 0.5) / steps), Vector2(c.x - 4, ground - h + h * (k + 0.5) / steps), Color("a8733e"), 1.0)
			ci.draw_line(Vector2(10, ground), Vector2(size.x - 10, ground), Color("8a6446"), 3.0)
		return
	if kind.begins_with("coin:"):
		# A coin with its value stamped on it: copper 1s, silver 2s, gold 5s.
		var value := kind.substr(5)
		var metal: Color = {"1": Color("c98a4e"), "2": Color("c9ccd1"), "5": Color("e0b64c")}.get(value, Color("e0b64c"))
		_shape(ci, _ellipse(c, c * 0.92, 18), metal, outline)
		if not outline:
			ci.draw_arc(c, size.x * 0.36, 0, TAU, 20, metal.darkened(0.25), 2.0)
			BoardArt.coin_stamp(ci, c, size.y, value)
		return
	# A robin or a sheep as a piece of its own, drawn like the story figures' ones.
	if kind in ["bird", "sheep"]:
		_parable_shape(ci, kind, size, size.y, outline, Color("9a6b4a"))
		return
	match kind:
		"sheaf":
			# A bundle of wheat stalks tied round the middle, ears at the top.
			if outline:
				ci.draw_rect(Rect2(c.x - size.x * 0.2, size.y * 0.1, size.x * 0.4, size.y * 0.8), OUTLINE, false, 2.0)
			else:
				for k in 7:
					var dx := (k - 3) * size.x * 0.05
					ci.draw_line(Vector2(c.x + dx * 0.5, size.y * 0.9), Vector2(c.x + dx * 1.6, size.y * 0.28), Color("c9a23a"), 2.5)
					ci.draw_colored_polygon(_ellipse(Vector2(c.x + dx * 1.7, size.y * 0.2), Vector2(size.x * 0.05, size.y * 0.1), 8), Color("e0b64c"))
				ci.draw_rect(Rect2(c.x - size.x * 0.16, size.y * 0.55, size.x * 0.32, size.y * 0.07), Color("8a5a3a"))
		"shell":
			# A scallop shell: a fan with ridges.
			var fan := PackedVector2Array([Vector2(c.x, size.y * 0.85)])
			for k in 13:
				var a := PI + PI * k / 12.0
				fan.append(Vector2(c.x + cos(a) * size.x * 0.4, size.y * 0.62 + sin(a) * size.y * 0.45))
			_shape(ci, fan, Color("f1d3c0"), outline)
			if not outline:
				for k in 5:
					var a := PI + PI * (k + 1) / 6.0
					ci.draw_line(Vector2(c.x, size.y * 0.85), Vector2(c.x + cos(a) * size.x * 0.38, size.y * 0.62 + sin(a) * size.y * 0.42), Color("d9a48a"), 1.5)
		"crab":
			# A red crab: round body, eyes on stalks, claws and legs.
			if not outline:
				for side: float in [-1.0, 1.0]:
					for k in 3:
						ci.draw_line(c + Vector2(side * size.x * 0.2, size.y * (0.02 + k * 0.08)), c + Vector2(side * size.x * 0.44, size.y * (0.1 + k * 0.12)), Color("b8392f"), 2.5)
					ci.draw_line(c + Vector2(side * size.x * 0.2, -size.y * 0.06), c + Vector2(side * size.x * 0.34, -size.y * 0.26), Color("b8392f"), 3.0)
					ci.draw_circle(c + Vector2(side * size.x * 0.36, -size.y * 0.32), size.x * 0.09, Color("d9473c"))
					ci.draw_line(c + Vector2(side * size.x * 0.08, -size.y * 0.1), c + Vector2(side * size.x * 0.1, -size.y * 0.24), Color("3a2a22"), 2.0)
					ci.draw_circle(c + Vector2(side * size.x * 0.1, -size.y * 0.26), 3.0, Color("2a2420"))
			_shape(ci, _ellipse(c + Vector2(0, size.y * 0.04), Vector2(size.x * 0.24, size.y * 0.17), 14), Color("d9473c"), outline)
		"bean_pod":
			# A green bean pod with the beans showing as bumps.
			var pod := PackedVector2Array()
			for k in 20:
				var t := k / 19.0
				pod.append(Vector2(size.x * (0.12 + 0.76 * t), size.y * (0.5 - 0.16 * sin(t * PI)) - size.y * 0.1 * sin(t * PI)))
			for k in 20:
				var t := 1.0 - k / 19.0
				pod.append(Vector2(size.x * (0.12 + 0.76 * t), size.y * (0.5 + 0.12 * sin(t * PI)) - size.y * 0.1 * sin(t * PI)))
			_shape(ci, pod, Color("7fb04a"), outline)
			if not outline:
				for k in 3:
					ci.draw_circle(Vector2(size.x * (0.3 + k * 0.2), size.y * 0.42), size.y * 0.07, Color("9cc766"))
		"pie_slice":
			# A wedge of apple pie, crust edge at the back.
			var tip := Vector2(size.x * 0.18, size.y * 0.78)
			_shape(ci, PackedVector2Array([tip, Vector2(size.x * 0.86, size.y * 0.42), Vector2(size.x * 0.78, size.y * 0.2), Vector2(size.x * 0.6, size.y * 0.14)]), Color("e8c27a"), outline)
			if not outline:
				ci.draw_line(Vector2(size.x * 0.6, size.y * 0.14), Vector2(size.x * 0.86, size.y * 0.42), Color("b8863a"), 5.0)
				ci.draw_line(tip, Vector2(size.x * 0.72, size.y * 0.3), Color("c99a4e"), 1.5)
		"flag_red", "flag_yellow", "flag_blue", "flag_green":
			# A bunting pennant hanging from its string.
			var cloth: Color = {"flag_red": Color("d9473c"), "flag_yellow": Color("f2c14e"), "flag_blue": Color("5f8fd0"), "flag_green": Color("6fa84f")}[kind]
			_shape(ci, PackedVector2Array([Vector2(size.x * 0.12, size.y * 0.16), Vector2(size.x * 0.88, size.y * 0.16), Vector2(c.x, size.y * 0.9)]), cloth, outline)
			if not outline:
				ci.draw_line(Vector2(0, size.y * 0.14), Vector2(size.x, size.y * 0.14), Color("8a6446"), 3.0)
		"shape_square", "shape_rect", "shape_triangle", "shape_semicircle", "shape_circle":
			# Wooden geometric insets, each its own colour, with a little knob.
			var fill: Color = {"shape_square": Color("5f8fd0"), "shape_rect": Color("6fa84f"), "shape_triangle": Color("d9473c"), "shape_semicircle": Color("e0b64c"), "shape_circle": Color("d9733a")}[kind]
			var pts := PackedVector2Array()
			match kind:
				"shape_triangle":
					# A right triangle, the right angle at the bottom left.
					pts = PackedVector2Array([Vector2(2, 2), Vector2(2, size.y - 2), Vector2(size.x - 2, size.y - 2)])
				"shape_semicircle":
					for k in 17:
						var a := PI + PI * k / 16.0
						pts.append(Vector2(c.x + cos(a) * (size.x / 2.0 - 2), size.y - 2 + sin(a) * (size.y - 4)))
				"shape_circle":
					pts = _ellipse(c, c - Vector2(2, 2), 24)
				_:
					pts = _rect(Rect2(Vector2(2, 2), size - Vector2(4, 4)))
			_shape(ci, pts, fill, outline)
			if not outline:
				var mid := Vector2.ZERO
				for q in pts:
					mid += q
				mid /= pts.size()
				ci.draw_circle(mid, minf(size.x, size.y) * 0.07, fill.darkened(0.35))
		"nail":
			if outline:
				ci.draw_rect(Rect2(c.x - 3, size.y * 0.15, 6, size.y * 0.7), OUTLINE, false, 2.0)
			else:
				ci.draw_rect(Rect2(c.x - size.x * 0.2, size.y * 0.12, size.x * 0.4, size.y * 0.08), Color("8a8f96"))
				ci.draw_colored_polygon(PackedVector2Array([Vector2(c.x - size.x * 0.05, size.y * 0.2), Vector2(c.x + size.x * 0.05, size.y * 0.2), Vector2(c.x, size.y * 0.9)]), Color("a3a8ae"))
		"screw":
			if outline:
				ci.draw_rect(Rect2(c.x - 4, size.y * 0.15, 8, size.y * 0.7), OUTLINE, false, 2.0)
			else:
				ci.draw_circle(Vector2(c.x, size.y * 0.2), size.x * 0.16, Color("c9a23a"))
				ci.draw_line(Vector2(c.x - size.x * 0.1, size.y * 0.2), Vector2(c.x + size.x * 0.1, size.y * 0.2), Color("7a6020"), 2.0)
				ci.draw_colored_polygon(PackedVector2Array([Vector2(c.x - size.x * 0.08, size.y * 0.3), Vector2(c.x + size.x * 0.08, size.y * 0.3), Vector2(c.x, size.y * 0.9)]), Color("d9b44a"))
				for k in 4:
					var y := size.y * (0.38 + k * 0.12)
					ci.draw_line(Vector2(c.x - size.x * 0.08 * (1.0 - k * 0.2), y), Vector2(c.x + size.x * 0.08 * (1.0 - k * 0.2), y + 3), Color("9a7a28"), 1.5)
		"hook":
			if outline:
				ci.draw_arc(Vector2(c.x, size.y * 0.6), size.x * 0.22, 0, PI, 12, OUTLINE, 3.0)
			else:
				ci.draw_line(Vector2(c.x + size.x * 0.22, size.y * 0.12), Vector2(c.x + size.x * 0.22, size.y * 0.6), Color("5a5550"), 4.0)
				ci.draw_arc(Vector2(c.x, size.y * 0.6), size.x * 0.22, 0, PI, 12, Color("5a5550"), 4.0)
				ci.draw_circle(Vector2(c.x + size.x * 0.22, size.y * 0.12), 4, Color("5a5550"))
		"apple":
			_shape(ci, _ellipse(c + Vector2(0, size.y * 0.06), Vector2(size.x * 0.36, size.y * 0.34), 18), Color("c8322a"), outline)
			if not outline:
				ci.draw_line(c - Vector2(0, size.y * 0.24), c - Vector2(-size.x * 0.04, size.y * 0.4), Color("5a3d28"), 2.5)
				ci.draw_colored_polygon(_ellipse(c + Vector2(size.x * 0.12, -size.y * 0.34), Vector2(size.x * 0.1, size.y * 0.05), 8), Color("6fa84f"))
				ci.draw_circle(c + Vector2(-size.x * 0.12, -size.y * 0.04), size.x * 0.07, Color(1, 1, 1, 0.35))
		"jam_jar":
			_shape(ci, _rect(Rect2(size.x * 0.22, size.y * 0.3, size.x * 0.56, size.y * 0.6)), Color("b8392f"), outline)
			if not outline:
				ci.draw_rect(Rect2(size.x * 0.16, size.y * 0.16, size.x * 0.68, size.y * 0.16), Color("efe4cf"))
				ci.draw_rect(Rect2(size.x * 0.32, size.y * 0.5, size.x * 0.36, size.y * 0.18), Color("fbf5e8"))
		"flower_red", "flower_yellow", "flower_blue":
			# A five-petalled flower; colour and a small difference in the
			# centre, so the pattern can be told apart by more than colour.
			var petal: Color = {"flower_red": Color("d9473c"), "flower_yellow": Color("f2c14e"), "flower_blue": Color("5f8fd0")}[kind]
			for k in 5:
				var a := TAU * k / 5.0 - PI / 2.0
				var pc := c + Vector2(cos(a), sin(a)) * size.x * 0.24
				if outline:
					ci.draw_arc(pc, size.x * 0.16, 0, TAU, 12, OUTLINE, 2.0)
				else:
					ci.draw_circle(pc, size.x * 0.17, petal)
			if not outline:
				ci.draw_circle(c, size.x * 0.12, Color("8a5a3a") if kind == "flower_yellow" else Color("f6e3a0"))
		"stone_big", "stone_small":
			var rr := size * (0.46 if kind == "stone_big" else 0.28)
			_shape(ci, _ellipse(c, Vector2(rr.x, rr.y * 0.8), 14), Color("b7aea0") if kind == "stone_big" else Color("9a9184"), outline)
		"egg":
			var shell := PackedVector2Array()
			for k in 32:
				var a := TAU * k / 32.0
				shell.append(c + size * Vector2(cos(a) * (0.35 + 0.06 * sin(a)), sin(a) * 0.43))
			_shape(ci, shell, Color("dbaf80"), outline)
			if not outline:
				ci.draw_colored_polygon(_ellipse(c - size * 0.035, size * Vector2(0.29, 0.36), 24), Color("f5dab5"))
				ci.draw_colored_polygon(_ellipse(c - size * Vector2(0.12, 0.18), size * Vector2(0.075, 0.115), 16), Color("fff7d9"))
				for p: Vector2 in [Vector2(0.14, 0.08), Vector2(0.22, 0.13), Vector2(0.09, 0.19)]:
					ci.draw_circle(c + size * p, size.x * 0.026, Color("b37d53"))
		"leaf_oak":
			# Wavy edges with round lobes.
			var oak := PackedVector2Array()
			for k in 32:
				var a := TAU * k / 32.0
				var r := 0.4 + 0.06 * sin(a * 7.0)
				oak.append(c + Vector2(cos(a) * size.x * r * 0.62, sin(a) * size.y * r))
			_shape(ci, oak, Color("8a9a3a"), outline)
			if not outline:
				ci.draw_line(c + Vector2(0, size.y * 0.4), c - Vector2(0, size.y * 0.36), Color("5f6a2a"), 2.0)
		"leaf_maple":
			# Five pointed lobes, like a hand.
			var maple := PackedVector2Array()
			for k in 10:
				var a := TAU * k / 10.0 - PI / 2.0
				var r := 0.46 if k % 2 == 0 else 0.2
				maple.append(c + Vector2(cos(a), sin(a)) * size.x * r)
			_shape(ci, maple, Color("d9733a"), outline)
			if not outline:
				ci.draw_line(c, c + Vector2(0, size.y * 0.46), Color("8a4a2a"), 2.0)
		"leaf_round":
			_shape(ci, _ellipse(c, Vector2(size.x * 0.36, size.y * 0.36), 18), Color("6fa84f"), outline)
			if not outline:
				ci.draw_line(c + Vector2(0, size.y * 0.46), c - Vector2(0, size.y * 0.3), Color("4f7a3a"), 2.0)
		"leaf_sage", "leaf_mint", "leaf_bay":
			# The real herb leaves: sage soft, long and grey-green with a
			# crinkly edge; mint a toothed oval, bright green; bay long, smooth,
			# dark and pointed at both ends.
			var herb := PackedVector2Array()
			var n := 40
			for k in n:
				var t := TAU * k / n
				var across := sin(t)
				var r := 1.0
				match kind:
					"leaf_sage": r = 1.0 + 0.04 * sin(t * 22.0)
					"leaf_mint": r = 1.0 + 0.09 * absf(sin(t * 9.0))
				var w := {"leaf_sage": 0.22, "leaf_mint": 0.3, "leaf_bay": 0.22}[kind] as float
				var x := signf(across) * pow(absf(across), 1.6 if kind == "leaf_bay" else 1.0) * size.x * w * r
				herb.append(c + Vector2(x, -cos(t) * size.y * 0.44 * r))
			var green: Color = {"leaf_sage": Color("9aab8a"), "leaf_mint": Color("5fae4f"), "leaf_bay": Color("3f6b3a")}[kind]
			_shape(ci, herb, green, outline)
			if not outline:
				var vein := green.darkened(0.35)
				ci.draw_line(c + Vector2(0, size.y * 0.47), c - Vector2(0, size.y * 0.38), vein, 2.0)
				if kind != "leaf_bay":
					for k in 3:
						var y := size.y * (0.22 - k * 0.18)
						ci.draw_line(c + Vector2(0, y), c + Vector2(size.x * 0.14, y - size.y * 0.08), vein, 1.0)
						ci.draw_line(c + Vector2(0, y), c + Vector2(-size.x * 0.14, y - size.y * 0.08), vein, 1.0)
		"acorn":
			_shape(ci, _ellipse(c + Vector2(0, size.y * 0.08), Vector2(size.x * 0.3, size.y * 0.34), 14), Color("a8733e"), outline)
			if not outline:
				ci.draw_rect(Rect2(c.x - size.x * 0.34, c.y - size.y * 0.3, size.x * 0.68, size.y * 0.2), Color("7b5338"))
				ci.draw_line(c - Vector2(0, size.y * 0.3), c - Vector2(-size.x * 0.06, size.y * 0.46), Color("5a3d28"), 2.0)
		"weed":
			# A scruffy weed with its roots.
			if outline:
				ci.draw_arc(c, size.x * 0.4, 0, TAU, 16, OUTLINE, 2.0)
			else:
				for k in 5:
					var a := -PI / 2.0 + (k - 2) * 0.45
					ci.draw_line(c + Vector2(0, size.y * 0.1), c + Vector2(cos(a), sin(a)) * size.x * 0.42, Color("6a8a3a"), 4.0)
				for k in 3:
					ci.draw_line(c + Vector2(0, size.y * 0.1), c + Vector2((k - 1) * size.x * 0.14, size.y * 0.46), Color("c9a774"), 2.0)
		"lens":
			# A magnifying glass: a brass ring (the view inside is drawn by the
			# step) and a wooden handle below.
			var rc := Vector2(size.x / 2.0, size.x / 2.0)
			var rr := size.x / 2.0 - 10.0
			if outline:
				ci.draw_arc(rc, rr, 0, TAU, 40, OUTLINE, 3.0)
			else:
				var handle := PackedVector2Array([rc + Vector2(-9, rr), rc + Vector2(9, rr), rc + Vector2(12, size.y - rc.y - 4), rc + Vector2(-12, size.y - rc.y - 4)])
				ci.draw_colored_polygon(handle, Color("8a5a3a"))
				ci.draw_arc(rc, rr + 3, 0, TAU, 48, Color("b8913a"), 9.0)
				ci.draw_arc(rc, rr - 4, PI * 1.1, PI * 1.45, 10, Color(1, 1, 1, 0.6), 4.0)
		"jug":
			TableArt.pitcher(ci, size, outline)
		"unit_block":
			# A plain wooden cube: every one the same size, for measuring.
			var r := Rect2(Vector2(1, 1), size - Vector2(2, 2))
			if outline:
				_dashed(ci, _rect(r))
			else:
				ci.draw_rect(r, Color("e0b77a"))
				ci.draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.2)), Color("eccb95"))
				ci.draw_rect(r, Color("9c7049"), false, 2.0)
		"bread_roll":
			_shape(ci, _ellipse(c, Vector2(size.x * 0.46, size.y * 0.42), 24), Color("b45625"), outline)
			if not outline:
				ci.draw_colored_polygon(_ellipse(c - size * 0.035, size * Vector2(0.40, 0.33), 24), Color("eca040"))
				ci.draw_colored_polygon(_ellipse(c - size * 0.10, size * Vector2(0.28, 0.22), 16), Color("ffc968"))
			# Score the outline as well so it differs from a bowl on the same mat.
			for k in range(-1, 2):
				var at := c + size * Vector2(k * 0.19, -0.04)
				var d := size * Vector2(0.08, -0.15)
				ci.draw_line(at - d, at + d, OUTLINE if outline else Color("ab5628"), 2.5 if outline else 4.5, true)
				if not outline:
					ci.draw_line(at - d + Vector2.ONE, at + d + Vector2.ONE, Color("ffecb2"), 2.5, true)
		"card_seed", "card_sprout", "card_sapling", "card_blossom", "card_apples":
			_growth_card(ci, kind, size, outline, str(data.get("label", "")))
		"tadpole":
			_shape(ci, _ellipse(c + Vector2(-size.x * 0.12, 0), Vector2(size.x * 0.2, size.y * 0.24), 14), Color("4a4a3e"), outline)
			_shape(ci, PackedVector2Array([c + Vector2(0, -size.y * 0.1), c + Vector2(size.x * 0.42, -size.y * 0.02), c + Vector2(size.x * 0.42, size.y * 0.06), c + Vector2(0, size.y * 0.1)]), Color("5e5e50"), outline)
		"minnow":
			_shape(ci, _ellipse(c + Vector2(-size.x * 0.05, 0), Vector2(size.x * 0.3, size.y * 0.18), 16), Color("8fa3ad"), outline)
			_shape(ci, PackedVector2Array([c + Vector2(size.x * 0.22, 0), c + Vector2(size.x * 0.44, -size.y * 0.2), c + Vector2(size.x * 0.44, size.y * 0.2)]), Color("7a8f99"), outline)
			if not outline:
				ci.draw_circle(c + Vector2(-size.x * 0.22, -size.y * 0.04), 2.0, INK)
		"water_snail":
			_shape(ci, _ellipse(c + Vector2(size.x * 0.05, size.y * 0.18), Vector2(size.x * 0.36, size.y * 0.1), 12), Color("8a7a5a"), outline)
			_shape(ci, _ellipse(c + Vector2(0, -size.y * 0.02), Vector2(size.x * 0.22, size.y * 0.26), 16), Color("6b5a3e"), outline)
			if not outline:
				ci.draw_arc(c + Vector2(0, -size.y * 0.02), size.y * 0.13, 0, TAU * 0.8, 10, Color("a8936a"), 2.0)
		"duckling":
			_shape(ci, _ellipse(c + Vector2(size.x * 0.06, size.y * 0.1), Vector2(size.x * 0.3, size.y * 0.24), 16), Color("f2d24e"), outline)
			_shape(ci, _ellipse(c + Vector2(-size.x * 0.2, -size.y * 0.16), Vector2(size.x * 0.15, size.y * 0.17), 14), Color("f2d24e"), outline)
			_shape(ci, PackedVector2Array([c + Vector2(-size.x * 0.33, -size.y * 0.16), c + Vector2(-size.x * 0.46, -size.y * 0.1), c + Vector2(-size.x * 0.33, -size.y * 0.06)]), Color("e08a2e"), outline)
			if not outline:
				ci.draw_circle(c + Vector2(-size.x * 0.22, -size.y * 0.2), 1.8, INK)
		"rabbit":
			_shape(ci, _ellipse(c + Vector2(size.x * 0.08, size.y * 0.12), Vector2(size.x * 0.3, size.y * 0.22), 16), Color("a8927a"), outline)
			_shape(ci, _ellipse(c + Vector2(-size.x * 0.2, -size.y * 0.06), Vector2(size.x * 0.14, size.y * 0.15), 14), Color("a8927a"), outline)
			for e: float in [-0.26, -0.16]:
				_shape(ci, _ellipse(c + Vector2(size.x * e, -size.y * 0.32), Vector2(size.x * 0.04, size.y * 0.15), 10), Color("b8a28a"), outline)
			if not outline:
				ci.draw_circle(c + Vector2(size.x * 0.36, size.y * 0.08), 4.0, Color("f3ede4"))
		"ladybird":
			_shape(ci, _ellipse(c, Vector2(size.x * 0.28, size.y * 0.26), 16), Color("d8442e"), outline)
			_shape(ci, _ellipse(c + Vector2(-size.x * 0.28, 0), Vector2(size.x * 0.1, size.y * 0.12), 10), Color("2e2a28"), outline)
			if not outline:
				ci.draw_line(c + Vector2(-size.x * 0.18, 0), c + Vector2(size.x * 0.28, 0), Color("2e2a28"), 1.5)
				for d: Vector2 in [Vector2(-0.06, -0.12), Vector2(0.12, 0.1), Vector2(0.12, -0.12), Vector2(-0.06, 0.12)]:
					ci.draw_circle(c + d * size, 2.5, Color("2e2a28"))
		"worm":
			var pts := PackedVector2Array()
			for i in 12:
				var t := i / 11.0
				pts.append(c + Vector2((t - 0.5) * size.x * 0.8, sin(t * TAU) * size.y * 0.14 - size.y * 0.04))
			for i in range(11, -1, -1):
				var t := i / 11.0
				pts.append(c + Vector2((t - 0.5) * size.x * 0.8, sin(t * TAU) * size.y * 0.14 + size.y * 0.06))
			_shape(ci, pts, Color("d58a7e"), outline)
		"butterfly":
			for side: float in [-1.0, 1.0]:
				_shape(ci, _ellipse(c + Vector2(side * size.x * 0.18, -size.y * 0.1), Vector2(size.x * 0.17, size.y * 0.2), 12), Color("e8a33c"), outline)
				_shape(ci, _ellipse(c + Vector2(side * size.x * 0.14, size.y * 0.16), Vector2(size.x * 0.12, size.y * 0.14), 12), Color("d0782a"), outline)
			_shape(ci, _rect(Rect2(c.x - 2, c.y - size.y * 0.25, 4, size.y * 0.5)), Color("3b3430"), outline)
		"bee":
			_shape(ci, _ellipse(c + Vector2(0, size.y * 0.05), Vector2(size.x * 0.26, size.y * 0.2), 14), Color("f2c14e"), outline)
			if not outline:
				for x: float in [-0.08, 0.06]:
					ci.draw_line(c + Vector2(size.x * x, -size.y * 0.12), c + Vector2(size.x * x, size.y * 0.24), Color("3b3430"), 3.0)
				for side: float in [-1.0, 1.0]:
					ci.draw_circle(c + Vector2(side * size.x * 0.1, -size.y * 0.2), size.y * 0.12, Color(1, 1, 1, 0.75))
		"swallow":
			_shape(ci, PackedVector2Array([c + Vector2(-size.x * 0.44, -size.y * 0.1), c + Vector2(0, size.y * 0.02), c + Vector2(size.x * 0.44, -size.y * 0.1), c + Vector2(size.x * 0.1, size.y * 0.12), c + Vector2(size.x * 0.06, size.y * 0.36), c + Vector2(0, size.y * 0.2), c + Vector2(-size.x * 0.06, size.y * 0.36), c + Vector2(-size.x * 0.1, size.y * 0.12)]), Color("2f4a6e"), outline)
		"pressed_daisy":
			for i in 8:
				var a := TAU * i / 8.0
				_shape(ci, _ellipse(c + Vector2(cos(a), sin(a)) * size.x * 0.22, Vector2(size.x * 0.13, size.x * 0.07), 10), Color("fbf8f0"), outline)
			_shape(ci, _ellipse(c, Vector2(size.x * 0.12, size.x * 0.12), 12), Color("f2c14e"), outline)
		"pressed_violet":
			for i in 5:
				var a := TAU * i / 5.0 - PI / 2.0
				_shape(ci, _ellipse(c + Vector2(cos(a), sin(a)) * size.x * 0.18, Vector2(size.x * 0.14, size.x * 0.14), 10), Color("8a6abf"), outline)
			_shape(ci, _ellipse(c, Vector2(size.x * 0.07, size.x * 0.07), 8), Color("f2c14e"), outline)
		"pressed_leaf":
			var leaf := PackedVector2Array()
			for i in 13:
				var t := i / 12.0
				leaf.append(c + Vector2((t - 0.5) * size.x * 0.8, -sin(t * PI) * size.y * 0.3))
			for i in range(11, 0, -1):
				var t := i / 12.0
				leaf.append(c + Vector2((t - 0.5) * size.x * 0.8, sin(t * PI) * size.y * 0.3))
			_shape(ci, leaf, Color("6f9a52"), outline)
		"heart":
			var hp := PackedVector2Array()
			for i in 24:
				var t := TAU * i / 24.0
				hp.append(c + Vector2(16 * pow(sin(t), 3), -(13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t))) * size.x / 40.0)
			_shape(ci, hp, Color("d8584a"), outline)
		"water_drop":
			var drop := PackedVector2Array()
			for i in 17:
				var a := PI * 0.15 + (PI * 1.7) * i / 16.0
				drop.append(c + Vector2(sin(a) * size.y * 0.36, -cos(a) * size.y * 0.36 + size.y * 0.1))
			drop.append(c + Vector2(0, -size.y * 0.48))
			_shape(ci, drop, Color("5f9fd0"), outline)
			if not outline:
				ci.draw_circle(c + Vector2(-size.y * 0.1, size.y * 0.05), size.y * 0.08, Color("d6ecf8"))
		"hay":
			# A small bundle of hay tied in the middle.
			for k in 5:
				var y := c.y + (k - 2) * size.y * 0.13
				_shape(ci, _rect(Rect2(size.x * 0.06, y - size.y * 0.08, size.x * 0.88, size.y * 0.16)), Color("e2c56f") if k % 2 else Color("d4b259"), outline)
			if not outline:
				ci.draw_rect(Rect2(c.x - 2, size.y * 0.15, 4, size.y * 0.7), Color("8a5a3a"))
		"grain":
			_shape(ci, _ellipse(c, Vector2(size.x * 0.28, size.y * 0.36), 12), Color("c9a25a"), outline)
			if not outline:
				ci.draw_line(c + Vector2(0, -size.y * 0.28), c + Vector2(0, size.y * 0.28), Color("a8823f"), 1.5)
		"pebble":
			# A small grey stone, the kind that hides among grain.
			_shape(ci, PackedVector2Array([c + Vector2(-size.x * 0.34, size.y * 0.1), c + Vector2(-size.x * 0.2, -size.y * 0.3), c + Vector2(size.x * 0.22, -size.y * 0.32), c + Vector2(size.x * 0.36, 0), c + Vector2(size.x * 0.18, size.y * 0.32), c + Vector2(-size.x * 0.22, size.y * 0.3)]), Color("8f8a82"), outline)
		"chaff":
			# Light, papery husks and bits of straw.
			_shape(ci, PackedVector2Array([c + Vector2(-size.x * 0.42, size.y * 0.1), c + Vector2(-size.x * 0.1, -size.y * 0.3), c + Vector2(size.x * 0.42, -size.y * 0.1), c + Vector2(size.x * 0.1, size.y * 0.32)]), Color("e8ddc0"), outline)
			if not outline:
				ci.draw_line(c + Vector2(-size.x * 0.3, size.y * 0.05), c + Vector2(size.x * 0.3, -size.y * 0.08), Color("b9a07a"), 1.5)
		"flour_scoop", "flour_scoop_big":
			# A little wooden scoop heaped with flour.
			_shape(ci, PackedVector2Array([c + Vector2(-size.x * 0.4, -size.y * 0.05), c + Vector2(size.x * 0.4, -size.y * 0.05), c + Vector2(size.x * 0.3, size.y * 0.4), c + Vector2(-size.x * 0.3, size.y * 0.4)]), Color("b07a4f"), outline)
			_shape(ci, _ellipse(c + Vector2(0, -size.y * 0.08), Vector2(size.x * 0.4, size.y * 0.24), 14), Color("f8f3e8"), outline)
			if not outline:
				# One dot per small scoop it weighs, to match the dots on the stone.
				var dots := 2 if kind == "flour_scoop_big" else 1
				for i in dots:
					ci.draw_circle(c + Vector2((i - (dots - 1) / 2.0) * size.x * 0.22, size.y * 0.2), size.y * 0.08, Color("f3e6d2"))
		"loaf_round":
			_shape(ci, _ellipse(c, Vector2(size.x * 0.46, size.y * 0.44), 20), Color("c98a3e"), outline)
			if not outline:
				for k in 3:
					var y := c.y + (k - 1) * size.y * 0.22
					ci.draw_line(Vector2(c.x - size.x * 0.25, y), Vector2(c.x + size.x * 0.25, y - 4), Color("e8b874"), 3.0)
		"loaf_long":
			_shape(ci, _ellipse(c, Vector2(size.x * 0.48, size.y * 0.4), 20), Color("d09048"), outline)
			if not outline:
				for k in 4:
					var x := c.x + (k - 1.5) * size.x * 0.2
					ci.draw_line(Vector2(x - 6, c.y + size.y * 0.18), Vector2(x + 6, c.y - size.y * 0.18), Color("eebd72"), 3.0)
		"bean_seed":
			# A kidney bean, with a pale curved scar on the concave side.
			var bean := PackedVector2Array()
			for i in 28:
				var a := TAU * i / 28.0
				var x := cos(a)
				var y := sin(a) - 0.42 * pow(maxf(0.0, sin(a)), 10)
				bean.append(c + size * Vector2(x * 0.45, y * 0.45 - x * 0.09 + 0.03))
			_shape(ci, bean, Color("bc4933"), outline)
			if not outline:
				ci.draw_polyline(bean.slice(16, 21), Color("ffaf73"), 2.0, true)
				ci.draw_polyline(PackedVector2Array([c + size * Vector2(-0.13, 0.08), c + size * Vector2(-0.03, 0.03), c + size * Vector2(0.09, 0.03)]), Color("ffe1ad"), 2.5, true)
		"marker_peg":
			# A whittled stake, wrapped with a folded saffron pennant.
			var peg := PackedVector2Array()
			for p: Vector2 in [Vector2(0.31, 0.04), Vector2(0.67, 0.04), Vector2(0.66, 0.8), Vector2(0.5, 1), Vector2(0.32, 0.8)]:
				peg.append(p * size)
			_flat(ci, peg, Color("edb864"), outline)
			var flag := PackedVector2Array()
			for p: Vector2 in [Vector2(0.34, 0.08), Vector2(0.66, 0.08), Vector2(1.1, 0.13), Vector2(0.94, 0.24), Vector2(1.08, 0.36), Vector2(0.65, 0.31), Vector2(0.34, 0.31)]:
				flag.append(p * size)
			if not outline:
				ci.draw_colored_polygon(PackedVector2Array([peg[1], peg[2], peg[3], size * Vector2(0.51, 0.76), size * Vector2(0.51, 0.04)]), Color("ac683b"))
				ci.draw_line(size * Vector2(0.39, 0.3), size * Vector2(0.39, 0.76), Color("fff0b2"), 2.0, true)
				ci.draw_colored_polygon(_ellipse(size * Vector2(0.49, 0.04), size * Vector2(0.18, 0.035), 14), Color("ffe5a0"))
			_flat(ci, flag, Color("ffb521"), outline)
			if not outline:
				ci.draw_colored_polygon(PackedVector2Array([flag[0], flag[1], flag[5], flag[6]]), Color("ffe173"))
				ci.draw_line(flag[1], flag[5], Color("d67c21"), 2.0, true)
				ci.draw_circle(size * Vector2(0.5, 0.19), minf(size.x, size.y) * 0.08, Color("a44523"))
		"spacing_stick":
			var ruler := BoardArt._round_rect(Rect2(0, 2, size.x, size.y - 4), 4)
			if not outline:
				ci.draw_colored_polygon(BoardArt._shadow(ruler, 4), Color("24100a55"))
			_flat(ci, ruler, Color("d69748"), outline)
			if not outline:
				ci.draw_colored_polygon(BoardArt._round_rect(Rect2(1, 3, size.x - 2, size.y - 10), 3), Color("ffe1a3"))
				ci.draw_line(Vector2(4, 5), Vector2(size.x - 4, 5), Color("fff5cf"), 2.0)
				# Fitted brass ends frame the useful length, even on a dark bed.
				for x: float in [4.0, size.x - 4.0]:
					ci.draw_line(Vector2(x, 2), Vector2(x, size.y - 2), Color("855333"), 8.0)
					ci.draw_line(Vector2(x, 3), Vector2(x, size.y - 6), Color("e4aa43"), 5.0)
					ci.draw_circle(Vector2(x, c.y), 2, Color("644027"))
				for i in range(1, 12):
					var x := size.x * i / 12.0
					ci.draw_line(Vector2(x, 3), Vector2(x, 16 if i % 3 == 0 else 10), Color("70452e"), 2.5 if i % 3 == 0 else 1.5, true)
		"plate":
			TableArt.plate(ci, size, outline)
		"bowl_small":
			_shape(ci, _ellipse(c, c * 0.9, 22), Color("8fb0d8"), outline)
			ci.draw_arc(c, size.x * 0.3, 0, TAU, 32, OUTLINE if outline else Color("6d8fc0"), 2.0, true)
		"cup":
			TableArt.cup(ci, size, outline)
		"fork", "spoon", "knife":
			TableArt.utensil(ci, kind, size, outline)
		"napkin":
			TableArt.napkin(ci, size, outline)
		"coin":
			_shape(ci, _ellipse(c, c * 0.9, 16), Color("e0b64c"), outline)
		_:
			_shape(ci, _rect(Rect2(Vector2.ZERO, size)), Color("cccccc"), outline)


static func _figure(ci: CanvasItem, size: Vector2, outline: bool, data: Dictionary, role: String) -> void:
	var cloth: Color = Palette.color(str(data.get("color", "cloth_cream")))
	var shape := str(data.get("shape", ""))
	var label := str(data.get("label", ""))
	var font := UiStyle.font()
	const LABEL_SIZE := 16
	# Keep adjacent names apart in a crowded box, even on the matching shadows.
	var lines := PackedStringArray()
	if not label.is_empty():
		var line := ""
		for word in label.split(" "):
			var joined := word if line.is_empty() else line + " " + word
			if not line.is_empty() and font.get_string_size(joined, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE).x > 72:
				lines.append(line)
				line = word
			else:
				line = joined
		lines.append(line)
	var h := size.y - (18 if not lines.is_empty() else 0)
	var cx := size.x / 2.0
	if preload("res://scripts/activity/story_paint.gd").figure(ci, role, str(data.get("color", "")), shape, Vector2(size.x, h), outline):
		pass
	elif shape == "donkey":
		_donkey(ci, cx, h, outline)
	elif shape == "building":
		_shape(ci, _rect(Rect2(size.x * 0.12, h * 0.4, size.x * 0.76, h * 0.58)), cloth, outline)
		_shape(ci, PackedVector2Array([Vector2(size.x * 0.05, h * 0.42), Vector2(cx, h * 0.08), Vector2(size.x * 0.95, h * 0.42)]), Palette.color("roof_red"), outline)
		if not outline:
			ci.draw_rect(Rect2(cx - 15, h * 0.65, 13, h * 0.32), Color("724734"))
			ci.draw_circle(Vector2(cx - 8.5, h * 0.65), 6.5, Color("724734"), true, -1, true)
			ci.draw_rect(Rect2(cx + 4, h * 0.56, 11, 13), Color("594137"))
			ci.draw_rect(Rect2(cx + 6, h * 0.56 + 2, 7, 9), Color("f4cd78"))
			ci.draw_line(Vector2(cx - 19, h * 0.45), Vector2(cx + 19, h * 0.45), Color("5f302854"), 3.0)
	elif not _parable_shape(ci, shape, size, h, outline, cloth):
		var accent := Palette.color(str(data.get("accent", "cloth_red" if role == "jesus" else "cloth_cream")))
		_peg(ci, cx, h, role, shape, cloth, accent, outline)
	if shape == "dove" and data.get("leaf", true):
		# The dove brings an olive leaf only on her return.
		var stem := Vector2(cx - size.x * 0.45, h * 0.54)
		_shape(ci, PackedVector2Array([stem, stem + Vector2(8, 2), stem + Vector2(11, 10), stem + Vector2(3, 8)]), Color("8bb659"), outline)
		if not outline:
			ci.draw_line(stem, stem + Vector2(8, 7), Color("d6e68a"), 1.4, true)
	for i in lines.size():
		var pos := Vector2(-45, size.y - 2 + i * LABEL_SIZE)
		var ink := Color("493621") if outline else Color("fff8e5")
		ci.draw_string_outline(font, pos, lines[i], HORIZONTAL_ALIGNMENT_CENTER, size.x + 90, LABEL_SIZE, 4, Color("ffebc8ce") if outline else Color("302214ea"))
		ci.draw_string(font, pos, lines[i], HORIZONTAL_ALIGNMENT_CENTER, size.x + 90, LABEL_SIZE, ink)


## A turned peg with a natural wood face. The curved bands follow the lathe.
## Use the piece's shared kind, so interchangeable figures still match.
static func _peg(ci: CanvasItem, cx: float, h: float, role: String, shape: String, cloth: Color, accent: Color, outline: bool) -> void:
	var small := shape == "child"
	var short := shape == "short"
	var angel := shape == "angel"
	var veiled := role in ["mary", "mary_m", "mary_o", "mother", "wife", "woman"]
	var top := h * (0.56 if small else 0.5 if short else 0.38)
	var half := cx * (0.51 if small else 0.66 if short else 0.59)
	var head_r := h * (0.13 if small else 0.15 if short else 0.16)
	var head := Vector2(cx, top - head_r + 2)
	var hem := h - 6
	var wood := Color("e7b57d")
	if angel:
		for side: float in [-1.0, 1.0]:
			var tip := Vector2(cx + side * cx * 0.97, top - 13)
			_shape(ci, PackedVector2Array([Vector2(cx, top + 10), tip, tip + Vector2(0, 18), tip + Vector2(-side * 3, 30), Vector2(cx, h - 9)]), Color("f6e8bc"), outline)
			if not outline:
				for i in 3:
					ci.draw_line(tip + Vector2(-side * 3, 7 + i * 6), Vector2(cx, h - 26 + i * 5), Color("fff9e6"), 2.4, true)
	if role == "shepherd":
		var hook := Vector2(cx + 17, top - 13)
		var crook := PackedVector2Array([Vector2(cx + 20, hem + 3)])
		for i in 15:
			crook.append(hook + Vector2.from_angle(-i * 3.55 / 14) * 6)
		ci.draw_polyline(crook, OUTLINE if outline else Color("684023"), 4.5, true)
		if not outline:
			ci.draw_polyline(crook, Color("e5b574"), 2.0, true)
	var robe := PackedVector2Array()
	for i in 13:
		var a := PI + PI * i / 12
		robe.append(Vector2(cx + cos(a) * half, top + 7 + sin(a) * 10))
	for i in 13:
		var a := PI * i / 12
		robe.append(Vector2(cx + cos(a) * half * 1.16, hem + 3 + sin(a) * 2))
	_flat(ci, robe, cloth, outline)
	if not outline:
		var belt := lerpf(top, hem, 0.48)
		if role in ["jesus", "traveler", "samaritan", "sower", "younger", "john", "simon"]:
			# A mantle crossing one shoulder, with a fine woven edge.
			var left := Vector2(cx - half + 2, top + 6)
			var right := Vector2(cx + half, belt)
			ci.draw_colored_polygon(PackedVector2Array([left, left + Vector2(8, -5), right - Vector2(1, 4), right + Vector2(0, 6)]), accent)
			ci.draw_line(left, right + Vector2(0, 6), accent.darkened(0.25), 1.4, true)
			ci.draw_line(left + Vector2(4, -1), right + Vector2(-1, 3), Color("fff0bca0"), 1.4, true)
		else:
			_band(ci, Vector2(cx, belt), half, accent, 5)
		_band(ci, Vector2(cx, hem), half * 1.1, wood, 4)
		_band(ci, Vector2(cx, hem - 4), half * 1.05, Color("fff1c5ca"), 1.6)
		ci.draw_line(Vector2(cx - half * 0.68, top + 6), Vector2(cx - half * 0.8, hem), Color("fff2ca62"), 3.0, true)
		ci.draw_line(Vector2(cx + half * 0.72, top + 7), Vector2(cx + half * 0.87, hem), Color("5b311f42"), 5.0, true)
		ci.draw_colored_polygon(_ellipse(Vector2(cx, top + 3), Vector2(head_r, 4), 18), Color("5b311f52"))
	var hair := Color("a0927c") if role in ["noah", "father", "priest"] else Color("71432e")
	if veiled or role == "jesus":
		var hood := cloth.lightened(0.28) if veiled else hair
		var shawl := PackedVector2Array()
		for i in 13:
			shawl.append(head + Vector2.from_angle(PI + PI * i / 12) * (head_r + 2.8))
		shawl.append(Vector2(cx + half, top + 12))
		shawl.append(Vector2(cx, top - 2))
		shawl.append(Vector2(cx - half, top + 12))
		_flat(ci, shawl, hood, outline)
	_shape(ci, _ellipse(head, Vector2.ONE * head_r, 24), wood, outline)
	if outline:
		return
	ci.draw_arc(head, head_r * 0.75, 3.55, 4.82, 12, Color("fff1ccb0"), 2.0, true)
	if veiled:
		ci.draw_arc(head, head_r + 0.8, PI, TAU, 20, Color("fff3cec8"), 1.8, true)
	elif not angel:
		ci.draw_arc(head + Vector2(0, 2), head_r, 3.46, 5.96, 16, hair, 4.4, true)
		if short or role in ["jesus", "joseph", "noah", "simon", "priest", "father", "older", "innkeeper"]:
			ci.draw_arc(head + Vector2(0, 1), head_r * 0.79, 0.22, PI - 0.22, 16, hair, 5.5, true)
		if role in ["shepherd", "samaritan", "priest", "levite", "sower"]:
			_band(ci, head - Vector2(0, head_r * 0.68), head_r, accent, 4.5)


static func _band(ci: CanvasItem, at: Vector2, half: float, color: Color, width: float) -> void:
	var line := PackedVector2Array()
	for i in 9:
		var x := i / 4.0 - 1.0
		line.append(at + Vector2(half * x, 1.8 * (1 - x * x)))
	ci.draw_polyline(line, color, width, true)


static func _donkey(ci: CanvasItem, cx: float, h: float, outline: bool) -> void:
	var hide := Color("a5988e")
	var head := Vector2(cx - 17, h * 0.34)
	_shape(ci, _limb(Vector2(cx + 17, h * 0.5), Vector2(cx + 26, h * 0.77), 5), Color("685749"), outline)
	for x: float in [-14.0, -7.0, 8.0, 15.0]:
		_shape(ci, _rect(Rect2(cx + x - 2, h * 0.62, 4, h * 0.31)), hide.darkened(0.2), outline)
	_shape(ci, _ellipse(Vector2(cx + 1, h * 0.56), Vector2(cx * 0.74, h * 0.17), 20), hide, outline)
	_shape(ci, _limb(Vector2(cx - 11, h * 0.56), head, 17), hide, outline)
	for side: float in [-1.0, 1.0]:
		_shape(ci, _limb(head + Vector2(side * 3, -3), head + Vector2(side * 7, -19), 6), hide, outline)
	_shape(ci, _ellipse(head, Vector2(8, 9), 16), hide, outline)
	_shape(ci, _ellipse(head + Vector2(-5, 6), Vector2(6, 5), 14), Color("e5d0b5"), outline)
	if not outline:
		ci.draw_circle(head + Vector2(-1, -2), 1.6, INK)
		ci.draw_rect(Rect2(cx - 4, h * 0.395, 18, 14), Color("a24c39"))
		_band(ci, Vector2(cx + 5, h * 0.51), 9, Color("efc881"), 2)


## Objects from the parables, drawn on the same figure card as the people.
## Returns false when `shape` is not one of them.
static func _parable_shape(ci: CanvasItem, shape: String, size: Vector2, h: float, outline: bool, color: Color) -> bool:
	var cx := size.x / 2.0
	match shape:
		"seed":
			# The tiniest of seeds, on a little felt mat so small hands can lift it.
			_shape(ci, _ellipse(Vector2(cx, h * 0.8), Vector2(size.x * 0.34, h * 0.08), 16), Color("d9cbb0"), outline)
			_shape(ci, _ellipse(Vector2(cx, h * 0.78), Vector2(3.5, 3.5), 10), Color("6b4a2e"), outline)
		"sprout":
			_shape(ci, _ellipse(Vector2(cx, h * 0.92), Vector2(size.x * 0.3, h * 0.06), 14), Color("6b4a2e"), outline)
			_shape(ci, _rect(Rect2(cx - 2, h * 0.55, 4, h * 0.36)), Color("6b9a3c"), outline)
			for side: float in [-1.0, 1.0]:
				_shape(ci, _ellipse(Vector2(cx + side * 9, h * 0.55), Vector2(9, 5), 12), Color("7fb04a"), outline)
		"bush":
			# The mustard plant grown great: slender green stems branching from a
			# lobed-leaf base, each tipped with a cluster of small yellow flowers.
			var foot := Vector2(cx, h * 0.98)
			var tips: Array[Vector2] = [Vector2(cx, h * 0.12), Vector2(cx - size.x * 0.36, h * 0.24), Vector2(cx + size.x * 0.38, h * 0.22), Vector2(cx - size.x * 0.22, h * 0.08), Vector2(cx + size.x * 0.2, h * 0.1), Vector2(cx - size.x * 0.42, h * 0.46), Vector2(cx + size.x * 0.42, h * 0.44)]
			var stem := Color("6b9a3c")
			_shape(ci, _limb(foot, tips[0], 4.0), stem, outline)
			for k in range(1, tips.size()):
				var fork := Vector2(cx, lerpf(h * 0.62, h * 0.32, (k - 1) / 5.0))
				_shape(ci, _limb(fork, tips[k], 2.5), stem, outline)
			for side: float in [-1.0, 1.0]:
				for k in 2:
					_shape(ci, _ellipse(Vector2(cx + side * size.x * (0.14 + k * 0.12), h * (0.9 - k * 0.1)), Vector2(size.x * (0.14 - k * 0.03), h * 0.035), 12), Color("5f8a3f"), outline)
			for t: Vector2 in tips:
				_shape(ci, _ellipse(t + Vector2(0, 2), Vector2(size.x * 0.1, h * 0.05), 12), color.lightened(0.1) if outline else Color("e8c22e"), outline)
				if not outline:
					for p: Vector2 in [Vector2(-4, 0), Vector2(4, 1), Vector2(0, -3), Vector2(-2, 4), Vector2(3, 5)]:
						ci.draw_circle(t + p, 2.2, Color("f4d64a"))
		"bird":
			_shape(ci, _ellipse(Vector2(cx, h * 0.62), Vector2(size.x * 0.28, h * 0.11), 14), color, outline)
			_shape(ci, _ellipse(Vector2(cx - size.x * 0.24, h * 0.52), Vector2(size.x * 0.12, size.x * 0.12), 12), color, outline)
			_shape(ci, PackedVector2Array([Vector2(cx - size.x * 0.36, h * 0.5), Vector2(cx - size.x * 0.48, h * 0.53), Vector2(cx - size.x * 0.36, h * 0.56)]), Color("e0a73a"), outline)
			_shape(ci, PackedVector2Array([Vector2(cx + size.x * 0.22, h * 0.6), Vector2(cx + size.x * 0.46, h * 0.5), Vector2(cx + size.x * 0.3, h * 0.68)]), color.darkened(0.2), outline)
			if not outline:
				ci.draw_circle(Vector2(cx - size.x * 0.27, h * 0.5), 1.8, INK)
				var wing := Vector2(cx + size.x * 0.05, h * 0.61)
				ci.draw_colored_polygon(_ellipse(wing, Vector2(size.x * 0.15, h * 0.055), 12), color.darkened(0.22))
				ci.draw_line(wing + Vector2(-4, -1), wing + Vector2(4, 0), color.lightened(0.4), 1.6, true)
		"flour":
			# Three measures of flour in a wide bowl.
			for x: float in [-0.2, 0.0, 0.2]:
				_shape(ci, _ellipse(Vector2(cx + size.x * x, h * 0.66), Vector2(size.x * 0.16, h * 0.1), 12), Color("f4efe3"), outline)
			_bowl(ci, cx, h, size, outline)
		"leaven":
			_shape(ci, _ellipse(Vector2(cx, h * 0.84), Vector2(size.x * 0.26, h * 0.05), 14), Color("b9a07a"), outline)
			_shape(ci, _ellipse(Vector2(cx, h * 0.78), Vector2(size.x * 0.12, h * 0.05), 12), Color("d8c39a"), outline)
		"sheep":
			_sheep(ci, Vector2(cx, h * 0.62), size.x * 0.34, outline)
		"flock":
			# The ninety-nine, shown as a little huddle of sheep.
			for p: Vector3 in [Vector3(-0.2, 0.5, 0.2), Vector3(0.2, 0.52, 0.2), Vector3(0.0, 0.66, 0.24), Vector3(-0.24, 0.78, 0.2), Vector3(0.24, 0.8, 0.2)]:
				_sheep(ci, Vector2(cx + size.x * p.x, h * p.y), size.x * p.z, outline)
		"dough":
			# The whole bowl, risen: the dough swells high above the rim.
			_shape(ci, _ellipse(Vector2(cx, h * 0.52), Vector2(size.x * 0.44, h * 0.26), 20), Color("f1e2c4"), outline)
			_bowl(ci, cx, h, size, outline)
		"loaves":
			# Five small round barley loaves in a little basket.
			_basket_shape(ci, Vector2(cx, h * 0.78), size.x * 0.42, h * 0.16, color, outline)
			for p: Vector2 in [Vector2(-0.24, 0.62), Vector2(0.0, 0.6), Vector2(0.24, 0.62), Vector2(-0.12, 0.5), Vector2(0.12, 0.5)]:
				_shape(ci, _ellipse(Vector2(cx + size.x * p.x, h * p.y), Vector2(size.x * 0.13, h * 0.06), 12), Color("d9a65c"), outline)
		"fish":
			# Two small fish lying on a cloth.
			_shape(ci, _ellipse(Vector2(cx, h * 0.76), Vector2(size.x * 0.46, h * 0.16), 16), color, outline)
			for y: float in [0.68, 0.82]:
				var at := Vector2(cx - 2, h * y)
				_shape(ci, _ellipse(at, Vector2(size.x * 0.24, h * 0.05), 14), Color("8fa3ad"), outline)
				_shape(ci, PackedVector2Array([at + Vector2(size.x * 0.2, 0), at + Vector2(size.x * 0.36, -h * 0.05), at + Vector2(size.x * 0.36, h * 0.05)]), Color("7a8f99"), outline)
				if not outline:
					ci.draw_circle(at + Vector2(-size.x * 0.15, -1), 1.5, INK)
		"crowd":
			# A great crowd: rows of little people, the farther ones smaller.
			var palette := [color, Palette.color("cloth_green"), Palette.color("cloth_red"), Palette.color("cloth_gold"), Palette.color("cloth_tan")]
			var rows := [[0.32, 0.05, 5], [0.52, 0.065, 4], [0.76, 0.08, 3]]
			for r in rows.size():
				var row: Array = rows[r]
				var n: int = row[2]
				for k in n:
					var x: float = cx + (k - (n - 1) / 2.0) * size.x * 0.84 / n
					var y: float = h * float(row[0])
					var rr: float = h * float(row[1])
					_shape(ci, _ellipse(Vector2(x, y + rr * 1.6), Vector2(rr * 0.95, rr * 1.2), 10), palette[(k + r * 2) % palette.size()], outline)
					_shape(ci, _ellipse(Vector2(x, y), Vector2(rr * 0.7, rr * 0.7), 10), Color("e9c9a4"), outline)
		"baskets":
			# Twelve baskets full of the pieces left over: three rows of four.
			for r in 3:
				for k in 4:
					var at := Vector2(cx + (k - 1.5) * size.x * 0.23, h * (0.42 + r * 0.2))
					_basket_shape(ci, at, size.x * 0.1, h * 0.06, color, outline)
					if not outline:
						ci.draw_circle(at + Vector2(-2, -h * 0.05), 3.0, Color("d9a65c"))
						ci.draw_circle(at + Vector2(3, -h * 0.05), 2.5, Color("d9a65c"))
		"net":
			# A fishing net, gathered in a heap, with cork floats along its edge.
			var heap := _ellipse(Vector2(cx, h * 0.7), Vector2(size.x * 0.44, h * 0.2), 18)
			_shape(ci, heap, color, outline)
			if not outline:
				var mesh := color.darkened(0.35)
				for k in 7:
					var x := cx - size.x * 0.36 + k * size.x * 0.12
					ci.draw_line(Vector2(x, h * 0.54), Vector2(x + size.x * 0.1, h * 0.86), mesh, 1.2)
					ci.draw_line(Vector2(x + size.x * 0.1, h * 0.54), Vector2(x, h * 0.86), mesh, 1.2)
				for k in 5:
					ci.draw_circle(Vector2(cx - size.x * 0.3 + k * size.x * 0.15, h * 0.53), 3.0, Color("e0a73a"))
		"boat":
			# Wind in the sail, with a stripe of red along the gunwale.
			_shape(ci, _rect(Rect2(cx - 1.5, h * 0.1, 3, h * 0.55)), Color("6b4a2e"), outline)
			_shape(ci, PackedVector2Array([Vector2(cx + 2, h * 0.14), Vector2(cx + 14, h * 0.25), Vector2(cx + 20, h * 0.4), Vector2(cx + 21, h * 0.54), Vector2(cx + 2, h * 0.55)]), Color("f6ecd5"), outline)
			var hull := PackedVector2Array([Vector2(1, h * 0.56), Vector2(cx, h * 0.6), Vector2(size.x - 1, h * 0.56), Vector2(size.x - 5, h * 0.74), Vector2(size.x - 12, h * 0.84), Vector2(12, h * 0.84), Vector2(5, h * 0.74)])
			_flat(ci, hull, color, outline)
			if not outline:
				ci.draw_line(Vector2(cx - 2, h * 0.14), Vector2(7, h * 0.56), Color("755334"), 1.5, true)
				ci.draw_line(Vector2(cx + 4, h * 0.25), Vector2(cx + 11, h * 0.50), Color("dcc89d"), 2, true)
				_band(ci, Vector2(cx, h * 0.61), cx - 3, Color("9d432c"), 3.5)
				_band(ci, Vector2(cx, h * 0.65), cx - 4, Color("efd089"), 1.8)
				_band(ci, Vector2(cx, h * 0.74), cx - 6, color.darkened(0.34), 1.5)
		"light":
			# The first light: a bright glow with soft rays all round.
			var at := Vector2(cx, h * 0.5)
			var r := size.x * 0.26
			if not outline:
				for k in 12:
					var d := Vector2.from_angle(TAU * k / 12.0)
					ci.draw_line(at + d * r * 1.2, at + d * r * (1.65 if k % 2 == 0 else 1.45), Color("fff1b8"), 3.0)
			_shape(ci, _ellipse(at, Vector2(r, r), 20), Color("fff6d8"), outline)
			if not outline:
				ci.draw_circle(at, r * 0.5, Color(1, 1, 1, 0.75))
		"sky":
			# The sky over the waters: blue sky and a white cloud above the sea.
			_shape(ci, _rect(Rect2(size.x * 0.04, h * 0.14, size.x * 0.92, h * 0.5)), Color("a9cde6"), outline)
			for p: Vector3 in [Vector3(-0.18, 0.4, 0.15), Vector3(0.04, 0.33, 0.19), Vector3(0.24, 0.41, 0.14)]:
				_shape(ci, _ellipse(Vector2(cx + size.x * p.x, h * p.y), Vector2(size.x * p.z, size.x * p.z * 0.8), 14), Color("f6f8fb"), outline)
			_shape(ci, _rect(Rect2(size.x * 0.04, h * 0.64, size.x * 0.92, h * 0.3)), Color("4f7fa8"), outline)
			if not outline:
				for k in 3:
					ci.draw_arc(Vector2(size.x * (0.22 + k * 0.28), h * 0.76), 6.0, PI * 1.15, PI * 1.85, 6, Color("a9c8dc"), 2.0)
		"tree":
			# A tree with a round green crown on a grassy mound.
			_shape(ci, _ellipse(Vector2(cx, h * 0.93), Vector2(size.x * 0.46, h * 0.06), 16), Color("8db562"), outline)
			_shape(ci, _rect(Rect2(cx - 4, h * 0.46, 8, h * 0.46)), Color("8a5a3a"), outline)
			for p: Vector3 in [Vector3(-0.2, 0.42, 0.2), Vector3(0.2, 0.42, 0.2), Vector3(0, 0.28, 0.3)]:
				_shape(ci, _ellipse(Vector2(cx + size.x * p.x, h * p.y), Vector2(size.x * p.z, size.x * p.z), 16), Color("5f8a3f") if p.x == 0.0 else Color("6f9a4a"), outline)
		"sun":
			var at := Vector2(cx, h * 0.48)
			var r := size.x * 0.24
			for k in 8:
				var d := Vector2.from_angle(TAU * k / 8.0)
				var side := d.orthogonal() * r * 0.3
				_shape(ci, PackedVector2Array([at + d * r * 1.05 + side, at + d * r * 1.75, at + d * r * 1.05 - side]), Color("f0a83a"), outline)
			_shape(ci, _ellipse(at, Vector2(r, r), 20), Color("f4c542"), outline)
		"moon":
			# A crescent moon with little stars beside it.
			var at := Vector2(cx - size.x * 0.04, h * 0.5)
			var r := size.x * 0.3
			var pts := PackedVector2Array()
			for i in 13: # the outer edge, round the left
				pts.append(at + Vector2.from_angle(PI * 0.5 + PI * i / 12.0) * r)
			for i in range(1, 12): # the inner edge, back down
				var d := Vector2.from_angle(PI * 1.5 - PI * i / 12.0)
				pts.append(at + Vector2(d.x * r * 0.45, d.y * r))
			_flat(ci, pts, Color("f4e7a0"), outline)
			if not outline:
				for st: Vector3 in [Vector3(0.3, 0.26, 3.5), Vector3(0.36, 0.58, 2.5), Vector3(0.16, 0.78, 3.0)]:
					var p := Vector2(cx + size.x * st.x, h * st.y)
					ci.draw_line(p - Vector2(st.z, 0), p + Vector2(st.z, 0), Color("fff6d0"), 1.5)
					ci.draw_line(p - Vector2(0, st.z), p + Vector2(0, st.z), Color("fff6d0"), 1.5)
		"fishes":
			# Two fish swimming over a ripple of water.
			if not outline:
				for k in 3:
					ci.draw_arc(Vector2(size.x * (0.2 + k * 0.3), h * 0.92), 7.0, PI * 1.15, PI * 1.85, 6, Color("a9c8dc"), 2.0)
			for f: Vector3 in [Vector3(-0.04, 0.42, 1.0), Vector3(0.06, 0.68, -1.0)]:
				var at := Vector2(cx + size.x * f.x, h * f.y)
				var body := Color("e08a4a") if f.z > 0.0 else Color("8fa3ad")
				_shape(ci, _ellipse(at, Vector2(size.x * 0.25, h * 0.07), 14), body, outline)
				_shape(ci, PackedVector2Array([at + Vector2(f.z * size.x * 0.2, 0), at + Vector2(f.z * size.x * 0.4, -h * 0.06), at + Vector2(f.z * size.x * 0.4, h * 0.06)]), body.darkened(0.15), outline)
				if not outline:
					ci.draw_circle(at + Vector2(-f.z * size.x * 0.14, -1), 1.6, INK)
		"animals":
			# A sheep and a rabbit: the animals of the land.
			_sheep(ci, Vector2(cx + size.x * 0.08, h * 0.5), size.x * 0.3, outline)
			_rabbit(ci, Vector2(cx - size.x * 0.1, h * 0.84), size.x, h, outline)
		"pairs":
			# Animals two by two: a pair of sheep and a pair of rabbits.
			for k in 2:
				_sheep(ci, Vector2(cx + size.x * (0.16 - k * 0.24), h * (0.42 + k * 0.08)), size.x * 0.21, outline)
			for k in 2:
				_rabbit(ci, Vector2(cx + size.x * (0.2 - k * 0.34), h * 0.86), size.x * 0.8, h * 0.8, outline)
		"ark":
			# Noah's ark: a big wooden boat with a house on its deck.
			_shape(ci, PackedVector2Array([Vector2(0, h * 0.52), Vector2(size.x, h * 0.52), Vector2(size.x * 0.86, h * 0.8), Vector2(size.x * 0.14, h * 0.8)]), Color("9a6b4a"), outline)
			_shape(ci, _rect(Rect2(size.x * 0.24, h * 0.32, size.x * 0.52, h * 0.2)), Color("c49a6c"), outline)
			_shape(ci, PackedVector2Array([Vector2(size.x * 0.16, h * 0.33), Vector2(cx, h * 0.16), Vector2(size.x * 0.84, h * 0.33)]), Color("7d5236"), outline)
			if not outline:
				ci.draw_rect(Rect2(cx - 5, h * 0.37, 10, 8), Color("5a3d28"))
				for k in 2:
					ci.draw_line(Vector2(size.x * 0.08, h * (0.6 + k * 0.1)), Vector2(size.x * 0.92, h * (0.6 + k * 0.1)), Color("7d5236"), 1.5)
		"waves":
			# The flood: deep water with rolling waves.
			var water := PackedVector2Array()
			for k in 9:
				water.append(Vector2(size.x * k / 8.0, h * 0.5 + sin(k * 1.6) * h * 0.04))
			water.append(Vector2(size.x, h * 0.95))
			water.append(Vector2(0, h * 0.95))
			_flat(ci, water, Color("4f7fa8"), outline)
			if not outline:
				for k in 4:
					ci.draw_arc(Vector2(size.x * (0.14 + k * 0.24), h * (0.62 + (k % 2) * 0.12)), 6.0, PI * 1.15, PI * 1.85, 6, Color("cfe2ee"), 2.0)
		"dove":
			_parable_shape(ci, "bird", size, h, outline, Color("f6f4ee"))
		"rainbow":
			# A rainbow over two little clouds: God's promise to Noah.
			var at := Vector2(cx, h * 0.8)
			var outer := size.x * 0.5
			var band := size.x * 0.05
			if outline:
				var arch := PackedVector2Array()
				for i in 13:
					arch.append(at + Vector2.from_angle(PI + PI * i / 12.0) * outer)
				for i in 13:
					arch.append(at + Vector2.from_angle(TAU - PI * i / 12.0) * (outer - band * 6.0))
				_flat(ci, arch, Color.WHITE, true)
			else:
				var bands := [Color("d9473c"), Color("e8a33c"), Color("f2d24e"), Color("6fa84f"), Color("5f8fd0"), Color("8a6abf")]
				for k in bands.size():
					ci.draw_arc(at, outer - band * (k + 0.5), PI, TAU, 24, bands[k], band + 0.6, true)
				for side: float in [-1.0, 1.0]:
					ci.draw_circle(at + Vector2(side * outer * 0.76, -2), size.x * 0.11, Color("f6f8fb"))
					ci.draw_circle(at + Vector2(side * outer * 0.6, 2), size.x * 0.09, Color("f6f8fb"))
		"manger":
			# Baby Jesus wrapped in cloths, lying in a manger full of hay.
			var top := h * 0.58
			for side: float in [-1.0, 1.0]:
				_shape(ci, _limb(Vector2(cx + side * size.x * 0.36, h * 0.97), Vector2(cx - side * size.x * 0.12, top + h * 0.1), 5.0), Color("8a5a3a"), outline)
			_shape(ci, PackedVector2Array([Vector2(size.x * 0.06, top), Vector2(size.x * 0.94, top), Vector2(size.x * 0.8, top + h * 0.18), Vector2(size.x * 0.2, top + h * 0.18)]), Color("a8733e"), outline)
			_shape(ci, _ellipse(Vector2(cx, top), Vector2(size.x * 0.42, h * 0.05), 14), Color("e2c56f"), outline)
			var head := Vector2(cx - 12, top - 7)
			if not outline:
				for k in 7:
					var hay := Vector2(cx + (k - 3) * 6, top + 2)
					ci.draw_line(hay, hay + Vector2((k - 3) * 2, -10), Color("f5d77f"), 2, true)
				ci.draw_line(Vector2(cx - 19, top + 8), Vector2(cx + 19, top + 8), Color("83512a"), 1.5, true)
			_shape(ci, _ellipse(Vector2(cx + 6, top - 5), Vector2(14, 7), 18), Color("fff4d9"), outline)
			_shape(ci, _ellipse(head, Vector2(7, 7), 16), Color("e7b57d"), outline)
			if not outline:
				ci.draw_line(Vector2(cx - 1, top - 10), Vector2(cx + 6, top), Color("d3bc93"), 1.7, true)
				ci.draw_line(Vector2(cx + 3, top - 5), Vector2(cx + 12, top - 10), Color("d3bc93"), 1.7, true)
		"wheat":
			# Tall ripe wheat, heavy with grain: the good harvest.
			_shape(ci, _ellipse(Vector2(cx, h * 0.94), Vector2(size.x * 0.44, h * 0.05), 14), Color("6b4a2e"), outline)
			for k in 5:
				var x := cx + (k - 2) * size.x * 0.17
				var top_y := h * (0.16 + absf(k - 2.0) * 0.06)
				if not outline:
					ci.draw_line(Vector2(x, h * 0.92), Vector2(x, top_y + h * 0.1), Color("b89a4a"), 2.0)
				_shape(ci, _ellipse(Vector2(x, top_y + h * 0.06), Vector2(size.x * 0.06, h * 0.08), 10), Color("e2b84e"), outline)
		"stone_round":
			# The great round stone that closed the tomb.
			var at := Vector2(cx, h * 0.62)
			_shape(ci, _ellipse(at, Vector2(size.x * 0.44, size.x * 0.44), 22), Color("a39b8e"), outline)
			if not outline:
				ci.draw_arc(at, size.x * 0.3, 0, TAU, 20, Color("8a8276"), 2.0)
		"coins":
			# A leather money bag, and coins spilling out of it.
			_shape(ci, _ellipse(Vector2(cx - size.x * 0.06, h * 0.66), Vector2(size.x * 0.27, h * 0.17), 16), Color("8a5a3a"), outline)
			_shape(ci, _ellipse(Vector2(cx - size.x * 0.06, h * 0.46), Vector2(size.x * 0.11, h * 0.06), 12), Color("7a4c30"), outline)
			for p: Vector2 in [Vector2(0.28, 0.86), Vector2(0.1, 0.9), Vector2(0.36, 0.74)]:
				_shape(ci, _ellipse(Vector2(cx + size.x * p.x, h * p.y), Vector2(size.x * 0.09, h * 0.035), 12), Color("e0b64c"), outline)
		"pigs":
			# Two pigs, the ones the younger son had to feed.
			for k in 2:
				_pig(ci, Vector2(cx + size.x * (0.08 - k * 0.14), h * (0.48 + k * 0.3)), size.x * 0.26, outline)
		"feast":
			# The welcome-home feast: a table with bread, fruit and a jug.
			_shape(ci, _rect(Rect2(size.x * 0.04, h * 0.6, size.x * 0.92, h * 0.07)), Color("f6f1e4"), outline)
			for x: float in [0.14, 0.82]:
				_shape(ci, _rect(Rect2(size.x * x, h * 0.67, 5, h * 0.3)), Color("8a5a3a"), outline)
			_shape(ci, _ellipse(Vector2(size.x * 0.3, h * 0.55), Vector2(size.x * 0.16, h * 0.05), 12), Color("c98a3e"), outline)
			_shape(ci, _rect(Rect2(size.x * 0.56, h * 0.42, size.x * 0.14, h * 0.18)), Color("6f9fc0"), outline)
			for p: Vector2 in [Vector2(0.82, 0.56), Vector2(0.9, 0.54), Vector2(0.86, 0.5)]:
				_shape(ci, _ellipse(Vector2(size.x * p.x, h * p.y), Vector2(4.5, 4.5), 10), Color("c8322a"), outline)
		_:
			return false
	return true


## A filled shape without the painted highlight, for shapes that curve in on
## themselves (a crescent, a wave), where the highlight would cross over.
static func _flat(ci: CanvasItem, pts: PackedVector2Array, fill: Color, outline: bool) -> void:
	if outline:
		ci.draw_colored_polygon(pts, Color(OUTLINE, 0.12))
		_dashed(ci, pts)
		return
	ci.draw_colored_polygon(pts, fill)
	var closed := pts.duplicate()
	closed.append(pts[0])
	ci.draw_polyline(closed, fill.darkened(0.35), 2.0, true)


## A small brown rabbit sitting up, facing left; `w` and `h` are the card's size.
static func _rabbit(ci: CanvasItem, at: Vector2, w: float, h: float, outline: bool) -> void:
	var fur := Color("a8927a")
	_shape(ci, _ellipse(at, Vector2(w * 0.17, h * 0.06), 14), fur, outline)
	_shape(ci, _ellipse(at + Vector2(-w * 0.15, -h * 0.05), Vector2(w * 0.08, h * 0.045), 12), fur, outline)
	for e: float in [-0.19, -0.12]:
		_shape(ci, _ellipse(Vector2(at.x + w * e, at.y - h * 0.12), Vector2(w * 0.025, h * 0.05), 10), fur.lightened(0.1), outline)
	if not outline:
		ci.draw_circle(at + Vector2(-w * 0.18, -h * 0.055), 1.3, INK)


## A pink pig facing left: body, head with a snout, an ear and short legs.
static func _pig(ci: CanvasItem, at: Vector2, r: float, outline: bool) -> void:
	var pink := Color("e8a5a0")
	for x: float in [-0.5, 0.4]:
		_shape(ci, _rect(Rect2(at.x + r * x - 2, at.y + r * 0.4, 4, r * 0.45)), pink.darkened(0.2), outline)
	_shape(ci, _ellipse(at, Vector2(r, r * 0.62), 16), pink, outline)
	_shape(ci, _ellipse(at + Vector2(-r * 0.95, -r * 0.15), Vector2(r * 0.42, r * 0.4), 14), pink, outline)
	_shape(ci, PackedVector2Array([at + Vector2(-r * 1.0, -r * 0.48), at + Vector2(-r * 0.7, -r * 0.72), at + Vector2(-r * 0.66, -r * 0.4)]), pink.darkened(0.1), outline)
	_shape(ci, _ellipse(at + Vector2(-r * 1.35, -r * 0.1), Vector2(r * 0.14, r * 0.16), 10), pink.darkened(0.15), outline)
	if not outline:
		ci.draw_circle(at + Vector2(-r * 1.0, -r * 0.3), 1.5, INK)


const LiteracyArt := preload("res://scripts/activity/literacy_art.gd")


## A wooden letter tile from a moveable alphabet: vowels blue, consonants
## red, as in Montessori classrooms. The empty place shows a faint letter.
## A tile may hold two letters that make one sound ("sh", "ee").
static func _letter_tile(ci: CanvasItem, letter: String, size: Vector2, outline: bool) -> void:
	var r := Rect2(Vector2(2, 2), size - Vector2(4, 4))
	var vowel := letter.left(1) in ["a", "e", "i", "o", "u"]
	var ink := Color("2f5fa8") if vowel else Color("b8392f")
	var font := UiStyle.font()
	var fsize := int(size.y * 0.71)
	var base := Vector2(0, size.y * 0.5 + fsize * 0.29 - 2)
	if outline:
		LiteracyArt.blank(ci, r)
		ci.draw_string(font, base, letter, HORIZONTAL_ALIGNMENT_CENTER, size.x, fsize, Color(ink, 0.48))
		return
	var face := LiteracyArt.bevel(ci, r, Color("ce9655"), 5.0, 10.0)
	LiteracyArt.panel(ci, face.grow(-5), 6, Color("fff4d8"), Color("e7c998"), 1.0)
	ci.draw_string(font, base + Vector2.DOWN * 2, letter, HORIZONTAL_ALIGNMENT_CENTER, size.x, fsize, Color.WHITE)
	ci.draw_string(font, base, letter, HORIZONTAL_ALIGNMENT_CENTER, size.x, fsize, ink)


## A written label card: the word in plain dark print on cream card, like a
## Montessori picture-and-label set (the word, not its colours, is the clue).
## A written word on a card. With data "icon", a little picture sits at its
## left (for children still learning to read); data "tint" colours the edge.
static func _word_card(ci: CanvasItem, word: String, size: Vector2, outline: bool, data: Dictionary = {}) -> void:
	var r := Rect2(Vector2(2, 2), size - Vector2(4, 4))
	if outline:
		LiteracyArt.blank(ci, r)
		return
	var tint: Color = data.get("tint", LiteracyArt.MAPLE)
	var face := LiteracyArt.bevel(ci, r, tint, 3, 8, 3.0 if data.has("tint") else 1.8)
	var left := 0.0
	var icon := str(data.get("icon", ""))
	if not icon.is_empty():
		var center := Vector2(size.y * 0.55, face.get_center().y)
		ci.draw_circle(center, face.size.y * 0.43, Color(tint, 0.14), true, -1, true)
		Icon.draw(ci, icon, Rect2(center - Vector2.ONE * 17, Vector2.ONE * 34))
		left = size.y - 4
	var fsize := int(size.y * 0.57)
	var room := size.x - left - 16
	while fsize > 12 and UiStyle.font().get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x > room:
		fsize -= 1
	ci.draw_string(UiStyle.font(), Vector2(left + 8, face.get_center().y + fsize * 0.31), word, HORIZONTAL_ALIGNMENT_CENTER, room, fsize, INK)


static func _sheep(ci: CanvasItem, at: Vector2, r: float, outline: bool) -> void:
	for x: float in [-0.45, 0.42]:
		_shape(ci, _limb(at + Vector2(x, 0.3) * r, at + Vector2(x, 1.0) * r, r * 0.24), INK, outline)
	# One scalloped fleece instead of overlapping dark rings on a tiny lamb.
	var wool := PackedVector2Array()
	for i in 48:
		var a := TAU * i / 48
		wool.append(at + Vector2(cos(a), sin(a) * 0.72) * r * (0.96 + 0.06 * cos(a * 8)))
	_shape(ci, wool, Color("f6f1e4"), outline)
	var head := at + Vector2(-0.79, -0.16) * r
	_shape(ci, _ellipse(head, Vector2(0.32, 0.39) * r, 14), Color("51443c"), outline)
	if not outline:
		ci.draw_colored_polygon(_ellipse(head + Vector2(0.25, -0.14) * r, Vector2(0.22, 0.12) * r, 10), Color("443732"))
		ci.draw_circle(head + Vector2(-0.1, -0.03) * r, r * 0.075, Color("fff9dc"), true, -1, true)
		ci.draw_colored_polygon(_ellipse(head + Vector2(0.06, -0.35) * r, Vector2(0.28, 0.13) * r, 12), Color("fff9ed"))


## A stem as a thin polygon from `a` to `b`, tapering towards `b`.
static func _limb(a: Vector2, b: Vector2, width: float) -> PackedVector2Array:
	var n := (b - a).orthogonal().normalized()
	return PackedVector2Array([a + n * width / 2.0, b + n * width / 4.0, b - n * width / 4.0, a - n * width / 2.0])


## Picture cards for how an apple tree grows, from seed to apples.
static func _growth_card(ci: CanvasItem, kind: String, size: Vector2, outline: bool, label: String) -> void:
	var r := Rect2(Vector2(4, 4), size - Vector2(8, 8))
	_shape(ci, _rect(r), Color("fbf3dc"), outline)
	if outline:
		return
	# The name sits on the card itself, dark on cream, so it reads anywhere.
	if not label.is_empty():
		ci.draw_string(UiStyle.font(), Vector2(r.position.x, r.end.y - 8), label, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 16, Color("5a3d28"))
	var c := Vector2(r.get_center().x, r.position.y + (r.size.y - 26) / 2.0)
	var ground := r.end.y - 22 - (24 if not label.is_empty() else 0)
	ci.draw_rect(Rect2(r.position.x + 6, ground, r.size.x - 12, 16), Color("8a6446"))
	match kind:
		"card_seed":
			ci.draw_colored_polygon(_ellipse(Vector2(c.x, ground + 6), Vector2(9, 6), 12), Color("6b4a2e"))
		"card_sprout":
			ci.draw_line(Vector2(c.x, ground), Vector2(c.x, ground - 26), Color("5f8a3f"), 3.0)
			for side: float in [-1.0, 1.0]:
				ci.draw_colored_polygon(_ellipse(Vector2(c.x + side * 9, ground - 26), Vector2(9, 5), 10), Color("7fb04a"))
		"card_sapling", "card_blossom", "card_apples":
			var big := kind != "card_sapling"
			var trunk_h := 54.0 if big else 40.0
			ci.draw_rect(Rect2(c.x - (5 if big else 3), ground - trunk_h, 10 if big else 6, trunk_h), Color("7a5a3a"))
			var crown := Vector2(c.x, ground - trunk_h - (18 if big else 10))
			ci.draw_colored_polygon(_ellipse(crown, Vector2(40, 30) if big else Vector2(22, 18), 18), Color("6f9a52"))
			var dots := [Vector2(-22, -8), Vector2(10, -16), Vector2(24, 4), Vector2(-6, 10), Vector2(-28, 8), Vector2(4, -2)]
			if kind == "card_blossom":
				for d: Vector2 in dots:
					ci.draw_circle(crown + d, 5.0, Color("f6d4dc"))
			elif kind == "card_apples":
				for d: Vector2 in dots:
					ci.draw_circle(crown + d, 6.0, Color("d8442e"))


## A woven basket seen from the side, centred at `at`.
static func _basket_shape(ci: CanvasItem, at: Vector2, half_w: float, half_h: float, color: Color, outline: bool) -> void:
	var pts := PackedVector2Array([at + Vector2(-half_w, -half_h), at + Vector2(half_w, -half_h), at + Vector2(half_w * 0.8, half_h), at + Vector2(-half_w * 0.8, half_h)])
	_shape(ci, pts, color, outline)
	if not outline:
		ci.draw_line(at + Vector2(-half_w * 0.9, 0), at + Vector2(half_w * 0.9, 0), color.darkened(0.3), 1.5)


static func _bowl(ci: CanvasItem, cx: float, h: float, size: Vector2, outline: bool) -> void:
	var pts := PackedVector2Array()
	for i in 13:
		var a := PI * i / 12.0
		pts.append(Vector2(cx + cos(a) * size.x * 0.46, h * 0.7 + sin(a) * h * 0.24))
	_shape(ci, pts, Color("b0704a"), outline)


const TableArt := preload("res://scripts/activity/table_art.gd")


static func _shape(ci: CanvasItem, pts: PackedVector2Array, fill: Color, outline: bool) -> void:
	if outline:
		ci.draw_colored_polygon(pts, Color(OUTLINE, 0.12))
		_dashed(ci, pts)
	else:
		# Painted like a wooden toy: the colour, a soft highlight toward the
		# top-left where the light falls, and a darker rim.
		ci.draw_colored_polygon(pts, fill)
		if pts.size() >= 6:
			var mid := Vector2.ZERO
			for q in pts:
				mid += q
			mid /= pts.size()
			var shine := PackedVector2Array()
			for q in pts:
				shine.append(mid + (q - mid) * 0.62 + (q - mid).length() * Vector2(-0.12, -0.16))
			ci.draw_colored_polygon(shine, Color(fill.lightened(0.35), 0.38))
		var closed := pts.duplicate()
		closed.append(pts[0])
		ci.draw_polyline(closed, fill.darkened(0.35), 2.0, true)


static func _dashed(ci: CanvasItem, pts: PackedVector2Array) -> void:
	for i in pts.size():
		ci.draw_dashed_line(pts[i], pts[(i + 1) % pts.size()], OUTLINE, 2.0, 6.0)


static func _ellipse(c: Vector2, r: Vector2, n: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	return pts


static func _rect(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
