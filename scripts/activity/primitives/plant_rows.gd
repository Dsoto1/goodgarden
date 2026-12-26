extends ActivityStep
## Rows of the same length. A string is stretched round a piece of the garden
## bed, and everything inside it is planted: four rows of six. The same board
## fills crates in the orchard, a row to each crate. Afterwards the child writes
## how many there are altogether, or finds another way for the same number.
##
## Control of error: the rows themselves. They can be counted by sixes, and a
## number that can't stand in equal rows doesn't fill its last one.
##
## Config:
##   rows, each: int      what the paper asks for
##   total: int           or only how many: the child finds rows that fit
##   ways: int            "total": in how many different ways (default 1)
##   plant: a painted thing, e.g. "cabbage", "carrot", "apple" (default "cabbage")
##   one, many: String    what they are called ("cabbage", "cabbages")
##   look: "bed" | "crates"       (default "bed")
##   write: bool          then write the total (default true; never with "total")
##   show_count: bool     say while the string is moved "4 rows of 6" (default true)
## Feedback keys: "wrong", "not_equal", "another", "same_way", "write",
## "write_wrong", "all_good"; "{rows}", "{each}", "{total}", "{many}" are filled in.
## Result: {"rows": int, "each": int, "total": int}

const Paint := preload("res://scripts/activity/activity_art.gd")
const Tiles := preload("res://scripts/activity/number_tiles.gd")
const LiteracyArt := preload("res://scripts/activity/literacy_art.gd")
const MOST := 10
const CELL := 45.0
const BED := Rect2(62, 72, 450, 450)
const PAGE := Rect2(584, 20, 392, 268)
const BOX := Rect2(592, 322, 376, 196)

var rows := 1
var each := 1
var found: Array[Vector2i] = []
var tiles: Tiles
var _pulling := false
var _writing := false
var _was_wrong := false


func _build() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_offer()
	queue_redraw()


func _offer() -> void:
	actions_changed.emit([] if _writing else [{"label": tr("Done"), "primary": true, "icon": "yes", "callback": check}])


func total() -> int:
	return int(config.get("total", 0))


## The peg with the handle.
func handle() -> Vector2:
	return BED.position + Vector2(each, rows) * CELL + Vector2(3, 3)


func planted() -> int:
	return rows * each


# --- The string --------------------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if is_done or _writing:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and BED.grow(34).has_point(event.position):
			_pulling = true
			_stretch(event.position)
		elif _pulling:
			_pulling = false
			AudioService.narrate(tr("%s rows of %s") % [number_word(rows), number_word(each)] if rows > 1 else tr("one row of %s") % number_word(each))
		accept_event()
	elif event is InputEventMouseMotion and _pulling:
		_stretch(event.position)
		accept_event()


func _stretch(to: Vector2) -> void:
	var at := (to - BED.position) / CELL
	_plant(clampi(floori(at.y) + 1, 1, MOST), clampi(floori(at.x) + 1, 1, MOST))


func _plant(r: int, n: int) -> void:
	if r == rows and n == each:
		return
	rows = r
	each = n
	AudioService.play("place")
	queue_redraw()


# --- Checking -------------------------------------------------------------------------------

## The Done button.
func check() -> void:
	if is_done or _writing:
		return
	if total() > 0:
		_check_total()
		return
	if rows != int(config.get("rows", 2)) or each != int(config.get("each", 5)):
		_slip()
		say_fill("wrong", "Here are {rows} rows of {each}. What does the paper say?")
		return
	if config.get("write", true):
		_ask()
	else:
		_finish()


func _check_total() -> void:
	if planted() != total():
		_slip()
		say_fill("not_equal", "{Rows} rows of {each} are {total}. Every row must have the same number.")
		return
	var way := Vector2i(rows, each)
	if way in found:
		say_fill("same_way", "You have found that one already. Is there another?")
		return
	found.append(way)
	AudioService.play("step")
	Sparkle.burst(self, BED.position + Vector2(each, rows) * CELL / 2.0)
	queue_redraw()
	if found.size() < int(config.get("ways", 1)):
		say_fill("another", "{Rows} rows of {each}: that works! Can they stand in other rows, too?")
	else:
		_finish()


func _slip() -> void:
	_was_wrong = true
	observed.emit("wrong_rows", {"step": config.get("id", "")})
	AudioService.play("return")


func _ask() -> void:
	_writing = true
	AudioService.play("step")
	tiles = Tiles.new()
	var digits := str(planted()).length()
	tiles.lay(self, digits, Vector2(PAGE.get_center().x - Tiles.width(digits) / 2.0, PAGE.position.y + 212), BOX)
	tiles.written.connect(_on_written)
	_offer()
	say_fill("write", "How many {many} are there altogether?")
	queue_redraw()


func _on_written(n: int) -> void:
	if n == planted():
		tiles.keep()
		_finish()
		return
	_slip()
	tiles.wipe()
	say_fill("write_wrong", "Not quite. Count a whole row at a time: {skip}…")
	queue_redraw()


func _finish() -> void:
	if _was_wrong:
		observed.emit("self_correction", {"step": config.get("id", "")})
	say_fill("all_good", "{Rows} rows of {each} make {total} {many}.")
	AudioService.play("step")
	actions_changed.emit([])
	queue_redraw()
	finish({"rows": rows, "each": each, "total": planted()})


func say_fill(key: String, fallback: String) -> void:
	var skip: Array[String] = []
	for i in mini(3, rows):
		skip.append(str((i + 1) * each))
	var text := tr(str(config.get("feedback", {}).get(key, fallback))).replace("{many}", tr(str(config.get("many", "plants")))).replace("{skip}", ", ".join(skip))
	prompt_changed.emit(put_number_words(text, {"rows": rows, "each": each, "total": planted()}).replace("one rows", "one row").replace("One rows", "One row"))


func reset_step() -> void:
	if _writing:
		tiles.clear()
		tiles = null
		_writing = false
	found.clear()
	rows = 1
	each = 1
	_offer()
	prompt_changed.emit(_initial_prompt())
	queue_redraw()


func supports_hint() -> bool:
	return true


func show_hint() -> void:
	if _writing:
		var skip: Array[String] = []
		for i in rows:
			skip.append(str((i + 1) * each))
		prompt_changed.emit(tr("Count row by row: %s.") % ", ".join(skip))
	elif total() > 0:
		if planted() < total() and total() % each == 0:
			prompt_changed.emit(tr("Rows of %d might fit. Add rows until there are %d.") % [each, total()])
		else:
			prompt_changed.emit(tr("Begin with one row. Then add rows of the same length until there are %d.") % total())
	else:
		prompt_changed.emit(tr("Pull the string to the right until a row has %d. Then pull it down for %d rows.") % [int(config.get("each", 5)), int(config.get("rows", 2))])
	Sparkle.burst(self, BED.position + Vector2(each, rows) * CELL)


# --- Drawing ----------------------------------------------------------------------------------

func _draw() -> void:
	var font := UiStyle.font()
	var crates := str(config.get("look", "bed")) == "crates"
	if crates:
		BoardArt.cloth(self, BED.grow(16))
	else:
		var bed := BoardArt._round_rect(BED.grow(18), 20)
		draw_colored_polygon(BoardArt._shadow(bed, 8), Color(0, 0, 0, .18))
		BoardArt._fill(self, bed, Color("6b4630"))
		var rng := RandomNumberGenerator.new()
		rng.seed = 12
		for i in 170:
			draw_circle(BED.position + Vector2(rng.randf(), rng.randf()) * BED.size, rng.randf_range(1.5, 4.0), Color("5a3a27") if i % 3 else Color("835f42"), true, -1, true)
	for r in MOST:
		for n in MOST:
			draw_circle(BED.position + Vector2(n + .5, r + .5) * CELL, 3.0, Color("c9a77c55") if not crates else Color("8a6a4a33"), true, -1, true)
	if crates:
		for r in rows:
			BoardArt._fill(self, BoardArt._round_rect(Rect2(BED.position + Vector2(1, r * CELL + 3), Vector2(each * CELL - 2, CELL - 6)), 7), Color("d3a468"), 2.5)
	var picture := PieceArt.sprite(str(config.get("plant", "cabbage")))
	for r in rows:
		for n in each:
			var middle := BED.position + Vector2(n + .5, r + .5) * CELL
			Paint.paint(self, picture, Rect2(middle - Vector2.ONE * CELL * .47, Vector2.ONE * CELL * .94))
	if not is_done:
		_draw_string_round()
	# What the paper says.
	LiteracyArt.panel(self, PAGE, 10, Color("fbf3dc"), Color("cdb68a"), 2.0)
	var x := PAGE.position.x + 12
	var wide := PAGE.size.x - 24
	var many := tr(str(config.get("many", "plants")))
	if total() > 0:
		draw_string(font, Vector2(x, PAGE.position.y + 58), "%d %s" % [total(), many], HORIZONTAL_ALIGNMENT_CENTER, wide, 42, PieceArt.INK)
		draw_string(font, Vector2(x, PAGE.position.y + 92), tr("in equal rows"), HORIZONTAL_ALIGNMENT_CENTER, wide, 27, Color(PieceArt.INK, .85))
		for i in int(config.get("ways", 1)):
			var line := "%d × %d = %d" % [found[i].x, found[i].y, total()] if i < found.size() else "__ × __ = %d" % total()
			draw_string(font, Vector2(x, PAGE.position.y + 148 + i * 44), line, HORIZONTAL_ALIGNMENT_CENTER, wide, 34, Color("2c6442") if i < found.size() else Color(PieceArt.INK, .55))
	else:
		var r := int(config.get("rows", 2))
		var n := int(config.get("each", 5))
		draw_string(font, Vector2(x, PAGE.position.y + 62), tr("%d rows of %d") % [r, n], HORIZONTAL_ALIGNMENT_CENTER, wide, 42, PieceArt.INK)
		draw_string(font, Vector2(x, PAGE.position.y + 98), many, HORIZONTAL_ALIGNMENT_CENTER, wide, 29, Color(PieceArt.INK, .85))
		if _writing:
			draw_string(font, Vector2(x, PAGE.position.y + 156), "%d × %d =" % [r, n], HORIZONTAL_ALIGNMENT_CENTER, wide, 40, PieceArt.INK)
	if _writing:
		tiles.draw(self)
	elif config.get("show_count", true) and not is_done:
		draw_string(font, Vector2(BOX.position.x, BOX.get_center().y), tr("%d rows of %d") % [rows, each] if rows > 1 else tr("1 row of %d") % each, HORIZONTAL_ALIGNMENT_CENTER, BOX.size.x, 34, Color("5b3a1e"))


## Pegs at the corners, twine between them; the last peg has a handle.
func _draw_string_round() -> void:
	var r := Rect2(BED.position, Vector2(each, rows) * CELL).grow(3)
	var corners := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position])
	var shade := PackedVector2Array()
	for c in corners:
		shade.append(c + Vector2(2, 4))
	draw_polyline(shade, Color(0, 0, 0, .25), 4.0, true)
	draw_polyline(corners, Color("f7e6bd"), 4.0, true)
	for i in 4:
		draw_circle(corners[i] + Vector2(1, 3), 8, Color(0, 0, 0, .22), true, -1, true)
		draw_circle(corners[i], 7, Color("a5672f"), true, -1, true)
	draw_circle(r.end + Vector2(2, 4), 21, Color(0, 0, 0, .22), true, -1, true)
	draw_circle(r.end, 20, Color("c8453a"), true, -1, true)
	draw_circle(r.end - Vector2(2, 3), 15, Color("e0675a"), true, -1, true)
	for way: Vector2 in [Vector2.RIGHT, Vector2.DOWN]:
		for s: float in [-1.0, 1.0]:
			var tip := r.end + way * s * 12
			draw_line(r.end, tip, Color("fff4e0"), 3.0, true)
			draw_line(tip, tip - way * s * 5 + way.orthogonal() * 4, Color("fff4e0"), 3.0, true)
			draw_line(tip, tip - way * s * 5 - way.orthogonal() * 4, Color("fff4e0"), 3.0, true)
