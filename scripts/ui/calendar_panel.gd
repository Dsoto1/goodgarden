class_name CalendarPanel
extends ModalPanel
## The child's calendar: where the garden is in the year, this week day by
## day, and a faint look at the next one. It opens from the page on the
## cottage wall, the backpack, or the day in the corner of the screen.
##
## This week: days gone by keep the stamps the child's own work left, today
## is golden, and the days ahead wait in softer colours with a little moon
## for each sleep. Next week is fainter still, and nothing further shows
## (Almanac). Tapping a day tells what it holds, and "Coming up" shows the
## next treat. There is nothing to finish here, nothing to miss, and no way
## to skip ahead.

const PAPER := Color("fbf3dc")

## The day whose words show under the week.
var selected := 0

var _tiles: Array[DayTile] = []
var _road: SeasonRoad
var _about: PanelContainer
var _picture: Picture
var _heading: Label
var _lines: VBoxContainer
var _tall := 0.0 # spare height on a squarer screen, shared out to the squares
## All that is drawn here. While the page finds its size each would be drawn
## three times over, so they wait until it has.
var _drawn: Array[Control] = []


func show_calendar() -> void:
	var width := _wide(get_viewport_rect().size)
	painted_page(width, "meadow", PAPER)
	_fill(get_viewport_rect().size)
	var buttons := _buttons()
	add_buttons(buttons)
	_size(buttons)
	choose(Days.current_day)
	for picture in _drawn:
		picture.waits = true
	(content.get_parent() as Control).modulate.a = 0.0
	AudioService.narrate(greeting())
	_welcome.call_deferred()


## The page as it will be, laid out beside the screen where nobody sees or
## hears it (DrawAhead). Its painting and its letters, in all their sizes, are
## then ready before the child opens it for the first time.
static func sample(screen: Vector2) -> Control:
	var page := CalendarPanel.new()
	page.process_mode = Node.PROCESS_MODE_DISABLED
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.theme = UiStyle.build_theme(UiStyle.text_scale())
	page.position.x = screen.x * 2.0
	page.ready.connect(func() -> void:
		page.content = VBoxContainer.new()
		page.content.custom_minimum_size.x = _wide(screen)
		page.add_child(page.content)
		page._fill(screen)
		var buttons := page._buttons()
		for b in buttons:
			page.content.add_child(b)
		page._size(buttons)
		page.choose(Days.current_day))
	return page


static func _wide(screen: Vector2) -> float:
	return minf(1000.0, screen.x - 40.0)


func _fill(screen: Vector2) -> void:
	var width := _wide(screen)
	# Keep both weeks in view while leaving day squares full size.
	var compact := screen.y < 800
	content.add_theme_constant_override("separation", 5 if compact else 9)
	if UiStyle.text_scale() < 1.3: # large words need the height themselves
		_tall = clampf((screen.y - 740.0) / 4.0, 0.0, 40.0)
	_road = SeasonRoad.new(Almanac.year_position(Days.current_day), 94.0 if compact else 126.0 + _tall)
	content.add_child(_road)
	_drawn.append(_road)
	content.add_child(_row_title(tr("This week")))
	content.add_child(_row(Almanac.this_week(), width))
	content.add_child(_about_card())
	content.add_child(_row_title(tr("Next week"), true))
	content.add_child(_row(Almanac.next_week(), width))


func _buttons() -> Array[Button]:
	var hear := UiStyle.read_button(tr("Hear it"))
	hear.pressed.connect(func() -> void: AudioService.narrate(Almanac.spoken(selected), true))
	var done := UiStyle.button(tr("Close the calendar"), true, "yes")
	done.pressed.connect(close)
	return [hear, done]


## On the page already, for they take their size from it.
func _size(buttons: Array[Button]) -> void:
	for b in buttons:
		b.add_theme_font_size_override("font_size", mini(30, b.get_theme_font_size("font_size")))


## What the calendar says as it opens: the season, today, and the next treat.
func greeting() -> String:
	var said := (tr("It is Christmas time!") if Christmas.on() else tr("It is %s.") % tr(Days.season())) + " " + Almanac.spoken(Days.current_day)
	var treat := Almanac.next_treat()
	return said if treat == 0 else said + " " + Almanac.heading(treat) + ": " + str(Almanac.happenings(treat)[0]["text"]) + "."


func tile(day: int) -> DayTile:
	for t in _tiles:
		if t.day == day:
			return t
	return null


## Shows what `day` holds in the card under the week.
func choose(day: int) -> void:
	selected = day
	for t in _tiles:
		if t.chosen != (t.day == day):
			t.chosen = not t.chosen
			t.queue_redraw()
	_heading.text = Almanac.heading(day)
	_picture.show_day(day)
	for c in _lines.get_children():
		c.queue_free()
	for line in Almanac.lines(day):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var pic := Icon.Glyph.new(str(line["icon"]), 26.0 * minf(UiStyle.text_scale(), 1.3))
		pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(pic)
		var words := UiStyle.label(str(line["text"]), "SmallLabel")
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(words)
		_lines.add_child(row)
		words.add_theme_font_size_override("font_size", mini(30, words.get_theme_font_size("font_size")))
	# A festival or a day with several memories can take extra lines.
	refit()


func _row_title(text: String, faint := false) -> Label:
	var l := UiStyle.label(text, "SmallLabel")
	l.add_theme_font_size_override("font_size", mini(28, roundi(23 * UiStyle.text_scale())))
	l.add_theme_color_override("font_color", Color("7a4a26", 0.85 if faint else 1.0))
	return l


func _row(days: Array[int], width: float) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	for day in days:
		var t := DayTile.new(day)
		t.custom_minimum_size.x = floorf((width - 40.0 - 8.0 * 6) / 7.0)
		t.custom_minimum_size.y += _tall * (0.6 if Almanac.when(day) == Almanac.NEXT_WEEK else 1.0)
		t.pressed.connect(func() -> void:
			if selected != day:
				AudioService.play("place")
			choose(day)
			AudioService.narrate(Almanac.spoken(day)))
		row.add_child(t)
		_tiles.append(t)
		_drawn.append(t)
	return row


func _about_card() -> Control:
	_about = PanelContainer.new()
	var box := UiStyle.card(Color("fffaf0"), 14)
	box.border_color = Color("e3cf9f")
	box.shadow_size = 0
	box.set_content_margin_all(10)
	box.content_margin_left = 16
	_about.add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	_about.add_child(row)
	_picture = Picture.new()
	_drawn.append(_picture)
	row.add_child(_picture)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 3)
	row.add_child(words)
	_heading = UiStyle.label("", "PromptLabel")
	_heading.add_theme_color_override("font_color", Color("3f5a2c"))
	words.add_child(_heading)
	_heading.add_theme_font_size_override("font_size", mini(36, roundi(30 * UiStyle.text_scale())))
	_lines = VBoxContainer.new()
	_lines.add_theme_constant_override("separation", 2)
	words.add_child(_lines)
	var treat := Almanac.next_treat()
	if treat > 0:
		var soon := ComingUp.new(treat)
		soon.pressed.connect(func() -> void:
			AudioService.play("place")
			choose(treat)
			AudioService.narrate(Almanac.spoken(treat)))
		row.add_child(soon)
		_drawn.append(soon)
	# Room for two lines, so the page doesn't jump from day to day.
	_about.custom_minimum_size.y = 20.0 + 96.0 * minf(1.3, UiStyle.text_scale())
	return _about


## The page has its size: here it is, and today's square gives a little hop.
func _welcome() -> void:
	await get_tree().process_frame
	for picture in _drawn:
		picture.waits = false
		picture.queue_redraw()
	(content.get_parent() as Control).modulate.a = 1.0
	var today := tile(Days.current_day)
	if is_instance_valid(today):
		Celebrate.pop(today)


## One day's square. The words come from Almanac; the square only draws.
class DayTile:
	extends Button
	const BUNTING := [Color("d9564a"), Color("e8b33c"), Color("6f9a52"), Color("4f8fd0"), Color("a46ac8")]
	var day := 0
	var state := Almanac.AHEAD
	var chosen := false
	var waits := false
	var _icons: Array[String] = []
	var _big := false
	var _sky := ""

	func _init(which: int) -> void:
		day = which
		state = Almanac.when(day)
		_big = state != Almanac.PAST and Almanac.is_big(day)
		_sky = Almanac.weather(day) if state in [Almanac.TODAY, Almanac.AHEAD] else ""
		if state == Almanac.PAST:
			_icons = Almanac.stamps(day).slice(0, 3)
		if _icons.is_empty():
			_icons = [Almanac.picture(day)]
		custom_minimum_size.y = 84.0 if state == Almanac.NEXT_WEEK else 128.0
		set_meta(&"spoken", Almanac.spoken(day))
		for mode: String in ["normal", "hover", "pressed"]:
			add_theme_stylebox_override(mode, _paper(mode))

	## Days ahead are softer, next week's softer still.
	func strength() -> float:
		match state:
			Almanac.AHEAD:
				return 0.77
			Almanac.NEXT_WEEK:
				return 0.57
		return 1.0

	func _paper(mode: String) -> StyleBoxFlat:
		var fill := Color("f7efd9")
		var edge := Color("dfcda4")
		match state:
			Almanac.PAST:
				fill = Color("e9f2dc")
				edge = Color("a9c78f")
			Almanac.TODAY:
				fill = Color("fff3c9")
				edge = Color("e0a22b")
			Almanac.AHEAD:
				# The weekend looks like a rest from the week.
				if Days.weekday(day) == "saturday":
					fill = Color("fcefd0")
				elif Days.weekday(day) == "sunday":
					fill = Color("efe9f5")
			Almanac.NEXT_WEEK:
				fill = Color("f8f0db")
				edge = Color("eadcbb")
		var box := UiStyle.card(fill.lightened(0.35) if mode == "hover" else (fill.darkened(0.04) if mode == "pressed" else fill), 14)
		box.border_color = edge
		box.set_border_width_all(5 if state == Almanac.TODAY else (2 if state == Almanac.NEXT_WEEK else 3))
		box.set_content_margin_all(4)
		box.shadow_size = 7 if state == Almanac.TODAY else (0 if state == Almanac.NEXT_WEEK else 3)
		box.shadow_color = Color(0.88, 0.6, 0.12, 0.35) if state == Almanac.TODAY else Color(0, 0, 0, 0.12)
		box.shadow_offset = Vector2(0, 2)
		return box

	func _draw() -> void:
		if waits:
			return
		var faint := state == Almanac.NEXT_WEEK
		var s := strength()
		var font := get_theme_font("font", "Label")
		var px := mini(roundi(get_theme_font_size("font_size", "SmallLabel") * (0.82 if faint else 0.95)), roundi(size.x * 0.27))
		var name := Almanac.short_name(day)
		var ink := Color(Icon.INK, lerpf(0.58, 1.0, (s - 0.34) / 0.66))
		var top := 8.0 if faint else 10.0
		if _big:
			_bunting(s)
			top += 6.0
		draw_string(font, Vector2(0, top + px * 0.86), name, HORIZONTAL_ALIGNMENT_CENTER, size.x, px, ink)
		var head := top + px * 1.05
		var foot := size.y - (8.0 if faint else 28.0)
		if state == Almanac.PAST:
			foot = size.y - 8.0
		var edge := minf(foot - head, size.x - 20.0)
		var c := Vector2(size.x / 2.0, (head + foot) / 2.0)
		if state == Almanac.PAST:
			_stamps(c, edge)
		elif state == Almanac.TODAY:
			Icon.draw(self, _icons[0], Rect2(c - Vector2(edge, edge) / 2.0, Vector2(edge, edge)))
		else:
			# A day ahead is a stamp still to be pressed: a pale ring, and
			# inside it a faint picture of what it holds.
			var r := edge * 0.5
			var paper := (get_theme_stylebox("normal") as StyleBoxFlat).bg_color
			draw_circle(c, r, paper.darkened(0.075 if not faint else 0.035))
			_icon(_icons[0], Rect2(c - Vector2(r, r) * 0.72, Vector2(r, r) * 1.44), s)
			Icon.dashes(self, c, r, 14, 0.62, [Color(Color("b79a62"), 0.75 if not faint else 0.4)], 2.0)
		if not _sky.is_empty() and _sky != _icons[0]:
			_icon(_sky, Rect2(size.x - 34.0, 6.0 + (8.0 if _big else 0.0), 26, 26), s)
		match state:
			Almanac.TODAY:
				_today(font, px)
			Almanac.AHEAD:
				_moons(s)
		if chosen:
			var ring := StyleBoxFlat.new()
			ring.draw_center = false
			ring.border_color = Color("6f9a52")
			ring.set_border_width_all(4)
			ring.set_corner_radius_all(17)
			ring.set_expand_margin_all(4)
			draw_style_box(ring, Rect2(Vector2.ZERO, size))

	## Pictures of days to come are washed with paper, so they read as faint.
	func _icon(kind: String, r: Rect2, s: float) -> void:
		Icon.draw(self, kind, r)
		if s < 1.0:
			var paper := (get_theme_stylebox("normal") as StyleBoxFlat).bg_color
			draw_circle(r.get_center(), r.size.x * 0.62, Color(paper.darkened(0.04), 1.0 - s))

	## The stamps the day's work left, the first one biggest.
	func _stamps(c: Vector2, edge: float) -> void:
		if Almanac.stamps(day).is_empty():
			# A quiet day keeps a pressed flower.
			Icon.draw(self, _icons[0], Rect2(c - Vector2(edge, edge) * 0.36, Vector2(edge, edge) * 0.72))
			return
		if _icons.size() > 1:
			edge = minf(edge, (size.x - 14.0) / 1.26) # inside the square
		var spots: Array = [[Vector2.ZERO, 1.0]]
		if _icons.size() == 2:
			spots = [[Vector2(-0.24, -0.06), 0.78], [Vector2(0.32, 0.18), 0.6]]
		elif _icons.size() >= 3:
			spots = [[Vector2(-0.27, -0.1), 0.72], [Vector2(0.33, -0.05), 0.54], [Vector2(0.02, 0.3), 0.5]]
		for k in spots.size():
			_stamp(c + (spots[k][0] as Vector2) * edge, edge * float(spots[k][1]) / 2.0, _icons[k])

	func _stamp(c: Vector2, r: float, kind: String) -> void:
		draw_circle(c + Vector2(0, 2), r, Color(0, 0, 0, 0.10))
		draw_circle(c, r, Color("fffdf6"))
		draw_arc(c, r * 0.93, 0, TAU, 36, Color("6f9a52"), maxf(1.8, r * 0.09), true)
		Icon.draw(self, kind, Rect2(c - Vector2(r, r) * 0.66, Vector2(r, r) * 1.32))

	func _today(font: Font, px: int) -> void:
		var word := tr("Today")
		var small := roundi(px * 0.86)
		var wide := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x
		while wide > size.x - 24.0 and small > 10:
			small -= 1
			wide = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x
		var r := Rect2(size.x / 2.0 - wide / 2.0 - 10.0, size.y - 31.0, wide + 20.0, 24.0)
		var pill := StyleBoxFlat.new()
		pill.bg_color = Color("4f7a3a")
		pill.set_corner_radius_all(12)
		draw_style_box(pill, r)
		draw_string(font, Vector2(r.position.x + 10.0, r.position.y + 12.0 + small * 0.31), word, HORIZONTAL_ALIGNMENT_LEFT, -1, small, Color.WHITE)

	## One little moon for each sleep until then.
	func _moons(s: float) -> void:
		var n := Almanac.sleeps(day)
		var step := minf(17.0, (size.x - 18.0) / n)
		var x := size.x / 2.0 - step * (n - 1) / 2.0
		for k in n:
			Icon.draw(self, "sleep", Rect2(x + k * step - 9.0, size.y - 26.0, 18, 18), Color(1, 1, 1, s))

	func _bunting(s: float) -> void:
		var n := 7
		var paper := (get_theme_stylebox("normal") as StyleBoxFlat).bg_color
		var left := 8.0
		var w := (size.x - left * 2.0) / n
		var drop := 11.0 if state != Almanac.NEXT_WEEK else 8.0
		for k in n:
			var x := left + k * w
			var sag := sin((k + 0.5) / n * PI) * 3.0
			var colour: Color = paper.lerp(BUNTING[k % BUNTING.size()], lerpf(0.42, 1.0, (s - 0.34) / 0.66))
			draw_colored_polygon(PackedVector2Array([Vector2(x + 1.0, 4.0 + sag), Vector2(x + w - 1.0, 4.0 + sag), Vector2(x + w / 2.0, 4.0 + sag + drop)]), colour)


## The next treat: its picture in a bunting ring, and a moon for each sleep.
class ComingUp:
	extends Button
	var day := 0
	var waits := false

	func _init(which: int) -> void:
		day = which
		var s := minf(UiStyle.text_scale(), 1.3)
		custom_minimum_size = Vector2(212.0 * s, 0)
		set_meta(&"spoken", TranslationServer.translate("Coming up.") + " " + Almanac.spoken(day))
		for mode: String in ["normal", "hover", "pressed"]:
			var box := UiStyle.card(Color("fdf3d3") if mode != "hover" else Color("fffaea"), 12)
			box.border_color = Color("e8c978")
			box.set_border_width_all(2)
			box.shadow_size = 0
			add_theme_stylebox_override(mode, box)

	func _draw() -> void:
		if waits:
			return
		var font := get_theme_font("font", "Label")
		var px := roundi(get_theme_font_size("font_size", "SmallLabel") * 0.86)
		var r := minf(size.y * 0.36, size.x * 0.21)
		var c := Vector2(r + 16.0, size.y / 2.0)
		draw_circle(c, r, Color("fffaf0"))
		Icon.dashes(self, c, r, 20, 0.72, DayTile.BUNTING, 5.0)
		Icon.draw(self, Almanac.picture(day), Rect2(c - Vector2(r, r) * 0.66, Vector2(r, r) * 1.32))
		var x := c.x + r + 12.0
		var room := size.x - x - 10.0
		var words := tr("Coming up")
		while px > 12 and font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
			px -= 1
		# A row of moons is a week of sleeps.
		var n := Almanac.sleeps(day)
		var edge := minf(22.0, room / minf(n, Almanac.WEEK))
		var tall := px * 1.1 + edge * ceilf(n / float(Almanac.WEEK))
		var y := (size.y - tall) / 2.0
		draw_string(font, Vector2(x, y + px * 0.85), words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color("7a4a26"))
		for k in n:
			Icon.draw(self, "sleep", Rect2(x + (k % Almanac.WEEK) * edge, y + px * 1.1 + (k / Almanac.WEEK) * edge, edge, edge))


## The chosen day's picture, big: a stamp for a day gone by, bunting colours
## round a treat.
class Picture:
	extends Control
	var waits := false
	var _day := 0

	func _init() -> void:
		var edge := 86.0 * minf(UiStyle.text_scale(), 1.25)
		custom_minimum_size = Vector2(edge, edge)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func show_day(day: int) -> void:
		_day = day
		queue_redraw()

	func _draw() -> void:
		if waits:
			return
		var c := size / 2.0
		var r := minf(size.x, size.y) / 2.0
		var past := Almanac.when(_day) == Almanac.PAST
		draw_circle(c, r, Color("e9f2dd") if past else Color("fdf0c8"))
		if not past and Almanac.is_big(_day):
			Icon.dashes(self, c, r - 3.0, 24, 0.72, DayTile.BUNTING, 6.0)
		else:
			draw_arc(c, r - 2.0, 0, TAU, 48, Color("6f9a52") if past else Color("e0a22b"), 4.0, true)
		Icon.draw(self, Almanac.picture(_day), Rect2(c - Vector2(r, r) * 0.68, Vector2(r, r) * 1.36))
