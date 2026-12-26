extends ActivityStep
## Reading for an answer. A short letter, a notice or a timetable lies on the
## table, and somebody would like to know something. The child finds the line that
## says so, or chooses what follows from it.
##
## Control of error: the text. A line that doesn't answer is read out for what
## it does say.
##
## The first tap on a line marks it; a tap on a marked line reads it aloud.
##
## Config:
##   heading: String            over the letter or the table (optional)
##   lines: [String]            the letter, a sentence to a line
##     or rows: [[String]]      a table; the first row names the columns
##   from: String               who wrote it (optional, under the letter)
##   questions: [{"ask": String, "line": int}]                 which line says so
##          or  [{"ask", "choices": [String], "answer": int, "line"?: int}]
##              (lines are counted from 0; in a table without its first row)
## Feedback keys: "wrong", "right", "all_good"; "{line}" is the line that was chosen.
## Result: {"answers": int}

const LiteracyArt := preload("res://scripts/activity/literacy_art.gd")
const INK := Color("33261d")
const MARK := Color("f7dd86")

var paper := Rect2(40, 4, 920, 400) # higher when no cards lie below it
var question := -1
var chosen := -1
var lines: Array[Control] = []
var cards: Array[Control] = []
var _texts: Array = [] # String, or [String] in a table
var _table := false
var _print := 30
var _columns: Array[float] = []
var _found: Array[int] = [] # lines that have answered something
var _was_wrong := false


func _build() -> void:
	_table = config.has("rows")
	var rows: Array = config.get("rows", [])
	_texts = rows.slice(1) if _table else config.get("lines", [])
	if not questions().any(func(q: Dictionary) -> bool: return q.has("choices")):
		paper.size.y = 500
	_lay_out()
	_next()


func questions() -> Array:
	return config.get("questions", [])


func current() -> Dictionary:
	return questions()[question] if question >= 0 and question < questions().size() else {}


## As large as the paper allows.
func _lay_out() -> void:
	var top := paper.position.y + (58.0 if config.has("heading") else 18.0) + (40.0 if _table else 0.0)
	var bottom := paper.end.y - (44.0 if config.has("from") else 14.0)
	var font := UiStyle.font()
	var wide := paper.size.x - 70.0
	var highs: Array[float] = []
	for size in range(34, 19, -1):
		_print = size
		highs.clear()
		var sum := 0.0
		for text: Variant in _texts:
			var h := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, wide - 20, size).y + 12.0 if text is String else size * 1.75
			highs.append(h)
			sum += h
		if sum <= bottom - top and (not _table or _fits_columns(font, wide)):
			break
	var spare := maxf(0.0, bottom - top - highs.reduce(func(a: float, b: float) -> float: return a + b, 0.0)) / (_texts.size() + 1)
	spare = minf(spare, 26.0)
	var y := top + spare
	for i in _texts.size():
		var line := Control.new()
		line.position = Vector2(paper.position.x + 35, y)
		line.size = Vector2(wide, highs[i])
		line.mouse_filter = Control.MOUSE_FILTER_STOP
		line.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		line.draw.connect(_draw_line.bind(line, i))
		line.gui_input.connect(_on_line.bind(i))
		add_child(line)
		lines.append(line)
		y += highs[i] + spare


func _fits_columns(font: Font, wide: float) -> bool:
	_columns.clear()
	var rows: Array = config.rows
	var count: int = rows[0].size()
	var need: Array[float] = []
	var sum := 0.0
	for c in count:
		var most := 0.0
		for row: Array in rows:
			most = maxf(most, font.get_string_size(tr(str(row[c])), HORIZONTAL_ALIGNMENT_LEFT, -1, _print).x)
		need.append(most + 26.0)
		sum += most + 26.0
	var x := 10.0
	for c in count:
		_columns.append(x)
		x += need[c] * maxf(1.0, wide / sum)
	return sum <= wide


func spoken(i: int) -> String:
	return tr(_texts[i]) if _texts[i] is String else ", ".join(_texts[i].map(func(s: Variant) -> String: return tr(str(s))))


func _next() -> void:
	question += 1
	chosen = -1
	for card in cards:
		card.queue_free()
	cards.clear()
	if question >= questions().size():
		if _was_wrong:
			observed.emit("self_correction", {"step": config.get("id", "")})
		say("all_good", "You found it all in the text. Good reading!")
		AudioService.play("step")
		actions_changed.emit([])
		finish({"answers": questions().size()})
		return
	prompt_changed.emit(tr(str(current().ask)))
	var choices: Array = current().get("choices", [])
	var wide := (paper.size.x + 14.0) / maxi(choices.size(), 1) - 14.0
	for i in choices.size():
		var card := Control.new()
		card.size = Vector2(wide, 96)
		card.position = Vector2(paper.position.x + i * (wide + 14.0), 434)
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.draw.connect(_draw_card.bind(card, tr(str(choices[i]))))
		card.gui_input.connect(_on_card.bind(i))
		add_child(card)
		cards.append(card)
	_offer()
	_redraw()


func _redraw() -> void:
	queue_redraw()
	for line in lines:
		line.queue_redraw()


func _offer() -> void:
	var buttons := []
	if chosen >= 0:
		buttons.append({"label": tr("Read it to me"), "callback": func() -> void: _read(chosen)})
	if cards.is_empty():
		buttons.append({"label": tr("It says so here"), "primary": true, "icon": "yes", "callback": check})
	actions_changed.emit(buttons)


func _read(i: int) -> void:
	if not AudioService.narrate(spoken(i), true):
		prompt_changed.emit("“%s”" % spoken(i))


func _pressed(event: InputEvent) -> bool:
	return not is_done and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed


func _on_line(event: InputEvent, i: int) -> void:
	if not _pressed(event):
		return
	accept_event()
	if chosen == i:
		_read(i)
	else:
		chosen = i
		AudioService.play("page")
	_offer()
	_redraw()


## The button: does this line say it?
func check() -> void:
	if is_done or not cards.is_empty():
		return
	if chosen < 0:
		prompt_changed.emit(tr("Tap the line that says so. %s") % tr(str(current().ask)))
		return
	if chosen == int(current().get("line", 0)):
		_right(chosen)
	else:
		_wrong("“{line}” That tells us something else. {ask}")


func _on_card(event: InputEvent, i: int) -> void:
	if not _pressed(event):
		return
	accept_event()
	if i == int(current().get("answer", 0)):
		_right(int(current().get("line", -1)))
	else:
		cards[i].modulate.a = 0.45
		_wrong("Not that one. Look in the text once more. {ask}")


func _wrong(fallback: String) -> void:
	_was_wrong = true
	observed.emit("read_again", {"step": config.get("id", "")})
	AudioService.play("return")
	prompt_changed.emit(tr(str(config.get("feedback", {}).get("wrong", fallback))).replace("{line}", spoken(chosen) if chosen >= 0 else "").replace("{ask}", tr(str(current().ask))))


func _right(line: int) -> void:
	if line >= 0:
		_found.append(line)
		Sparkle.burst(self, lines[line].get_rect().get_center())
	AudioService.play("step")
	_next()


func reset_step() -> void:
	question = -1
	_found.clear()
	_next()


func supports_hint() -> bool:
	return true


func show_hint() -> void:
	var line := int(current().get("line", -1))
	if line < 0:
		prompt_changed.emit(tr("Read it once more, a line at a time. %s") % tr(str(current().ask)))
		return
	# Near enough to look there, and still something to read.
	var from := clampi(line - (1 if line % 2 else 0), 0, maxi(0, lines.size() - 2))
	prompt_changed.emit(tr("Read these two lines again. %s") % tr(str(current().ask)))
	for i in mini(2, lines.size()):
		Sparkle.burst(self, Vector2(paper.position.x + 60, lines[from + i].get_rect().get_center().y))


# --- Drawing ----------------------------------------------------------------------------------

func _draw() -> void:
	var font := UiStyle.font()
	LiteracyArt.panel(self, paper, 10, Color("fdf6e2"), Color("cdb68a"), 2.0)
	if config.has("heading"):
		draw_string(font, paper.position + Vector2(20, 42), tr(str(config.heading)), HORIZONTAL_ALIGNMENT_CENTER, paper.size.x - 40, 32, Color("7a3d22"))
	if _table:
		var y := lines[0].position.y - 14.0 if lines.size() else paper.position.y + 90
		for c in _columns.size():
			draw_string(font, Vector2(paper.position.x + 35 + _columns[c], y), tr(str(config.rows[0][c])), HORIZONTAL_ALIGNMENT_LEFT, -1, mini(_print, 27), Color("6b4a2c"))
		draw_line(Vector2(paper.position.x + 35, y + 8), Vector2(paper.end.x - 35, y + 8), Color("a9824f"), 2.5)
	if config.has("from"):
		draw_string(font, Vector2(paper.position.x + 40, paper.end.y - 16), tr(str(config.from)), HORIZONTAL_ALIGNMENT_RIGHT, paper.size.x - 90, 28, Color("4a3a63"))


func _draw_line(line: Control, i: int) -> void:
	var r := Rect2(Vector2.ZERO, line.size)
	if i == chosen:
		line.draw_colored_polygon(BoardArt._round_rect(r, 8), MARK)
	elif i in _found:
		line.draw_colored_polygon(BoardArt._round_rect(r, 8), Color("dcecc8"))
	var font := UiStyle.font()
	if _table:
		if i > 0:
			line.draw_line(Vector2(0, 0), Vector2(r.size.x, 0), Color("dcc9a0"), 1.5)
		for c in _columns.size():
			line.draw_string(font, Vector2(_columns[c], r.size.y * .5 + _print * .34), tr(str(_texts[i][c])), HORIZONTAL_ALIGNMENT_LEFT, -1, _print, INK)
	else:
		line.draw_multiline_string(font, Vector2(10, 6 + font.get_ascent(_print)), tr(_texts[i]), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 20, _print, -1, INK)


func _draw_card(card: Control, text: String) -> void:
	var face := LiteracyArt.bevel(card, Rect2(Vector2(2, 2), card.size - Vector2(4, 4)), LiteracyArt.MAPLE, 4, 9)
	var font := UiStyle.font()
	var size_ := 29
	while size_ > 17 and font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, card.size.x - 28, size_).y > face.size.y - 8:
		size_ -= 1
	var high := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, card.size.x - 28, size_).y
	card.draw_multiline_string(font, Vector2(14, face.get_center().y - high / 2.0 + font.get_ascent(size_)), text, HORIZONTAL_ALIGNMENT_CENTER, card.size.x - 28, size_, -1, INK)
