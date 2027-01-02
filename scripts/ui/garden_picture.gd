extends Control
## A cutaway of the three mounds, drawn directly onto the meadow.
## The painted sheets are shared with the activity boards. Nothing
## redraws while the child is watching or thinking.
const Art := preload("res://scripts/activity/activity_art.gd")
const GREEN := Color("275e40")
const CREAM := Color("fff1be")
const GOLD := Color("ffd861")
const ROSE := Color("f97691")
var kind := ""
var stamp := ""
var stage := 0
var still := false
var _amount := [0., 0., 0.]
var _order := [0, 0, 0]
var _bee_at := -1
var _from := Vector2.ZERO
var _turn: Tween
var _flight := 1.


func reset() -> void:
	if _turn and _turn.is_valid():
		_turn.kill()
	_amount.fill(0.)
	_order.fill(0)
	_bee_at = -1
	_flight = 1.
	queue_redraw()


func show_find(i: int, number: int) -> void:
	_order[i] = number
	if stage == 2:
		_from = _bee()
		_bee_at = i
		_flight = 1. if still else 0.
	if still:
		_amount[i] = 1.
		queue_redraw()
		return
	if _turn and _turn.is_valid():
		_turn.kill()
	var at := _amount.duplicate()
	_turn = create_tween()
	_turn.tween_method(func(t: float) -> void:
		_flight = smoothstep(0., .52, t)
		for j in 3:
			if _order[j]:
				_amount[j] = lerpf(at[j], 1., t)
		queue_redraw(), 0., 1., .86)


func _ground() -> float:
	return size.y * (.58 if stage == 0 else .65)


func _foot(i: int) -> Vector2:
	return Vector2(size.x * .5 + (i - 1) * minf(348., size.x * .287), _ground())


func target(i: int) -> Vector2:
	var centre := _foot(i)
	var base := [.39, .353, .424][stage] as float
	centre.y = maxf(231., size.y * base) + (28. if i != 1 else -6.)
	return centre


func _bee() -> Vector2:
	if _bee_at < 0:
		return target(0) + Vector2(-99, -88)
	var there := target(_bee_at) + Vector2(42, -49)
	if _flight >= 1.:
		return there
	return _from.lerp(there, _flight) + Vector2.UP * sin(_flight * PI) * 72.


func _painting(what: String, c: Vector2, edge: float) -> void:
	Art.paint(self, Art.picture(what), Rect2(c - Vector2.ONE * edge * .5, Vector2.ONE * edge))


func _stamp(what: String, c: Vector2, edge: float) -> void:
	Icon.draw(self, what, Rect2(c - Vector2.ONE * edge * .5, Vector2.ONE * edge))


func _draw() -> void:
	if size.x < 100 or kind.is_empty():
		return
	_earth()
	for i in 3:
		var spot := target(i)
		var base := _foot(i)
		var t: float = _amount[i]
		match stage:
			0:
				_seed(base, spot, t)
			1:
				_sunshine(base, spot, t)
			2:
				_blossom(base, spot, t)
		if t > 0.:
			_number(base + Vector2(79, 28), _order[i])
			if not still and t < 1.:
				for j in 6:
					var ray := Vector2.from_angle(j * TAU / 6.)
					_glint(base + Vector2.UP * 52. + ray * (25. + t * 84.), 13. * sin(PI * t))
	if stage == 2:
		_painting("bee", _bee(), 114.)
	elif stage == 0:
		_painting("worm", Vector2(size.x * .84, _ground() + size.y * .18), 112.)
	elif not 0 in _order:
		_painting("butterfly", target(1) + Vector2(80, 46), 110.)
	_sign()


func _earth() -> void:
	var y := _ground()
	Art.cover(self, Art.picture("soil_bed"), Rect2(0, y, size.x, size.y - y))
	# A softly broken edge at the lawn, with flecks of moss and pebbles.
	var rng := RandomNumberGenerator.new()
	rng.seed = 4100
	for x in range(-10, ceili(size.x + 12), 20):
		var p := Vector2(x, y)
		draw_circle(p, rng.randf_range(14., 22.), Color("703919"), true, -1, true)
		draw_circle(p + Vector2.UP * 4., rng.randf_range(12., 16.), Color("98542a"), true, -1, true)
		var cover := rng.randf_range(9., 19.)
		_oval(p + Vector2.UP * cover, Vector2(21, 8), 0., Color("6d8033"))
		_oval(p + Vector2(-4, -cover-2), Vector2(16, 5), -.1, Color("b8c844"))
		if rng.randf() < .36:
			for side: float in [-1.,1.]:
				_oval(p + Vector2(6 * side, -cover-9), Vector2(5, 15), side * .62, Color("84ac33"))
	for side: float in [-1.,1.]:
		var edge := Vector2(size.x * .5 + side * minf(size.x * .44, 563.), y)
		_painting("leaf_mint", edge - Vector2(side * 28., 32.), 74.)
		_painting("flower_yellow", edge + Vector2(side * 19., -32.), 75.)
		_painting("pressed_daisy", edge + Vector2(-side * 9., -7.), 56.)
	for i in 15:
		var spot := Vector2((i + .39) * size.x / 15, y + rng.randf_range(46., size.y - y - 95.))
		_painting("pebble", spot, rng.randf_range(16., 45.))


func _crop(at: Vector2, edge: float) -> void:
	_stamp(stamp, at, edge)


func _sign() -> void:
	var board := get_theme_stylebox("normal", "StoryButton")
	draw_style_box(board, Rect2(size.x * .5 - 423, 14, 846, 137))
	_crop(Vector2(size.x * .5 - 360, 81), 91)
	var current := Vector2(76., size.y - 70.)
	draw_style_box(board, Rect2(22, size.y - 118, 351, 96))
	for i in 4:
		var at := current + Vector2.RIGHT * (81 * i)
		if i == stage:
			draw_circle(at, 37, Color("145649"), true, -1, true)
			draw_circle(at, 33, Color("fff8db"), true, -1, true)
		if i == 3:
			_crop(at, 52)
		else:
			if i == 0:
				_grain(at, 46.)
			else:
				_painting("card_sprout" if i == 1 else "leaf_mint", at, 56)
			draw_polyline(PackedVector2Array([at + Vector2(37, -6), at + Vector2(43, 0), at + Vector2(37, 6)]), Color("a15f27"), 3., true)


func _oval(c: Vector2, radii: Vector2, angle: float, ink: Color) -> void:
	draw_set_transform(c, angle, Vector2(1., radii.y / radii.x))
	draw_circle(Vector2.ZERO, radii.x, ink, true, -1., true)
	draw_set_transform(Vector2.ZERO)


func _glint(p: Vector2, r: float) -> void:
	var star := PackedVector2Array()
	for i in 8:
		star.append(p + Vector2.from_angle(i * PI / 4.) * (r if i % 2 == 0 else r * .28))
	draw_colored_polygon(star, Color("fffcda"))


func _number(at: Vector2, n: int) -> void:
	draw_circle(at, 24, Color("673419"), true, -1, true)
	draw_circle(at, 21, GOLD, true, -1, true)
	draw_string(UiStyle.font(), at + Vector2(-21, 11), str(n), HORIZONTAL_ALIGNMENT_CENTER, 42., 34, Color("55301e"))


func _roots(at: Vector2, progress: float) -> void:
	if progress < .01:
		return
	var length := minf(238., (size.y - _ground() - 138.) * .91)
	for i in 3:
		var old := at + Vector2.UP * 2
		var side := float(i - 1)
		for j in ceili(11 * progress):
			var t := minf((j + 1) / 11., progress)
			var here := at + Vector2(side * t * 89. + sin(t * 8. + i + at.x) * 10., t * length * (1. if i == 1 else .74))
			draw_line(old, here + Vector2.DOWN, Color("be8744"), 8. - t * 6., true)
			draw_line(old, here, CREAM, 6. - t * 4., true)
			if j % 3 == 1 and progress > t:
				var twig := Vector2((15. + 11. * t) * (-1 if j % 2 else 1), 15.)
				draw_line(here, here + twig * minf(1., (progress - t) * 6.), CREAM, 2., true)
			old = here


func _grain(at: Vector2, edge: float) -> void:
	if kind == "bean":
		_painting("bean_seed", at, edge)
		return
	var coat := Color("412824") if kind in ["sunflower", "poppy", "lavender"] else Color("bc7937")
	var r := edge * .47
	var w := .46 if kind in ["daisy", "lavender", "sunflower"] else .72
	_oval(at, Vector2(r*w, r), .65, coat.darkened(.48))
	_oval(at + Vector2(0,-2), Vector2(r*w*.9, r*.91), .65, coat)
	_oval(at + Vector2(-.17,-.12)*r, Vector2(r*w*.47, r*.76), .65, coat.lightened(.34))
	_oval(at + Vector2(-.24,-.29)*r, Vector2(r*w*.14, r*.38), .65, CREAM)
	if kind == "sunflower":
		_oval(at + Vector2(.18,.1)*r, Vector2(2., r*.66), .65, CREAM)


func _seed(base: Vector2, spot: Vector2, t: float) -> void:
	var growth := smoothstep(.38, 1., t)
	_roots(base + Vector2.DOWN * 19., growth)
	_grain(base + Vector2.UP * 4., 74.)
	if growth > .05:
		_sprout(base + Vector2.UP * 18, 64. * growth, growth)
	var fall := smoothstep(0., .45, t)
	if fall < 1.:
		_dew(spot.lerp(base, fall), 1. - fall * .55)


func _dew(c: Vector2, s: float) -> void:
	var shape := PackedVector2Array()
	for i in 50:
		var a := i * TAU / 50.
		shape.append(Vector2(sin(a) * (41. - 22. * cos(a)), -56. * cos(a) - 24. * pow(maxf(0., cos(a)), 6.)))
	for layer in 4:
		var scale_by := [1.12, 1., .9, .72][layer] as float
		draw_set_transform(c + Vector2.DOWN * s * layer * 4., 0., Vector2.ONE * s * scale_by)
		draw_colored_polygon(shape, [Color("ffffe8"), Color("187c99"), Color("30bcdf"), Color("72e4f2")][layer])
	draw_set_transform(Vector2.ZERO)
	_oval(c + Vector2(-17, -12) * s, Vector2(9, 22) * s, .32, Color.WHITE)
	draw_circle(c + Vector2(-24, 21) * s, 5 * s, Color.WHITE)
	_glint(c + Vector2(50, -49) * s, 15 * s)


func _sprout(base: Vector2, height: float, openness: float) -> void:
	var top := base - Vector2(0., height)
	draw_line(base, top, GREEN, 14., true)
	draw_line(base + Vector2.LEFT * 3, top + Vector2.LEFT * 3, Color("95b538"), 5., true)
	for side: float in [-1., 1.]:
		var turn := side * (.48 + .51 * openness)
		var edge := 38. + 88. * openness
		var c := top + Vector2.UP.rotated(turn) * edge * .42
		draw_line(top, c, GREEN, 6., true)
		draw_set_transform(c, turn)
		_painting("leaf_bay" if kind in ["lavender","thrift"] else "leaf_mint", Vector2.ZERO, edge)
		draw_set_transform(Vector2.ZERO)


func _sunshine(base: Vector2, spot: Vector2, t: float) -> void:
	var lit := smoothstep(.19, .92, t)
	if t > .0:
		draw_colored_polygon(PackedVector2Array([spot + Vector2(-17, 0), spot + Vector2(17, 0), base + Vector2(101, 0), base - Vector2(101, 0)]), Color(1., .93, .25, .46 * lit))
	_stamp("sun", spot - Vector2(0, (1. - lit) * 20.), 132.)
	if t < 1.:
		var slide := smoothstep(.0, .8, t)
		var cloud := spot + Vector2(68, -23) * slide
		var ink := Color("fffcee")
		ink.a = 1. - slide
		for j in 2:
			var hue := Color(.31, .61, .74, ink.a) if j == 0 else ink
			var puff := cloud + Vector2.DOWN * (6 - j * 6)
			_oval(puff + Vector2(-45, 9), Vector2(44, 35), -.1, hue)
			_oval(puff + Vector2(44, 10), Vector2(39, 33), .13, hue)
			draw_circle(puff + Vector2(-6, -7), 47, hue, true, -1, true)
	_roots(base, .85)
	_sprout(base, 32 + lit * 45, .25 + lit * .75)


func _blossom(base: Vector2, spot: Vector2, t: float) -> void:
	_roots(base, 1.)
	_sprout(base, (base.y - spot.y) * .37, .8)
	draw_line(base + Vector2.UP * 16, spot, GREEN, 10., true)
	draw_line(base + Vector2(-2, -14), spot + Vector2.LEFT * 2, Color("9ec847"), 3., true)
	var ink := Color("fffde5")
	var petals := 6
	match kind:
		"sunflower":
			petals = 17
			ink = Color("ffba19")
		"lavender": ink = Color("b493ee")
		"thrift", "sweetpea", "bean": ink = ROSE
		"strawberry": petals = 5
	var reached := smoothstep(.49, .86, t)
	var radius := 1. + .09 * reached
	var painted := {"daisy": "pressed_daisy", "poppy": "flower_red", "pumpkin": "flower_yellow"}
	if kind in painted or kind == "rose":
		if kind == "rose":
			_crop(spot, 177. * radius)
		else:
			_painting(painted[kind], spot, 159. * radius)
		if reached > 0.:
			_stamp("heart", spot, 53. * reached)
		return
	for j in petals:
		var angle := j * TAU / petals
		var offset := Vector2.from_angle(angle)
		var at := spot + offset * 43. * radius
		var width := minf(30., 178. / petals)
		_oval(at + Vector2.DOWN * 3., Vector2(40, width + 2) * radius, angle, ink.darkened(.39))
		_oval(at, Vector2(38, width) * radius, angle, ink)
		_oval(at - Vector2.DOWN * 3., Vector2(31, width * .63) * radius, angle, ink.lightened(.34))
	draw_circle(spot, 35., Color("97551d"), true, -1, true)
	draw_circle(spot, 31., Color("67301e") if kind == "sunflower" else GOLD, true, -1, true)
	for j in 11:
		var seed := spot + Vector2.from_angle(j * TAU / 11.) * 21.
		draw_circle(seed, 3., Color("ffc256") if kind == "sunflower" else Color("e07d27"), true, -1, true)
	if reached > 0.:
		_stamp("heart", spot, 54. * reached)
