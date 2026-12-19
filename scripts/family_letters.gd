extends RefCounted
## One optional family assignment travels with the next story letter the
## child actually opens. No Sunday mail, missed deadlines or quest arrows.
const QUEUE := "family.letters.queue"
const LIMIT := 5
const LENGTH := 140


static func pending() -> Array[String]:
	var lines: Array[String] = []
	var saved: Variant = WorldState.get_fact(QUEUE, [])
	if saved is Array:
		for line: Variant in saved:
			if line is String and not line.strip_edges().is_empty() and lines.size() < LIMIT:
				lines.append(line.left(LENGTH))
	return lines


static func next_day(index: int) -> int:
	var first := Days.current_day if Invitations.has_unread() else Days.current_day + 1
	var dates := Content.days.keys()
	dates.sort()
	for day: int in dates:
		if day <= 0 or Days.weekday(day) in ["saturday", "sunday"]:
			continue
		if day >= first and not str(Content.get_day(day).get("invitation", "")).is_empty():
			if index == 0:
				return day
			index -= 1
	return 0


static func write(line: String, index := -1) -> bool:
	var lines := pending()
	line = line.replace("\n", " ").replace("\r", " ").strip_edges()
	if line.is_empty() or line.length() > LENGTH:
		return false
	if index == -1 and lines.size() < LIMIT and next_day(lines.size()) > 0:
		lines.append(line)
	elif index >= 0 and index < lines.size():
		lines[index] = line
	else:
		return false
	WorldState.set_fact(QUEUE, lines)
	return true


static func remove(index: int) -> void:
	var lines := pending()
	if index >= 0 and index < lines.size():
		lines.remove_at(index)
		WorldState.set_fact(QUEUE, lines)


static func deliver(id: String) -> void:
	if Days.weekday() in ["saturday", "sunday"]:
		return
	var lines := pending()
	if lines.is_empty() or Journal.has_entry("family", id, Days.current_day):
		return
	Journal.add("family", lines[0], id)
	remove(0)


static func keepsake(entry: Dictionary) -> Control:
	var paper := PanelContainer.new()
	var style := UiStyle.card(Color("e9f2df"), 14)
	style.set_content_margin_all(14)
	paper.add_theme_stylebox_override("panel", style)
	var col := VBoxContainer.new()
	paper.add_child(col)
	var row := HBoxContainer.new()
	row.add_child(Icon.Glyph.new("heart", 34))
	var heading := UiStyle.label("A little note from home", "SmallLabel")
	heading.add_theme_color_override("font_color", Color("345d46"))
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(heading)
	col.add_child(row)
	var words := UiStyle.label(entry.text, "LetterLabel")
	words.auto_translate = false
	col.add_child(words)
	var tried := CheckButton.new()
	tried.text = "I tried it"
	tried.custom_minimum_size.y = 56
	tried.button_pressed = entry.get("tried", false)
	tried.toggled.connect(func(on: bool) -> void:
		entry.tried = on
		Journal.changed.emit())
	col.add_child(tried)
	return paper
