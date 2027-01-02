extends RefCounted
## A child can tap or drag into every home, even the two rows of nests
## and the last net in a 42-fish lesson.
const Touch := preload("res://tests/garden_art_touch.gd")
const BOARDS := ["lake_swallows", "sheepfold_hay", "mountain_lambs", "mtn_flock_down", "road_drovers", "farm_egg_boxes", "coast_nets"]


static func run(suite: Node) -> void:
	var window := suite.get_tree().root as Window
	var before := window.size
	window.size = Vector2i(1024, 768)
	await suite.frames()
	for id: String in BOARDS:
		# Reaching uses a different board for eggs.
		var level := "older" if id == "farm_egg_boxes" else "oldest"
		_test(suite, id, level)
	window.size = before
	await suite.frames()


static func _separate(items: Array) -> bool:
	var seen: Array[Rect2] = []
	for piece: DragPiece in items:
		var r := Rect2(piece.position, piece.size)
		if not Rect2(Vector2.ZERO, ActivityStep.BOARD_SIZE).encloses(r):
			return false
		for other in seen:
			if r.intersects(other):
				return false
		seen.append(r)
	return true


static func _test(suite: Node, id: String, level: String) -> void:
	var cfg: Dictionary = Content.get_activity(id).steps_at(level)[0]
	var step: ActivityStep = suite._make_step("count_into_slots", cfg, {"activity_id": id})
	step.scale = Vector2(.55, .55)
	step.snap_tolerance = Settings.get_value("snap_tolerance") / step.scale.x
	var ok := _separate(step.pieces)
	var next := 0
	for h: DropSlot in step.holes:
		for i in h.capacity:
			var target: Vector2 = h.center() + step._dimple(i, h.capacity)
			if i == 0:
				Touch._drag(step, step.pieces[next].center(), target)
			else:
				Touch._tap(step, step.pieces[next].center())
				Touch._tap(step, h.label_area.get_center() if h.label_area.has_area() else target)
			next += 1
		ok = ok and h.is_full() and _separate(h.contents) and not h.contents[0].draggable
	suite.check(ok and (step.sum != null if cfg.has("ask") else step.is_done), id + " gives every animal room, accepts touch and protects full homes")
	step.reset_step()
	suite.check(step.holes.all(func(h: DropSlot) -> bool: return h.contents.is_empty()) and step.pieces.all(func(p: DragPiece) -> bool: return p.draggable and p.position == p.home and p.visible and p.mouse_filter == Control.MOUSE_FILTER_STOP), id + " restores every loose piece, including spares")
	step.free()
