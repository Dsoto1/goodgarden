extends ActivityStep
## Sort primitive: a mixed pile is sorted into bins by kind (grain from chaff,
## shells from stones, red from blue).
##
## Control of error: a piece dropped into the wrong bin gently shakes and goes
## back to the pile. Placing it right afterwards is recorded as a
## self-correction. Nothing is marked wrong.
##
## Config:
##   pieces: [{"kind": "grain", "count": 8}, ...]   the mixed pile
##   bins: [{"kind": "grain", "label": "flour sack", "look": "sack"|"basket"|"pot"|"pond"|"meadow"|"sky", "pos": [x, y]}]
##   pile: [x, y]                                     centre of the pile
##   piece_size: [w, h]                               bigger for creatures (default 30 x 24)
##   groups: {kind: group}                            sort by group instead of kind:
##                                                    a bin with "group" takes every kind in it
## Feedback keys: "mismatch", "all_good".
## Result: {"sorted": int}

const BIN_SIZE := Vector2(210, 150)
const PIECE_SIZE := Vector2(30, 24)

var bins: Array[DropSlot] = []
var pieces: Array[DragPiece] = []
var _pile := Vector2(500, 440)
var _rejected := {}
var _hint_piece: DragPiece


func _build() -> void:
	_pile = vec(config.get("pile"), _pile)
	for b: Dictionary in config.get("bins", []):
		var slot := DropSlot.create(str(b.get("group", b.get("kind", ""))), BIN_SIZE, {"label": tr(str(b.get("label", ""))), "look": str(b.get("look", "basket"))})
		slot.capacity = 999
		slot.show_outline = false
		slot.set_center(vec(b.get("pos")))
		slot.label_area = _tag_rect(slot)
		add_child(slot)
		bins.append(slot)
	var kinds: Array[String] = []
	for spec: Dictionary in config.get("pieces", []):
		for i in int(spec.get("count", 1)):
			kinds.append(str(spec["kind"]))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(config.get("id", "sort")))
	for i in range(kinds.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t := kinds[i]
		kinds[i] = kinds[j]
		kinds[j] = t
	# Keep the shuffled mix, with enough cloth between neighbours to
	# see and tap each shape. Leave the destinations above unobstructed.
	var columns := ceili(kinds.size() / 2.0)
	for i in kinds.size():
		var p := DragPiece.create(kinds[i], vec(config.get("piece_size"), PIECE_SIZE).max(Vector2(48, 40)))
		var across := mini(columns, kinds.size() - (i / columns) * columns)
		var dx := (i % columns - (across - 1) * .5) * minf(92, 780.0 / columns)
		p.home = _pile + Vector2(dx, (i / columns - .5) * 86 + rng.randf_range(-4, 4)) - p.size / 2.0
		p.position = p.home
		p.rotation = rng.randf_range(-0.22, 0.22)
		p.dropped.connect(_on_dropped)
		p.grabbed.connect(_on_grabbed)
		add_child(p)
		pieces.append(p)
	queue_redraw()


func reset_step() -> void:
	for b in bins:
		b.contents.clear()
	for p in pieces:
		p.draggable = true
		p.mouse_filter = MOUSE_FILTER_STOP
		p.placed_in = null
		tween_to(p, p.home)
	_rejected.clear()
	prompt_changed.emit(tr(str(config.get("prompt", ""))))
	queue_redraw()


func show_hint() -> void:
	super.show_hint()
	for p in pieces:
		if p.placed_in == null:
			_hint_piece = p
			break
	queue_redraw()


func _on_grabbed(p: DragPiece) -> void:
	if p.placed_in is DropSlot:
		var bin: DropSlot = p.placed_in
		bin.take(p)
		_layout(bin)


func _on_dropped(p: DragPiece) -> void:
	var target := _meant(p.center(), p, DROP_REACH)
	if target == null:
		return # set down on the table: fine, it can be picked up again
	if belongs_in(p) != target.accepts:
		_rejected[p] = true
		observed.emit("mismatch", {"step": config.get("id", ""), "piece": p.kind, "slot": target.accepts})
		say("mismatch", "That one goes somewhere else.")
		reject(p, p.home)
		return
	if _rejected.has(p):
		_rejected.erase(p)
		observed.emit("self_correction", {"step": config.get("id", ""), "piece": p.kind})
	target.put(p)
	p.draggable = false
	# A tap on a sorted apple still reaches the basket underneath.
	p.mouse_filter = MOUSE_FILTER_IGNORE
	AudioService.play("place")
	if p == _hint_piece:
		_hint_piece = null
	_layout(target)
	queue_redraw()
	_check()


## The bin a piece belongs in: its group when sorting by groups, else its kind.
func belongs_in(p: DragPiece) -> String:
	return str(config.get("groups", {}).get(p.kind, p.kind))


func _suits(p: DragPiece, bin: DropSlot) -> bool:
	return belongs_in(p) == bin.accepts


## Lays the pieces in a bin out in tidy rows.
func _layout(bin: Variant) -> void:
	if not bin is DropSlot:
		return
	var b: DropSlot = bin
	for i in b.contents.size():
		var step := maxf(30.0, b.contents[i].size.x + 4.0)
		var per_row := maxi(1, int(BIN_SIZE.x / step))
		var spot := b.center() + Vector2((i % per_row - (per_row - 1) / 2.0) * step, -26.0 + (i / per_row) * (b.contents[i].size.y + 4.0))
		b.contents[i].rotation = 0.0
		tween_to(b.contents[i], spot - b.contents[i].size / 2.0, 0.15)


func _check() -> void:
	for p in pieces:
		if p.placed_in == null:
			return
	say("all_good", "Everything is sorted.")
	AudioService.play("step")
	finish({"sorted": pieces.size()})


func _tag_rect(bin: DropSlot) -> Rect2:
	var label := str(bin.data.get("label", ""))
	var sample := not config.has("groups")
	if label.is_empty() and not sample:
		return Rect2()
	var text_width := UiStyle.font().get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	var width := minf(bin.size.x + 52, text_width + 24 + (48 if sample else 0))
	return Rect2(bin.center().x - width / 2, bin.position.y + bin.size.y + 8, width, 50 if sample else 36)


func _draw() -> void:
	var font := UiStyle.font()
	# The cloth the mixed pile lies on.
	var half := Vector2(minf(412, ceili(pieces.size() / 2.0) * 46 + 24), 98)
	var cloth := BoardArt._round_rect(Rect2(_pile - half, 2 * half), 42)
	draw_colored_polygon(BoardArt._shadow(cloth, 5), Color(0, 0, 0, 0.12))
	# Pale chaff and wheat need a darker cloth than leaves and tools.
	draw_colored_polygon(cloth, Color("538080") if bins.any(func(b: DropSlot) -> bool: return b.accepts == "chaff") else Color("f6e6c0"))
	draw_polyline(cloth + PackedVector2Array([cloth[0]]), Color("b9a07a"), 2.0, true)
	for b in bins:
		var r := Rect2(b.position, b.size)
		if b.data.get("look", "basket") == "sack":
			BoardArt.sack(self, r)
		elif b.data.get("look", "basket") in ["pond", "meadow", "sky"]:
			BoardArt.habitat(self, r, str(b.data["look"]))
		elif b.data.get("look", "basket") == "pot":
			BoardArt.pot(self, r)
		else:
			BoardArt.basket(self, r)
		# The picture is on the paper tag so dropped pieces can never hide
		# the clue. A group (e.g. the meadow) has no single right answer.
		var label := str(b.data.get("label", ""))
		var sample := not config.has("groups")
		var tag := b.label_area
		if tag.has_area():
			var inset := 48.0 if sample else 0.0
			BoardArt._fill(self, BoardArt._round_rect(tag, 6), UiStyle.PAPER)
			if sample:
				PieceArt.draw_at(self, b.accepts, Rect2(tag.position + Vector2(6, 3), Vector2(44, 44)))
			draw_string(font, tag.position + Vector2(inset, tag.size.y * .5 + 7), label, HORIZONTAL_ALIGNMENT_CENTER, tag.size.x - inset, 22, Color("3b3430"))
	if _hint_piece and _hint_piece.placed_in == null:
		draw_arc(_hint_piece.center(), 30, 0, TAU, 24, Color(1, 0.95, 0.7), 4.0)
