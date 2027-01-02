extends ActivityStep
## Rotate-and-fit primitive, after the Montessori geometric insets: wooden
## shapes and a frame with an outline for each (the panes of a window, the
## walls and roof of a birdhouse). A shape fits only the outline of the same
## shape, turned the same way. Tapping a piece turns it a quarter turn.
##
## Control of error: the outline itself. A shape turned the wrong way, or the
## wrong shape, doesn't settle; it slides back, still turned as it was, and
## the child is told to look at the outline and turn it to match.
##
## Config:
##   shapes: [{"kind": "shape_triangle", "pos": [x, y], "turn": 0..3, "size"?: [w, h]}]
##           the outlines; "turn" is quarter turns clockwise (default 0)
##   spare: [kind]          extra shapes that fit nowhere here
##   picture: "window" | "birdhouse" | "floor"   what the frame looks like (default "window")
##   size: [w, h]           default size of each shape (default 100 x 100)
## Shapes: shape_square, shape_rect, shape_triangle, shape_semicircle, shape_circle.
## Feedback keys: "turn_it", "wrong_shape", "all_good".
## Result: {"shapes": int, "turns": int}

const Workshop := preload("res://scripts/activity/builder_art.gd")
const Visit := preload("res://scripts/activity/builder_visit.gd")
const TRAY_Y := 450.0
const PIECE_SCALE := 0.98
## How many quarter turns bring each shape back to looking the same.
const SYMMETRY := {"shape_square": 1, "shape_circle": 1, "shape_rect": 2, "shape_triangle": 4, "shape_semicircle": 4}

var outlines: Array[DropSlot] = []
var pieces: Array[DragPiece] = []
var turns := 0
var subject := ""
var visitor: Visit


func _build() -> void:
	subject = str(context.get("activity_id", ""))
	var default_size := vec(config.get("size"), Vector2(100, 100))
	for spec: Dictionary in config.get("shapes", []):
		var kind := str(spec["kind"])
		var s := vec(spec.get("size"), default_size)
		var slot := DropSlot.create(kind, s, {"turn": int(spec.get("turn", 0)) % 4})
		slot.data["project"] = subject
		slot.pivot_offset = s / 2.0
		slot.rotation = PI / 2.0 * int(slot.data["turn"])
		slot.set_center(vec(spec.get("pos")))
		add_child(slot)
		outlines.append(slot)
	var kinds: Array[Dictionary] = []
	for slot in outlines:
		kinds.append({"kind": slot.accepts, "size": slot.size, "turn": int(slot.data["turn"])})
	for k: Variant in config.get("spare", []):
		kinds.append({"kind": str(k), "size": default_size, "turn": 0})
	# Each piece starts turned away from how it fits (a quarter turn or three,
	# which never looks the same for a rectangle; squares and circles can't be
	# turned wrong). Leave room for the long side in either
	# orientation. Otherwise a turned table overlaps its neighbour.
	var widths: Array[float] = []
	var total := 0.0
	for i in kinds.size():
		var start := (int(kinds[i]["turn"]) + 1 + (i % 2) * 2) % 4
		kinds[i]["start"] = start
		var s: Vector2 = kinds[i]["size"]
		widths.append(maxf(s.x, s.y))
		total += widths[i]
	var spacing := clampf((BOARD_SIZE.x - 100 - total) / maxf(kinds.size() - 1, 1), 4.0, 40.0)
	var x := (BOARD_SIZE.x - total - spacing * (kinds.size() - 1)) / 2.0
	for i in kinds.size():
		var spec := kinds[i]
		var p := DragPiece.create(str(spec["kind"]), spec["size"] * PIECE_SCALE, {"turn": int(spec["start"])})
		p.data["project"] = subject
		p.data["plain"] = true
		p.pivot_offset = p.size / 2.0
		p.rotation = PI / 2.0 * int(p.data["turn"])
		p.home = Vector2(x + widths[i] / 2.0, TRAY_Y) - p.size / 2.0
		x += widths[i] + spacing
		p.position = p.home
		p.dropped.connect(_on_dropped)
		p.grabbed.connect(_on_grabbed)
		p.tapped.connect(turn)
		p.grabbed.connect(_cancel_pick)
		add_child(p)
		pieces.append(p)
	if Workshop.PROJECTS.has(subject):
		visitor = Visit.new()
		visitor.subject = subject
		visitor.split_wall = outlines.size() == 5
		add_child(visitor)
	queue_redraw()


## A quarter turn clockwise.
func turn(p: DragPiece) -> void:
	if is_done or p.placed_in != null:
		return
	# Keep turning on each tap. Once aligned, the outline is tappable too.
	clear_pick()
	_picked = p
	p.selected = true
	turns += 1
	p.data["turn"] = (int(p.data["turn"]) + 1) % 4
	AudioService.play("place")
	var goal := PI / 2.0 * int(p.data["turn"])
	# Keep turning forward, never spinning all the way back.
	while goal < p.rotation - 0.01:
		goal += TAU
	if reduced_motion:
		p.rotation = goal
	else:
		create_tween().tween_property(p, "rotation", goal, 0.15)


## A table and a bench are rectangles, but one cannot fill the other's space.
func _same_shape(p: DragPiece, slot: DropSlot) -> bool:
	return p.kind == slot.accepts and p.size.is_equal_approx(slot.size * PIECE_SCALE)


## True when piece `p`, turned as it is, matches `slot`.
func matches(p: DragPiece, slot: DropSlot) -> bool:
	if not _same_shape(p, slot):
		return false
	var sym := int(SYMMETRY.get(p.kind, 4))
	return int(p.data["turn"]) % sym == int(slot.data["turn"]) % sym


func _on_grabbed(p: DragPiece) -> void:
	if p.placed_in is DropSlot:
		(p.placed_in as DropSlot).take(p)


## Taps, dragging and highlights use the same rotated outline. In a square
## divided into two triangles, prefer the one that matches the piece.
func _meant(point: Vector2, piece: DragPiece, reach := TAP_REACH) -> DropSlot:
	for tolerance: float in reach:
		var best: DropSlot
		var score := INF
		for slot in outlines:
			if slot.is_full():
				continue
			var span := slot.size if int(slot.data.turn) % 2 == 0 else Vector2(slot.size.y, slot.size.x)
			var box := Rect2(slot.center() - span * .5, span)
			if not box.grow(snap_tolerance * tolerance).has_point(point):
				continue
			var distance := slot.center().distance_squared_to(point)
			if not matches(piece, slot):
				distance += 1e9
			if distance < score:
				score = distance
				best = slot
		if best:
			return best
	return null


func _on_dropped(p: DragPiece) -> void:
	var target := _meant(p.center(), p, DROP_REACH)
	if target == null:
		tween_to(p, p.home)
		return
	if not matches(p, target):
		observed.emit("mismatch", {"step": config.get("id", "")})
		if _same_shape(p, target):
			say("turn_it", "The shape doesn't sit in the outline yet. Tap it to turn it until it matches.")
		else:
			say("wrong_shape", "That shape doesn't fit there. Look at the outline: which shape is the same?")
		reject(p, p.home)
		return
	target.put(p)
	came_right(p)
	p.draggable = false
	# A fixed triangle must let taps through to the other half of its square.
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tween_to(p, target.center() - p.size / 2.0, 0.12)
	AudioService.play("place")
	for slot in outlines:
		if slot.contents.is_empty():
			return
	say("all_good", "Every shape fits in its place.")
	AudioService.play("step")
	if visitor:
		visitor.celebrate(reduced_motion)
		if subject == "road_footbridge":
			queue_redraw()
	finish({"shapes": outlines.size(), "turns": turns})


func reset_step() -> void:
	clear_pick()
	for slot in outlines:
		slot.contents.clear()
		slot.queue_redraw()
	for p in pieces:
		p.placed_in = null
		p.draggable = true
		p.mouse_filter = Control.MOUSE_FILTER_STOP
		tween_to(p, p.home)
	prompt_changed.emit(tr(str(config.get("prompt", ""))))


func show_hint() -> void:
	for slot in outlines:
		if not slot.contents.is_empty():
			continue
		for p in pieces:
			if _same_shape(p, slot) and p.placed_in == null:
				# Turn it the right way for the child, and show where it goes.
				while not matches(p, slot):
					turn(p)
				Sparkle.burst(self, slot.center())
				prompt_changed.emit(tr("Here: this shape, turned like this, goes there."))
				return


func supports_hint() -> bool:
	return true


func result_hold() -> float:
	if subject == "road_footbridge" and not reduced_motion:
		return Visit.CROSS_TIME + .65
	return super.result_hold()


func _draw() -> void:
	if Workshop.PROJECTS.has(subject):
		Workshop.scene(self, subject, is_done)
		return
	# The frame the shapes go into, around the outlines.
	var area := Rect2()
	for i in outlines.size():
		var r := Rect2(outlines[i].position, outlines[i].size)
		area = r if i == 0 else area.merge(r)
	area = area.grow(18)
	match str(config.get("picture", "window")):
		"birdhouse":
			BoardArt._fill(self, BoardArt._round_rect(area, 10), Color("e8dcc4"))
			draw_rect(Rect2(area.get_center().x - 8, area.end.y, 16, 30), Color("8a5a3a"))
		"floor":
			BoardArt._fill(self, BoardArt._round_rect(area, 6), Color("cdbb9a"))
		_:
			# A window frame: thick wood round a pale sky.
			BoardArt._fill(self, BoardArt._round_rect(area.grow(14), 8), Color("8a5a3a"))
			BoardArt._fill(self, BoardArt._round_rect(area, 4), Color("dbe9f2"))
	BoardArt.wood_box(self, Rect2(40, TRAY_Y - 104, BOARD_SIZE.x - 80, 208))
