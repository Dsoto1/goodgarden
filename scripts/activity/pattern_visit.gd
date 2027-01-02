extends Node2D
## The visitor follows the child's actual row. Only this small layer needs
## repainting during the greeting. No process callback or animated texture.
const Art := preload("res://scripts/activity/builder_art.gd")
var subject: String
var width: float
var style: String
var stops: Array
var progress := -1.
var _trail := PackedVector2Array()


func duration() -> float:
	match style:
		"path": return 1.95
		"sea_signal_flags": return 1.67
		"border", "bunting": return 1.34
	return .96


func celebrate(reduced: bool) -> void:
	move_to_front()
	if style == "path":
		_trail.append(Vector2(61, 263))
		# A small bound to the first stone, longer leaps through the row.
		for k in range(0, stops.size(), 2):
			_trail.append(stops[k] - Vector2(0, width * .15))
		_trail.append(Vector2(942, 260))
	if reduced:
		_pose(1.)
	else:
		var tween := create_tween()
		tween.tween_interval(.14)
		tween.tween_method(_pose, 0., 1., duration())


func _pose(value: float) -> void:
	var poses := ceilf(duration() * 30.)
	var snapped := roundf(value * poses) / poses
	if snapped != progress:
		progress = snapped
		queue_redraw()


func _draw() -> void:
	if style == "path":
		_hops()
		return
	if progress <= 0.:
		return
	var t := smoothstep(0., 1., progress)
	var last: Vector2 = stops.back()
	match style:
		"sea_signal_flags":
			var x := 311. + 422. * t
			var y := 374. + 4. * sin(t * TAU * 2.)
			draw_colored_polygon(BoardArt._ellipse(Vector2(x - 20., y + 62.), Vector2(110., 9.)), Color("fffbe2ab"))
			Art.icon(self, "striped_sail", x, y, 164., 147.)
		"bunting":
			# Lights come on in order, one for every flag.
			for i in stops.size():
				var glow := smoothstep(0., 1., progress * (stops.size() + 1) - i)
				if glow > 0.:
					var p: Vector2 = stops[i] + Vector2(0, width * .45 + 37)
					draw_line(p - Vector2(0, 37), p - Vector2(0, 14), Color("603316"), 2., true)
					draw_circle(p, 33 * glow, Color("ffb62940"), true, -1., true)
					draw_circle(p, 22 * glow, Color("ffeb8699"), true, -1., true)
					Art.icon(self, "lantern_glow", p.x, p.y, 29. * glow, 38. * glow)
		"harvest_garland":
			Art.icon(self, "nest_flight" if t < .86 else "nest_bluebird", 780. - 250. * t, 66. + 39. * t - 11. * sin(t * TAU), 117., 111.)
		"plank":
			Art.icon(self, "wild_vase", 500, 220 - 80 * t, 162 * t, 162 * t)
			for x in [229., 771.]:
				Art.icon(self, "cake_slice", x, 209 - 25 * t, 84. * t, 76. * t)
		"book_border":
			Art.icon(self, "butterfly_rest", 503 + 356 * t, 119 + 60 * t - sin(PI * t) * 52, 91, 90)
		"border":
			var from: Vector2 = stops[0]
			var x := lerpf(from.x, last.x, t)
			var y := from.y - 65. - absf(sin(3. * PI * t)) * 84.
			var bee := subject == "garden_flower_border"
			var kind := "golden_bee" if bee else ("butterfly" if t < .94 else "butterfly_rest")
			Art.icon(self, kind, x, y, 104, 93)


func _hops() -> void:
	if progress <= 0.:
		Art.icon(self, "bunny_wait", 61, 222, 119, 99)
		return
	if progress >= 1.:
		Art.icon(self, "bunny_home", 941, 194, 111, 135)
		return
	var at := progress * (_trail.size() - 1)
	var leg := int(at)
	var u := at - leg
	var p := _trail[leg].lerp(_trail[leg + 1], u)
	var height := 4. * u * (1. - u)
	var span := _trail[leg].distance_to(_trail[leg + 1])
	draw_colored_polygon(BoardArt._ellipse(p + Vector2(0, 6), Vector2(40 - height * 13, 7)), Color("163a4940"))
	p.y -= 41 + height * clampf(.58 * span, 41., 89.)
	Art.icon(self, "bunny_leap" if height > .5 else "bunny_wait", p.x, p.y, 118 + height * 11, 105)
