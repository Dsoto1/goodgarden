extends ActivityStep
## Sort/match primitive: each piece has one place whose outline it fits, like
## a Montessori placemat, a tool shadow board, or the compartments of a
## Scripture material box.
##
## Control of error: a piece dropped on the wrong outline gently shakes and
## returns. Placing it correctly afterwards is recorded as a self-correction.
##
## Config:
##   slots: [{"kind": "plate", "pos": [x, y], "label": "..."}]  centers in board units
##   pieces_from_previous: bool   reuse pieces handed over by the prior step
##   tray: [x, y, w, h]           where loose pieces start (default bottom strip)
##   mats: [[x, y, w, h], ...]    placemats/cloths drawn under the outlines
##   box:  [x, y, w, h]           a material box drawn under the outlines
##   oven: [x, y, w, h]           an oven mouth with a baking stone under the outlines
##   card: [x, y, w, h]           an open folded card to decorate
## Result: {"placed": int}

const TableArt := preload("res://scripts/activity/table_art.gd")
const SIZES := {
	"plate": Vector2(96, 96), "bowl_small": Vector2(70, 70), "cup": Vector2(56, 60),
	"fork": Vector2(26, 104), "spoon": Vector2(26, 104), "knife": Vector2(26, 104),
	"napkin": Vector2(56, 84), "coin": Vector2(30, 30), "figure": Vector2(56, 96),
	"loaf_round": Vector2(96, 84), "loaf_long": Vector2(150, 60), "bread_roll": Vector2(58, 48),
	"pressed_daisy": Vector2(70, 70), "pressed_violet": Vector2(60, 60), "pressed_leaf": Vector2(80, 50), "heart": Vector2(70, 64),
}

var slots: Array[DropSlot] = []
var pieces: Array[DragPiece] = []
var _mismatched := {}


static func size_for(kind: String) -> Vector2:
	return SIZES.get(kind.get_slice(":", 0), Vector2(60, 60))


func _build() -> void:
	for s: Dictionary in config.get("slots", []):
		var kind := str(s.get("kind", ""))
		var data: Dictionary = s.get("data", {})
		var slot := DropSlot.create(kind, size_for(kind), data)
		slot.set_center(vec(s.get("pos")))
		add_child(slot)
		slots.append(slot)
	if config.get("pieces_from_previous", false):
		for p: DragPiece in context.get("pieces", []):
			p.reparent(self, false)
			p.home = p.position # a mismatched figure returns to where the child left it
			_adopt(p)
		# Outlines borrow the label/shape of the figure that belongs there.
		for slot in slots:
			for p in pieces:
				if slot.data.is_empty() and p.kind == slot.accepts:
					slot.data = p.data
		# A figure the story already set back on its outline is already put away.
		for p in pieces:
			for slot in slots:
				if slot.contents.is_empty() and slot.fits(p) and slot.center().distance_to(p.center()) < 6.0:
					slot.put(p)
					p.position = slot.position
					break
	else:
		var tray := _tray_rect()
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(config.get("id", ""))
		var order := slots.duplicate()
		order.shuffle()
		var cols := 5 if config.has("mats") else 6
		for i in order.size():
			var slot: DropSlot = order[i]
			var p := DragPiece.create(slot.accepts, slot.size, slot.data)
			var cell := Vector2(tray.size.x / cols, tray.size.y / ceili(order.size() / float(cols)))
			var c := tray.position + Vector2((i % cols + 0.5) * cell.x, (i / cols + 0.5) * cell.y)
			var jitter := Vector2.ZERO if config.has("mats") else Vector2(rng.randf_range(-8, 8), rng.randf_range(-6, 6))
			p.home = c + jitter - p.size / 2.0
			p.position = p.home
			add_child(p)
			_adopt(p)
	queue_redraw()


func _adopt(p: DragPiece) -> void:
	p.draggable = true
	p.set_lying(false)
	if not p.dropped.is_connected(_on_dropped):
		p.dropped.connect(_on_dropped)
		p.grabbed.connect(_on_grabbed)
	pieces.append(p)


func _tray_rect() -> Rect2:
	var t: Array = config.get("tray", [80, 360, 840, 180])
	return Rect2(t[0], t[1], t[2], t[3])


func reset_step() -> void:
	for slot in slots:
		slot.contents.clear()
		slot.queue_redraw()
	for p in pieces:
		p.draggable = true
		p.placed_in = null
		tween_to(p, p.home)
	prompt_changed.emit(tr(str(config.get("prompt", ""))))


func show_hint() -> void:
	super.show_hint()
	for p in pieces:
		if p.placed_in == null:
			for slot in slots:
				if slot.contents.is_empty() and slot.fits(p):
					_place(p, slot)
					return


func _on_grabbed(p: DragPiece) -> void:
	if p.placed_in is DropSlot:
		(p.placed_in as DropSlot).take(p)


func _on_dropped(p: DragPiece) -> void:
	var best := _meant(p.center(), p, DROP_REACH)
	if best == null:
		p.home = p.position # set it down where the child left it
		return
	if not best.fits(p):
		_mismatched[p] = true
		observed.emit("mismatch", {"step": config.get("id", ""), "piece": p.kind, "slot": best.accepts})
		say("mismatch", "Hmm, it doesn't fit there. Look at the shape.")
		reject(p, p.home)
		return
	if _mismatched.has(p):
		_mismatched.erase(p)
		observed.emit("self_correction", {"step": config.get("id", ""), "piece": p.kind})
	_place(p, best)


func _place(p: DragPiece, slot: DropSlot) -> void:
	slot.put(p)
	p.draggable = false
	tween_to(p, slot.position, 0.15)
	AudioService.play("place")
	for s in slots:
		if s.contents.is_empty():
			return
	say("all_good", "Everything is in its place.")
	AudioService.play("step")
	if config.has("oven"):
		var baked := preload("res://scripts/activity/fresh_bread.gd").new()
		add_child(baked)
		move_child(baked, 0) # above the stone, beneath every loaf
		baked.rise(slots, reduced_motion)
		queue_redraw()
	finish({"placed": slots.size()})


func _draw() -> void:
	for m: Array in config.get("mats", []):
		var r := Rect2(m[0], m[1], m[2], m[3])
		TableArt.linen(self, r.grow(4))
	if config.has("card"):
		# A folded card lying open, ready to decorate.
		var cr: Array = config["card"]
		var r := Rect2(cr[0], cr[1], cr[2], cr[3])
		draw_rect(Rect2(r.position + Vector2(6, 8), r.size), Color(0, 0, 0, 0.16))
		draw_rect(r, Color("fbf8f0"))
		draw_rect(Rect2(r.position, Vector2(r.size.x / 2.0, r.size.y)), Color("f3eee2"))
		draw_line(Vector2(r.get_center().x, r.position.y), Vector2(r.get_center().x, r.end.y), Color("d9cfb8"), 2.0)
		draw_rect(r, Color("c8b48e"), false, 2.0)
	if config.has("oven"):
		var o: Array = config["oven"]
		var r := Rect2(o[0], o[1], o[2], o[3])
		BoardArt.hearth(self, r)
	if config.has("box"):
		var b: Array = config["box"]
		var r := Rect2(b[0], b[1], b[2], b[3])
		BoardArt.wood_box(self, r)
		draw_string(ThemeDB.fallback_font, Vector2(r.position.x, r.end.y + 26), tr(str(config.get("box_label", ""))), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18, Color("f3e6d2"))
	if config.has("oven") and is_done:
		return
	if not config.has("box") and not config.get("pieces_from_previous", false):
		if config.has("mats"):
			TableArt.linen(self, _tray_rect().grow(11), true)
		else:
			BoardArt.cloth(self, _tray_rect())
