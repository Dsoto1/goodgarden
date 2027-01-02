extends ActivityStep
## Division primitive: sharing out. A pile of things (rolls, apples, seeds)
## and a plate or basket for each person. The child deals them out, one
## each, round and round, until the pile is gone. Nothing on the plates
## says how many: the child finds out by sharing. Older children may meet a
## pile that doesn't share evenly; what can't be shared fairly goes in the
## "left over" bowl.
##
## Control of error: "Done" counts each plate. Plates that don't match are
## named; a pile not yet shared, or a "left over" bowl holding enough to go
## round once more, is pointed out.
##
## Config:
##   piece: kind          (default "bread_roll")
##   total: int           how many to share (default 12)
##   plates: int          how many shares (default 3)
##   names: [String]      a name under each plate ("Mrs. Ruth", ...)
##   look: "plate" | "basket"   (default "basket")
##   ask: bool            afterwards the child writes 22 ÷ 5 = 4, left over 2
##   leftover: bool       a "left over" bowl, for a share that isn't even (default false)
## Feedback keys: "not_shared", "not_equal", "share_more", "all_good"; "{each}"
## and "{spare}" (and "{Each}", "{Spare}") are the same numbers as words. "{n}" is
## each share and "{left}" what is left over.
## Result: {"each": int, "left": int}

const Feed := preload("res://scripts/activity/feed_table.gd")
const PLATE := Vector2(190, 130)
const PILE := Rect2(80, 358, 840, 184)

var plates: Array[DropSlot] = []
var leftover: DropSlot
var pieces: Array[DragPiece] = []
var _farm := false
var _apart := 160.0 # from plate to plate


func _build() -> void:
	var n := int(config.get("plates", 3))
	var names: Array = config.get("names", [])
	var has_left: bool = config.get("leftover", false)
	var spots := n + (1 if has_left else 0)
	var gap := (BOARD_SIZE.x - 40) / spots
	_apart = gap
	for i in n:
		var p := DropSlot.create("share", PLATE, {"label": tr(str(names[i])) if i < names.size() else "", "look": str(config.get("look", "basket"))})
		p.capacity = 99
		p.show_outline = false
		p.set_center(Vector2(20 + gap * (i + 0.5), 160))
		add_child(p)
		plates.append(p)
	if has_left:
		leftover = DropSlot.create("share", Vector2(150, 110), {"label": tr("left over"), "look": "bowl"})
		leftover.capacity = 99
		leftover.show_outline = false
		leftover.set_center(Vector2(20 + gap * (n + 0.5), 170))
		add_child(leftover)
	var id := str(context.get("activity_id", ""))
	_farm = id in ["farm_feed", "winter_hay", "winter_flock"]
	if _farm:
		var places := _all_places()
		for i in places.size():
			Feed.new().mount(places[i], id, i, places[i] == leftover, gap, config.get("ask", false))
	var total := int(config.get("total", 12))
	var kind := str(config.get("piece", "bread_roll"))
	var art := {"plain": true, "painting": "hay_bale" if kind == "hay" else "pen_lamb"} if _farm else {"plain": total > 20}
	var columns := ceili(total / 2.0)
	for i in total:
		var p := DragPiece.create(kind, Feed.supply_size(total) if _farm else Vector2(54, 54), art.duplicate())
		if _farm:
			p.home = Feed.supply(i, total) - p.size * .5
		else:
			var across := mini(columns, total - (i / columns) * columns)
			var pitch := minf(88, (PILE.size.x - 32) / columns)
			p.home = PILE.get_center() + Vector2((i % columns - (across - 1) * .5) * pitch, (i / columns - .5) * 77) - p.size / 2
		p.position = p.home
		p.dropped.connect(_on_dropped)
		p.grabbed.connect(_on_grabbed)
		add_child(p)
		pieces.append(p)
	actions_changed.emit([{"label": tr("Done"), "primary": true, "icon": "yes", "callback": check}])
	queue_redraw()


func _all_places() -> Array[DropSlot]:
	var all: Array[DropSlot] = plates.duplicate()
	if leftover:
		all.append(leftover)
	return all


func _on_grabbed(p: DragPiece) -> void:
	if p.placed_in is DropSlot:
		var from := p.placed_in as DropSlot
		from.take(p)
		_lay(from)
		if _farm:
			p.reshape(Feed.supply_size(pieces.size()))
			from.get_node("Stall").refresh(false, reduced_motion)
	if not _farm:
		queue_redraw()


func _on_dropped(p: DragPiece) -> void:
	var place: DropSlot
	if _farm:
		place = _meant(p.center(), p, DROP_REACH)
	else:
		for slot in _all_places():
			if slot.near(p.center(), snap_tolerance * .3):
				place = slot
				break
	if place == null:
		tween_to(p, p.home)
		return
	place.put(p)
	_lay(place)
	if _farm:
		place.get_node("Stall").refresh(true, reduced_motion)
	AudioService.play("place")
	AudioService.narrate(str(place.contents.size()))
	if not _farm:
		queue_redraw()


## The pieces on a plate sit in tidy rows, so they can be counted.
func _lay(place: DropSlot) -> void:
	if _farm:
		Feed.lay(self, place)
		return
	var n := place.contents.size()
	# No wider than the plate next to it allows, in rows of the same length.
	var fits := clampi(int((_apart - 54.0) / 36.0) + 1, 2, 4)
	var cols := maxi(1, n if n <= fits else mini(fits, ceili(n / 2.0)))
	var rows := ceili(n / float(cols))
	for i in n:
		var c := place.contents[i]
		var spot := place.center() + Vector2((i % cols - (cols - 1) / 2.0) * 36, (i / cols - (rows - 1) / 2.0) * 32)
		tween_to(c, spot - c.size / 2.0, 0.12)


func left_in_pile() -> int:
	var n := 0
	for p in pieces:
		if p.placed_in == null:
			n += 1
	return n


## The Done button.
func check() -> void:
	if is_done:
		return
	if left_in_pile() > 0:
		observed.emit("not_shared", {"step": config.get("id", "")})
		say("not_shared", "There are still some to share. Keep going: one for each, round and round.")
		return
	var counts: Array[int] = []
	for p in plates:
		counts.append(p.contents.size())
	for i in range(1, counts.size()):
		if counts[i] != counts[0]:
			observed.emit("not_equal", {"step": config.get("id", "")})
			Sparkle.burst(self, plates[i].center())
			prompt_changed.emit(tr(str(config.get("feedback", {}).get("not_equal", "Count each one. Do they all have the same?"))))
			return
	var left := leftover.contents.size() if leftover else 0
	if left >= plates.size():
		observed.emit("share_more", {"step": config.get("id", "")})
		say("share_more", "There are enough left over to give everyone one more!")
		return
	if config.get("ask", false) and sum == null:
		for p in pieces:
			p.draggable = false
		var parts: Array = ["%d ÷ %d =" % [pieces.size(), plates.size()], counts[0]]
		if leftover:
			parts.append_array([tr("left over"), left])
		ask_sum(parts, Rect2(150, 266, 700, 86), PILE, "How many did each one get? Write it on the paper.", tr("Count what lies in one of them."), check)
		return
	var text := tr(str(config.get("feedback", {}).get("all_good", "Fair shares: {n} each!"))).replace("{n}", str(counts[0])).replace("{left}", str(left))
	prompt_changed.emit(put_number_words(text, {"each": counts[0], "spare": left}))
	AudioService.play("step")
	actions_changed.emit([])
	finish({"each": counts[0], "left": left})


func reset_step() -> void:
	clear_pick()
	clear_sum()
	actions_changed.emit([{"label": tr("Done"), "primary": true, "icon": "yes", "callback": check}])
	for place in _all_places():
		for c in place.contents.duplicate():
			place.take(c)
		if _farm:
			place.get_node("Stall").refresh(false, reduced_motion)
	for p in pieces:
		p.draggable = true
		if _farm:
			p.reshape(Feed.supply_size(pieces.size()))
		tween_to(p, p.home)
	queue_redraw()


func show_hint() -> void:
	if hint_sum():
		return
	# Deal one more onto the plate with fewest, as a child would: one each, round.
	var fewest := plates[0]
	for p in plates:
		if p.contents.size() < fewest.contents.size():
			fewest = p
	# Don't suggest breaking an equal share to deal out the last few.
	var each := pieces.size() / plates.size()
	if plates.all(func(p: DropSlot) -> bool: return p.contents.size() == each):
		if leftover and left_in_pile() > 0:
			Sparkle.burst(self, leftover.center())
			prompt_changed.emit(tr("There aren't enough for another round. Put the rest in the bowl."))
		else:
			prompt_changed.emit(tr("Everyone has the same share. Tap Done to check."))
		return
	Sparkle.burst(self, fewest.center())
	prompt_changed.emit(tr("Give one to each, round and round. This one is next."))


func supports_hint() -> bool:
	return true


func _draw() -> void:
	if _farm:
		if context.activity_id != "farm_feed":
			Feed.frost(self)
		if sum:
			draw_sum()
		else:
			Feed.tray(self)
		return
	var font := UiStyle.font()
	for place in _all_places():
		var r := Rect2(place.position, place.size)
		if str(place.data.get("look", "")) == "plate" or place == leftover:
			BoardArt.bowl(self, r.get_center(), r.size.x * 0.45, Color("e9dcc0"))
		else:
			BoardArt.basket(self, r)
		var label := str(place.data.get("label", ""))
		if not label.is_empty():
			draw_string(font, Vector2(r.position.x - 6, r.end.y + 30), label, HORIZONTAL_ALIGNMENT_CENTER, r.size.x + 12, 22 if plates.size() <= 4 else 18, Color("3b3430"))
	if sum:
		draw_sum()
		return
	BoardArt.wood_box(self, PILE)
