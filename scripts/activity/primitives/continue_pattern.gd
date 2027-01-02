extends ActivityStep
## Pattern primitive: a row of places (a flower border, stepping stones) with
## the first few already set in a repeating pattern ("red, yellow, red,
## yellow"). The child carries the pattern on to the end of the row.
##
## Nothing depends on reading or naming colours: tapping a piece says its
## name, and "Show me" says the pattern aloud up to the next empty place
## ("red, yellow, red, yellow... what comes next?").
##
## Control of error: a piece only settles where it continues the pattern;
## anything else slides back to the basket.
##
## Config:
##   unit: [kind]       one repeat of the pattern, e.g. ["flower_red", "flower_yellow"]
##   length: int        places in the row (default 10)
##   given: int         places already set at the start (default one unit's worth)
##   names: {kind: String}   what each piece is called aloud
##   look: "border" | "path" | "plank" | "bunting"   a soil border, a path of
##         earth, a painted plank, or a string of bunting (default "border")
## Feedback keys: "wrong", "all_good".
## Result: {"unit": [kind], "length": int, "row": [kind]}, the row being the
## pieces as they lie on the board, first to last (KeptPattern puts it out in
## the world).

const Visit := preload("res://scripts/activity/pattern_visit.gd")
const Art := preload("res://scripts/activity/pattern_art.gd")

var unit: Array[String] = []
var places: Array[DropSlot] = []
var pieces: Array[DragPiece] = []
var ending: Visit
var _style: String
var _piece_size: Vector2
var _given := 0


func _build() -> void:
	for k: Variant in config.get("unit", ["flower_red", "flower_yellow"]):
		unit.append(str(k))
	var length := int(config.get("length", 10))
	_given = int(config.get("given", unit.size()))
	_style = str(config.get("look", "border"))
	var lesson := str(context.get("activity_id", ""))
	if lesson in ["book_border", "harvest_garland", "sea_signal_flags"]:
		_style = lesson
	var span := 868. if _style == "path" else 956.
	var gap := minf(91., span / length)
	var tray_gap := minf(92., 912. / (length - _given + unit.size()))
	_piece_size = Vector2.ONE * minf(75., minf(gap - 5., tray_gap - 4.))
	var x0 := (BOARD_SIZE.x - gap * length) / 2.0 + gap / 2.0
	for i in length:
		var kind := kind_at(i)
		var place := DropSlot.create(kind, Vector2(minf(gap, 80.), 82.), {"index": i})
		place.show_outline = false
		var x := x0 + i * gap
		place.set_center(Vector2(x, Art.height(_style, x)))
		add_child(place)
		places.append(place)
		if i < _given:
			var fixed := _piece(kind)
			fixed.draggable = false
			fixed.set_center(place.center())
			fixed.tapped.connect(func(p: DragPiece) -> void: AudioService.narrate(name_of(p.kind), true))
			add_child(fixed)
			# Quiet examples. Only pieces the child places get the settling animation.
			place.contents.append(fixed)
			fixed.placed_in = place
	# Enough of each kind for the rest of the row, and one spare of each.
	var supply: Array[String] = []
	for i in range(_given, length):
		supply.append(kind_at(i))
	for k in unit:
		supply.append(k)
	supply.sort()
	var tx0 := (BOARD_SIZE.x - tray_gap * supply.size()) / 2.0 + tray_gap / 2.0
	for i in supply.size():
		var p := _piece(supply[i])
		p.home = Vector2(tx0 + i * tray_gap, 465) - p.size / 2.0
		p.position = p.home
		p.dropped.connect(_on_dropped)
		p.grabbed.connect(_on_grabbed)
		p.tapped.connect(func(q: DragPiece) -> void: AudioService.narrate(name_of(q.kind), true))
		add_child(p)
		pieces.append(p)
	ending = Visit.new()
	ending.style = _style
	ending.subject = lesson
	ending.width = _piece_size.x
	ending.stops = places.map(func(slot: DropSlot) -> Vector2: return slot.center())
	add_child(ending)
	queue_redraw()


func _piece(kind: String) -> DragPiece:
	return DragPiece.create(kind, _piece_size, {"plain": true, "flat": _style == "path" or kind.begins_with("flag_")})


# At tablet scale a fixed piece's extra touch margin can reach the next
# empty space. While carrying a choice, let the row handle that tap.
func _pick(piece: DragPiece) -> void:
	super._pick(piece)
	if _picked:
		_fixed_taps(false)


func clear_pick() -> void:
	if _picked:
		_fixed_taps(true)
	super.clear_pick()


func _fixed_taps(enabled: bool) -> void:
	for slot in places:
		if slot.is_full():
			slot.contents[0].mouse_filter = Control.MOUSE_FILTER_STOP if enabled else Control.MOUSE_FILTER_IGNORE


func kind_at(i: int) -> String:
	return unit[i % unit.size()]


func name_of(kind: String) -> String:
	return tr(str(config.get("names", {}).get(kind, kind.get_slice("_", kind.get_slice_count("_") - 1))))


## The pattern said aloud up to place `upto`, then the question.
func say_pattern(upto: int) -> String:
	var words: Array[String] = []
	for i in upto:
		words.append(name_of(kind_at(i)))
	return ", ".join(words) + "... " + tr("what comes next?")


func reset_step() -> void:
	clear_pick()
	queue_redraw()
	for i in range(_given, places.size()):
		places[i].contents.clear()
	for p in pieces:
		p.placed_in = null
		p.draggable = true
		tween_to(p, p.home)
	prompt_changed.emit(tr(str(config.get("prompt", ""))))


func show_hint() -> void:
	for i in places.size():
		if places[i].contents.is_empty():
			prompt_changed.emit(say_pattern(i))
			AudioService.narrate(say_pattern(i), true)
			Sparkle.burst(self, places[i].center())
			return


func supports_hint() -> bool:
	return true


func _on_grabbed(p: DragPiece) -> void:
	if p.placed_in is DropSlot:
		(p.placed_in as DropSlot).take(p)


func _on_dropped(p: DragPiece) -> void:
	if is_done or not p.draggable:
		return
	var target := _meant(p.center(), p, DROP_REACH)
	if target == null:
		tween_to(p, p.home)
		return
	if not target.fits(p):
		observed.emit("mismatch", {"step": config.get("id", "")})
		var i := int(target.data["index"])
		var text := tr(str(config.get("feedback", {}).get("wrong", "Listen to the pattern: {pattern}")))
		if not AudioService.can_narrate():
			text = tr("Look for the pattern. {pattern}")
		prompt_changed.emit(text.replace("{pattern}", say_pattern(i)))
		AudioService.narrate(say_pattern(i))
		reject(p, p.home)
		return
	target.put(p)
	queue_redraw()
	came_right(p)
	p.draggable = false
	tween_to(p, target.center() - p.size / 2.0, 0.12)
	AudioService.play("place")
	AudioService.narrate(name_of(p.kind))
	for place in places:
		if place.contents.is_empty():
			return
	say("all_good", "The pattern goes all the way along. Beautiful!")
	AudioService.play("step")
	for extra in pieces:
		if extra.placed_in == null:
			extra.hide()
	ending.celebrate(reduced_motion)
	finish({"unit": unit.duplicate(), "length": places.size(), "row": places.map(func(p: DropSlot) -> String: return (p.contents[0] as DragPiece).kind)})


func result_hold() -> float:
	if reduced_motion:
		return super.result_hold()
	return maxf(super.result_hold(), ending.duration() + .54)


func _draw() -> void:
	Art.board(self, _style, places, _piece_size.x, is_done)
