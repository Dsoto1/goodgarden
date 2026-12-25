extends ActivityStep
## Parts of a whole. A round loaf or a wheel of cheese is cut into equal
## slices, and each order gets its part: one half, three quarters. The slices
## lie on the plate as they lay in the loaf, so a half looks like a half however
## many slices it is made of.
##
## Control of error: the round plate shows how much of it is covered, and Done
## names what lies there beside what was asked for.
##
## Config:
##   item: "loaf" | "cheese"          (default "loaf")
##   parts: int                       already cut into this many
##   cuts: [int]                      or the child chooses how to cut it
##   orders: [{"part": "1/2", "name"?: String}]    one to three plates
##   left: [String]                   then: what part is left? (e.g. ["1/4", "1/2"])
##   show_count: bool                 write under each plate what lies there (default false)
## Feedback keys: "wrong", "cannot", "all_good", "left", "left_wrong"; "{name}",
## "{order}" and "{have}" are filled in.
## Result: {"parts": int, "left": int}

const Harvest := preload("res://scripts/activity/harvest_art.gd")
const Fraction := preload("res://scripts/activity/fractions.gd")
const LiteracyArt := preload("res://scripts/activity/literacy_art.gd")
const TOP := -PI / 2.0
const ROW := 312.0

var parts := 0
var orders: Array = []
var plates: Array[DropSlot] = []
var pieces: Array[DragPiece] = []
var knives: Array[Control] = [] # the ways to cut it
var answers: Array[Control] = []
var _what := "loaf"
var _radius := 120.0
var _whole := Vector2.ZERO # the middle of the loaf
var _asking := false
var _was_wrong := false


func _build() -> void:
	_what = str(config.get("item", "loaf"))
	orders = config.get("orders", [{"part": "1/2"}])
	var wide := BOARD_SIZE.x / (orders.size() + 1)
	_radius = minf(140.0, wide / 2.0 - 24.0)
	_whole = Vector2(wide / 2.0, ROW)
	for i in orders.size():
		var plate := DropSlot.create("wedge:" + _what, Vector2.ONE * (_radius * 2.0 + 16.0), {"index": i})
		plate.capacity = 99
		plate.show_outline = false
		plate.set_center(Vector2(wide * (i + 1.5), ROW))
		add_child(plate)
		plates.append(plate)
	var cuts: Array = config.get("cuts", [])
	for i in cuts.size():
		var knife := _card(Vector2(118, 84), Vector2(500 + (i - (cuts.size() - 1) / 2.0) * 132.0, 510))
		knife.draw.connect(_draw_knife.bind(knife, int(cuts[i])))
		knife.gui_input.connect(_on_knife.bind(int(cuts[i])))
		knives.append(knife)
	if cuts.is_empty():
		_cut(int(config.get("parts", 4)))
	else:
		_cut(1)
	_offer()


func _card(card_size: Vector2, middle: Vector2) -> Control:
	var card := Control.new()
	card.size = card_size
	card.position = middle - card_size / 2.0
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_child(card)
	return card


func _offer() -> void:
	actions_changed.emit([{"label": tr("Done"), "primary": true, "icon": "yes", "callback": check}] if parts > 1 and not _asking else [])


func asked(i: int) -> Vector2i:
	return Fraction.read(str(orders[i].part))


func on_plate(i: int) -> Vector2i:
	return Vector2i(plates[i].contents.size(), parts)


func left_over() -> int:
	return pieces.filter(func(p: DragPiece) -> bool: return p.placed_in == null).size()


# --- Cutting ----------------------------------------------------------------------------

func _on_knife(event: InputEvent, into: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and not is_done and not _asking:
		accept_event()
		_cut(into)
		AudioService.play("step")
		AudioService.narrate(Fraction.parts(into))
		Sparkle.burst(self, _whole)
		_offer()


## A fresh loaf in so many equal slices.
func _cut(into: int) -> void:
	clear_pick()
	for plate in plates:
		plate.contents.clear()
	for p in pieces:
		p.queue_free()
	pieces.clear()
	parts = into
	var span := TAU / into
	for i in into:
		var p := DragPiece.create("wedge:" + _what, Vector2.ONE, {"radius": _radius, "from": TOP + span * i, "cut": TOP + span * i, "span": span, "flat": true})
		p.draggable = into > 1
		add_child(p)
		pieces.append(p)
		p.dropped.connect(_on_dropped)
		p.grabbed.connect(_on_grabbed)
		_lie(p, _whole, TOP + span * i, true)
		p.home = p.position
	for knife in knives:
		knife.queue_redraw()
	queue_redraw()


## Lays a slice with its point at `middle`, beginning at the angle `from`.
func _lie(p: DragPiece, middle: Vector2, from: float, at_once := false) -> void:
	var was := p.center()
	p.data.from = from
	var box := Harvest.bounds(Harvest.slice(_radius, from, p.data.span))
	p.size = box.size
	p.pivot_offset = box.size / 2.0
	p.queue_redraw()
	# A hair's breadth apart, so that each slice is one of its own.
	var there := middle + box.position + (Vector2.from_angle(from + p.data.span / 2.0) * 2.0 if parts > 1 else Vector2.ZERO)
	if at_once:
		p.position = there
	else:
		p.set_center(was)
		tween_to(p, there, 0.16)


func _on_grabbed(p: DragPiece) -> void:
	if p.placed_in is DropSlot:
		var plate := p.placed_in as DropSlot
		plate.take(p)
		_close_up(plate)
	queue_redraw()


func _on_dropped(p: DragPiece) -> void:
	var plate := _meant(p.center(), p, DROP_REACH)
	if plate:
		var full := plate.contents.size() >= parts
		if full:
			say("full", "The plate is full: that is a whole one.")
		else:
			plate.put(p)
			_close_up(plate)
			AudioService.play("place")
			AudioService.narrate(Fraction.say(Vector2i(plate.contents.size(), parts)))
			queue_redraw()
			return
	_lie(p, _whole, p.data.cut)
	queue_redraw()


## Slices lie side by side from the top round, with no gaps.
func _close_up(plate: DropSlot) -> void:
	for i in plate.contents.size():
		if not plate.contents[i].dragging:
			_lie(plate.contents[i], plate.center(), TOP + TAU / parts * i)


## With one plate a tap is enough.
func _pick(p: DragPiece) -> void:
	if plates.size() > 1 or is_done or not p.draggable:
		super(p)
		return
	if p.placed_in:
		_on_grabbed(p)
		_lie(p, _whole, p.data.cut)
	else:
		p.set_center(plates[0].center())
		_on_dropped(p)


# --- Checking -------------------------------------------------------------------------------

## The Done button.
func check() -> void:
	if is_done or _asking or parts < 2:
		return
	for i in orders.size():
		var want := asked(i)
		var have := on_plate(i)
		if Fraction.same(want, have):
			continue
		_was_wrong = true
		observed.emit("wrong_part", {"step": config.get("id", "")})
		AudioService.play("return")
		Sparkle.burst(self, plates[i].center())
		if want.x * parts % want.y != 0:
			say_fill("cannot", "With {parts} nobody can have {order}. Try another way to cut it.", i)
		else:
			say_fill("wrong", "{name} asked for {order}. On the plate there is {have}.", i)
		return
	AudioService.play("step")
	clear_pick()
	for p in pieces:
		p.draggable = false
	var choices: Array = config.get("left", [])
	if choices.is_empty():
		_finish()
		return
	_asking = true
	for knife in knives:
		knife.queue_free()
	knives.clear()
	for i in choices.size():
		var part := Fraction.read(str(choices[i]))
		var card := _card(Vector2(118, 104), Vector2(500 + (i - (choices.size() - 1) / 2.0) * 138.0, 502))
		card.draw.connect(_draw_answer.bind(card, part))
		card.gui_input.connect(_on_answer.bind(card, part))
		answers.append(card)
	actions_changed.emit([])
	say("left", "Everybody has their part. How much is left on the board?")
	queue_redraw()


func say_fill(key: String, fallback: String, i: int) -> void:
	var who := tr(str(orders[i].get("name", "")))
	prompt_changed.emit(tr(str(config.get("feedback", {}).get(key, fallback))) \
		.replace("{name}", who if not who.is_empty() else tr("The order")).replace("{order}", Fraction.say(asked(i))) \
		.replace("{have}", Fraction.say(on_plate(i))).replace("{parts}", Fraction.parts(parts)))


func _on_answer(event: InputEvent, card: Control, part: Vector2i) -> void:
	if is_done or not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed):
		return
	accept_event()
	if Fraction.same(part, Vector2i(left_over(), parts)):
		for other in answers:
			other.modulate.a = 1.0 if other == card else 0.35
		_finish()
		return
	_was_wrong = true
	observed.emit("wrong_part", {"step": config.get("id", "")})
	AudioService.play("return")
	card.modulate.a = 0.5
	say("left_wrong", "Look at the board. How much of the round is still covered?")
	Sparkle.burst(self, _whole)


func _finish() -> void:
	if _was_wrong:
		observed.emit("self_correction", {"step": config.get("id", "")})
	say("all_good", "Every order is right. Equal parts, fairly cut!")
	AudioService.play("step")
	actions_changed.emit([])
	finish({"parts": parts, "left": left_over()})


func reset_step() -> void:
	if _asking:
		return
	_cut(parts if config.get("cuts", []).is_empty() else 1)
	_offer()
	prompt_changed.emit(_initial_prompt())


func supports_hint() -> bool:
	return true


func show_hint() -> void:
	if _asking:
		prompt_changed.emit(tr("The loaf was in %d parts. Count the ones that are still there.") % parts)
		return
	if parts < 2:
		prompt_changed.emit(tr("Choose how to cut it. All parts are the same size."))
		return
	for i in orders.size():
		var want := asked(i)
		if Fraction.same(want, on_plate(i)):
			continue
		if want.x * parts % want.y != 0:
			say_fill("cannot", "With {parts} nobody can have {order}. Try another way to cut it.", i)
		else:
			prompt_changed.emit(tr("%s is %s.") % [_initial_capital(Fraction.say(want)), Fraction.say(Vector2i(want.x * parts / want.y, parts))])
		Sparkle.burst(self, plates[i].center())
		return
	prompt_changed.emit(tr("Every plate has its part. Tap Done to check."))


# --- Drawing ----------------------------------------------------------------------------------

func _draw() -> void:
	var font := UiStyle.font()
	# The cutting board under the loaf, with the round it filled.
	var board := Rect2(_whole - Vector2.ONE * (_radius + 16), Vector2.ONE * (_radius + 16) * 2.0)
	var pts := BoardArt._round_rect(board, 26)
	draw_colored_polygon(BoardArt._shadow(pts, 8), Color(0, 0, 0, .16))
	BoardArt._fill(self, pts, Color("b9793f"))
	draw_line(board.position + Vector2(26, 6), Vector2(board.end.x - 26, board.position.y + 6), Color("e9b67a"), 3.0, true)
	draw_arc(_whole, _radius + 1, 0, TAU, 64, Color("8a5a30"), 2.0, true)
	for i in plates.size():
		var c := plates[i].center()
		BoardArt.bowl(self, c, _radius + 7, Color("f3ead2"))
		var want := asked(i)
		var who := tr(str(orders[i].get("name", "")))
		var paper := Rect2(c.x - 92, 14, 184, 132)
		LiteracyArt.panel(self, paper, 8, Color("fbf3dc"), Color("cdb68a"), 2.0)
		var middle := paper.get_center() + Vector2(0, 0 if who.is_empty() else 16)
		Fraction.draw(self, want, middle, 42, PieceArt.INK)
		if not who.is_empty():
			var big := 24
			while big > 15 and font.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x > 170:
				big -= 1
			draw_string(font, Vector2(paper.position.x + 4, paper.position.y + 30), who, HORIZONTAL_ALIGNMENT_CENTER, 176, big, Color(PieceArt.INK, .85))
		if config.get("show_count", false) and plates[i].contents.size() > 0:
			draw_string(font, Vector2(c.x - _radius, c.y + _radius + 44), Fraction.say(on_plate(i)), HORIZONTAL_ALIGNMENT_CENTER, _radius * 2, 24, Color("6b4a2c"))


func _draw_knife(card: Control, into: int) -> void:
	var face := LiteracyArt.bevel(card, Rect2(Vector2(2, 2), card.size - Vector2(4, 4)), LiteracyArt.MAPLE if into != parts else Color("6f9f5c"), 4, 9)
	var c := Vector2(face.get_center().x, face.position.y + 31)
	card.draw_circle(c, 25, Color("d79a52"), true, -1, true)
	card.draw_arc(c, 25, 0, TAU, 32, Color("7a4521"), 2.5, true)
	for i in into:
		card.draw_line(c, c + Vector2.from_angle(TOP + TAU * i / into) * 25, Color("fff0c9"), 2.5, true)
	card.draw_string(UiStyle.font(), Vector2(4, face.end.y - 6), Fraction.parts(into), HORIZONTAL_ALIGNMENT_CENTER, card.size.x - 8, 20, PieceArt.INK)


func _draw_answer(card: Control, part: Vector2i) -> void:
	var face := LiteracyArt.bevel(card, Rect2(Vector2(2, 2), card.size - Vector2(4, 4)), LiteracyArt.MAPLE, 4, 9)
	Fraction.draw(card, part, face.get_center(), 38, PieceArt.INK)
