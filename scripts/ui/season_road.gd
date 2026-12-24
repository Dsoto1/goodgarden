class_name SeasonRoad
extends Control
## The year as one little road, painted across the top of the calendar: it
## runs through spring, summer, autumn and winter, and the child stands on it
## where the garden is now. The season they are in is bright, the others wait
## in softer colours. Petals, bees' dots, leaves or snowflakes drift over the
## current season (never with "Less motion").

const Fit := preload("res://scripts/ui/painting_fit.gd")
const SEASONS := 4
const PAPER := Color("fbf3dc")
var _seasons := preload("res://scripts/ui/storybook.gd").art("seasons")
const DRIFT := [Color("f6b7ca"), Color("fbe9a0"), Color("d9772b"), Color("ffffff")]

## How far round the year, 0 to 4 (see Almanac.year_position).
var at := 0.5
var waits := false # for the calendar to find its size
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


func _draw() -> void:
	if waits:
		return
	# Four paintings, one texture. The time marker and seasonal drift
	# still follow the child's actual progress along the road.
	var tile := _seasons.get_size() / 2.0
	for i in SEASONS:
		var source := Rect2(Vector2(i % 2, i / 2) * tile, tile).grow(-2)
		var panel := Rect2(i * _span(), 0, _span(), size.y)
		draw_texture_rect_region(_seasons, panel, Fit.crop(source, panel.size))
	_road()
	_soften()
	_names()
	_frame()


func _span() -> float:
	return size.x / SEASONS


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


func _soften() -> void:
	var s := _span()
	var feather := s * 0.16
	var a := current() * s
	var b := a + s
	var veil := Color(PAPER, 0.36)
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
		if not here:
			draw_rect(Rect2(c.x - wide / 2 - 8, c.y - px * 0.72, wide + 16, px * 1.3), Color(PAPER, 0.9))
		else:
			var tag := StyleBoxFlat.new()
			tag.bg_color = Color("fffaf0")
			tag.border_color = Color("e0a93a")
			tag.set_border_width_all(3)
			tag.set_corner_radius_all(12)
			draw_style_box(tag, Rect2(c.x - wide / 2.0 - 16.0, c.y - px * 0.72, wide + 32.0, px * 1.3))
		draw_string(font, Vector2(c.x - wide / 2.0, c.y + px * 0.24), word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Icon.INK)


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
