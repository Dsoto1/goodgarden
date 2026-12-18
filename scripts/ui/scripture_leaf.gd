extends RefCounted
## The same words travel from the felt or library page to an open Bible.
## Use literal text runs so that punctuation, brackets and speech are intact.

static func passage(dark := false) -> RichTextLabel:
	var label := RichTextLabel.new()
	label.fit_content = true
	label.scroll_active = false
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("normal_font", UiStyle.font())
	label.add_theme_font_size_override("normal_font_size", roundi(31 * UiStyle.text_scale()))
	label.add_theme_color_override("default_color", Color("fff6de") if dark else UiStyle.INK)
	return label


static func set_words(label: RichTextLabel, words: String, excerpt: Dictionary, dark := false) -> void:
	label.clear()
	var phrase := str(excerpt.get("text", ""))
	var at := words.find(phrase) if not phrase.is_empty() else -1
	if at < 0:
		label.add_text(words)
		return
	label.add_text(words.left(at))
	label.push_color(Color("ffdb84") if dark else Color("8b3127"))
	label.add_text(phrase)
	label.pop()
	label.add_text(words.substr(at + phrase.length()))


static func reading_for(excerpt: Dictionary) -> Dictionary:
	var bible := Content.get_world("scripture")
	var key := str(excerpt["reference"])
	var refs: Array = bible.get("readings", {}).get(key, [key])
	var title := str(refs.front())
	if refs.size() > 1:
		title += "–" + str(refs.back()).get_slice(":", 1)
	var parts := PackedStringArray()
	for ref: String in refs:
		parts.append(bible["verses"][ref])
	var words := " ".join(parts)
	# The CSB marks speech across verse boundaries. Pair the outer marks only
	# for display when this selection starts or ends inside that speech.
	if words.count("“") > words.count("”"):
		words += "”"
	elif words.count("“") < words.count("”"):
		words = "“" + words
	return {"title": title, "words": words, "translation": bible["translation"]}


static func show_verse(parent: Control, excerpt: Dictionary, origin: Button) -> void:
	if excerpt.is_empty() or parent.has_node("ScripturePage"):
		return
	var page := ReadingPage.new()
	page.name = "ScripturePage"
	parent.add_child(page)
	AudioService.stop_narration()
	var box := page.open(1030, Color("fff4d9"))
	var paper := UiStyle.card(Color("fff4d9"), 18)
	paper.border_color = Color("bb9051")
	paper.content_margin_left = 42
	paper.content_margin_right = 42
	box.get_parent().add_theme_stylebox_override("panel", paper)
	var selection := reading_for(excerpt)
	var heading := HBoxContainer.new()
	heading.alignment = BoxContainer.ALIGNMENT_CENTER
	heading.add_theme_constant_override("separation", 16)
	box.add_child(heading)
	heading.add_child(Icon.Glyph.new("bible", 48))
	var ref := UiStyle.label(str(selection["title"]), "HeadingLabel")
	ref.autowrap_mode = TextServer.AUTOWRAP_OFF
	ref.add_theme_color_override("font_color", Color("773527"))
	heading.add_child(ref)
	box.add_child(Flourish.new())
	var words := str(selection["words"])
	var reading := passage()
	set_words(reading, words, excerpt)
	box.add_child(reading)
	var credit := UiStyle.label(str(selection["translation"]), "SmallLabel")
	credit.add_theme_color_override("font_color", Color("72563b"))
	credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(credit)
	box.add_child(Flourish.new())
	var listen := UiStyle.read_button(parent.tr("Read to me"))
	listen.pressed.connect(func() -> void: AudioService.narrate(words, true))
	var back := UiStyle.button(parent.tr("Go back"), true, "back")
	back.pressed.connect(page.close)
	var row := page.add_buttons([listen, back])
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	# Arrow keys and Tab must stay on this page, even over another book.
	for button: Button in [listen, back]:
		var other := button.get_path_to(back if button == listen or not listen.visible else listen)
		button.focus_next = other
		button.focus_previous = other
		button.focus_neighbor_left = other
		button.focus_neighbor_right = other
		button.focus_neighbor_bottom = other
		button.focus_neighbor_top = other
	page.closed.connect(func() -> void:
		if is_instance_valid(origin) and origin.is_visible_in_tree():
			origin.grab_focus())
	AudioService.narrate(words)


class ReadingPage:
	extends ModalPanel

	# A long passage can scroll at the largest text size. Keep left/right
	# for the buttons while making all the words reachable by keyboard.
	func _input(event: InputEvent) -> void:
		if not event.is_action_pressed("ui_down", true) and not event.is_action_pressed("ui_up", true):
			return
		var scroll := content.get_node_or_null("FitScroll") as ScrollContainer
		var focused := get_viewport().gui_get_focus_owner()
		if not scroll or not focused or not is_ancestor_of(focused):
			return
		var direction := 1 if event.is_action_pressed("ui_down", true) else -1
		scroll.scroll_vertical += direction * 75
		get_viewport().set_input_as_handled()

	func _unhandled_input(event: InputEvent) -> void:
		if event.is_action_pressed("interact"):
			var focused := get_viewport().gui_get_focus_owner() as Button
			if focused and is_ancestor_of(focused):
				focused.pressed.emit()
			get_viewport().set_input_as_handled()
		else:
			super(event)


class Flourish:
	extends Control

	func _init() -> void:
		custom_minimum_size.y = 16
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size * 0.5
		var gilt := Color("bd8e49")
		for side in [-1, 1]:
			draw_line(c + Vector2(28 * side, 0), c + Vector2((c.x - 8) * side, 0), gilt, 1.5, true)
			draw_circle(c + Vector2(19 * side, 0), 2.5, gilt, true, -1, true)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -8), c + Vector2(10, 0), c + Vector2(0, 8), c + Vector2(-10, 0)]), gilt)
		draw_circle(c, 3.0, Color("843729"), true, -1, true)
