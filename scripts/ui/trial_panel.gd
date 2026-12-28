extends ModalPanel
## For grown-ups, behind their gate: open any day of the year in a trial
## garden. First the chapter, then the day in it. The child's own garden is
## not touched (see scripts/trial_garden.gd).

signal go(day: int, after_work: bool)

const Trial := preload("res://scripts/trial_garden.gd")
const SEASON_ICONS := {"Spring": "flower", "Summer": "sun", "Autumn": "leaf", "Winter": "snowman"}

const PER_PAGE := 9

var _page := 0
var _day := 0
var _evening := false
var _open: Button
var _said: Label


func show_chapters() -> void:
	if content == null:
		painted_page(904, "desk")
		content.add_theme_constant_override("separation", 6)
	_clear()
	var chapters := Trial.chapters()
	var first := _page * PER_PAGE
	var shown := chapters.slice(first, first + PER_PAGE)
	heading(tr("Try a day in a sample garden"), "calendar").add_theme_font_size_override("font_size", 36)
	var hint := UiStyle.label(tr("Days %d to %d  ·  Your child’s garden stays the same.") % [shown.front().from, shown.back().to], "SmallLabel")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", mini(28, roundi(22 * UiStyle.text_scale())))
	content.add_child(hint)
	var now := Days.current_day if Settings.garden_active else 0
	var grid := _grid(3)
	for c: Dictionary in shown:
		var chapter := tr(c.name)
		if chapter.length() > 21:
			chapter = chapter.replace(" & ", "\n& ")
		var b := UiStyle.story_button("%s\n%s" % [tr(c.season) + "  ·  " + tr("%d–%d") % [c.from, c.to], chapter], now >= c.from and now <= c.to, SEASON_ICONS[c.season])
		b.name = "Chapter%d" % c.from
		b.add_theme_font_size_override("font_size", mini(22, roundi(20 * UiStyle.text_scale())))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 112
		b.pressed.connect(show_days.bind(c), CONNECT_DEFERRED)
		grid.add_child(b)
	var back := UiStyle.story_button(tr("Back"), false, "back")
	back.pressed.connect(close)
	var orchard := UiStyle.story_button(tr("Preview Learning Orchard"), false, "tree")
	orchard.name = "Orchard"
	orchard.pressed.connect(func() -> void:
		close()
		get_tree().call_group("main", "open_orchard_preview"))
	var buttons := [back, orchard]
	if first > 0:
		var earlier := UiStyle.story_button(tr("Earlier days"), false, "back")
		earlier.name = "Earlier"
		earlier.pressed.connect(_turn.bind(-1), CONNECT_DEFERRED)
		buttons.append(earlier)
	if first + PER_PAGE < chapters.size():
		var later := UiStyle.story_button(tr("Later days"), true, "next")
		later.name = "Later"
		later.pressed.connect(_turn.bind(1), CONNECT_DEFERRED)
		buttons.append(later)
	_footer(buttons)
	refit()


func _turn(step: int) -> void:
	_page = clampi(_page + step, 0, floori((Trial.chapters().size() - 1) / float(PER_PAGE)))
	show_chapters()


func _footer(buttons: Array) -> void:
	for b: Button in buttons:
		b.add_theme_font_size_override("font_size", mini(26, roundi(24 * UiStyle.text_scale())))
	add_buttons(buttons, 0).alignment = BoxContainer.ALIGNMENT_CENTER


func show_days(chapter: Dictionary) -> void:
	_clear()
	heading("%s  ·  %s" % [tr(chapter.season), tr(chapter.name)], SEASON_ICONS[chapter.season]).add_theme_font_size_override("font_size", 36)
	var grid := _grid(7)
	var days := ButtonGroup.new()
	_day = int(chapter.from)
	for day in range(int(chapter.from), int(chapter.to) + 1):
		var b := _choice("%s\n%d" % [Days.weekday_name(day).left(3), day], days, day == _day)
		b.name = "Day%d" % day
		b.pressed.connect(func() -> void:
			_day = day
			_describe())
		grid.add_child(b)
	_said = UiStyle.label("")
	_said.add_theme_font_size_override("font_size", mini(28, roundi(24 * UiStyle.text_scale())))
	_said.custom_minimum_size.y = 108
	content.add_child(_said)
	var start := ButtonGroup.new()
	var row := _grid(2)
	for later: bool in [false, true]:
		var b := _choice(tr("Evening\nWork already done") if later else tr("Morning\nLetter waiting"), start, later == _evening)
		b.name = "Evening" if later else "Morning"
		b.pressed.connect(func() -> void: _evening = later)
		row.add_child(b)
	var back := UiStyle.story_button(tr("Back"), false, "back")
	back.pressed.connect(show_chapters, CONNECT_DEFERRED)
	_open = UiStyle.story_button("", true, "next")
	_open.pressed.connect(func() -> void:
		var day := _day
		var evening := _evening
		close()
		go.emit(day, evening))
	_footer([back, _open])
	_describe()
	refit()


## What the letter of that day asks for, so a grown-up can find a lesson.
func _describe() -> void:
	_open.text = tr("Open day %d") % _day
	var letter := Content.get_invitation(str(Content.get_day(_day).get("invitation", "")))
	var words := str(letter.get("summary", ""))
	if words.is_empty():
		words = "Sunday: chapel and lunch together." if Days.weekday(_day) == "sunday" else "A free Saturday."
	_said.text = "%s, %s: %s" % [Days.weekday_name(_day), tr("day %d") % _day, tr(words)]


func _choice(words: String, group: ButtonGroup, on: bool) -> Button:
	var b := UiStyle.story_button(words)
	b.toggle_mode = true
	b.button_group = group
	b.button_pressed = on
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", mini(29, roundi(24 * UiStyle.text_scale())))
	var chosen := UiStyle.card(Color("dff0c8"), 14)
	chosen.border_color = UiStyle.LEAF_DARK
	chosen.set_border_width_all(4)
	chosen.set_content_margin_all(8)
	chosen.shadow_size = 0
	b.add_theme_stylebox_override("pressed", chosen)
	b.add_theme_stylebox_override("hover_pressed", chosen)
	return b


func _grid(columns: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 5)
	content.add_child(grid)
	return grid


func _clear() -> void:
	for c in content.get_children():
		content.remove_child(c)
		c.queue_free()
	_button_rows.clear()
