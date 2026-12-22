extends Control
## A cloth-bound book on the felt. The little pictures are the actual pieces
## the child will meet on turning the page.

const GOLD := Color("eac67f")
const LIGHT := Color("fff1c2")
const CENTRE := 514.0
const FIGURE := Vector2(56, 96)

# Cloth dye and a miniature, back to front. Each piece has a horizontal
# offset, a baseline, and a scale (negative turns the piece to face left/right).
const COVERS := {
	"creation": ["195554", ["sun", -100, 149, 1.75], ["moon", 106, 147, 1.8], ["plants", 0, 282, 2.17]],
	"noah": ["224763", ["rainbow", 0, 216, 4.44], ["ark", 0, 283, 2.05], ["dove", 119, 136, 1.54]],
	"nativity": ["303b68", ["joseph", 65, 267, 1.96], ["mary", -65, 267, 1.82], ["manger", 0, 294, 2.15]],
	"fishers": ["205266", ["boat", -63, 263, 2.25], ["jesus", 61, 270, 2.18], ["net", -13, 293, 1.84]],
	"calming_storm": ["2c4063", ["boat", 63, 239, 2.1], ["jesus", -51, 279, 2.08], ["waves", 58, 284, 1.68]],
	"five_thousand": ["6d373e", ["jesus", -34, 266, 1.94], ["loaves", 64, 282, 2.27], ["fish", -80, 286, 1.81]],
	"jesus_and_children": ["703959", ["jesus", 0, 266, 1.92], ["child_a", -80, 287, 1.98], ["child_b", 80, 284, 1.85]],
	"zacchaeus": ["285448", ["tree", 46, 285, 2.4], ["zacchaeus", 85, 198, 1.37], ["jesus", -60, 278, 1.9]],
	"empty_tomb": ["583868", ["sun", -100, 136, 1.8], ["angel", 23, 270, 2.06], ["stone", -62, 294, 1.82]],
	"good_shepherd": ["245044", ["shepherd", 0, 269, 2.04], ["sheep_1", -85, 287, -1.91], ["sheep_2", 86, 279, 1.72]],
	"lost_sheep": ["374568", ["flock", -94, 229, 1.72], ["shepherd", -6, 269, 2.04], ["lost", 89, 293, 2.01]],
	"good_samaritan": ["793e34", ["traveler", 68, 264, 1.82], ["samaritan", -70, 269, 1.92], ["donkey", 14, 292, 1.6]],
	"sower": ["794632", ["wheat", 67, 269, 2.2], ["sower", -43, 278, 2.05], ["bird", -114, 221, -1.61]],
	"mustard_seed": ["295343", ["bush", 0, 284, 2.09], ["bird_a", -98, 155, -1.8], ["bird_b", 95, 218, 1.92]],
	"leaven": ["703e50", ["woman", 0, 266, 1.92], ["flour", -85, 283, 1.94], ["dough", 87, 289, 2.05]],
	"forgiving_father": ["613858", ["older", 103, 261, 1.7], ["father", 1, 277, 2.02], ["younger", -78, 287, 1.78]],
}
# Clouds and birds hang in the sky. Grounded pieces sit at different depths
# within the same wooden figure rectangle.
const ANCHOR := {
	"rainbow": 77, "sun": 46, "moon": 48, "dove": 56, "bird": 56, "sheep": 79,
	"ark": 77, "boat": 81, "stone_round": 84, "flock": 88, "net": 86,
	"waves": 91, "fish": 88, "flour": 88, "dough": 88, "loaves": 90, "donkey": 89,
}

static var _glow: GradientTexture2D
var _story: ActivityDefinition
var _painting: Texture2D


func setup(definition: ActivityDefinition) -> void:
	_story = definition
	_painting = preload("res://scripts/activity/story_paint.gd").illustration(definition.id)
	size = ActivityStep.BOARD_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _draw() -> void:
	if not _story:
		return
	var cover: Array = COVERS.get(_story.id, ["244662"])
	_binding(Color(cover[0]))
	_illumination()
	if _painting:
		var frame := Rect2(305, 60, 418, 232)
		draw_rect(frame.grow(6), GOLD)
		draw_rect(frame.grow(3), Color("4a311e"))
		draw_texture_rect(_painting, frame, false)
	elif not _story.steps.is_empty():
		_miniature(cover, _story.steps[0].get("figures", []))
	_lettering(tr(_story.title), 369, 64, 76, 756, LIGHT)
	var passage := str(_story.source.get("reference", "")).replace("-", "–")
	_lettering(passage + "  ·  CSB", 444, 37, 54, 460, GOLD)


func _miniature(cover: Array, pieces: Array) -> void:
	# A newly written story can still use its first pieces as a frontispiece.
	if cover.size() == 1:
		var n := mini(pieces.size(), 3)
		for i in n:
			var x := CENTRE + (i - (n - 1) / 2.0) * 102
			_figure(pieces[i], Vector2(x, 271), 1.86)
		return
	var figures := {}
	for piece: Dictionary in pieces:
		figures[piece.id] = piece
	for i in range(1, cover.size()):
		var p: Array = cover[i]
		if figures.has(p[0]):
			_figure(figures[p[0]], Vector2(CENTRE + p[1], p[2]), p[3])


func _binding(dye: Color) -> void:
	# Rounded boards, gilded page edges and a silk marker peeking out below.
	var edge := dye.darkened(0.58)
	_panel(Rect2(51, 34, 906, 504), Color("070b1c83"), 20)
	_panel(Rect2(46, 28, 906, 503), edge, 18)
	_panel(Rect2(72, 48, 873, 477), Color("b37d46"), 11)
	for y in [516, 519, 522]:
		draw_line(Vector2(89, y), Vector2(938, y), Color("f6d994"), 2)
	draw_colored_polygon(PackedVector2Array([Vector2(794, 513), Vector2(830, 513), Vector2(830, 550), Vector2(812, 540), Vector2(794, 550)]), Color("ae3e3e"))
	draw_line(Vector2(799, 516), Vector2(799, 544), GOLD, 1.4)
	_panel(Rect2(46, 21, 906, 496), edge, 17)
	_panel(Rect2(49, 23, 900, 490), dye.lightened(0.18), 15)
	_panel(Rect2(50, 26, 898, 486), dye, 14)
	# Fine warp and weft stay still on redraw.
	for x in range(66, 943, 5):
		draw_line(Vector2(x, 29), Vector2(x, 508), Color("ffe1ab0b"))
	for y in range(30, 510, 4):
		draw_line(Vector2(58, y), Vector2(943, y), Color("10081d10"))
	# Raised spine with gilt bands.
	_panel(Rect2(47, 22, 42, 497), dye.darkened(0.28), 10)
	for x in range(49, 89):
		var light := sin((x - 49) * PI / 40)
		draw_line(Vector2(x, 27), Vector2(x, 513), Color(LIGHT, 0.16 * light * light))
	draw_line(Vector2(91, 25), Vector2(91, 514), edge, 5)
	for y in [65, 90, 445, 470]:
		draw_line(Vector2(49, y + 4), Vector2(87, y + 4), edge, 7)
		draw_line(Vector2(49, y), Vector2(87, y), GOLD, 4)
		draw_line(Vector2(55, y - 1), Vector2(69, y - 1), LIGHT, 2)
	_star(Vector2(68, 267), 12)
	for side: float in [-1.0, 1.0]:
		draw_line(Vector2(68, 267 + side * 24), Vector2(68, 267 + side * 130), GOLD)
		draw_circle(Vector2(68, 267 + side * 131), 2.5, LIGHT, true, -1, true)
	for inset in range(0, 30, 2):
		draw_rect(Rect2(95, 27, 849, 482).grow(-inset), Color(edge, 0.22 - 0.007 * inset), false, 2)
	# Two hairline rules and a leaf in each corner.
	var frame := Rect2(110, 44, 808, 450)
	draw_rect(frame, GOLD, false, 2)
	draw_rect(frame.grow(-6), Color(GOLD, 0.62), false, 1)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var corner := frame.get_center() - Vector2(sx, sy) * frame.size * 0.5
			draw_set_transform(corner, 0, Vector2(sx, sy))
			_leaf(Vector2(9, 9), Vector2(46, 46), 8)
			_leaf(Vector2(9, 9), Vector2(66, 15), 5)
			_leaf(Vector2(9, 9), Vector2(15, 66), 5)
			_star(Vector2(6, 6), 11)
	draw_set_transform(Vector2.ZERO)


func _panel(rect: Rect2, ink: Color, radius: int) -> void:
	var panel := StyleBoxFlat.new()
	panel.bg_color = ink
	panel.set_corner_radius_all(radius)
	draw_style_box(panel, rect)


func _illumination() -> void:
	var hearth := Vector2(CENTRE, 193)
	# A soft pool of light and small rays like the tooling on a gilt binding.
	if _glow == null:
		_glow = GradientTexture2D.new()
		_glow.width = 256
		_glow.height = 128
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1, 0.5)
		_glow.gradient = Gradient.new()
		_glow.gradient.colors = PackedColorArray([Color("ffce71bf"), Color("ffce7100")])
		_glow.gradient.add_point(0.5, Color("ffce716b"))
	draw_texture_rect(_glow, Rect2(hearth - Vector2(266, 148), Vector2(532, 296)), false)
	for index in range(-12, 13):
		var direction := Vector2.from_angle(-PI / 2 + index * PI / 23) * Vector2(1.5, 1)
		draw_line(hearth + direction * 43, hearth + direction * (124 if index % 2 == 0 else 106), Color("ffdb8b58"), 1.8, true)
	# Paired branches rise from the base of the miniature.
	for side: float in [-1.0, 1.0]:
		draw_set_transform(Vector2(CENTRE, 0), 0, Vector2(side, 1))
		var stem := PackedVector2Array()
		for i in 41:
			var t := i * 0.04
			var point := Vector2(125 + 136 * sin(t), 147 + 145 * cos(t))
			stem.append(point)
			if i % 5 == 3:
				var direction := Vector2(cos(t), -sin(t))
				_leaf(point, point + direction.rotated(0.58) * 43, 6)
				_leaf(point, point + direction.rotated(-0.71) * 31, 5)
				draw_circle(point + direction * 12, 2.4, LIGHT, true, -1, true)
		draw_polyline(stem, GOLD, 2.1, true)
		for star: Vector3 in [Vector3(76, 84, 6), Vector3(161, 111, 10), Vector3(202, 166, 6), Vector3(190, 209, 4), Vector3(275, 84, 4), Vector3(322, 198, 6)]:
			_star(Vector2(star.x, star.y), star.z)
		draw_line(Vector2(247, 430), Vector2(303, 430), GOLD, 1.5)
		_star(Vector2(315, 430), 7)
	draw_set_transform(Vector2.ZERO)
	_star(Vector2(CENTRE, 72), 13)


func _leaf(base: Vector2, tip: Vector2, width: float) -> void:
	var mid := base.lerp(tip, 0.46)
	var side := base.direction_to(tip).orthogonal() * width
	draw_colored_polygon(PackedVector2Array([base, mid + side, tip, mid - side]), GOLD)
	draw_colored_polygon(PackedVector2Array([base, mid + side, tip]), Color("ba874d"))


func _star(at: Vector2, radius: float) -> void:
	var points := PackedVector2Array()
	for i in 8:
		points.append(at + Vector2.from_angle(i * PI / 4) * radius * (1.0 if i % 2 == 0 else 0.28))
	draw_colored_polygon(points, LIGHT)


func _figure(piece: Dictionary, foot: Vector2, magnification: float) -> void:
	var direction := Vector2(magnification, absf(magnification))
	var shape := str(piece.get("shape", ""))
	var anchor := Vector2(FIGURE.x / 2, ANCHOR.get(shape, 95))
	if shape == "short":
		# Zacchaeus sits in the fork of the sycamore.
		var branch := PackedVector2Array([foot + Vector2(-39, 36), foot + Vector2(-16, 6), foot + Vector2(36, -4)])
		draw_polyline(branch, Color("785033"), 11, true)
		draw_polyline(branch, Color("bd8242"), 4, true)
	elif shape not in ["rainbow", "sun", "moon", "dove", "bird"]:
		draw_set_transform(foot, 0, direction * Vector2(1, 0.18))
		draw_circle(Vector2.ZERO, 25, Color("120a1f57"), true, -1, true)
	draw_set_transform(foot - anchor * direction, 0, direction)
	var data := piece.duplicate()
	data.erase("label")
	PieceArt.draw(self, "figure:%s" % piece.get("kind", piece.id), FIGURE, false, data)
	draw_set_transform(Vector2.ZERO)


func _lettering(words: String, baseline: float, point_size: int, max_px: int, width: int, ink: Color) -> void:
	var font := UiStyle.font()
	var px := mini(max_px, int(point_size * UiStyle.text_scale()))
	while px > 18 and font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
		px -= 1
	var start := Vector2(CENTRE - width * 0.5, baseline)
	draw_string(font, start + Vector2(1, 3), words, HORIZONTAL_ALIGNMENT_CENTER, width, px, Color("1b0c24ba"))
	draw_string(font, start, words, HORIZONTAL_ALIGNMENT_CENTER, width, px, ink)
