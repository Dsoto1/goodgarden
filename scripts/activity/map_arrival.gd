extends Node2D
## A brief visit on the last square, after the route is complete.
## The same chart can end somewhere different at another reading level.
const Letter := preload("res://scripts/activity/literacy_art.gd")
const Chart := preload("res://scripts/activity/map_art.gd")
var subject := ""
var welcome := ""
var progress := 0.
var _side := 1.
var _inland := 1.
var _across := 0.


func greet(where: Vector2, landmark: String, still: bool) -> void:
	position = where
	# All four corners are destinations. Approach from within the page.
	_side = 1. if where.x < Chart.CENTER.x else -1.
	_inland = 1. if where.y <= Chart.CENTER.y else -1.
	# The mill occupies the square diagonally beside Widow Rose's door.
	_across = 158. if subject == "winter_baskets" and landmark == "door" else 80.
	match subject:
		"find_lamb", "harvest_silas_way", "mtn_wool_trail":
			welcome = "pen_lamb"
		"coast_chart", "lake_regatta":
			welcome = "minnow_friend"
		"lantern_night":
			welcome = "lantern_glow"
		"winter_baskets":
			welcome = "plum_basket"
		"wild_waterfall", "wild_trail":
			welcome = "butterfly"
		"book_journey":
			welcome = "book"
		"community_map":
			welcome = "bells"
		_:
			welcome = "minnow_friend" if landmark in ["boat", "fish", "anchor"] else "swallow_friend"
	move_to_front()
	if still:
		_pose(1.)
	else:
		var animation := create_tween()
		animation.tween_interval(.13)
		animation.tween_method(_pose, 0., 1., .91)


func _pose(fraction: float) -> void:
	var next := snappedf(fraction, .04)
	if progress != next:
		progress = next
		queue_redraw()


func _draw() -> void:
	if progress <= 0.:
		return
	var t := smoothstep(0., 1., progress)
	var x := _side * lerpf(224., 80., t)
	var end_y := _inland * 80.
	var appear := smoothstep(0., .23, progress)
	match welcome:
		"pen_lamb":
			var hop := absf(sin(t * TAU)) * 35.
			var floor_y := end_y + 39.
			draw_colored_polygon(BoardArt._ellipse(Vector2(x, floor_y), Vector2(39., 7.) * appear), Color("66442342"))
			_show(welcome, Vector2(x, floor_y - 42. - hop), 99. * appear, _side > 0.)
			if t > .74:
				_show("heart", Vector2(_side * 65., end_y * .15), 32. * smoothstep(.74, 1., t))
		"minnow_friend":
			for i in 2:
				var p := Vector2(x + _side * i * 65., end_y - sin((t - i * .5) * PI) * 21.)
				_show(welcome, p, (76. - 16. * i) * appear, _side > 0.)
		"lantern_glow":
			for i in 3:
				var rise := smoothstep(i * .17, .66 + i * .17, t)
				_show(welcome, Vector2(_side * (84. + i * 75.), end_y + 45. - 55. * rise), 84. * rise)
		"butterfly", "swallow_friend":
			_show(welcome, Vector2(x, end_y + sin(t * TAU) * 42.), 103. * appear, _side > 0.)
		_:
			_show(welcome, Vector2(_across * _side, end_y - sin(t * PI) * 26.), 92. * appear)


func _show(kind: String, point: Vector2, side: float, flip := false) -> void:
	if side <= 0.:
		return
	if flip:
		draw_set_transform(point, 0., Vector2(-1., 1.))
		point = Vector2.ZERO
	Letter.stamp(self, kind, Rect2(point - Vector2.ONE * side * .5, Vector2.ONE * side))
	if flip:
		draw_set_transform(Vector2.ZERO)
