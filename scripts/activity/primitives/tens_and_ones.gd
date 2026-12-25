extends ActivityStep
## Tens and ones. Single ears of wheat go into a rack that holds exactly ten.
## A full rack can be tied up as one bundle, and ten can be untied again. The
## numbers come afterwards: what lies on the table is written on the paper.
##
## Control of error: the rack. An eleventh ear has no place in it, and a number
## that doesn't fit the bundles sends the child back to count them.
##
## Config:
##   mode: "count"   a heap of loose ears: rack them, tie the tens, write how many
##         "make"    put together the number on the paper
##         "add"     some lie there already, more come
##         "take"    some are given away; a bundle may have to be untied
##   number: int     what there is at the start (in "make": what is asked for)
##   by: int         how many come or go ("add", "take")
##   item: "wheat" | "egg"        (default "wheat")
##   write: bool     write the answer with number tiles (default true; never in "make")
##   words: bool     "make": the number stands there as a word (default false)
##   show_count: bool   the numbers of tens and ones stand under them (default false)
## Feedback keys: "full", "make_wrong", "take_wrong", "write", "write_wrong",
## "all_good"; "{n}" is a number, "{total}" the answer as a word.
## Result: {"total": int}

const Tiles := preload("res://scripts/activity/number_tiles.gd")
const LiteracyArt := preload("res://scripts/activity/literacy_art.gd")
const ITEMS := {
	"wheat": {"one": "wheat_stalk", "ten": "sheaf", "size": Vector2(36, 104), "bundle": Vector2(88, 94)},
	"egg": {"one": "egg", "ten": "egg_tray", "size": Vector2(40, 50), "bundle": Vector2(80, 66)},
}
const PAPER := Rect2(230, 6, 540, 92)
const TENS := Rect2(28, 110, 430, 246)
const ONES := Rect2(478, 110, 494, 246)
const STORE := Rect2(36, 408, 928, 136)
const CELL := 46.0
const MID := 14.0 # between the two fives of a rack
const PAPER_INK := Color("3f2a1c")

var mode := "count"
var number := 0
var by := 0
var tens: DropSlot
var ones: DropSlot
var store: DropSlot # what is given away goes in here
var pieces: Array[DragPiece] = []
var tiles: Tiles
var _item: Dictionary
var _writing := false
var _tying := false
var _was_wrong := false


func _build() -> void:
	mode = str(config.get("mode", "count"))
	number = int(config.get("number", 14))
	by = int(config.get("by", 0))
	_item = ITEMS.get(str(config.get("item", "wheat")), ITEMS.wheat)
	tens = _place(TENS, _item.ten, 9)
	ones = _place(ONES, _item.one, 20 if mode == "take" else 10)
	if mode == "take":
		store = _place(STORE, "", 99)
	_lay_out()


func _place(area: Rect2, kind: String, room: int) -> DropSlot:
	var slot := DropSlot.create(kind, area.size)
	slot.position = area.position
	slot.capacity = room
	slot.show_outline = false
	add_child(slot)
	return slot


func answer() -> int:
	return number + (by if mode == "add" else -by if mode == "take" else 0)


func on_table() -> int:
	return tens.contents.size() * 10 + ones.contents.size()


func given() -> int:
	var n := 0
	for p in store.contents:
		n += worth(p)
	return n


func worth(p: DragPiece) -> int:
	return 10 if p.kind == _item.ten else 1


func _lay_out() -> void:
	match mode:
		"count":
			_supply(0, number)
		"make":
			_supply(mini(9, number / 10 + 2), mini(9, maxi(number % 10 + 2, 5)))
		"add":
			_supply(by / 10, by % 10)
	if mode in ["add", "take"]:
		for i in number / 10:
			_seat(_piece(_item.ten), tens)
		for i in number % 10:
			_seat(_piece(_item.one), ones)
		for slot: DropSlot in [tens, ones]:
			for i in slot.contents.size():
				slot.contents[i].set_center(_spot(slot, i))
	_offer()


## On the board from the beginning, without a sound.
func _seat(p: DragPiece, slot: DropSlot) -> void:
	slot.contents.append(p)
	p.placed_in = slot
	p.draggable = mode == "take"


func _piece(kind: String) -> DragPiece:
	var p := DragPiece.create(kind, _item.bundle if kind == _item.ten else _item.size, {"plain": true})
	p.dropped.connect(_on_dropped)
	p.grabbed.connect(_on_grabbed)
	p.tapped.connect(_on_tapped)
	add_child(p)
	pieces.append(p)
	return p


## What can still be fetched: bundles on the left, single ones on the right.
func _supply(bundles: int, singles: int) -> void:
	for i in bundles:
		_piece(_item.ten)
	for i in singles:
		_piece(_item.one)
	_tidy_store(true)


func _tidy_store(at_once := false) -> void:
	var loose := pieces.filter(func(p: DragPiece) -> bool: return p.placed_in == null or p.placed_in == store)
	var bundles := loose.filter(func(p: DragPiece) -> bool: return p.kind == _item.ten)
	var singles := loose.filter(func(p: DragPiece) -> bool: return p.kind == _item.one)
	var left := STORE.position.x + 14.0
	var middle := STORE.get_center().y
	var room := STORE.size.x - 28.0
	var wide: float = _item.bundle.x
	var narrow: float = _item.size.x + 4.0
	# As far apart as they like, and closer together when there are many.
	var need := bundles.size() * (wide + 6.0) + singles.size() * narrow + (30.0 if bundles.size() and singles.size() else 0.0)
	var squeeze := minf(1.0, room / maxf(need, 1.0))
	var x := left + maxf(0.0, room - need) / 2.0
	for p: DragPiece in bundles:
		p.home = Vector2(x, middle - p.size.y / 2.0)
		x += (wide + 6.0) * squeeze
	if bundles.size():
		x += 30.0 * squeeze
	for p: DragPiece in singles:
		p.home = Vector2(x, middle - p.size.y / 2.0)
		x += narrow * squeeze
	for p: DragPiece in loose:
		if at_once:
			p.position = p.home
		elif not p.dragging:
			tween_to(p, p.home, 0.15)


## The middle of the n-th place on a mat or in a rack.
func _spot(slot: DropSlot, n: int) -> Vector2:
	if slot == tens:
		var many := slot.contents.size() > 5
		var row := n / 5
		return TENS.position + Vector2(51 + (n % 5) * 82.0, TENS.size.y * ((0.28 if row == 0 else 0.74) if many else 0.5))
	return _cell(n)


func _cell(n: int) -> Vector2:
	var rows := 2 if ones.capacity > 10 else 1
	var column := n % 10
	var x := ONES.position.x + 10 + (column + 0.5) * CELL + (MID if column > 4 else 0.0)
	return Vector2(x, ONES.position.y + ONES.size.y * ((0.27 if n < 10 else 0.73) if rows == 2 else 0.5))


func _tidy(slot: DropSlot) -> void:
	if slot == store or slot == null:
		_tidy_store()
		return
	for i in slot.contents.size():
		var p := slot.contents[i]
		if not p.dragging:
			tween_to(p, _spot(slot, i) - p.size / 2.0, 0.14)


# --- Moving things ----------------------------------------------------------------

func _on_grabbed(p: DragPiece) -> void:
	if p.placed_in is DropSlot:
		var from := p.placed_in as DropSlot
		from.take(p)
		_tidy(from)
	queue_redraw()


## One tap is enough: a thing has only one place to go.
func _on_tapped(p: DragPiece) -> void:
	if is_done or _writing or _tying or not p.draggable:
		return
	p.stop_move()
	var was: Variant = p.placed_in
	if was is DropSlot:
		(was as DropSlot).take(p)
	if mode == "take":
		_put(p, _mat(p) if was == store else store)
	elif was == null:
		_put(p, _mat(p))
	_tidy(was as DropSlot)
	if p.placed_in == null:
		tween_to(p, p.home)
	_offer()


func _mat(p: DragPiece) -> DropSlot:
	return tens if p.kind == _item.ten else ones


func _on_dropped(p: DragPiece) -> void:
	if is_done or _writing or _tying:
		return
	var at := p.center()
	if mode == "take" and STORE.grow(24).has_point(at):
		_put(p, store)
	elif mode == "take" and p.kind == _item.ten and ONES.has_point(at):
		untie(p)
		return
	elif TENS.grow(16).has_point(at) or ONES.grow(16).has_point(at):
		_put(p, _mat(p))
	elif mode == "take":
		_put(p, _mat(p))
	if p.placed_in == null:
		_tidy_store()
	_offer()


func _put(p: DragPiece, slot: DropSlot) -> void:
	if slot.is_full():
		if slot == ones:
			say("full", "The rack holds ten. Tie them up, and there is room again.")
			Sparkle.burst(self, ONES.get_center())
		return
	slot.put(p)
	AudioService.play("place")
	AudioService.narrate(str(given() if slot == store else on_table()))
	_tidy(slot)
	if slot == ones and slot.contents.size() == 10 and slot.capacity == 10:
		say("full", "Ten in the rack! Tie them up, and there is room again.")


## Ten single ones become one bundle.
func tie() -> void:
	if _tying or ones.contents.size() < 10:
		return
	var ten := ones.contents.slice(0, 10)
	var heart := (_cell(4) + _cell(5)) / 2.0
	_tying = true
	actions_changed.emit([])
	for p: DragPiece in ten:
		ones.take(p)
		pieces.erase(p)
		tween_to(p, heart - p.size / 2.0 + Vector2(randf_range(-9, 9), 0), 0.22)
	if not reduced_motion:
		await get_tree().create_timer(0.26).timeout
		if not is_inside_tree():
			return
	for p: DragPiece in ten:
		p.queue_free()
	var bundle := _piece(_item.ten)
	bundle.set_center(heart)
	bundle.draggable = mode == "take"
	Sparkle.burst(self, heart)
	AudioService.play("step")
	tens.put(bundle)
	_tidy(tens)
	_tidy(ones)
	_tying = false
	prompt_changed.emit(_initial_prompt())
	AudioService.narrate(tr("One bundle of ten."))
	_offer()


## One bundle becomes ten single ones again.
func untie(bundle: DragPiece = null) -> void:
	if _tying or ones.contents.size() > 10:
		if bundle:
			_put(bundle, tens)
			_offer()
		return
	if bundle == null:
		if tens.contents.is_empty():
			return
		bundle = tens.contents.back()
	var from := bundle.center()
	if bundle.placed_in is DropSlot:
		(bundle.placed_in as DropSlot).take(bundle)
	pieces.erase(bundle)
	bundle.queue_free()
	for i in 10:
		var p := _piece(_item.one)
		p.set_center(from + Vector2((i - 4.5) * 4.0, 0))
		ones.contents.append(p)
		p.placed_in = ones
	AudioService.play("return")
	AudioService.narrate(tr("Ten single ones."))
	_tidy(tens)
	_tidy(ones)
	_offer()


# --- The buttons, and what the paper says ----------------------------------------------

func _offer() -> void:
	queue_redraw()
	if is_done or _writing or _tying:
		return
	var buttons := []
	if ones.contents.size() >= 10:
		buttons.append({"label": tr("Tie ten together"), "primary": mode != "take", "icon": "yes", "callback": tie})
	if mode == "take" and tens.contents.size() > 0 and ones.contents.size() < 10:
		buttons.append({"label": tr("Untie a bundle"), "callback": untie.bind(null)})
	if mode in ["make", "take"]:
		buttons.append({"label": tr("Done"), "primary": true, "icon": "yes", "callback": check})
	actions_changed.emit(buttons)
	if mode in ["count", "add"] and ones.contents.size() < 10 and pieces.all(func(p: DragPiece) -> bool: return p.placed_in != null):
		_ask()


## The Done button.
func check() -> void:
	if is_done or _writing or _tying:
		return
	if mode == "make":
		if ones.contents.size() < 10 and on_table() == number:
			_finish()
			return
		observed.emit("miscount", {"step": config.get("id", "")})
		_was_wrong = true
		prompt_changed.emit(tr(str(config.get("feedback", {}).get("make_wrong", "There are {tens} tens and {ones} ones: {n}. What does the paper say?"))) \
			.replace("{tens}", str(tens.contents.size())).replace("{ones}", str(ones.contents.size())).replace("{n}", str(on_table())))
		return
	if given() != by:
		observed.emit("miscount", {"step": config.get("id", "")})
		_was_wrong = true
		prompt_changed.emit(tr(str(config.get("feedback", {}).get("take_wrong", "You have given {n}. The paper says {by}."))).replace("{n}", str(given())).replace("{by}", str(by)))
		return
	_ask()


func _ask() -> void:
	if _writing:
		return
	if not config.get("write", true):
		_finish()
		return
	_writing = true
	for p in pieces:
		p.draggable = false
	if store:
		for p in store.contents:
			p.hide()
	actions_changed.emit([])
	tiles = Tiles.new()
	var digits := str(answer()).length()
	tiles.lay(self, digits, Vector2(_blanks_at(), PAPER.get_center().y), STORE)
	tiles.written.connect(_on_written)
	say("write", "How many are there now? Write it on the paper.")
	queue_redraw()


func _on_written(n: int) -> void:
	if n == answer():
		tiles.keep()
		_finish()
		return
	observed.emit("miscount", {"step": config.get("id", "")})
	_was_wrong = true
	AudioService.play("return")
	tiles.wipe()
	say("write_wrong", "Not quite. Count the bundles by tens, then go on with the single ones.")
	Sparkle.burst(self, (TENS if n / 10 != answer() / 10 else ONES).get_center())
	queue_redraw()


func _finish() -> void:
	if _was_wrong:
		observed.emit("self_correction", {"step": config.get("id", "")})
	var text := tr(str(config.get("feedback", {}).get("all_good", "{Total}! You counted the tens and the ones.")))
	prompt_changed.emit(put_number_words(text, {"total": answer()}).replace("{n}", str(answer())))
	AudioService.play("step")
	actions_changed.emit([])
	queue_redraw()
	finish({"total": answer()})


func reset_step() -> void:
	if _tying:
		return
	if tiles:
		tiles.clear()
		tiles = null
	_writing = false
	for p in pieces:
		p.queue_free()
	pieces.clear()
	for slot in [tens, ones, store]:
		if slot:
			slot.contents.clear()
	_lay_out()
	prompt_changed.emit(_initial_prompt())


func supports_hint() -> bool:
	return true


func show_hint() -> void:
	if _writing:
		var words: Array[String] = []
		for i in tens.contents.size():
			words.append(str((i + 1) * 10))
		for i in ones.contents.size():
			words.append(str(tens.contents.size() * 10 + i + 1))
		prompt_changed.emit(tr("Count with me: %s.") % ", ".join(words))
		return
	match mode:
		"make":
			prompt_changed.emit(tr("%d is %d tens and %d ones.") % [number, number / 10, number % 10])
			Sparkle.burst(self, (TENS if tens.contents.size() != number / 10 else ONES).get_center())
		"take":
			var need := by - given()
			if need >= 10 and tens.contents.size() > 0:
				prompt_changed.emit(tr("%d more to give. Start with a whole bundle.") % need)
				Sparkle.burst(self, TENS.get_center())
			elif need > ones.contents.size() and tens.contents.size() > 0:
				prompt_changed.emit(tr("%d more to give, and only %d single ones. Untie a bundle.") % [need, ones.contents.size()])
				Sparkle.burst(self, tens.contents.back().center())
			elif need > 0:
				prompt_changed.emit(tr("%d single ones more.") % need)
				Sparkle.burst(self, ONES.get_center())
			else:
				prompt_changed.emit(tr("You have given %d. Tap Done to check.") % given())
		_:
			if ones.contents.size() >= 10:
				prompt_changed.emit(tr("The rack is full: ten. Tie them together."))
			else:
				prompt_changed.emit(tr("Put them in the rack, one after the other. Ten make a bundle."))
			Sparkle.burst(self, ONES.get_center())


# --- Drawing --------------------------------------------------------------------------------

func _sum() -> String:
	match mode:
		"add": return "%d + %d =" % [number, by]
		"take": return "%d − %d =" % [number, by]
	return ""


func _sum_width() -> float:
	var text := _sum()
	return UiStyle.font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 50).x + 18.0 if not text.is_empty() else 0.0


func _blanks_at() -> float:
	return PAPER.get_center().x - (_sum_width() + Tiles.width(str(answer()).length())) / 2.0 + _sum_width()


func _draw() -> void:
	var font := UiStyle.font()
	LiteracyArt.panel(self, PAPER, 8, Color("fbf3dc"), Color("cdb68a"), 2.0)
	var base := PAPER.get_center().y + 18
	if mode == "make":
		var text := number_word(number) if config.get("words", false) else str(number)
		draw_string(font, Vector2(PAPER.position.x, base), text, HORIZONTAL_ALIGNMENT_CENTER, PAPER.size.x, 54, PAPER_INK)
	elif mode == "count":
		if not _writing:
			draw_string(font, Vector2(PAPER.position.x, base - 6), tr("How many?"), HORIZONTAL_ALIGNMENT_CENTER, PAPER.size.x, 36, Color(PAPER_INK, .75))
	else:
		draw_string(font, Vector2(_blanks_at() - _sum_width(), base), _sum(), HORIZONTAL_ALIGNMENT_LEFT, -1, 50, PAPER_INK)
	BoardArt.cloth(self, TENS)
	_rack()
	var note := Color("6b4a2c")
	for side: Array in [[TENS, tr("tens"), tens], [ONES, tr("ones"), ones]]:
		var r: Rect2 = side[0]
		var line: String = side[1]
		if config.get("show_count", false) or _writing and _was_wrong:
			line = "%d %s" % [side[2].contents.size(), line]
		draw_string(font, Vector2(r.position.x, r.end.y + 25), line, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 25, note)
	if _writing:
		tiles.draw(self)
	elif mode == "take":
		BoardArt.wood_box(self, STORE)
		if store.contents.is_empty():
			draw_string(font, Vector2(STORE.position.x, STORE.get_center().y + 10), tr("Give %d") % by, HORIZONTAL_ALIGNMENT_CENTER, STORE.size.x, 34, Color(note, .7))
	elif not is_done:
		BoardArt.wood_box(self, STORE)


## Ten hollows in a row, five and five.
func _rack() -> void:
	var tall: float = _item.size.y
	for row in ones.capacity / 10:
		var r := Rect2(ONES.position.x, _cell(row * 10).y - tall / 2.0 - 10, ONES.size.x, tall + 18)
		var pts := BoardArt._round_rect(r, 12)
		draw_colored_polygon(BoardArt._shadow(pts, 6), Color(0, 0, 0, .16))
		BoardArt._fill(self, pts, Color("c08a51"))
		draw_line(r.position + Vector2(12, 5), Vector2(r.end.x - 12, r.position.y + 5), Color("f2cf98"), 2.5, true)
		for i in 10:
			var c := _cell(row * 10 + i)
			var hollow := Rect2(c - Vector2(20, tall / 2.0 + 2), Vector2(40, tall + 2))
			draw_colored_polygon(BoardArt._round_rect(hollow, 14), Color("8d5c34"))
			draw_colored_polygon(BoardArt._round_rect(Rect2(hollow.position + Vector2(2, 5), hollow.size - Vector2(4, 6)), 12), Color("a87343"))
