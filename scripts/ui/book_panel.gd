class_name BookPanel
extends ModalPanel
## The chapel library: choose a book from the shelf and turn its pages.
## Each page can be read aloud. Nothing is tracked or scored; reading is the
## child's own.

const ScriptureLeaf = preload("res://scripts/ui/scripture_leaf.gd")

var _books: Array = []
var _book: Dictionary = {}
var _page := 0


func show_shelf() -> void:
	_books = Content.get_world("library").get("books", [])
	painted_page(912, "desk")
	_render_shelf()


func _render_shelf() -> void:
	_clear()
	heading(tr("Choose a book"), "book")
	AudioService.narrate(tr("Choose a book."))
	var shelf := HBoxContainer.new()
	shelf.add_theme_constant_override("separation", 18)
	content.add_child(shelf)
	for b: Dictionary in _books:
		# The whole cover is one target, including the picture and title.
		var title := tr(str(b.get("title", "")))
		var pick := UiStyle.story_button("")
		pick.set_meta(&"spoken", title)
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pick.pressed.connect(open_book.bind(b), CONNECT_DEFERRED)
		shelf.add_child(pick)
		var cover := Cover.new(b, 1.20)
		pick.add_child(cover)
		cover.set_anchors_preset(Control.PRESET_CENTER_TOP)
		cover.offset_left = -cover.custom_minimum_size.x * 0.5
		cover.offset_right = -cover.offset_left
		cover.offset_top = 20
		cover.offset_bottom = cover.offset_top + cover.custom_minimum_size.y
		var caption := UiStyle.label(title)
		# Keep the longest cover title on two lines above the stitched edge.
		caption.add_theme_font_size_override("font_size", mini(31, roundi(26 * UiStyle.text_scale())))
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pick.add_child(caption)
		caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 14)
		caption.offset_top = cover.offset_bottom + 6
		pick.custom_minimum_size.y = caption.offset_top + 20 + 2 * caption.get_line_height()
	var done := UiStyle.story_button(tr("Put the books back"), true, "yes")
	done.pressed.connect(close)
	var row := add_buttons([])
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(done)
	var selected := maxi(_books.find(_book), 0)
	_focus_button.call_deferred(shelf.get_child(selected) if shelf.get_child_count() else done)


func open_book(book: Dictionary) -> void:
	_book = book
	_page = 0
	_render_page()


func page_count() -> int:
	return _book.get("pages", []).size()


func page() -> int:
	return _page


func turn(by: int) -> void:
	_page = clampi(_page + by, 0, page_count() - 1)
	_render_page()


func _render_page() -> void:
	_clear()
	var excerpt: Dictionary = _book.get("scripture", {}).get(str(_page), {})
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	header.custom_minimum_size.y = 78
	content.add_child(header)
	header.add_child(Cover.new(_book, 0.4))
	var title := UiStyle.label(tr(str(_book.get("title", ""))), "HeadingLabel")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	if not excerpt.is_empty():
		var reference := str(excerpt["reference"])
		var verse := UiStyle.story_button(reference, false, "bible")
		verse.set_meta(&"spoken", tr("Open the Bible at %s") % reference)
		verse.pressed.connect(ScriptureLeaf.show_verse.bind(self, excerpt, verse))
		header.add_child(verse)
	var paper := PanelContainer.new()
	var leaf := StyleBoxFlat.new()
	leaf.bg_color = Color("fff8e8")
	leaf.border_color = Palette.color(str(_book.get("cover", "cloth_cream")))
	leaf.border_width_left = 6
	leaf.set_corner_radius_all(8)
	leaf.set_content_margin_all(22)
	paper.add_theme_stylebox_override("panel", leaf)
	content.add_child(paper)
	var text := tr(str(_book["pages"][_page]))
	var words := ScriptureLeaf.passage()
	words.custom_minimum_size.y = 154 * UiStyle.text_scale()
	ScriptureLeaf.set_words(words, text, excerpt)
	paper.add_child(words)
	var foot := "%d / %d" % [_page + 1, page_count()]
	var source := str(_book.get("source", ""))
	if not excerpt.is_empty():
		foot += "    ·    CSB"
	if _page == page_count() - 1 and not source.is_empty():
		foot += "    ·    " + source
	var count := UiStyle.label(foot, "SmallLabel")
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(count)
	AudioService.narrate(text)
	var shelf := UiStyle.story_button(tr("Shelf"), false, "book")
	shelf.pressed.connect(func() -> void:
		AudioService.stop_narration()
		_render_shelf(), CONNECT_DEFERRED)
	var read := UiStyle.read_button(tr("Read to me"))
	read.pressed.connect(func() -> void: AudioService.narrate(text, true))
	var back := UiStyle.story_button(tr("Back"), false, "back")
	back.disabled = _page == 0
	back.pressed.connect(turn.bind(-1), CONNECT_DEFERRED)
	var last := _page == page_count() - 1
	var next := UiStyle.story_button(tr("The end") if last else tr("Turn the page"), true, "yes" if last else "next")
	next.pressed.connect(func() -> void:
		if last:
			_render_shelf()
		else:
			turn(1), CONNECT_DEFERRED)
	for action: Button in [shelf, read, back, next]:
		action.add_theme_font_size_override("font_size", mini(30, roundi(26 * UiStyle.text_scale())))
	add_buttons([shelf, read, back, next]).alignment = BoxContainer.ALIGNMENT_CENTER


func _clear() -> void:
	if content.get_child_count() > 0:
		# The previous page's buttons will be freed before the deferred refit.
		_button_rows.clear()
		refit()
	for c in content.get_children():
		content.remove_child(c)
		c.queue_free()


## The same cloth binding and picture follow a book from shelf to page.
class Cover:
	extends Control
	var painting: Texture2D

	func _init(book: Dictionary, factor := 1.0) -> void:
		var index := ["sheep", "sun", "seedling"].find(book.get("picture", ""))
		if index >= 0:
			painting = preload("res://scripts/ui/storybook.gd").cell("library", index, 3, 1)
		else:
			painting = Icon.stamp("book")
		custom_minimum_size = Vector2(148, 218) * factor
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_texture_rect(painting, Rect2(Vector2.ZERO, size), false)
