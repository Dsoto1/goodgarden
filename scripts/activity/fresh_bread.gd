extends Node2D
## One breath of steam after the last loaf goes in. Nothing to press, and
## nothing ticking once the steam has risen. Only the baking stone uses this.

var _rounds: Array[Vector2] = []
var _middle := Vector2.INF
var _heat := 0.0


func rise(slots: Array[DropSlot], still: bool) -> void:
	for slot in slots:
		var loaf := slot.contents[0]
		# The placement rings have done their job. Leave the crust and
		# its shadow on the stone, without changing shared lesson data.
		loaf.data = loaf.data.duplicate()
		loaf.data["plain"] = true
		loaf.self_modulate = Color(1.08, .94, .81)
		loaf.queue_redraw()
		var at := Vector2(slot.center().x, slot.position.y + 3)
		if slot.accepts == "loaf_round":
			_rounds.append(at)
		elif slot.accepts == "loaf_long" and at.y < _middle.y:
			_middle = at
	if still:
		_warm(1.)
	else:
		var puff := create_tween()
		puff.tween_interval(.15)
		puff.tween_method(_warm, 0., 1., .95)


func _warm(t: float) -> void:
	var pose := snappedf(t, .05)
	if _heat != pose:
		_heat = pose
		queue_redraw()


func _draw() -> void:
	if _heat <= 0.:
		return
	for at in _rounds:
		_curl(at, 1., 62)
		_curl(at, -1., 43)
	if _middle.is_finite():
		_heart(-1.)
		_heart(1.)


## Start above the highest baguette. The two trails cross, loop out
## and touch again just before the board closes.
func _heart(side: float) -> void:
	var pts := PackedVector2Array()
	var cross := Vector2(0, -20)
	var length := smoothstep(0., .9, _heat)
	for i in 1 + ceili(length * 30):
		var p: Vector2
		if i < 6:
			p = Vector2(-9, 3).bezier_interpolate(Vector2(-14, -9), Vector2(-11, -12), cross, i / 6.)
		else:
			p = cross.bezier_interpolate(Vector2(57, -52), Vector2(12, -77), Vector2(0, -46), (i - 6) / 24.)
		pts.append(_middle + Vector2(p.x * side, p.y - _heat * 5))
	_steam(pts, true)


func _curl(at: Vector2, side: float, height: float) -> void:
	var pts := PackedVector2Array()
	var h := height * smoothstep(0., .82, _heat)
	for i in 17:
		var t := i / 16.
		var drift := side * 12 + sin(t * TAU - _heat * 3. + side) * 6.
		pts.append(at + Vector2(drift, -h * t - 4 * _heat))
	_steam(pts)


func _steam(pts: PackedVector2Array, heart := false) -> void:
	var glow := PackedColorArray()
	var mist := PackedColorArray()
	for i in pts.size():
		var t := i / float(pts.size() - 1)
		var fade := smoothstep(0., .26, _heat) * smoothstep(0., .22, t)
		var joined := smoothstep(.71, .95, _heat) if heart else 0.
		fade *= lerpf(smoothstep(0., .36, 1. - t), 1., joined)
		glow.append(Color(.95, .46, .11, .31 * fade))
		mist.append(Color(1., .97, .82, .96 * fade))
	draw_polyline_colors(pts, glow, 10., true)
	draw_polyline_colors(pts, mist, 4.4, true)
