extends ActivityStep
## Measure/compare primitive: place markers along a line at a regular spacing,
## using a measuring stick. Used for seed holes; the same step can space fence
## posts, tiles, or map distances.
##
## Control of error: once every marker is down, a ghost of the stick is laid
## into each gap. A gap that is too short shows the stick overlapping the next
## marker; too long shows bare ground left over. Nothing is marked "wrong".
##
## Config:
##   markers: int            number of markers to place (default 4)
##   stick_length: float     spacing, in board units (default 170)
##   tolerance: float        how close counts as "one stick" (default 20)
##   row_y, row_from, row_to row line on the board (defaults fit a garden bed)
##   feedback: {"crowded", "far", "all_good", "placed_all"} optional text overrides
## Result: {"count": int, "positions": Array[float] (0..1 along the row)}

const PEG_GAP := 46.0

var markers: Array[DragPiece] = []
var stick: DragPiece
var _row_y := 300.0
var _from := 80.0
var _to := 940.0
var _start_x := 110.0
var _length := 170.0
var _tolerance := 20.0
var _gap_state: Array[int] = [] # per gap: -1 crowded, 0 good, 1 far
var _checking := false
var _hint_ghost := -1.0
var _tray := Vector2(172, 470)


func _build() -> void:
	_row_y = float(config.get("row_y", 300.0))
	_from = float(config.get("row_from", 80.0))
	_to = float(config.get("row_to", 940.0))
	_length = float(config.get("stick_length", 170.0))
	_tolerance = float(config.get("tolerance", 20.0))
	_start_x = _from + 30.0
	var count := int(config.get("markers", 4))
	for i in count:
		var m := DragPiece.create("marker_peg", Vector2(34, 74))
		m.home = _tray + Vector2(i * PEG_GAP, 0) - m.size / 2.0
		m.position = m.home
		m.dropped.connect(_on_marker_dropped)
		add_child(m)
		markers.append(m)
	stick = DragPiece.create("spacing_stick", Vector2(_length, 30))
	stick.home = Vector2(BOARD_SIZE.x - _length - 158, 450)
	stick.position = stick.home
	stick.dropped.connect(_on_stick_dropped)
	stick.grabbed.connect(func(_p: DragPiece) -> void:
		_hint_ghost = -1.0
		queue_redraw())
	add_child(stick)
	queue_redraw()


# A tap on the stick measures from the last well-spaced peg. The child
# can then tap a peg and point to the mark, or still drag either tool.
func _pick(piece: DragPiece) -> void:
	if is_done:
		return
	if piece == stick:
		clear_pick()
		show_hint()
	else:
		super(piece)


func _place_at(point: Vector2) -> void:
	var peg := _picked
	clear_pick()
	if is_done or not peg or not peg.draggable or absf(point.y - _row_y) > 60 + snap_tolerance:
		return
	peg.stop_move()
	if _hint_ghost > 0 and absf(point.x - _hint_ghost) <= snap_tolerance:
		point.x = _hint_ghost
	peg.set_center(point)
	_on_marker_dropped(peg)


func reset_step() -> void:
	_checking = false
	_hint_ghost = -1.0
	_gap_state.clear()
	for m in markers:
		m.placed_in = null
		tween_to(m, m.home)
	tween_to(stick, stick.home)
	prompt_changed.emit(tr(str(config.get("prompt", ""))))
	queue_redraw()


func show_hint() -> void:
	super.show_hint()
	# Lay the stick from the last good point and ghost the next marker spot.
	var anchor := _start_x
	for x in _placed_sorted():
		if absf(x - (anchor + _length)) <= _tolerance:
			anchor = x
		else:
			break
	_measure(anchor)


func _measure(anchor: float) -> void:
	_hint_ghost = anchor + _length
	tween_to(stick, Vector2(anchor, _row_y - 67))
	queue_redraw()


func required_positions() -> Array[float]:
	var out: Array[float] = []
	for i in markers.size():
		out.append(_start_x + _length * (i + 1))
	return out


func _on_marker_dropped(m: DragPiece) -> void:
	var c := m.center()
	if absf(c.y - _row_y) <= 60.0 + snap_tolerance and c.x > _from and c.x < _to:
		_hint_ghost = -1.0
		m.set_center(Vector2(c.x, _row_y - 18))
		m.placed_in = "row"
		AudioService.play("place")
	else:
		m.placed_in = null
		tween_to(m, m.home)
	_evaluate()


func _on_stick_dropped(s: DragPiece) -> void:
	# Like a real ruler: butt its left end against the nearest marker or the start stone.
	var left := s.position.x
	var best := _start_x
	for x in _placed_sorted():
		if absf(x - left) < absf(best - left):
			best = x
	if absf(best - left) <= _length * 0.5 and absf(s.center().y - _row_y) < 120.0 and best + _length <= _to:
		_measure(best)
		AudioService.play("place")


func _placed_sorted() -> Array[float]:
	var xs: Array[float] = []
	for m in markers:
		if m.placed_in != null:
			xs.append(m.center().x)
	xs.sort()
	return xs


func _evaluate() -> void:
	var xs := _placed_sorted()
	if xs.size() < markers.size():
		_checking = false
		_gap_state.clear()
		queue_redraw()
		return
	if not _checking:
		_checking = true
		say("placed_all", "Now let's check with the stick. Does it fit each space?")
	var previous := _gap_state.duplicate()
	_gap_state.clear()
	var prev_x := _start_x
	for x in xs:
		var gap := x - prev_x
		_gap_state.append(0 if absf(gap - _length) <= _tolerance else (-1 if gap < _length else 1))
		prev_x = x
	for i in _gap_state.size():
		if i < previous.size() and previous[i] != 0 and _gap_state[i] == 0:
			observed.emit("self_correction", {"step": config.get("id", ""), "gap": i})
	queue_redraw()
	if not _gap_state.has(-1) and not _gap_state.has(1):
		_complete(xs)
	elif _gap_state.has(-1):
		say("crowded", "Look where the stick lies over a peg. Those beans would be crowded.")
	else:
		say("far", "Look where there is bare ground past the stick. Can that peg move closer?")


func _complete(xs: Array[float]) -> void:
	# Tidy the pegs onto the exact stick lengths the child measured.
	var exact := required_positions()
	var sorted := markers.duplicate()
	sorted.sort_custom(func(a: DragPiece, b: DragPiece) -> bool: return a.center().x < b.center().x)
	for i in sorted.size():
		tween_to(sorted[i], Vector2(exact[i], _row_y - 18) - sorted[i].size / 2.0)
		sorted[i].draggable = false
	stick.draggable = false
	say("all_good", "Every space is one stick long. The beans will have room to grow.")
	AudioService.play("step")
	var positions: Array[float] = []
	for x in exact:
		positions.append(snappedf((x - _from) / (_to - _from), 0.001))
	finish({"count": markers.size(), "positions": positions})


func _stone(at: Vector2) -> void:
	# A smooth river stone with a quartz seam and a cool, shaded foot.
	var rim := PackedVector2Array()
	for i in 28:
		var a := TAU * i / 28.0
		rim.append(at + Vector2(24 * cos(a), 20 * sin(a) - 3 * cos(a)) * (1.0 + 0.06 * cos(3.0 * a)))
	draw_colored_polygon(BoardArt._shadow(rim, 5), Color("20161566"))
	BoardArt._fill(self, rim, Color("77818b"), 2.0)
	draw_colored_polygon(BoardArt._ellipse(at - Vector2(2, 5), Vector2(20, 14)), Color("b0bbc2"))
	draw_polyline(rim.slice(15, 23), Color("e9eee8"), 3.0, true)
	draw_polyline(PackedVector2Array([at + Vector2(-9, -17), at + Vector2(-5, -6), at + Vector2(6, 3), at + Vector2(11, 15)]), Color("f2f0e38c"), 2.5, true)
	for q: Vector2 in [Vector2(-13, -5), Vector2(-10, -9), Vector2(13, 2)]:
		draw_circle(at + q, 1.5, Color("606b75"), true, -1.0, true)


## A picture of the first move for children who aren't reading yet. The
## example sits off the row so they still measure each space themselves.
func _example() -> void:
	var start := Vector2((BOARD_SIZE.x - _length) / 2.0, 126)
	var end := start + Vector2(_length, 0)
	BoardArt.cloth(self, Rect2(start - Vector2(56, 95), Vector2(_length + 112, 144)))
	# The arrow follows the same left-to-right direction as the measuring stick.
	draw_line(start, end - Vector2(25, 0), Color("855737"), 4.0, true)
	draw_colored_polygon(PackedVector2Array([end - Vector2(32, 9), end - Vector2(15, 0), end - Vector2(32, -9)]), Color("855737"))
	draw_dashed_line(start, start - Vector2(0, 52), Color("936844"), 3.0)
	_stone(start)
	PieceArt.draw_at(self, "spacing_stick", Rect2(start - Vector2(0, 67), stick.size))
	PieceArt.draw_at(self, "marker_peg", Rect2(end - Vector2(17, 55), Vector2(34, 74)))


func _draw() -> void:
	BoardArt.soil_row(self, Rect2(_from, _row_y - 34, _to - _from, 68))
	_stone(Vector2(_start_x, _row_y))
	var xs := _placed_sorted()
	if xs.is_empty() and _hint_ghost < 0.0:
		_example()
	# Canvas tool rolls keep the loose pieces distinct from those already in the row.
	var width := (markers.size() - 1) * PEG_GAP
	_tool_roll(Rect2(_tray - Vector2(40, 57), Vector2(width + 86, 132)), tr("pegs"))
	_tool_roll(Rect2(stick.home.x - 26, _tray.y - 57, _length + 52, 132), tr("stick"))
	var tag := Rect2(_start_x - 52, _row_y - 122, 104, 44)
	BoardArt._fill(self, BoardArt._round_rect(tag, 10), UiStyle.PAPER)
	draw_string(UiStyle.font(), tag.position + Vector2(0, 31), tr("start"), HORIZONTAL_ALIGNMENT_CENTER, tag.size.x, 28, UiStyle.INK)
	if _hint_ghost > 0.0:
		draw_dashed_line(Vector2(_hint_ghost, _row_y - 50), Vector2(_hint_ghost, _row_y + 30), Color(1, 0.95, 0.7), 4.0, 8.0)
	if not _checking:
		return
	var prev_x := _start_x
	for i in xs.size():
		var y := _row_y + 44.0
		var r := Rect2(prev_x, y - 9, _length, 18)
		draw_rect(r, Color(0.84, 0.68, 0.48, 0.85))
		draw_line(Vector2(prev_x, y - 12), Vector2(prev_x, y + 12), PieceArt.INK, 2.0)
		draw_line(Vector2(prev_x + _length, y - 12), Vector2(prev_x + _length, y + 12), PieceArt.INK, 2.0)
		var gap := xs[i] - prev_x
		if _gap_state[i] == -1:
			# Overlap: stick runs past the peg. Hatched so it reads without colour.
			_hatch(Rect2(xs[i], y - 9, prev_x + _length - xs[i], 18))
		elif _gap_state[i] == 1:
			_hatch(Rect2(prev_x + _length, y - 9, gap - _length, 18))
		else:
			draw_circle(Vector2(prev_x + _length / 2.0, y), 6, Color("8ccf5a"))
		prev_x = xs[i]


func _tool_roll(r: Rect2, label: String) -> void:
	var cloth := BoardArt._round_rect(r, 14)
	draw_colored_polygon(BoardArt._shadow(cloth, 5), Color("21100b4a"))
	BoardArt._fill(self, cloth, Color("326b6b"))
	for side: float in [r.position.x + 9, r.end.x - 9]:
		draw_dashed_line(Vector2(side, r.position.y + 9), Vector2(side, r.end.y - 9), Color("accaba"), 1.5, 5)
	draw_string(UiStyle.font(), Vector2(r.position.x, r.end.y - 12), label, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 28, UiStyle.PAPER)


func _hatch(r: Rect2) -> void:
	draw_rect(r, Color(1, 0.95, 0.8, 0.35))
	var x := r.position.x
	while x < r.end.x:
		draw_line(Vector2(x, r.end.y), Vector2(minf(x + 10, r.end.x), r.position.y), Color("3b3430"), 2.0)
		x += 8.0
