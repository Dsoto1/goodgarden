extends ModalPanel
## A quiet place in the backpack. No interruption or expectation of a reply.
const Family := preload("res://scripts/family.gd")
const TreeView := preload("res://scripts/ui/family_tree_view.gd")
var page: VBoxContainer
var _gift := ""
var _note := ""


func show_family() -> void:
	open(820, Color("fff6da"))
	page = VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	content.add_child(page)
	var done := UiStyle.story_button("All done", true, "yes")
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
	var b := UiStyle.story_button(title, primary, icon)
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


## Opens straight onto the tree (the great oak in the Grove does this).
func show_tree() -> void:
	show_family()
	if Family.can_read() and not Family.tree().is_empty():
		_tree()


func _tree() -> void:
	_clear("Our family tree")
	var view := TreeView.new(Family.tree())
	view.chosen.connect(_chose)
	page.add_child(view)
	_button("Back", "back", _home)
	_focus_tree.call_deferred(view)


func _focus_tree(view: Control) -> void:
	# Start at the foot of the tree, where the child is, once a tall tree
	# has its scroll.
	for i in 3:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	var b: Button = view.first() if is_instance_valid(view) else null
	if b and b.is_visible_in_tree():
		b.grab_focus()
		var scroll := content.get_node_or_null("FitScroll") as ScrollContainer
		if scroll:
			scroll.ensure_control_visible(b)


func _chose(p: Dictionary) -> void:
	var anchor := ""
	for q in Family.tree():
		if q.id == p.of:
			anchor = q.name
	_story(p, anchor)


## Typed names are spoken the way the album's name buttons always were: only
## with reading aloud on, and only the name and how they're related.
func _story(p: Dictionary, anchor: String) -> void:
	_clear(p.name)
	var relation := TreeView.relation(p, anchor)
	var story: String = p.story
	if not str(p.get("origin", "")).is_empty():
		story = "Grew up in " + str(p.origin) + "\n" + story
	if p.remembered:
		story = "In loving memory\n" + story
	_picture("flower" if p.remembered else "tree", relation, story)
	_button("Our family tree", "tree", _tree)
	AudioService.narrate("%s. %s" % [p.name, relation])
