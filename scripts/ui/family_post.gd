extends ModalPanel
## A quiet place in the backpack. No interruption or expectation of a reply.
const Family := preload("res://scripts/family.gd")
var page: VBoxContainer
var _gift := ""
var _note := ""


func show_family() -> void:
	open(820, Color("fff6da"))
	page = VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	content.add_child(page)
	var done := UiStyle.button("All done", true, "yes")
	done.pressed.connect(close)
	add_buttons([done])
	_home()


func _clear(title: String) -> void:
	for c in page.get_children():
		page.remove_child(c)
		c.queue_free()
	var scroll := content.get_node_or_null("FitScroll") as ScrollContainer
	if scroll:
		scroll.scroll_vertical = 0
	var heading := UiStyle.label(title, "HeadingLabel")
	heading.auto_translate = false
	page.add_child(heading)
	refit()


func _button(title: String, icon: String, action: Callable, primary := false) -> void:
	var b := UiStyle.button(title, primary, icon)
	b.pressed.connect(action, CONNECT_DEFERRED)
	page.add_child(b)


func _picture(icon: String, title: String, words: String) -> void:
	var paper := PanelContainer.new()
	var box := UiStyle.card(Color("e6f2dc"), 18)
	box.set_content_margin_all(12)
	paper.add_theme_stylebox_override("panel", box)
	page.add_child(paper)
	var row := HBoxContainer.new()
	paper.add_child(row)
	row.add_child(Icon.Glyph.new(icon, 106))
	var text := UiStyle.label(title + "\n" + words, "LetterLabel")
	text.auto_translate = false
	text.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(text)


func _home() -> void:
	_clear("My family")
	if Family.can_read() and not Family.tree().is_empty():
		_button("Our family tree", "tree", _tree)
	var older: bool = Settings.get_value("work_level") == "older"
	for slot in range(1, SaveService.GARDENS + 1):
		var person := Family.peer(slot)
		if person.is_empty() or person.token.is_empty():
			continue
		var card: Dictionary = person.received
		if not card.is_empty():
			_picture(card.gift, "From " + person.name, Family.words(card.note, card.older, older))
		if person.sent.get("day") == Days.current_day:
			_picture(person.sent.gift, "Sent to " + person.name, Family.words(person.sent.note, person.sent.older, person.older))
		else:
			_button("A gift for " + person.name, person.icon, _choose.bind(person, false))
	if page.get_child_count() == 1:
		page.add_child(UiStyle.label("A little tree is waiting for its first leaf."))


func _choose(person: Dictionary, notes: bool) -> void:
	_clear(("A note for " if notes else "A gift for ") + person.name)
	var row := HFlowContainer.new()
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("h_separation", 12)
	page.add_child(row)
	var choices: Dictionary = Family.NOTES if notes else Family.GIFTS
	for key: String in choices:
		var label: String = choices[key][0] if notes else choices[key]
		var tile := Icon.Tile.new(key, label)
		tile.custom_minimum_size = Vector2(148, 134)
		tile.set_meta(&"spoken", label)
		tile.pressed.connect(_pick.bind(person, notes, key), CONNECT_DEFERRED)
		row.add_child(tile)
	_button("Back", "back", _choose.bind(person, false) if notes else _home)


func _pick(person: Dictionary, notes: bool, key: String) -> void:
	if not notes:
		_gift = key
		_choose(person, true)
		return
	_note = key
	_clear("To " + person.name)
	var older: bool = Settings.get_value("work_level") == "older"
	var words := Family.words(_note, older, person.older)
	_picture(_gift, Family.NOTES[_note][0], words)
	AudioService.narrate(words)
	_button("Send with Bluebird", "bluebird", _send.bind(person), true)
	_button("Choose again", "back", _choose.bind(person, false))


func _send(person: Dictionary) -> void:
	if Family.send(person, _gift, _note):
		AudioService.play("page")
	_home()


func _tree() -> void:
	_clear("Our family tree")
	var rows := Family.tree()
	var canopy := preload("res://scripts/ui/family_canopy.gd").new()
	for p in rows:
		if p.remembered:
			canopy.blooms += 1
	page.add_child(canopy)
	var names := {"": "me"}
	var levels := {"": 0}
	for p in rows:
		names[p.id] = p.name
		levels[p.id] = int(levels.get(p.of, 0)) + 1
	_branch(rows, "", names, levels)
	_button("Back", "back", _home)


func _branch(rows: Array, root: String, names: Dictionary, levels: Dictionary) -> void:
	for p in rows:
		if p.of != root:
			continue
		var row := HBoxContainer.new()
		page.add_child(row)
		var depth := mini(5, int(levels[p.id]))
		var stem := Control.new()
		stem.custom_minimum_size.x = 32 * depth
		stem.draw.connect(func() -> void:
			var at := Vector2(stem.size.x - 20, stem.size.y * 0.5)
			stem.draw_line(Vector2(at.x, -10), at, Color("865734"), 6, true)
			stem.draw_line(at, at + Vector2.RIGHT * 22, Color("865734"), 6, true)
			stem.draw_circle(at, 8, Color("689451")))
		row.add_child(stem)
		var b := UiStyle.button(p.name, false, "flower" if p.remembered else "leaf")
		b.auto_translate = false
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.clip_text = true
		b.pressed.connect(_story.bind(p, names[p.of]), CONNECT_DEFERRED)
		row.add_child(b)
		_branch(rows, p.id, names, levels)


func _story(p: Dictionary, anchor: String) -> void:
	_clear(p.name)
	var relation := "%s of %s" % [p.role, anchor]
	var story: String = p.story
	if not str(p.get("origin", "")).is_empty():
		story = "Grew up in " + str(p.origin) + "\n" + story
	if p.remembered:
		story = "In loving memory\n" + story
	_picture("flower" if p.remembered else "tree", relation, story)
	_button("Our family tree", "tree", _tree)
