extends ModalPanel
## For grown-ups, behind their gate: open any day of the year in a trial
## garden. First the chapter, then the day in it. The child's own garden is
## not touched (see scripts/trial_garden.gd).

signal go(day: int, after_work: bool)

const Trial := preload("res://scripts/trial_garden.gd")
const SEASON_ICONS := {"Spring": "flower", "Summer": "sun", "Autumn": "leaf", "Winter": "snowman"}

var _chapter := {}
var _day := 0
var _evening := false
var _open: Button
var _said: Label


func show_chapters() -> void:
	if content == null:
		painted_page(1010, "desk")
		content.add_theme_constant_override("separation", 6)
	_clear()
	heading(tr("Try any day of the year"), "calendar")
	content.add_child(UiStyle.label(tr("This opens a trial garden. Your child’s own garden stays as it is."), "SmallLabel"))
	var now := Days.current_day if Settings.garden_active else 0
	var grid := _grid(3)
	for c: Dictionary in Trial.chapters():
		var b := UiStyle.story_button("%s\n%s" % [tr(c.season) + "  ·  " + tr("days %d to %d") % [c.from, c.to], tr(c.name)], now >= c.from and now <= c.to, SEASON_ICONS[c.season])
		b.add_theme_font_size_override("font_size", roundi(19 * UiStyle.text_scale()))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 52
		b.pressed.connect(show_days.bind(c), CONNECT_DEFERRED)
		grid.add_child(b)
	var back := UiStyle.story_button(tr("Back"), false, "back")
	back.pressed.connect(close)
	var orchard := UiStyle.story_button(tr("Learning Orchard (preview)"), false, "tree")
	orchard.name = "Orchard"
	orchard.pressed.connect(func() -> void:
		close()
		get_tree().call_group("main", "open_orchard_preview"))
	add_buttons([back, orchard], 0)
	refit()


func show_days(chapter: Dictionary) -> void:
	_chapter = chapter
	_clear()
	heading("%s  ·  %s" % [tr(chapter.season), tr(chapter.name)], SEASON_ICONS[chapter.season])
	var grid := _grid(7)
	var days := ButtonGroup.new()
	_day = int(chapter.from)
	for day in range(int(chapter.from), int(chapter.to) + 1):
		var b := _choice("%s\n%d" % [Days.weekday_name(day).left(3), day], days, day == _day)
		b.pressed.connect(func() -> void:
			_day = day
			_describe())
		grid.add_child(b)
	_said = UiStyle.label("")
	_said.custom_minimum_size.y = 74 * UiStyle.text_scale()
	content.add_child(_said)
	var start := ButtonGroup.new()
	var row := _grid(2)
	for later: bool in [false, true]:
		var b := _choice(tr("In the evening, with the work done") if later else tr("In the morning, with the letter waiting"), start, later == _evening)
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
	add_buttons([back, _open])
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
	b.add_theme_font_size_override("font_size", roundi(23 * UiStyle.text_scale()))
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
