class_name SeasonRoad
extends Control
## The year as one little road, painted across the top of the calendar: it
## runs through spring, summer, autumn and winter, and the child stands on it
## where the garden is now. The season they are in is bright, the others wait
## in softer colours. Petals, bees' dots, leaves or snowflakes drift over the
## current season (never with "Less motion").

const SEASONS := 4
const PAPER := Color("fbf3dc")
## Sky top, sky low, far hill, near hill for spring, summer, autumn, winter.
const TONES := [
	[Color("bfe3f5"), Color("fbf4e2"), Color("b9d892"), Color("93c56d")],
	[Color("9bd3f3"), Color("fdf1c8"), Color("8fbf62"), Color("6ba64c")],
	[Color("f0cfa6"), Color("fcebcb"), Color("dcae62"), Color("c98f45")],
	[Color("b9cde4"), Color("eef4fa"), Color("dbe6f1"), Color("f6fafd")],
]
const DRIFT := [Color("f6b7ca"), Color("fbe9a0"), Color("d9772b"), Color("ffffff")]

## How far round the year, 0 to 4 (see Almanac.year_position).
var at := 0.5
var _marker: Marker
var _drift: Drift


func _init(year_position := 0.5, height := 126.0) -> void:
	at = clampf(year_position, 0.0, 3.999)
	custom_minimum_size = Vector2(320, height)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func _ready() -> void:
	_drift = Drift.new(self)
	add_child(_drift)
	_marker = Marker.new()
	add_child(_marker)
	resized.connect(_place)
	_place()


## The season index now (0 spring .. 3 winter).
func current() -> int:
	return int(at)


## Where the child's marker stands, for tests.
func marker_x() -> float:
	return _marker.position.x


func _place() -> void:
	_marker.position = Vector2(clampf(at / SEASONS * size.x, 30.0, size.x - 30.0), 0.0)
	_marker.position.y = road_y(_marker.position.x)
	_drift.size = size
	queue_redraw()


## The road's height at `x`: two lazy bends across the year.
func road_y(x: float) -> float:
	return size.y * (0.80 + 0.055 * sin(x / maxf(size.x, 1.0) * TAU * 2.0 + 0.6))


func _hill_y(x: float) -> float:
	return size.y * (0.66 + 0.05 * sin(x / maxf(size.x, 1.0) * TAU * 1.5 + 2.1))


func _far_y(x: float) -> float:
	return size.y * (0.52 + 0.075 * sin(x / maxf(size.x, 1.0) * TAU * 2.5 + 0.4) + 0.03 * sin(x * 0.021))


## One season melts into the next: colour `layer` at `x`.
func _tone(layer: int, x: float) -> Color:
	var t := x / maxf(size.x, 1.0) * SEASONS - 0.5
	var i := clampi(floori(t), 0, SEASONS - 1)
	var j := mini(i + 1, SEASONS - 1)
	var f := smoothstep(0.3, 0.7, clampf(t - i, 0.0, 1.0))
	return (TONES[i][layer] as Color).lerp(TONES[j][layer], f)


func _draw() -> void:
	var w := size.x
	var h := size.y
	var strips := 48
	for k in strips:
		var x0 := w * k / strips
		var x1 := w * (k + 1) / strips
		_quad(x0, x1, 0.0, 0.0, h * 0.7, h * 0.7, _tone(0, x0), _tone(0, x1), _tone(1, x1), _tone(1, x0))
	for k in strips:
		var x0 := w * k / strips
		var x1 := w * (k + 1) / strips
		_quad(x0, x1, _far_y(x0), _far_y(x1), h, h, _tone(2, x0), _tone(2, x1), _tone(3, x1), _tone(3, x0))
	_sky_things()
	for k in strips:
		var x0 := w * k / strips
		var x1 := w * (k + 1) / strips
		_quad(x0, x1, _hill_y(x0), _hill_y(x1), h, h, _tone(3, x0), _tone(3, x1), _tone(3, x1).darkened(0.06), _tone(3, x0).darkened(0.06))
	for i in SEASONS:
		_tree(i)
	_road()
	for i in SEASONS:
		_meadow(i)
	_soften()
	_names()
	_frame()


func _quad(x0: float, x1: float, a0: float, a1: float, b1: float, b0: float, c0: Color, c1: Color, c2: Color, c3: Color) -> void:
	draw_polygon(PackedVector2Array([Vector2(x0, a0), Vector2(x1 + 0.6, a1), Vector2(x1 + 0.6, b1), Vector2(x0, b0)]), PackedColorArray([c0, c1, c2, c3]))


func _span() -> float:
	return size.x / SEASONS


## A sun for summer, a pale one for winter, a cloud or two.
func _sky_things() -> void:
	var s := _span()
	var h := size.y
	var sun := Vector2(s * 1.87, h * 0.28)
	draw_circle(sun, h * 0.19, Color(1.0, 0.93, 0.62, 0.45))
	draw_circle(sun, h * 0.125, Color("f7c948"))
	draw_circle(Vector2(s * 3.88, h * 0.28), h * 0.09, Color(1, 1, 1, 0.75))
	for cloud: Array in [[0.88, 0.26, 1.0], [2.88, 0.30, 0.9], [1.34, 0.22, 0.7]]:
		var c := Vector2(s * float(cloud[0]), h * float(cloud[1]))
		var k: float = h * 0.085 * float(cloud[2])
		for puff: Array in [[-1.1, 0.25, 0.8], [0.0, 0.0, 1.15], [1.15, 0.28, 0.85]]:
			draw_circle(c + Vector2(float(puff[0]), float(puff[1])) * k, k * float(puff[2]), Color(1, 1, 1, 0.8))


## The same tree four times: in blossom, in full leaf, golden and bare.
func _tree(i: int) -> void:
	var x := _span() * (i + 0.2)
	var h := size.y
	var foot := Vector2(x, _hill_y(x) + h * 0.045)
	var top := foot - Vector2(0, h * 0.36)
	var bark := Color("8a6242") if i != 3 else Color("7d6a62")
	draw_line(foot, top, bark, h * 0.055, true)
	draw_line(foot - Vector2(0, h * 0.15), top + Vector2(-h * 0.13, h * 0.02), bark, h * 0.028, true)
	draw_line(foot - Vector2(0, h * 0.2), top + Vector2(h * 0.14, h * 0.05), bark, h * 0.028, true)
	if i == 3:
		for twig: Array in [[Vector2(-0.13, 0.02), Vector2(-0.2, -0.06)], [Vector2(-0.13, 0.02), Vector2(-0.07, -0.08)], [Vector2(0.14, 0.05), Vector2(0.21, -0.03)], [Vector2(0.14, 0.05), Vector2(0.09, -0.07)], [Vector2.ZERO, Vector2(0.01, -0.12)]]:
			draw_line(top + (twig[0] as Vector2) * h, top + (twig[1] as Vector2) * h, bark, h * 0.018, true)
		for snow: Vector2 in [Vector2(-0.13, 0.0), Vector2(0.14, 0.03), Vector2(0.0, -0.02), Vector2(-0.2, -0.07), Vector2(0.21, -0.04), Vector2(0.01, -0.13)]:
			draw_circle(top + snow * h, h * 0.032, Color.WHITE)
		draw_colored_polygon(_oval(foot + Vector2(0, h * 0.01), Vector2(h * 0.13, h * 0.035)), Color.WHITE)
		return
	var crown: Array = [[Color("eea3b9"), Color("f7c3d1"), Color("fde4ea")], [Color("4f8f3d"), Color("6bab4e"), Color("8cc365")], [Color("c4622a"), Color("dd8a33"), Color("efb347")]][i]
	for puff: Array in [[Vector2(-0.13, 0.05), 0.125, 0], [Vector2(0.14, 0.06), 0.12, 0], [Vector2(0.0, 0.02), 0.155, 0],
			[Vector2(-0.09, -0.02), 0.115, 1], [Vector2(0.09, -0.01), 0.11, 1], [Vector2(-0.01, -0.09), 0.115, 1], [Vector2(-0.05, -0.1), 0.06, 2], [Vector2(0.07, -0.05), 0.045, 2]]:
		draw_circle(top + (puff[0] as Vector2) * h, float(puff[1]) * h, crown[puff[2]])
	if i == 0:
		for k in 9:
			var a := k * 2.4
			draw_circle(top + Vector2(cos(a) * 0.17, sin(a) * 0.12 - 0.01) * h, h * 0.014, Color.WHITE)
	elif i == 2:
		for k in 5:
			draw_circle(foot + Vector2(-0.2 + k * 0.1, 0.03 + (k % 2) * 0.03) * h, h * 0.016, crown[k % 3])


func _road() -> void:
	var pts := PackedVector2Array()
	var n := 60
	for k in n + 1:
		var x := -10.0 + (size.x + 20.0) * k / n
		pts.append(Vector2(x, road_y(x)))
	draw_polyline(pts, Color("c9a368"), size.y * 0.15, true)
	draw_polyline(pts, Color("ecd6a6"), size.y * 0.115, true)
	for k in range(1, n, 2):
		draw_circle(pts[k] + Vector2(0, (k % 3 - 1) * size.y * 0.025), size.y * 0.008, Color("cfb27c"))


## Something small to find in each season, beside the road.
func _meadow(i: int) -> void:
	var s := _span()
	var h := size.y
	var put := func(kind: String, fx: float, dy: float, edge: float) -> void:
		var x := s * (i + fx)
		var c := Vector2(x, _hill_y(x) + dy * h)
		Icon.draw(self, kind, Rect2(c - Vector2(edge, edge) * h / 2.0, Vector2(edge, edge) * h))
	match i:
		0:
			put.call("sheep", 0.56, 0.0, 0.25)
			_flowers(i, [Color("f2726f"), Color("ffd45e"), Color("c58be0")])
		1:
			put.call("wheat", 0.58, -0.04, 0.27)
			put.call("wheat", 0.67, -0.02, 0.24)
			_flowers(i, [Color("ffffff"), Color("ffd45e"), Color("7fb0ec")])
		2:
			put.call("apple", 0.56, 0.05, 0.15)
			put.call("apple", 0.64, 0.07, 0.13)
			put.call("leaf", 0.75, 0.02, 0.17)
		3:
			put.call("snowman", 0.6, -0.04, 0.33)


func _flowers(i: int, colours: Array) -> void:
	for k in 7:
		var x := _span() * (i + 0.08 + k * 0.135)
		var p := Vector2(x, size.y * (0.945 + 0.02 * sin(k * 2.0)))
		draw_line(p, p + Vector2(0, size.y * 0.05), Color("4f8a3d"), 2.0, true)
		draw_circle(p, size.y * 0.02, colours[k % colours.size()])


## The seasons the garden isn't in wait behind a thin veil of paper.
func _soften() -> void:
	var s := _span()
	var feather := s * 0.16
	var a := current() * s
	var b := a + s
	var veil := Color(PAPER, 0.56)
	var clear := Color(PAPER, 0.0)
	var stops := [[0.0, veil], [a - feather, veil], [a + feather * 0.4, clear], [b - feather * 0.4, clear], [b + feather, veil], [size.x, veil]]
	for k in stops.size() - 1:
		var x0 := clampf(stops[k][0], 0.0, size.x)
		var x1 := clampf(stops[k + 1][0], 0.0, size.x)
		if x1 - x0 < 0.5:
			continue
		draw_polygon(PackedVector2Array([Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, size.y), Vector2(x0, size.y)]), PackedColorArray([stops[k][1], stops[k + 1][1], stops[k + 1][1], stops[k][1]]))


func _names() -> void:
	var font := get_theme_font("font", "Label")
	var base := get_theme_font_size("font_size", "SmallLabel")
	for i in SEASONS:
		var word := tr(Almanac.SEASONS[i])
		var here := i == current()
		var px := mini(roundi(base * (1.18 if here else 0.86)), roundi(size.y * 0.27))
		var wide := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var c := Vector2(_span() * (i + 0.58), size.y * 0.2)
		if here:
			var tag := StyleBoxFlat.new()
			tag.bg_color = Color("fffaf0")
			tag.border_color = Color("e0a93a")
			tag.set_border_width_all(3)
			tag.set_corner_radius_all(12)
			draw_style_box(tag, Rect2(c.x - wide / 2.0 - 16.0, c.y - px * 0.72, wide + 32.0, px * 1.3))
		draw_string(font, Vector2(c.x - wide / 2.0, c.y + px * 0.24), word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Icon.INK if here else Color(Icon.INK, 0.55))


## Rounded corners: a ring of the page's own paper hides the square ones.
func _frame() -> void:
	var mask := StyleBoxFlat.new()
	mask.draw_center = false
	mask.border_color = PAPER
	mask.set_border_width_all(9)
	mask.set_corner_radius_all(26)
	mask.set_expand_margin_all(8)
	draw_style_box(mask, Rect2(Vector2.ZERO, size))
	var edge := StyleBoxFlat.new()
	edge.draw_center = false
	edge.border_color = Color("d9c194")
	edge.set_border_width_all(3)
	edge.set_corner_radius_all(18)
	draw_style_box(edge, Rect2(Vector2.ZERO, size))


static func _oval(c: Vector2, r: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 18:
		var a := TAU * i / 18.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	return pts


## "You are here": the same face in a ring the map uses, on a little stem so
## its foot stands on the road.
class Marker:
	extends Control
	var _t := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _ready() -> void:
		set_process(not Settings.get_value("reduced_motion"))

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var lift := absf(sin(_t * 2.2)) * 4.0
		var c := Vector2(0, -34.0 - lift)
		draw_colored_polygon(SeasonRoad._oval(Vector2.ZERO, Vector2(13.0 - lift, 4.5 - lift * 0.3)), Color(0.2, 0.14, 0.08, 0.28))
		draw_colored_polygon(PackedVector2Array([c + Vector2(-8, 19), c + Vector2(8, 19), Vector2(0, -2.0 - lift)]), Color("c9483c"))
		draw_circle(c, 24.0, Color("fffaf0"))
		draw_arc(c, 24.0, 0, TAU, 32, Color("c9483c"), 3.5, true)
		Icon.draw(self, "child", Rect2(c - Vector2(19, 19), Vector2(38, 38)))


## A few petals, sparks of pollen, leaves or snowflakes over this season.
class Drift:
	extends Control
	const COUNT := 9
	var _t := 0.0
	var _road: SeasonRoad

	func _init(road: SeasonRoad) -> void:
		_road = road
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _ready() -> void:
		var still: bool = Settings.get_value("reduced_motion")
		set_process(not still)
		visible = not still

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var i := _road.current()
		var s := _road._span()
		for k in COUNT:
			var speed := 0.05 + 0.02 * (k % 4)
			var fall := fposmod(k * 0.37 + _t * speed, 1.0)
			var x := s * (i + 0.06 + 0.88 * fposmod(k * 0.618, 1.0)) + sin(_t * 0.8 + k * 1.7) * 10.0
			var y := size.y * (0.06 + 0.8 * fall)
			var a := smoothstep(0.0, 0.12, fall) * (1.0 - smoothstep(0.8, 1.0, fall))
			var c := Vector2(x, y)
			var tint := Color(SeasonRoad.DRIFT[i], a)
			if i == 1 or i == 3:
				draw_circle(c, 2.6 if i == 1 else 3.0, tint)
			else:
				var d := Vector2.from_angle(_t * 1.4 + k) * (5.0 if i == 0 else 6.5)
				draw_colored_polygon(PackedVector2Array([c - d, c + d.orthogonal() * 0.5, c + d, c - d.orthogonal() * 0.5]), tint)
