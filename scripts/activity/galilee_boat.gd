extends Node2D
## The boat and its passengers share a single illustration while they are on
## their marks. Their real controls keep their board positions and own input.
## Lifting a figure gives the child its ordinary wooden piece immediately.

const CAST := ["boat", "friend_a", "friend_b", "friend_c", "jesus", "waves"]
const INK := Color("532f29")
const BRASS := Color("e9b15a")
const FOAM := Color("d8f0dc")
const PEG_SIZE := Vector2(56, 78)

var _pieces: Dictionary
var _pages: Array
var _marks := {}
var _crew := {}
var _reduced := false
var _crossing := true
var _ship := Transform2D.IDENTITY
var _sail := PackedVector2Array()
var wind := 0.0:
	set(value):
		wind = value
		self_modulate = Color.WHITE.lerp(Color("dde9ff"), value)
		queue_redraw()
var elapsed := 0.0:
	set(value):
		elapsed = value
		if not _reduced and (_crossing or wind > 0.0):
			queue_redraw()


func setup(figures: Dictionary, pages: Array, reduced_motion: bool) -> void:
	_pieces = figures
	_pages = pages
	_reduced = reduced_motion
	# Detached pieces must always paint on top of the illustration.
	get_parent().move_child(self, 0)
	for id: String in CAST:
		var p: DragPiece = _pieces[id]
		p.item_rect_changed.connect(_sync)
		p.grabbed.connect(_sync.unbind(1))
		p.dropped.connect(_sync.unbind(1))
		p.pose_changed.connect(_sync)


func present(page: int, weather: float) -> void:
	wind = weather
	_marks.clear()
	_crossing = true
	for i in range(page + 1):
		var part: Dictionary = _pages[i]
		if part.get("landscape", 0) > 0:
			_crossing = false
		_marks.merge(part.get("show", {}), true)
	_sync()


func release() -> void:
	if not visible:
		return
	hide()
	for id: String in CAST:
		var p: DragPiece = _pieces[id]
		p.illustrated_hit = Callable()
		p.queue_redraw()


func _on_mark(id: String) -> bool:
	var p: DragPiece = _pieces[id]
	if not p.visible or p.dragging or not _marks.has(id):
		return false
	var mark: Dictionary = _marks[id]
	if p.lying != bool(mark.get("lying", false)):
		return false
	var move: Tween = p.get_meta(&"move_tween") if p.has_meta(&"move_tween") else null
	return (id != "waves" and move and move.is_valid()) or p.center().distance_squared_to(Vector2(mark.pos[0], mark.pos[1])) < 0.1


func _sync() -> void:
	if not visible or _marks.is_empty():
		return
	var afloat := _on_mark("boat")
	for id: String in CAST:
		var p: DragPiece = _pieces[id]
		var aboard := afloat and _on_mark(id)
		if aboard != p.illustrated_hit.is_valid():
			p.illustrated_hit = _hit.bind(id) if aboard else Callable()
			p.queue_redraw()
	queue_redraw()


func _hit(point: Vector2, id: String) -> bool:
	if id == "waves":
		return Rect2(_pieces.waves.center() - Vector2(60, 55), Vector2(114, 101)).has_point(point)
	var at := _ship.affine_inverse() * point
	var on_hull := absf(at.x) < 238 and at.y >= -15 - 23 * pow(at.x / 232, 2) and at.y < 42
	if id == "boat":
		if on_hull or Rect2(-36, -180, 30, 169).has_point(at):
			return true
		# A lifted boat may be last in input order. Its sail is still behind
		# the passengers, so a child's tap on a head always reaches the peg.
		for passenger: String in _crew:
			if _pieces[passenger].illustrated_hit.is_valid() and _hit(point, passenger):
				return false
		return Geometry2D.is_point_in_polygon(at, _sail)
	if on_hull or not _crew.has(id):
		return false
	var frame: Transform2D = _crew[id]
	return Rect2(Vector2.ZERO, PEG_SIZE).has_point(frame.affine_inverse() * point)


func _draw() -> void:
	if _marks.is_empty():
		return
	var boat: DragPiece = _pieces.boat
	if not boat.illustrated_hit.is_valid():
		return
	# The small wooden boat opens into the scene as it leaves the material box.
	var mark: Array = _marks.boat.pos
	var destination := Vector2(mark[0], mark[1])
	var launch := 1.0 - smoothstep(0.0, 310.0, boat.center().distance_to(destination))
	var scale_factor := lerpf(0.13, 1.0, launch)
	var swell := 0.0 if _reduced else (0.16 if _crossing else wind)
	var roll := 0.047 * swell * sin(elapsed * 2.35)
	var bob := 4.0 * swell * sin(elapsed * 2.35 + 1.4)
	_ship = Transform2D(roll, Vector2.ONE * scale_factor, 0, boat.center() + Vector2(0, bob))
	draw_set_transform_matrix(_ship)
	_rigging()
	_interior()
	for id: String in CAST:
		var p: DragPiece = _pieces[id]
		if id in ["boat", "waves"] or not p.illustrated_hit.is_valid():
			continue
		# Launch as one miniature boat. Once afloat the pegs follow their
		# individual journeys across the deck, including the friend's approach.
		var spot: Array = _marks[id].pos
		var seat := Vector2(spot[0], spot[1]).lerp(p.center(), smoothstep(0.9, 1.0, launch))
		var center := _ship * (seat - destination)
		var angle := roll + (PI * 0.5 if p.lying else 0.0)
		var portrait := Transform2D(angle, Vector2.ONE * 1.34 * scale_factor, 0, center)
		var frame := portrait.translated_local(Vector2(-28, -47))
		_crew[id] = frame
		if id == "jesus" and p.lying:
			# The ship still owns the rocking motion and the original hit box.
			const Paint := preload("res://scripts/activity/story_paint.gd")
			draw_set_transform_matrix(Transform2D(roll, Vector2.ONE * 1.34 * scale_factor, 0, center))
			Paint.tile(self, &"poses", Paint.Pose.SLEEP, 3, 2, Rect2(-43, -43, 86, 86))
			continue
		draw_set_transform_matrix(frame)
		var data := p.data.duplicate()
		data.erase("label")
		PieceArt.draw(self, p.kind, PEG_SIZE, false, data)
	draw_set_transform_matrix(_ship)
	_hull()
	if _pieces.waves.illustrated_hit.is_valid():
		_breaker(_pieces.waves.center())
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _wood(points: PackedVector2Array, paint: Color, edge := INK, width := 2.0) -> void:
	draw_colored_polygon(points, paint)
	var loop := points.duplicate()
	loop.append(points[0])
	draw_polyline(loop, edge, width, true)


func _line(a: Vector2, b: Vector2, color: Color, width := 2.0) -> void:
	draw_line(a, b, color, width, true)


func _oval(at: Vector2, size_px: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 40:
		points.append(at + Vector2.from_angle(TAU * i / 40) * size_px)
	draw_colored_polygon(points, color)


func _rigging() -> void:
	var top := Vector2(-21, -173)
	var mast := Vector2(-21, -13)
	for end: Vector2 in [Vector2(-207, -28), Vector2(206, -30)]:
		_line(top + Vector2(0, 17), end, Color("634332"), 3.4)
		_line(top + Vector2(0, 16), end, Color("d6aa68"), 1.3)
	_line(mast, top, INK, 12)
	_line(mast, top, Color("995231"), 8)
	_line(mast + Vector2(-2, 0), top + Vector2(-2, 0), BRASS, 2)
	draw_circle(top, 6, BRASS, true, -1, true)
	var flutter := 0.0 if _reduced else sin(elapsed * 6) * wind * 5
	_wood(PackedVector2Array([top + Vector2(4, 3), top + Vector2(29, 2), top + Vector2(63, -3 + flutter), top + Vector2(48, 10 + flutter), top + Vector2(61, 18 + flutter), top + Vector2(34, 23), top + Vector2(4, 21)]), Color("ba5542"))
	_line(top + Vector2(12, 4), top + Vector2(12, 20), BRASS, 3)
	var a := Vector2(-136, -128)
	var b := Vector2(87, -152)
	_line(a - Vector2(14, -1), b + Vector2(14, -1), INK, 9)
	_line(a - Vector2(14, -1), b + Vector2(14, -1), Color("ab7146"), 5)
	# Tapered panels of linen, each curving with the same wind.
	var hem := PackedVector2Array()
	var seams := []
	for i in 7:
		var t := i / 6.0
		var start := a.lerp(b, t)
		var end := Vector2(lerpf(-141, 105, t), -78 + sin(PI * t) * 10 - 8 * t)
		var seam := PackedVector2Array()
		for j in 9:
			var u := j / 8.0
			var tension := sin(PI * u)
			seam.append(start.lerp(end, u) + Vector2(-10 - wind * 17, 5) * tension)
		seams.append(seam)
		hem.append(end)
	_sail = seams[0].duplicate()
	_sail.append_array(hem.slice(1, 6))
	var last: PackedVector2Array = seams.back().duplicate()
	last.reverse()
	_sail.append_array(last)
	_wood(_sail, Color("f6e4bc").lerp(Color("d6c3a4"), wind))
	for i in 6:
		var left: PackedVector2Array = seams[i]
		var right: PackedVector2Array = seams[i + 1]
		var shade := left.duplicate()
		for j in range(8, -1, -1):
			shade.append(left[j].lerp(right[j], 0.12 + sin(j * PI / 8) * 0.17))
		draw_colored_polygon(shade, Color("99693432"))
		draw_polyline(left, Color("a27a4b"), 1.4, true)
		var knot := left[0]
		_line(knot - Vector2(1, 6), knot + Vector2(-2, 5), Color("e3bd7c"), 3.5)
	draw_polyline(hem, Color("ac5236"), 6.0, true)
	draw_polyline(hem, Color("ffd994"), 1.5, true)


func _interior() -> void:
	_oval(Vector2(0, 34), Vector2(195, 13), Color("142b3e6b"))
	_wood(PackedVector2Array([Vector2(-230, -42), Vector2(-139, -35), Vector2(0, -32), Vector2(132, -39), Vector2(218, -48), Vector2(192, 9), Vector2(-198, 10)]), Color("673d30"))
	draw_polyline(PackedVector2Array([Vector2(-230, -42), Vector2(-139, -35), Vector2(0, -32), Vector2(132, -39), Vector2(218, -48)]), Color("e0aa66"), 5, true)
	# A folded cushion at the stern, with its edge embroidered in gold.
	_oval(Vector2(160, -34), Vector2(50, 12), Color("23454a"))
	_oval(Vector2(160, -40), Vector2(49, 12), Color("cda459"))
	_oval(Vector2(160, -45), Vector2(51, 14), Color("458b8c"))
	for i in 6:
		var y := -61 + i * 5
		_line(Vector2(-28, y), Vector2(-14, y - 2), BRASS, 3)
	draw_arc(Vector2(-192, -24), 14, PI, TAU, 18, Color("e6b35f"), 4, true)
	for i in 4:
		_line(Vector2(-211 + i * 2, -23 + i * 5), Vector2(-174 - i * 2, -23 + i * 5), Color("deaa59"), 4)


## A carved sheer line, high at the bow and low near the middle.
func _plank(y: float, half: float) -> PackedVector2Array:
	var plank := PackedVector2Array()
	for i in 49:
		var t := (i - 24) / 24.0
		plank.append(Vector2(t * half, y - t * t * 23.0))
	return plank


func _hull() -> void:
	var rail := _plank(-9, 232)
	var keel := _plank(33, 185)
	var side := rail.duplicate()
	side.append(Vector2(218, -8))
	keel.reverse()
	side.append_array(keel)
	side.append(Vector2(-220, -6))
	_wood(side, Color("9b4f35"), INK, 3)
	for i in 3:
		var plank := _plank(7 + i * 10, 213 - i * 13)
		draw_polyline(plank, Color("6c392b"), 2.3, true)
		draw_polyline(_plank(6 + i * 10, 212 - i * 13), Color("e5a45f"), 1.2, true)
	draw_polyline(rail, INK, 13, true)
	draw_polyline(rail, Color("e6a956"), 9, true)
	draw_polyline(rail, Color("ffe5a7"), 3.0, true)
	draw_polyline(_plank(0, 224), Color("24565b"), 6, true)
	for x in range(-168, 169, 48):
		var at := Vector2(x, 11 - x * x / 1850.0)
		draw_circle(at, 5, INK, true, -1, true)
		draw_circle(at, 4, BRASS, true, -1, true)
		draw_circle(at, 2.3, Color("4e342c"), true, -1, true)
	for side_sign: float in [-1.0, 1.0]:
		var tip := Vector2(231 * side_sign, -31)
		var high := tip + Vector2(side_sign * 6, -22 if side_sign < 0 else -12)
		_line(tip, high, INK, 14)
		_line(tip, high, Color("c88043"), 9)
		draw_circle(high, 7.5, INK, true, -1, true)
		draw_circle(high, 5, BRASS, true, -1, true)
		# Hemp rope wound around the posts above the rail.
		for j in 3:
			var knot := tip.lerp(high, 0.05 + j * 0.18)
			_line(knot + Vector2(-8, 1), knot + Vector2(8, -1), Color("f3d498"), 2.0)
		# A wake following the hull, even as the boat rolls.
		var ripple := PackedVector2Array()
		for k in 15:
			var t := k / 14.0
			ripple.append(Vector2(side_sign * (127 + 110 * t), 25 - 11 * t + sin(t * 10 + elapsed * 2.8) * (2 + wind * 3)))
		draw_polyline(ripple, Color(FOAM, 0.86), 2.8 + wind * 2, true)


## The storm tile becomes a curling crest only on the water. As soon as it
## travels back to the box it has the same shape as its matching outline.
func _breaker(at: Vector2) -> void:
	var swell := 0.0 if _reduced else sin(elapsed * 2.8)
	draw_set_transform(at + Vector2(-4 * swell, 2 * swell), 0.03 * swell)
	var wave := PackedVector2Array([Vector2(-74, 32), Vector2(-49, 16), Vector2(-30, -4), Vector2(-28, -17), Vector2(-35, -25), Vector2(-51, -23), Vector2(-58, -14), Vector2(-57, -28), Vector2(-46, -41), Vector2(-30, -46), Vector2(-12, -44), Vector2(6, -33), Vector2(21, -15), Vector2(37, 11), Vector2(55, 32), Vector2(8, 39), Vector2(-32, 37)])
	_wood(wave, Color("367e90"), Color("163a55"), 3)
	var curl := wave.slice(5, 15)
	draw_polyline(curl, Color("7fc5c5"), 8.0, true)
	draw_polyline(curl, FOAM, 3.0, true)
	for i in range(4, 11):
		draw_circle(wave[i], 7 - absf(i - 8), FOAM, true, -1, true)
	for i in 3:
		var streak := PackedVector2Array()
		for k in 8:
			var t := k / 7.0
			streak.append(Vector2(23 - i * 20 + (i * 19 - 37) * t, 29 - t * (39 + i * 5)) + Vector2(6, -5) * sin(t * PI))
		draw_polyline(streak, Color("90cfca"), 2.0, true)
	for i in 5:
		var rise := i * 0.2 if _reduced else fmod(i * 0.2 + elapsed * 0.8, 1.0)
		var drop := Vector2(-38 - 51 * rise, -29 - 29 * sin(rise * PI) + rise * 20)
		draw_circle(drop, 4 - 2 * rise, Color(FOAM, 1 - rise), true, -1, true)
