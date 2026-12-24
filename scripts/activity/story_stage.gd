extends Node2D
## The felt and the wooden pieces remain the source of truth. During the
## telling a piece on its mark can take part in a larger illustration.
## The same DragPiece keeps its touch, keyboard cursor and drag behaviour.

const Paint := preload("res://scripts/activity/story_paint.gd")

var story: String
var page := -1
var elapsed := 0.0
var age := 0.0
var enter := 0.0
var reduced := false
var figures: Dictionary
var light := 0.0
var _pages: Array
var _marks := {}
var _moments := {}
var _hits := {}
var _started := -1.0


func setup(id: String, pieces: Dictionary, segments: Array, less_motion: bool) -> void:
	story = id
	figures = pieces
	_pages = segments
	reduced = less_motion
	get_parent().move_child(self, 0)
	for i in segments.size():
		if segments[i].has("moment"):
			_moments[segments[i].moment] = i
	for piece: DragPiece in figures.values():
		piece.item_rect_changed.connect(queue_redraw)
		piece.pose_changed.connect(queue_redraw)
		piece.grabbed.connect(_detach)
		piece.dropped.connect(queue_redraw.unbind(1))


func present(index: int, landscape: float) -> void:
	page = index
	light = landscape
	age = 0
	enter = 1.0 if reduced else 0.0
	_started = -1.0
	_marks.clear()
	for i in range(index + 1):
		var part: Dictionary = _pages[i]
		for id: String in part.get("hide", []):
			_marks.erase(id)
		for id: String in part.get("into", {}):
			_marks.erase(id)
		_marks.merge(part.get("show", {}), true)
	queue_redraw()


func finish_page() -> void:
	age = maxf(age, 2.0)
	_started = 0.0
	queue_redraw()


func respond() -> void:
	_started = age
	queue_redraw()


func advance(delta: float) -> void:
	if reduced or not visible:
		return
	var frame := int(elapsed * 24)
	elapsed += delta
	age += delta
	enter = smoothstep(0.0, 1.0, age)
	if int(elapsed * 24) != frame:
		queue_redraw()


func progress(moment: String) -> float:
	var index := int(_moments.get(moment, _pages.size()))
	if index < page:
		return 1.0
	if index > page or _started < 0.0:
		return 0.0
	return 1.0 if reduced else smoothstep(0.0, 2.0, age - _started)


func at(id: String) -> Vector2:
	return figures[id].center()


func staged(id: String) -> bool:
	if not _marks.has(id):
		return false
	var p: DragPiece = figures[id]
	var mark: Dictionary = _marks[id]
	if not p.visible or p.dragging or p.lying != bool(mark.get("lying", false)):
		return false
	return p.center().distance_squared_to(Vector2(mark.pos[0], mark.pos[1])) < 0.1


func _hit(point: Vector2, id: String) -> bool:
	if not _hits.has(id) or not _hits[id].has_point(point):
		return false
	# A large illustrated piece (the ark, a tree) can sit behind a tiny one.
	# Give overlapping touches to the nearest figure, even after a previous
	# drag has changed the order of the wooden controls.
	var distance := point.distance_squared_to(_hits[id].get_center())
	for other: String in _hits:
		if other != id and _hits[other].has_point(point) and point.distance_squared_to(_hits[other].get_center()) < distance:
			return false
	return true


func _detach(piece: DragPiece) -> void:
	piece.illustrated_hit = Callable()
	piece.queue_redraw()
	queue_redraw()


func release() -> void:
	if not visible:
		return
	hide()
	for id: String in _hits:
		_detach(figures[id])
	_hits.clear()


func claim(id: String, center: Vector2, extent: Vector2) -> bool:
	if not staged(id):
		return false
	var p: DragPiece = figures[id]
	# With room for a finger beside it: _hit gives a touch to the nearest.
	var touch := extent.max(Vector2.ONE * DragPiece.MIN_TOUCH) + Vector2.ONE * 36.0
	_hits[id] = Rect2(center - touch * 0.5, touch)
	if not p.illustrated_hit.is_valid():
		p.illustrated_hit = _hit.bind(id)
		p.queue_redraw()
	return true


## A pose owns the same live piece, even when its arms reach farther.
func pose(id: String, index: int, center: Vector2, height: float, lean := 0.0) -> void:
	if not claim(id, center, Vector2(height * 0.89, height)):
		return
	draw_set_transform(center, lean)
	Paint.tile(self, &"poses", index, 3, 2, Rect2(-Vector2.ONE * height * 0.5, Vector2.ONE * height))
	draw_set_transform(Vector2.ZERO)


func peg(id: String, center: Vector2, factor := 1.0, angle := 0.0) -> void:
	var size := Vector2(56, 78) * factor
	var bounds := (Transform2D(angle, Vector2.ZERO) * Rect2(-size * 0.5, size)).size
	if not claim(id, center, bounds):
		return
	var p: DragPiece = figures[id]
	var data := p.data.duplicate()
	data.erase("label")
	draw_set_transform(center - (size * 0.5).rotated(angle), angle, Vector2.ONE * factor)
	PieceArt.draw(self, p.kind, Vector2(56, 78), false, data)
	draw_set_transform(Vector2.ZERO)


func oval(center: Vector2, radii: Vector2, color: Color) -> void:
	if radii.x > 0.1 and radii.y > 0.1 and color.a > 0.001:
		draw_colored_polygon(BoardArt._ellipse(center, radii), color)


## One small, shared falloff instead of twelve layered circles per light.
static var _halo: GradientTexture2D


func glow(center: Vector2, radius: float, color: Color) -> void:
	if radius <= 0.1 or color.a <= 0.001:
		return
	if not _halo:
		_halo = GradientTexture2D.new()
		_halo.width = 96
		_halo.height = 96
		_halo.fill = GradientTexture2D.FILL_RADIAL
		_halo.fill_from = Vector2(0.5, 0.5)
		_halo.fill_to = Vector2(1.0, 0.5)
		_halo.gradient = Gradient.new()
		_halo.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
		_halo.gradient.add_point(0.55, Color(1, 1, 1, 0.55))
	var edge := Vector2.ONE * radius
	var strength := 1.0 - pow(1.0 - color.a * 0.11, 12)
	draw_texture_rect(_halo, Rect2(center - edge, edge * 2), false, Color(color, strength))


func _draw() -> void:
	if page < 0 or not visible:
		return
	var previous := _hits
	_hits = {}
	_illustrate()
	for id: String in previous:
		if not _hits.has(id):
			var piece: DragPiece = figures[id]
			piece.illustrated_hit = Callable()
			piece.queue_redraw()


func _illustrate() -> void:
	pass
