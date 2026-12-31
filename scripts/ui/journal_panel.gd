class_name JournalPanel
extends ModalPanel
## The child's journal: one page per day with the letter received, the work
## done, and any optional real-world invitations. Nothing here is graded.

var _day := 1
var _page: VBoxContainer
var _heading: Label
var _prev: Button
var _next: Button
var _found_button: Button
var _choose_title: Label
var _sheet_number: Label
## True while the journal shows "Things I've Found" instead of a day's page.
var _found := false
## Work stamped since the journal was last opened.
var _fresh: Array[Dictionary] = []

## The places on the "Things I've Found" page, in the order a child meets them.
const FOUND_PLACES := ["garden", "village", "chapel", "farmlands", "wilderness", "lake", "monastery", "coast", "mountains", "city"]
## Animals the child can pet: kind, what to call it, icon.
const FOUND_ANIMALS := [["lamb", "Lamb", "sheep"], ["sheep", "Sheep", "sheep"], ["cat", "Cat", "cat"], ["dog", "Dog", "dog"], ["cow", "Cow", "cow"], ["horse", "Horse", "hill"], ["pig", "Pig", "pig"]]
## What to call each wayside wonder, and its icon.
const FOUND_WONDERS := {"nest": ["Bird's nest", "egg"], "ladybird": ["Ladybird", "bug"], "strawberries": ["Wild strawberries", "flower"], "snail": ["Snail", "bug"], "mushrooms": ["Fairy ring", "seedling"], "butterflies": ["Butterflies", "flower"], "frog": ["Frog", "water"], "feather": ["Feather", "bird"], "robin": ["Robin", "bird"], "acorns": ["Acorns", "acorn"]}


const Story := preload("res://scripts/ui/storybook.gd")
const Album := preload("res://scripts/ui/scrapbook.gd")
const Leaf := preload("res://scripts/ui/scripture_leaf.gd")
var _illustration: Album.Print
var _print_button: Button
var _album_button: Button
var _album := false
var _index := -1
var _return_day := 1
var _shelf := false
const PER_PAGE := 6
const Sections := preload("res://scripts/ui/scrapbook_sections.gd")
## The part of the scrapbook that is open (scrapbook_sections.gd), its pages,
## and the five big tabs that stand on the left where the picture was.
var _section := ""
var _items: Array = []
var _tabs: VBoxContainer
var _scroll: ScrollContainer


const Guide := preload("res://scripts/ui/gesture_guide.gd")
var _choosing := false


## `album` opens on the newest picture, `entry` on that one, and `pictures` on
## the sheet of all of them.
func show_journal(album := false, entry := {}, pictures := false) -> void:
	open_surface()
	Guide.learned("where_scrapbook")
	var book := Story.Board.new()
	book.texture = Story.art("book")
	book.mount(self)
	_heading = UiStyle.label("", "HeadingLabel")
	_heading.add_theme_font_size_override("font_size", mini(37, roundi(34 * UiStyle.text_scale())))
	_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_heading.add_theme_color_override("font_color", Color("134740"))
	Story.place(book, _heading, 0.107, 0.15, 0.364, 0.134)
	_illustration = Album.Print.new()
	Story.place(book, _illustration, .112, .29, .348, .426)
	_print_button = Story.hit(tr("Open my scrapbook"))
	_print_button.pressed.connect(_press_picture)
	Story.place(book, _print_button, .115, .29, .34, .426)
	_add_tabs(book)
	_album_button = UiStyle.story_button(tr("My scrapbook"), true, "book")
	_album_button.add_theme_font_size_override("font_size", 27)
	_album_button.pressed.connect(_toggle_album)
	Story.place(book, _album_button, .154, .748, .263, .1)
	_prev = Story.hit(tr("Earlier"))
	_prev.pressed.connect(_turn.bind(-1))
	Story.place(book, _prev, 0, 0.81, 0.13, 0.18)
	_next = Story.hit(tr("Later"))
	_next.pressed.connect(_turn.bind(1))
	Story.place(book, _next, 0.87, 0.81, 0.13, 0.18)
	_prev.draw.connect(_shade_arrow.bind(_prev))
	_next.draw.connect(_shade_arrow.bind(_next))
	var done := Story.hit(tr("Close the journal"))
	done.pressed.connect(close)
	Story.place(book, done, 0.925, 0, 0.075, 0.14)
	_focus_button.call_deferred(done)
	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	Story.place(book, top, 0.517, 0.135, 0.39, 0.10)
	_choose_title = UiStyle.label(tr("Tap a picture"), "HeadingLabel")
	_choose_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	_choose_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_choose_title.add_theme_color_override("font_color", Color("883c20"))
	_choose_title.add_theme_font_size_override("font_size", 33)
	top.add_child(_choose_title)
	_sheet_number = Story.caption(book, "", 23)
	_sheet_number.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sheet_number.anchor_left = .61
	_sheet_number.anchor_right = .825
	_sheet_number.anchor_top = .764
	_sheet_number.anchor_bottom = .83
	_found_button = UiStyle.story_button(tr("Things I've Found"), false, "lens")
	_found_button.add_theme_font_size_override("font_size", mini(32, roundi(26 * UiStyle.text_scale())))
	_found_button.pressed.connect(_toggle_found)
	top.add_child(_found_button)
	var hear := UiStyle.read_button("")
	hear.tooltip_text = tr("Hear it")
	hear.focus_mode = Control.FOCUS_NONE
	hear.pressed.connect(func() -> void: AudioService.narrate(_spoken_page(), true))
	top.add_child(hear)
	_scroll = preload("res://scripts/ui/page_scroll.gd").new()
	Story.place(book, _scroll, 0.529, 0.253, 0.38, 0.588)
	_page = VBoxContainer.new()
	_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page.add_theme_constant_override("separation", 14)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", 12)
	pad.add_child(_page)
	_scroll.add_child(pad)
	_day = Days.current_day
	# Stamps pressed since the journal was last open stay golden while it is.
	for e: Dictionary in Journal.entries():
		var details: Variant = e.get("details")
		if details is Dictionary and details.get("new", false):
			details.erase("new")
			_fresh.append(e)
	_return_day = _day
	_choosing = (pictures or album) and Journal.entries().is_empty()
	if not entry.is_empty() or (pictures and not _choosing):
		_album = true
		_index = Journal.entries().find(entry) if not entry.is_empty() else Journal.entries().size()-1
		_shelf = entry.is_empty()
	elif album and not _choosing:
		_album = true
		_index = Journal.entries().size() - 1
	_render()
	AudioService.narrate(_spoken_page())


## The scrapbook at one of its sections, from the orchard.
func show_section(section: String) -> void:
	show_journal(false, {}, true)
	_open_section(section)


func _add_tabs(book: Control) -> void:
	_tabs = VBoxContainer.new()
	_tabs.name = "Sections"
	_tabs.add_theme_constant_override("separation", 4)
	Story.place(book, _tabs, .128, .254, .318, .467)
	var folders := Sections.folders()
	for section: String in folders:
		var about: Array = folders[section]
		var b := UiStyle.story_button(tr(about[0]), false, about[1])
		b.name = "Section_" + section
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_ALL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_vertical = SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 55
		_tabs.add_child(b) # it has its look only from here on
		for state in ["normal", "hover", "pressed", "hover_pressed"]:
			var active: bool = state in ["pressed", "hover_pressed"]
			var box := b.get_theme_stylebox("normal" if active else state, "PrimaryButton" if active else "StoryButton").duplicate() as StyleBox
			if active:
				b.add_theme_color_override("font_" + state + "_color", Color.WHITE)
			box.content_margin_top = 4
			box.content_margin_bottom = 4
			b.add_theme_stylebox_override(state, box)
		b.add_theme_font_size_override("font_size", mini(33, roundi(27 * UiStyle.text_scale())))
		b.pressed.connect(_open_section.bind(section), CONNECT_DEFERRED)


func _open_section(section: String) -> void:
	_choosing = false
	_found_button.show()
	_section = section
	_items = Sections.entries(section)
	_index = _items.size() - 1
	_album = true
	_shelf = true
	_refresh()


## The pages of the part that is open.
func _pages() -> Array:
	return _items if not _section.is_empty() else Journal.entries()


## The arrows are painted on the cover. Shade only their wooden faces,
## leaving the whole big touch area available when a turn is possible.
func _shade_arrow(button: Button) -> void:
	if not button.disabled:
		return
	var size_px := button.size
	var mask := StyleBoxFlat.new()
	mask.bg_color = Color("452e22ac")
	mask.set_corner_radius_all(roundi(size_px.y * .32))
	var offset := .027 if button == _prev else .117
	button.draw_style_box(mask, Rect2(size_px * Vector2(offset, .23), size_px * Vector2(.856, .61)))


func _press_picture() -> void:
	if _album:
		_toggle_shelf()
	else:
		_toggle_album(true)


func _toggle_album(picture := false) -> void:
	_section = ""
	if _album:
		_day = _return_day
		_album = false
		_shelf = false
	else:
		_return_day = _day
		_album = true
		_shelf = not picture
		if _shelf or _index < 0:
			_index = Journal.entries().size() - 1
	_refresh()


func _toggle_shelf() -> void:
	_shelf = not _shelf
	_refresh()


func _refresh() -> void:
	AudioService.play("page")
	_render()
	AudioService.narrate(_spoken_page())


func _turn(delta: int) -> void:
	if _album:
		var last := _pages().size() - 1
		if _shelf:
			# Always step from the first picture on this sheet, even
			# after returning from its last picture or a short final sheet.
			_index = last - ((last - _index) / PER_PAGE) * PER_PAGE
		# Read the pictures in the order they appear, newest first.
		_index = clampi(_index - (PER_PAGE if _shelf else 1) * delta, 0, maxi(0, last))
		_refresh()
		# At the end of the book, keep the gold ring on a usable arrow.
		if _next.disabled and _next.has_focus():
			_prev.grab_focus()
		elif _prev.disabled and _prev.has_focus():
			_next.grab_focus()
		return
	var days := Journal.days_with_entries()
	if not days.has(Days.current_day):
		days.append(Days.current_day)
	days.sort()
	var i := clampi(days.find(_day) + delta, 0, days.size() - 1)
	_day = days[i]
	AudioService.play("page")
	_render()
	AudioService.narrate(_spoken_page())


func _toggle_found() -> void:
	if _album:
		_toggle_shelf()
		return
	_found = not _found
	_found_button.text = tr("Back to my days") if _found else tr("Things I've Found")
	AudioService.play("page")
	_render()
	AudioService.narrate(_spoken_page())


## Everything on the page, in order, for reading aloud.
func _spoken_page() -> String:
	if _choosing:
		return tr("Tap a picture to start your scrapbook.")
	if _album:
		if _shelf:
			if _pages().is_empty():
				return tr(Sections.EMPTY[_section])
			return tr("Tap any picture to see what you did.") if _section.is_empty() else "%s. %s" % [tr(Sections.folders()[_section][0]), tr("Tap any picture to see what you did.")]
		var e: Dictionary = _pages()[_index]
		var verse := Album.excerpt(e)
		return " ".join([_date(), Album.label(e), str(e.text), Album.note(e), str(verse.get("text", ""))])
	if _found:
		var said: Array[String] = [tr("Things I've Found.")]
		for section: Array in found_sections(true):
			var names: Array[String] = []
			var wait: Array[String] = []
			for item: Array in section[1]:
				if item[2]:
					names.append(str(item[0]))
				elif item.size() > 3:
					wait.append(str(item[3]))
			said.append(str(section[0]) + ": " + (", ".join(names) if not names.is_empty() else tr("nothing yet")) + ".")
			if not wait.is_empty():
				said.append(tr("Still to mend: %s.") % ", ".join(wait))
		return " ".join(said)
	var parts: Array[String] = [_date() + "."]
	var entries := Journal.entries_for_day(_day)
	var stamps := entries.filter(func(e: Dictionary) -> bool: return e.get("kind") == "work" and e.get("details") is Dictionary and e["details"].has("stamp")).size()
	if stamps > 0:
		parts.append(tr("A stamp for the work I finished.") if stamps == 1 else tr("Stamps for the work I finished."))
	if entries.is_empty():
		parts.append(tr("This page is waiting for today's work."))
	for e in entries:
		match e["kind"]:
			"invitation":
				parts.append(_letter_heading(e) + " " + str(e["text"]))
			"work", "found", "milestone":
				parts.append(str(e["text"]))
				var clue := _story_clue(e)
				if not clue.is_empty():
					parts.append(clue)
			"family":
				parts.append(tr("A little note from home.") + " " + str(e.text))
			"real_world":
				parts.append(tr("For home, with a grown-up:") + " " + str(e["text"]))
	return " ".join(parts)


## "A letter from Miss Miriam:", naming whoever wrote it.
func _letter_heading(e: Dictionary) -> String:
	var sender := str(Content.get_invitation(str(e.get("ref", ""))).get("from", "miriam"))
	return tr("A letter from %s:") % Dialogue.character_name(sender)


func _date() -> String:
	return tr("%s, week %d") % [Days.weekday_name(_day), (_day - 1) / 7 + 1]


func _show_print(entry: Dictionary) -> void:
	_illustration.design = entry.get("details",{}).get("design",[])
	_illustration.sewn = Album.Pages.sewn(entry)
	_illustration.photo = Album.picture(entry)
	_illustration.friend = Album.cameo(entry)
	_illustration.seal = Album.token(entry)
	_illustration.queue_redraw()


func _render() -> void:
	Guide.cancel(self)
	_scroll.scroll_vertical = 0
	_choose_title.hide()
	_sheet_number.hide()
	_found_button.show()
	for c in _page.get_children():
		_page.remove_child(c)
		c.queue_free()
	var all := Journal.entries()
	_album = _album and (not all.is_empty() or not _section.is_empty())
	_prev.tooltip_text = tr("Previous page") if _album else tr("Earlier")
	_next.tooltip_text = tr("Next page") if _album else tr("Later")
	_album_button.visible = not _found and not all.is_empty()
	_album_button.text = tr("My daily journal") if _album else tr("My scrapbook")
	_print_button.visible = _album_button.visible
	_print_button.tooltip_text = tr("Pick a picture") if _album else tr("Open my scrapbook")
	if _tabs:
		_tabs.visible = _album and _shelf and not _choosing
		_print_button.visible = _print_button.visible and not _tabs.visible
		_illustration.visible = not _tabs.visible
		for b: Button in _tabs.get_children():
			b.set_pressed_no_signal(b.name == "Section_" + _section)
	if _choosing:
		_starter()
		return
	if _album:
		_memory()
		return
	_found_button.text = tr("Back to my days") if _found else tr("Things I've Found")
	_index = -1
	if _found:
		_show_print({"ref":"pet_lamb"})
		_render_found()
		return
	# The newest keepsake on this day takes the left page. A suggested
	# home task shouldn't hide a painting of something the child did.
	for i in range(all.size() - 1, -1, -1):
		if int(all[i].day) != _day:
			continue
		if _index < 0:
			_index = i
		if all[i].kind in ["work", "found", "family", "milestone"]:
			_index = i
			break
	_show_print(all[_index] if _index >= 0 else {"kind":"invitation"})
	var child := preload("res://scripts/child_profile.gd").nickname()
	_heading.text = _date() if child.is_empty() else tr("%s’s journal\n%s") % [child, _date()]
	var days := Journal.days_with_entries()
	_prev.disabled = days.is_empty() or days[0] >= _day
	_next.disabled = _day >= Days.current_day
	var entries := Journal.entries_for_day(_day)
	if entries.is_empty():
		_page.add_child(UiStyle.label(tr("This page is waiting for today's work.")))
	_add_stamps(entries)
	var cards: GridContainer = null
	for e in entries:
		match e["kind"]:
			"invitation":
				_page.add_child(UiStyle.label(_letter_heading(e), "SmallLabel"))
				var l := UiStyle.label(preload("res://scripts/ui/greeting_words.gd").opening(e["text"]))
				l.add_theme_color_override("font_color", Color("5a4636"))
				_page.add_child(l)
			"work", "found", "milestone":
				# The day's work and finds, each a postcard with a picture.
				if cards == null:
					cards = GridContainer.new()
					cards.columns = 1
					cards.add_theme_constant_override("h_separation", 18)
					cards.add_theme_constant_override("v_separation", 16)
					_page.add_child(cards)
				var card := postcard(e, true)
				var open := Story.hit(Album.label(e))
				open.name = "OpenMemory"
				# Keep the button mounted until Godot finishes the touch.
				open.pressed.connect(_open_entry.bind(e), CONNECT_DEFERRED)
				card.add_child(open)
				cards.add_child(card)
			"family":
				_page.add_child(preload("res://scripts/family_letters.gd").keepsake(e))
			"real_world":
				_add_real_world(e)


## Repeat visits can have identical words. Use the actual page the child
## tapped, not the first card with the same text. PageScroll owns swipes.
func _open_entry(entry: Dictionary) -> void:
	var entries := Journal.entries()
	for i in entries.size():
		if is_same(entries[i], entry):
			_index = i
			_toggle_album(true)
			_found_button.grab_focus()
			return


func _hint(control: Control, key: String) -> void:
	Guide.offer(self,key,func() -> PackedVector2Array:
		if is_instance_valid(control) and control.is_visible_in_tree():
			return PackedVector2Array([get_global_transform().affine_inverse() * control.get_global_rect().get_center()])
		return PackedVector2Array())


func _starter() -> void:
	_heading.text = tr("My scrapbook")
	_prev.disabled = true
	_next.disabled = true
	_found_button.hide()
	_show_print({"kind":"invitation"})
	_page.add_child(UiStyle.label(tr("Tap your first picture!"),"SmallLabel"))
	var grid := GridContainer.new()
	grid.columns = 2
	_page.add_child(grid)
	for n in [5,6,7,10]:
		var card := Story.hit(tr("Choose this picture"))
		card.custom_minimum_size = Vector2(169,155)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(card)
		var picture := Album.Print.new()
		picture.photo = Album.Pages.painting(n)
		picture.seal = "star"
		Story.place(card,picture,0,0,1,1)
		card.pressed.connect(_choose_cover.bind(n),CONNECT_DEFERRED)
	_hint(grid.get_child(0),"first_picture")


func _choose_cover(n: int) -> void:
	if not _choosing:
		return
	_choosing = false
	_found_button.show()
	Journal.add("found",tr("I chose this picture to start my scrapbook."),"first_picture",{"cover":n})
	SaveService.autosave()
	_album = true
	_select(Journal.entries().size()-1)


func _memory() -> void:
	var items := _pages()
	if items.is_empty():
		_empty_section()
		return
	_index = clampi(_index, 0, items.size() - 1)
	var e: Dictionary = items[_index]
	_day = int(e.day)
	if not _shelf:
		_show_print(e)
	_heading.text = tr("My scrapbook") if _shelf else tr("My scrapbook") + "\n" + _date()
	_found_button.visible = not _shelf
	_choose_title.visible = _shelf
	_found_button.text = tr("Back to pictures")
	var from_end := items.size() - 1 - _index
	_prev.disabled = from_end < (PER_PAGE if _shelf else 1)
	_next.disabled = (from_end / PER_PAGE + 1) * PER_PAGE >= items.size() if _shelf else _index == 0
	if _shelf:
		_sheet_number.visible = items.size() > PER_PAGE
		_sheet_number.text = tr("Page %d of %d") % [1 + from_end / PER_PAGE, ceili(float(items.size()) / PER_PAGE)]
		_shelf_page(items)
		return
	var title := Album.label(e) if e.kind != "invitation" else _letter_heading(e).trim_suffix(":")
	var head := UiStyle.label(title, "PromptLabel")
	head.add_theme_color_override("font_color", Color("883c20"))
	# For a room picture the child's own sentence already tells the story.
	head.visible = not Album.Pages.number(e) and e.get("ref") != "first_picture"
	_page.add_child(head)
	var text := str(e.text)
	if e.kind == "invitation":
		text = preload("res://scripts/ui/greeting_words.gd").opening(text)
	var words := UiStyle.label(text)
	_page.add_child(words)
	var from := Album.sender(e)
	if not from.is_empty():
		var bunch := HBoxContainer.new()
		for stem: String in Gifts.blooms(e):
			bunch.add_child(Album.Bloom.new(stem))
		_page.add_child(bunch)
		var note := UiStyle.label(Album.note(e), "SmallLabel")
		note.add_theme_color_override("font_color", Color("19554c"))
		_page.add_child(note)
	if e.kind == Milestones.KIND and Sections.there():
		var again := UiStyle.story_button(tr("Look at it again"), true, "star")
		again.name = "Again"
		again.pressed.connect(func() -> void:
			var party := preload("res://scripts/ui/milestone_card.gd").new()
			add_child(party)
			party.show_for(e, false))
		_page.add_child(again)
	var verse := Album.excerpt(e)
	if not verse.is_empty():
		var quote := UiStyle.label(str(verse.text))
		quote.add_theme_color_override("font_color", Color("91382c"))
		_page.add_child(quote)
		var read := UiStyle.story_button(str(verse.reference) + " · CSB", false, "bible")
		_page.add_child(read)
		read.pressed.connect(Leaf.show_verse.bind(self,verse,read))
	elif e.kind == "family":
		var family := Album.Family.household()
		if not family.is_empty():
			var photos := HBoxContainer.new()
			photos.custom_minimum_size.y = 112
			photos.alignment = BoxContainer.ALIGNMENT_CENTER
			_page.add_child(photos)
			for relative: Dictionary in [{}, family[(_day - 1) % family.size()]]:
				var frame := Control.new()
				frame.custom_minimum_size.x = 96
				photos.add_child(frame)
				Album.portrait(frame, relative)


func _empty_section() -> void:
	_heading.text = tr("My scrapbook")
	_choose_title.hide()
	_prev.disabled = true
	_next.disabled = true
	_found_button.text = tr("All pictures")
	_found_button.hide()
	_page.add_child(UiStyle.label(tr(Sections.EMPTY[_section])))


## The pictures the journal opens on, read before the child can play.
static func read_ahead() -> void:
	for e: Dictionary in Journal.entries().slice(-PER_PAGE):
		Album.picture(e)


func _shelf_page(items: Array) -> void:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 8)
	_page.add_child(grid)
	var first := ((items.size() - 1 - _index) / PER_PAGE) * PER_PAGE
	var sheet := range(first, mini(first + PER_PAGE, items.size()))
	var titles: Array[String] = []
	for offset: int in sheet:
		titles.append(tr(Album.caption(items[items.size() - 1 - offset])))
	for offset: int in sheet:
		var i := items.size() - 1 - offset
		var tile := Story.hit(Album.label(items[i]))
		tile.custom_minimum_size = Vector2(116, 173)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(tile)
		var printout := Album.Print.new()
		printout.sewn = Album.Pages.sewn(items[i])
		printout.photo = Album.picture(items[i])
		printout.design = items[i].get("details",{}).get("design",[])
		printout.seal = Album.token(items[i])
		printout.tilt = .043 if i % 2 else -.043
		var title := titles[offset - first]
		var repeated := titles.count(title) > 1
		var compact := repeated or UiStyle.font().get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x > 140
		Story.place(tile, printout, .03, 0, .94, .615 if compact else .71)
		var words := Story.caption(tile, title, 20 if compact else 23)
		words.name = "Caption"
		words.anchor_top = .60 if compact else .68
		words.anchor_bottom = .81 if repeated else 1.0
		words.anchor_right = 1.0
		if repeated:
			# Give the date its own line. Long titles cannot crowd it out.
			var date := Story.caption(tile, tr("Day %d") % int(items[i].day), 19)
			date.name = "Day"
			date.add_theme_color_override("font_color", Color("774024"))
			date.anchor_top = .805
			date.anchor_bottom = 1.0
			date.anchor_right = 1.0
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.max_lines_visible = 1 if repeated else 2
		words.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
		tile.pressed.connect(_select.bind(i), CONNECT_DEFERRED)
	_hint(grid.get_child(0),"pick_picture")


func _select(i: int) -> void:
	Guide.learned("pick_picture")
	_index = i
	_shelf = false
	_refresh()
	_found_button.grab_focus()


## The picture on a journal postcard, chosen from its words.
static func postcard_icon(e: Dictionary) -> String:
	var kind := PromptIcons.for_prompt(str(e.get("text", "")))
	if kind == "hand":
		return "wonder" if e.get("kind") == "found" else "heart"
	return kind


## One journal line as a postcard: a picture on the left, the words, and a
## little stamp. Finds are green-edged.
static func postcard(e: Dictionary, with_clue := false) -> Control:
	var found: bool = e.get("kind") == "found"
	var card := PanelContainer.new()
	card.custom_minimum_size.x = 300 * minf(UiStyle.text_scale(), 1.25)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := UiStyle.card(Color("fffdf6"), 10)
	box.border_color = Color("9fbf86") if found else Color("dcc9a2")
	box.set_border_width_all(3)
	box.shadow_color = Color(0, 0, 0, 0.12)
	box.shadow_size = 4
	box.shadow_offset = Vector2(0, 3)
	box.set_content_margin_all(10)
	card.add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiStyle.card(Color("e7f0dc") if found else Color("f5e8cc"), 8))
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(frame)
	frame.add_child(Icon.Glyph.new(postcard_icon(e), 56))
	var words := UiStyle.label(str(e["text"]), "SmallLabel")
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.custom_minimum_size.x = 150
	var clue := _story_clue(e) if with_clue else ""
	if clue.is_empty():
		row.add_child(words)
	else:
		var note := VBoxContainer.new()
		note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		note.add_child(words)
		var hint := UiStyle.label(clue, "SmallLabel")
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.add_theme_color_override("font_color", Color("356652"))
		note.add_child(hint)
		row.add_child(note)
	var stamp := Stamp.new(Color("6f9a52") if found else Color("c8643c"))
	stamp.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(stamp)
	return card


## The stamps the day's finished work pressed onto the page, one for each
## piece, in the order it was done. One that is new since the journal was
## last opened is golden and settles in with a little press.
func _add_stamps(entries: Array[Dictionary]) -> void:
	var stamped := entries.filter(func(e: Dictionary) -> bool: return e.get("kind") == "work" and e.get("details") is Dictionary and e["details"].has("stamp"))
	if stamped.is_empty():
		return
	_page.add_child(UiStyle.label(tr("My stamps"), "SmallLabel"))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 10)
	flow.add_theme_constant_override("v_separation", 8)
	_page.add_child(flow)
	var edge := 60.0 * minf(UiStyle.text_scale(), 1.4)
	for e: Dictionary in stamped:
		var sticker := DoneSeal.Sticker.new(str(e["details"]["stamp"]), edge)
		sticker.fresh = _fresh.any(func(f: Dictionary) -> bool: return is_same(f, e))
		flow.add_child(sticker)
		if sticker.fresh:
			if not Settings.get_value("reduced_motion"):
				_press_in.call_deferred(sticker)


static func _press_in(sticker: Control) -> void:
	if not is_instance_valid(sticker) or not sticker.is_inside_tree():
		return
	sticker.pivot_offset = sticker.size / 2.0
	sticker.scale = Vector2.ONE * 1.5
	sticker.modulate.a = 0.0
	var tw := sticker.create_tween().set_parallel()
	tw.tween_property(sticker, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.25)
	tw.tween_property(sticker, "modulate:a", 1.0, 0.2).set_delay(0.25)


static func _story_clue(e: Dictionary) -> String:
	if e.get("kind") != "work":
		return ""
	return preload("res://scripts/world/story_discoveries.gd").hint(str(e.get("ref", "")))


## A small postage stamp with a scalloped edge and a heart.
class Stamp:
	extends Control
	var ink: Color

	func _init(colour: Color) -> void:
		ink = colour
		custom_minimum_size = Vector2(30, 36)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color("fffaf0"))
		for k in 6:
			var y := 3.0 + k * (size.y - 6.0) / 5.0
			draw_circle(Vector2(0, y), 2.0, Color("fffdf6"))
			draw_circle(Vector2(size.x, y), 2.0, Color("fffdf6"))
		draw_rect(r.grow(-4), ink, false, 2.0)
		Icon.draw(self, "heart", r.grow(-8))


func _add_real_world(e: Dictionary) -> void:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UiStyle.card(Color("eef3e2"), 12))
	_page.add_child(box)
	var col := VBoxContainer.new()
	box.add_child(col)
	col.add_child(UiStyle.label(tr("For home, with a grown-up:"), "SmallLabel"))
	col.add_child(UiStyle.label(e["text"]))
	if Content.get_real_world(e["ref"]).get("checkable", true):
		var tried := CheckButton.new()
		tried.text = tr("We tried it")
		tried.button_pressed = e.get("tried", false)
		tried.toggled.connect(func(on: bool) -> void: Journal.mark_tried(e, on))
		col.add_child(tried)


## Each section of "Things I've Found": [title, [[name, icon, found], ...], key].
## `on_page` leaves out the places whose road hasn't opened, so the page never
## hints at somewhere the child can't go yet (the star still waits for all).
## A sign still to mend says where it stands: [..., found, where].
static func found_sections(on_page := false) -> Array:
	var places := []
	var regions := {}
	for entry: Dictionary in Content.get_world("regions").get("regions", []):
		regions[str(entry["id"])] = TranslationServer.translate(str(entry["name"]))
	for id: String in FOUND_PLACES:
		if on_page and id in Roads.PLACES and not Roads.place_open(id):
			continue
		places.append([regions.get(id, id), MapPanel.PLACE_ICONS.get(id, "road"), Discovery.is_discovered(id)])
	var animals := []
	for a: Array in FOUND_ANIMALS:
		animals.append([TranslationServer.translate(a[1]), a[2], WorldState.has_fact("animals.%s.petted_day" % a[0])])
	var wonders := []
	for w: Array in Roadside.WONDERS:
		var id := str(w[0])
		var shown: Array = FOUND_WONDERS.get(id, [id, "lens"])
		wonders.append([TranslationServer.translate(shown[0]), shown[1], WorldState.has_fact("roads.found." + id)])
	var seeds := []
	for kind: String in SeedGarden.KINDS:
		var name := TranslationServer.translate(str(SeedGarden.KINDS[kind][0])).capitalize()
		if Journal.has_entry("found", "grew_" + kind):
			name = TranslationServer.translate("%s (I grew them!)") % name
		seeds.append([name, "seedling", SeedGarden.found(kind)])
	var eggs := []
	for kind: String in HomeSurprises.EGGS:
		var egg: Array = HomeSurprises.EGGS[kind]
		eggs.append([TranslationServer.translate(str(egg[0])).capitalize(), "egg", HomeSurprises.egg_found(kind)])
	var fish := []
	for kind: String in Fishing.FISH:
		fish.append([TranslationServer.translate(str(Fishing.NAMES[kind])), "fish", Fishing.caught(kind)])
	# The signs in the outer pastures join the page when the road opens.
	var signs := []
	for pen: String in PenSign.PENS:
		var about: Dictionary = PenSign.PENS[pen]
		if not about.get("farm", false) or Roads.place_open("farmlands"):
			signs.append([TranslationServer.translate(str(about["word"])).capitalize(), "sign_" + str(about["shape"]), PenSign.mended(pen), TranslationServer.translate(str(about["where"]))])
	return [
		[TranslationServer.translate("Places I've been"), places, "places"],
		[TranslationServer.translate("Animals I've petted"), animals, "animals"],
		[TranslationServer.translate("Wonders along the roads"), wonders, "wonders"],
		[TranslationServer.translate("Seeds I've found"), seeds, "seeds"],
		[TranslationServer.translate("Eggs the hens hid"), eggs, "eggs"],
		[TranslationServer.translate("Fish I've caught (and let go)"), fish, "fish"],
		[TranslationServer.translate("Signs I've mended"), signs, "signs"],
	]


## A page of everything found so far, with a "?" for what is still out there.
func _render_found() -> void:
	_heading.text = tr("Things I've Found")
	_prev.disabled = true
	_next.disabled = true
	var complete := {}
	for section: Array in found_sections():
		complete[section[2]] = (section[1] as Array).all(func(i: Array) -> bool: return i[2])
	for section: Array in found_sections(true):
		var items: Array = section[1]
		var got := items.filter(func(i: Array) -> bool: return i[2]).size()
		var title := "%s  (%d of %d)" % [section[0], got, items.size()]
		if complete[section[2]]:
			title += "  ★ " + tr("All found!")
		_page.add_child(UiStyle.label(title, "SmallLabel"))
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 8)
		flow.add_theme_constant_override("v_separation", 8)
		_page.add_child(flow)
		for item: Array in items:
			flow.add_child(_found_chip(item))


func _found_chip(item: Array) -> Control:
	var have: bool = item[2]
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", UiStyle.card(Color("eef3e2") if have else Color("e6dfcf"), 12))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	chip.add_child(row)
	if have:
		row.add_child(Icon.Glyph.new(str(item[1]), 26))
		var l := UiStyle.label(str(item[0]), "SmallLabel")
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.add_theme_color_override("font_color", Color("4f6b3a"))
		row.add_child(l)
	else:
		if item.size() > 3: # no secret: this is where it waits
			var pale := Icon.Glyph.new(str(item[1]), 26)
			pale.modulate = Color(1, 1, 1, 0.4)
			row.add_child(pale)
		# Still out there: a "?" keeps the secret.
		var q := UiStyle.label("  ?  " if item.size() < 4 else str(item[3]), "SmallLabel")
		q.autowrap_mode = TextServer.AUTOWRAP_OFF
		q.add_theme_color_override("font_color", Color("a39478") if item.size() < 4 else Color("7a6848"))
		row.add_child(q)
	return chip
