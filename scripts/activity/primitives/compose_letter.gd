extends ActivityStep
## Writing primitive: a letter (or card, or note) with a few blanks, and
## word cards to choose from for each. The child writes their own letter by
## choosing: there is no single right answer, only words that make sense in
## that place. Each blank and its cards share a colour, so a child who can't
## read yet still knows which cards go where; younger children's cards also
## carry a little picture. Tapping a card says its word; tapping a line of
## the letter reads it aloud as it stands.
##
## Control of error: a card only fits a blank of its own colour (a "thing"
## where a thing goes, a name where a name goes). When every blank is
## filled, the whole letter is read aloud (when read-aloud is on), and the
## child can still change a word before sending it.
##
## Config:
##   lines: [String]    the letter, with blanks written {key}: "Dear {to},"
##   choices: {key: [String | {"word": String, "icon": String}]}
##   signature: String  written at the bottom, as authored (e.g. "your new
##                      friend"). Keep the optional garden nickname out of
##                      these read-aloud and saved letters.
## Feedback keys: "wrong_place", "read_back", "all_good".
## Result: {"words": {key: word}, "text": String}

const LiteracyArt := preload("res://scripts/activity/literacy_art.gd")
## One for each blank: the longest letters have six.
const TINTS := [Color("4f7a3a"), Color("5f8fd0"), Color("b8392f"), Color("c9a23a"), Color("7a4a7a"), Color("d9668f")]
## Paper above, tray below, with this much of the board left round them.
const EDGE := 8.0
const BETWEEN := 10.0
## A word written in its space, and the writing in it.
const WRITTEN_H := 46.0
const PRINT := 26
## A row of the tray, from card to card. A small finger lands a good way off,
## so the paper keeps to what its lines need and the cards have the rest.
const ROW := 82.0
const CARD_H := 64.0
const GAP := 14.0
const LINE := 56.0
const LINE_LEAST := 50.0

var paper := Rect2(110, EDGE, 780, 350)
var tray := Rect2(30, 380, 940, 170)

var lines: Array[String] = []
var blanks: Array[DropSlot] = []
var cards: Array[DragPiece] = []
var _keys: Array[String] = [] # each blank's key, in the order they appear
var _line_rects: Array[Rect2] = []
var _blank_w := {} # key -> width of its spaces: room for its longest word
var _pitch := LINE # from line to line


func _build() -> void:
	for l: Variant in config.get("lines", ["Dear {to},", "Thank you for the {thing}."]):
		lines.append(str(l))
	var font := UiStyle.font()
	# The keys in order, and each card's word.
	for line in lines:
		var rest := line
		while rest.find("{") >= 0:
			var open := rest.find("{")
			var key := rest.substr(open + 1, rest.find("}", open) - open - 1)
			if not key in _keys:
				_keys.append(key)
			rest = rest.substr(rest.find("}", open) + 1)
	var all: Array[Dictionary] = []
	var choices: Dictionary = config.get("choices", {})
	for key in _keys:
		for c: Variant in choices.get(key, []):
			var d: Dictionary = c if c is Dictionary else {"word": str(c)}
			var word := tr(str(d["word"]))
			var icon := str(d.get("icon", ""))
			# Each card is as wide as its word (and picture) needs. In the tray
			# both have more room than in the letter.
			var written := clampf(_wide(word) + 24.0 + (0.0 if icon.is_empty() else WRITTEN_H), 96, 300)
			var room := 26.0 + (0.0 if icon.is_empty() else CARD_H)
			var halves := PieceArt.halves(word)
			all.append({"key": key, "word": word, "icon": icon, "written": written,
				"width": clampf(_wide(word) + room, 96, 320), "folded": clampf(maxf(_wide(halves[0]), _wide(halves[-1])) + room, 96, 320)})
			_blank_w[key] = maxf(float(_blank_w.get(key, 0.0)), written + 8)
	var rows := _rows(all)
	_share_out(rows.size())
	# Lay out each line: words, then a space where a {key} is.
	var high := minf(WRITTEN_H + 6, _pitch - 3)
	for i in lines.size():
		var x := paper.position.x + 30
		var rest := lines[i]
		while true:
			var open := rest.find("{")
			if open < 0:
				break
			var close := rest.find("}", open)
			x += font.get_string_size(tr(rest.substr(0, open)), HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x + 6
			var key := rest.substr(open + 1, close - open - 1)
			var w: float = _blank_w.get(key, 120.0)
			var slot := DropSlot.create(key, Vector2(w, high), {"line": i, "tint": _tint(key)})
			slot.show_outline = false
			slot.position = Vector2(x, _middle(i) - high / 2.0)
			add_child(slot)
			blanks.append(slot)
			x += w + 6
			rest = rest.substr(close + 1)
		_line_rects.append(Rect2(paper.position.x + 20, _middle(i) - _pitch / 2.0, paper.size.x - 40, _pitch))
	var step := (tray.size.y - 18.0) / rows.size()
	var tall := minf(CARD_H, step - 11.0)
	for r in rows.size():
		var row: Array = rows[r]
		var used := 0.0
		for card: Dictionary in row:
			used += card["shown"]
		# What a row has to spare goes between its cards.
		var air := clampf((tray.size.x - 28.0 - used) / maxf(1.0, row.size() - 1.0), GAP * 0.6, 30.0)
		var x := tray.position.x + 14
		for card: Dictionary in row:
			var data := {"key": card["key"], "tint": _tint(card["key"]), "print": PRINT}
			if not str(card["icon"]).is_empty():
				data["icon"] = card["icon"]
			var c := DragPiece.create("word:" + str(card["word"]), Vector2(card["shown"], tall), data)
			data["in_tray"] = c.size
			data["written"] = Vector2(card["written"], minf(WRITTEN_H, high - 4))
			c.home = Vector2(x, tray.position.y + 9 + step * r + (step - tall) / 2.0)
			c.position = c.home
			x += c.size.x + air
			c.dropped.connect(_on_dropped)
			c.grabbed.connect(_on_grabbed)
			c.tapped.connect(func(p: DragPiece) -> void: AudioService.narrate(p.kind.substr(5), true))
			add_child(c)
			cards.append(c)
	queue_redraw()


static func _wide(text: String) -> float:
	return UiStyle.font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, PRINT).x


## The middle of a line of the letter.
func _middle(i: int) -> float:
	return paper.position.y + 12 + minf(WRITTEN_H + 6, _pitch) / 2.0 + i * _pitch


## The cards in as few rows as they fit in, about equally long. A long phrase
## is written in two lines where that saves a third row (or a fourth).
func _rows(all: Array[Dictionary]) -> Array[Array]:
	var room := tray.size.x - 28.0
	for most in [1, 2, 3]:
		for limit: float in [320.0] if most == 1 else [320.0, 260.0, 220.0, 190.0, 160.0, 130.0]:
			for card in all:
				card["shown"] = card["width"] if card["width"] <= limit else card["folded"]
			var rows := _packed(all, room)
			if rows.size() > most:
				continue
			while room > 200.0:
				room -= 10.0
				var narrower := _packed(all, room)
				if narrower.size() > rows.size():
					break
				rows = narrower
			return rows
	# More than any letter has: squeeze them.
	for limit in range(300, 40, -8):
		for card in all:
			card["shown"] = minf(card["folded"], limit)
		if _packed(all, room).size() <= 3:
			break
	return _packed(all, room)


static func _packed(all: Array[Dictionary], room: float) -> Array[Array]:
	var rows: Array[Array] = [[]]
	var used := 0.0
	for card in all:
		if not rows[-1].is_empty() and used + card["shown"] > room:
			rows.append([])
			used = 0.0
		rows[-1].append(card)
		used += card["shown"] + GAP
	return rows


## How much of the board is paper, and how much is tray.
func _share_out(rows: int) -> void:
	var all := BOARD_SIZE.y - EDGE * 2.0 - BETWEEN
	var n := lines.size()
	var under := 34.0 if _sign_below() else 0.0
	var wanted := ROW * rows + 18.0
	_pitch = clampf((all - wanted - 24.0 - under - WRITTEN_H - 6) / maxf(1.0, n - 1), LINE_LEAST, LINE)
	var least := 24.0 + minf(WRITTEN_H + 6, _pitch) + (n - 1) * _pitch + under
	paper.size.y = maxf(least, all - wanted)
	tray.position.y = paper.end.y + BETWEEN
	tray.size.y = BOARD_SIZE.y - EDGE - tray.position.y


## True when the signature has no room beside the last line.
func _sign_below() -> bool:
	var sig := tr(str(config.get("signature", "")))
	if sig.is_empty() or lines.is_empty():
		return false
	var font := UiStyle.font()
	var last := tr(lines[-1])
	var x := 30.0
	while last.find("{") >= 0:
		var open := last.find("{")
		x += font.get_string_size(last.substr(0, open), HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x + 12
		x += float(_blank_w.get(last.substr(open + 1, last.find("}", open) - open - 1), 120.0))
		last = last.substr(last.find("}", open) + 1)
	x += font.get_string_size(last, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	return x + font.get_string_size(sig, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 70 > paper.size.x


func _tint(key: String) -> Color:
	var i := _keys.find(key)
	return TINTS[(i if i >= 0 else 0) % TINTS.size()]


func word_in(slot: DropSlot) -> String:
	return slot.contents[0].kind.substr(5) if not slot.contents.is_empty() else ""


## A line of the letter as it stands, blanks read as "something".
func line_text(i: int) -> String:
	var text := tr(lines[i])
	for slot in blanks:
		if int(slot.data["line"]) == i:
			var open := text.find("{")
			var close := text.find("}", open)
			var w := word_in(slot)
			text = text.substr(0, open) + (w if not w.is_empty() else "...") + text.substr(close + 1)
	return text


func letter_text() -> String:
	var parts: Array[String] = []
	for i in lines.size():
		parts.append(line_text(i))
	return "\n".join(parts)


## A finger on a line of the note has that line read.
func free_hands(at: Vector2) -> bool:
	return super(at) and not _line_rects.any(func(line: Rect2) -> bool: return line.has_point(at))


func _gui_input(event: InputEvent) -> void:
	if _places(event):
		super(event)
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		var at := (event as InputEventMouseButton).position
		for i in _line_rects.size():
			if _line_rects[i].has_point(at):
				if not AudioService.narrate(line_text(i), true):
					prompt_changed.emit(line_text(i))
				accept_event()
				return


func _on_grabbed(p: DragPiece) -> void:
	if p.placed_in is DropSlot:
		(p.placed_in as DropSlot).take(p)
	p.reshape(p.data["in_tray"])
	queue_redraw()


# A second word may replace the one already in a blank.
func _can_place(_blank: DropSlot) -> bool:
	return true


func _suits(p: DragPiece, blank: DropSlot) -> bool:
	return str(p.data["key"]) == blank.accepts


func _on_dropped(p: DragPiece) -> void:
	var target := _meant(p.center(), p, DROP_REACH)
	if target == null:
		tween_to(p, p.home)
		return
	if not _suits(p, target):
		observed.emit("mismatch", {"step": config.get("id", "")})
		say("wrong_place", "That word goes in a space of its own colour.")
		reject(p, p.home)
		return
	# A new choice replaces the word already there.
	for old in target.contents.duplicate():
		_give_back(old)
	target.put(p)
	p.reshape(p.data["written"])
	tween_to(p, target.position + (target.size - p.size) / 2.0, 0.12)
	AudioService.play("place")
	AudioService.narrate(line_text(int(target.data["line"])))
	queue_redraw()
	_offer_send()


## Out of its space and back to the tray, a card again.
func _give_back(p: DragPiece) -> void:
	(p.placed_in as DropSlot).take(p)
	p.reshape(p.data["in_tray"])
	tween_to(p, p.home)


## Once every blank has a word, the letter can be read back and sent.
func _offer_send() -> void:
	for slot in blanks:
		if slot.contents.is_empty():
			return
	say("read_back", "Your letter is ready. You can still change a word, or send it.")
	AudioService.narrate(letter_text())
	actions_changed.emit([{"label": tr("Send it"), "primary": true, "icon": "yes", "callback": send}])


func send() -> void:
	if is_done:
		return
	var words := {}
	for slot in blanks:
		if slot.contents.is_empty():
			return
		words[slot.accepts] = word_in(slot)
	say("all_good", "Your letter is written!")
	AudioService.play("step")
	actions_changed.emit([])
	finish({"words": words, "text": letter_text()})


func reset_step() -> void:
	for slot in blanks:
		for c in slot.contents.duplicate():
			_give_back(c)
	for c in cards:
		tween_to(c, c.home)
	actions_changed.emit([])
	queue_redraw()


func show_hint() -> void:
	for slot in blanks:
		if slot.contents.is_empty():
			Sparkle.burst(self, slot.center())
			prompt_changed.emit(tr("Find a card with the same colour as this space. Which one would you like?"))
			return


func supports_hint() -> bool:
	return true


func _draw() -> void:
	# Writing paper, with the letter's words written in and coloured spaces.
	LiteracyArt.bevel(self, paper, Color("c9a86e"), 3, 7)
	draw_line(paper.position + Vector2(17, 7), paper.position + Vector2(17, paper.size.y - 10), Color("bd695d66"), 1.5)
	var font := UiStyle.font()
	var fsize := 28
	for i in lines.size():
		var y := _middle(i)
		draw_line(Vector2(paper.position.x + 20, y + 21), Vector2(paper.end.x - 20, y + 21), Color(0.4, 0.55, 0.75, 0.25), 1.0)
		var x := paper.position.x + 30
		var rest := tr(lines[i])
		while true:
			var open := rest.find("{")
			var piece := rest if open < 0 else rest.substr(0, open)
			draw_string(font, Vector2(x, y + 11), piece, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color("3b3430"))
			if open < 0:
				break
			x += font.get_string_size(piece, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x + 6
			var key := rest.substr(open + 1, rest.find("}", open) - open - 1)
			var bw: float = _blank_w.get(key, 120.0)
			var high := minf(WRITTEN_H + 6, _pitch - 3)
			var box := Rect2(Vector2(x, y - high / 2.0), Vector2(bw, high))
			LiteracyArt.panel(self, box, 9, Color(_tint(key), 0.12), _tint(key), 2.5)
			x += bw + 6
			rest = rest.substr(rest.find("}", open) + 1)
	var sig := tr(str(config.get("signature", "")))
	if not sig.is_empty():
		draw_string(font, Vector2(paper.position.x, paper.end.y - 18), sig, HORIZONTAL_ALIGNMENT_RIGHT, paper.size.x - 40, 26, Color("7a4a26"))
	BoardArt.wood_box(self, tray)
