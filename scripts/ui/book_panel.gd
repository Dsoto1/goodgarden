class_name BookPanel
extends ModalPanel
## The chapel library: choose a book from the shelf and turn its pages.
## Each unfinished book keeps just one page in the child's own garden.
## No reading history, scores or extra journal entries.

const ScriptureLeaf = preload("res://scripts/ui/scripture_leaf.gd")

const Pages := preload("res://scripts/ui/visit_pages.gd")
const Needlework := preload("res://scripts/ui/needlework.gd")
const SEWN_MARK := 57
const PLACE := "play.bookmark." # Per garden. Skips scenery updates and stays out of trial copies.

var _books: Array = []
var _book: Dictionary = {}
var _page := 0


func show_shelf() -> void:
	_books = Content.get_world("library").get("books", [])
	painted_page(912, "desk")
	_render_shelf()


static func _place(book: Dictionary) -> int:
	var p: Variant = WorldState.get_fact(PLACE + str(book.id), 0)
	if (p is int or p is float) and p > 0 and p < book.pages.size() and p == int(p):
		return int(p)
	return 0


## Borrow the thread colours each time. A child can sew a new design.
static func _stitches() -> Array:
	var entry := Journal.find_entry("found", Pages.REF + str(SEWN_MARK))
	if entry.get("details") is Dictionary:
		var design: Variant = entry.details.get("design")
		if design is Array and design.size() == 6:
			for dye: Variant in design:
				if not ((dye is int or dye is float) and dye >= 0 and dye < Needlework.THREAD.size() and dye == int(dye)):
					return []
			return design.map(func(dye: Variant) -> int: return int(dye))
	return []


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
		pick.name = "Book_" + str(b.id)
		var place := _place(b)
		pick.set_meta(&"spoken", tr("%s, page %d") % [title, place + 1] if place else title)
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
		if place:
			var mark := Bookmark.new(_stitches(), true)
			cover.add_child(mark)
			mark.position = Vector2(cover.custom_minimum_size.x - 51, 4)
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
	_page = _place(book)
	_render_page()


func page_count() -> int:
	return _book.get("pages", []).size()


func page() -> int:
	return _page


func turn(by: int) -> void:
	_page = clampi(_page + by, 0, page_count() - 1)
	# The garden checkpoints a changed fact, even while a book is open.
	if _page > 0:
		WorldState.set_fact(PLACE + str(_book.id), _page)
	else:
		WorldState.clear_fact(PLACE + str(_book.id))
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
	title.add_theme_font_size_override("font_size", mini(36, roundi(32 * UiStyle.text_scale())))
	header.add_child(title)
	if _page > 0:
		var restart := UiStyle.story_button(tr("Start over"), false, "restart")
		restart.name = "StartOver"
		restart.add_theme_font_size_override("font_size", mini(28, roundi(25 * UiStyle.text_scale())))
		restart.pressed.connect(turn.bind(-_page), CONNECT_DEFERRED)
		header.add_child(restart)
	if not excerpt.is_empty():
		var reference := str(excerpt["reference"])
		var verse := UiStyle.story_button(reference, false, "bible")
		verse.add_theme_font_size_override("font_size", mini(28, roundi(25 * UiStyle.text_scale())))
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
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	paper.add_child(body)
	body.add_child(words)
	body.add_child(Bookmark.new(_stitches()))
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
	shelf.name = "Shelf"
	shelf.pressed.connect(func() -> void:
		AudioService.stop_narration()
		_render_shelf(), CONNECT_DEFERRED)
	var read := UiStyle.read_button(tr("Read to me"))
	read.pressed.connect(func() -> void: AudioService.narrate(text, true))
	var back := UiStyle.story_button(tr("Back"), false, "back")
	back.name = "Back"
	back.disabled = _page == 0
	back.pressed.connect(turn.bind(-1), CONNECT_DEFERRED)
	var last := _page == page_count() - 1
	var next := UiStyle.story_button(tr("The end") if last else tr("Turn the page"), true, "yes" if last else "next")
	next.name = "Next"
	next.pressed.connect(func() -> void:
		if last:
			WorldState.clear_fact(PLACE + str(_book.id))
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


## A tab on the cover and its full-size twin tucked into the open page.
## Both are still drawings and leave the whole cover available for taps.
class Bookmark:
	extends Control
	var design: Array
	var small: bool

	func _init(colours: Array, tab := false) -> void:
		name = "Bookmark"
		design = colours
		small = tab
		custom_minimum_size = Vector2(42, 100) if tab else Vector2(64, 154)
		size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var edge := Vector2(0, 0 if small else -22)
		if not design.is_empty():
			# The sewing board lies across the table. Here the tassel hangs down.
			draw_set_transform(edge + size / 2.0, -PI / 2.0)
			var area := Vector2(size.y, size.x)
			Needlework.paint(self, SEWN_MARK, design, Rect2(-area / 2.0, area), not small)
			return
		var w := size.x * .64
		var h := size.y * .79
		draw_set_transform(edge + Vector2((size.x - w) * .5, 0))
		var ribbon := PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, h), Vector2(w * .5, h - w * .42), Vector2(0, h)])
		draw_colored_polygon(Transform2D(0, Vector2(2, 2)) * ribbon, Color("62371a52"))
		draw_colored_polygon(ribbon, Color("ae3e39"))
		for x: float in [w * .12, w * .88]:
			draw_dashed_line(Vector2(x, 0), Vector2(x, h - w * .27), Needlework.HEM, 1.3, 4.0)
		var leaf := Transform2D(0, Vector2.ONE * w * .36, 0, Vector2(w * .5, h * .53))
		for part: Array in Needlework.motif("leaf"):
			draw_colored_polygon(leaf * (part[0] as PackedVector2Array), part[1])
