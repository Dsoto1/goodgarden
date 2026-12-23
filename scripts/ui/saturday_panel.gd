class_name SaturdayPanel
extends ModalPanel
## Tap pictures in the order you want. A second tap takes a picture off.
## Cancel leaves the existing plan alone. Free time can last all day.

var _picks: Array[String] = []
var _cards := {}
var _choices := {}
var _line: Label
var _go: Button
var _next := ""


func plan() -> void:
	painted_page(892, "desk")
	heading(tr("My Saturday"), "sun")
	_picks = SaturdayPlan.picks()
	_choices = SaturdayPlan.ideas()
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	content.add_child(grid)
	for key: String in _choices:
		var idea: Array = _choices[key]
		var tile := Pick.new(idea[2], tr(idea[0]))
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.custom_minimum_size = Vector2(175, 151)
		tile.pressed.connect(_toggle.bind(key))
		grid.add_child(tile)
		_cards[key] = tile
	_line = UiStyle.label("", "SmallLabel")
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line.add_theme_color_override("font_color", Color("174e40"))
	content.add_child(_line)
	var roam := UiStyle.story_button(tr("Free time"), false, "butterfly")
	roam.pressed.connect(_start.bind(false))
	_go = UiStyle.story_button(tr("Let's go"), true, "next")
	_go.pressed.connect(_start.bind(true))
	add_buttons([roam, _go], 0)
	_refresh()


func _toggle(key: String) -> void:
	if key in _picks:
		_picks.erase(key)
	elif _picks.size() < 2 and not SaturdayPlan.done(key):
		_picks.append(key)
	else:
		_line.text = tr("Tap a number to make room for a new idea.")
		return
	_refresh()


func _refresh() -> void:
	_next = ""
	var labels := PackedStringArray()
	for key: String in _picks:
		if not SaturdayPlan.done(key):
			if _next.is_empty():
				_next = key
			labels.append(tr(_choices[key][0]))
	for key: String in _cards:
		var tile: Pick = _cards[key]
		tile.finished = SaturdayPlan.done(key)
		tile.order = _picks.find(key) + 1
		tile.disabled = tile.finished and not tile.order
		tile.set_meta(&"spoken", tile.caption + (tr(", done") if tile.finished else (", %d" % tile.order if tile.order else "")))
		tile.queue_redraw()
	_go.disabled = _next.is_empty()
	if _picks.is_empty():
		_line.text = tr("Pick one or two pictures, or play freely.")
	elif _next.is_empty():
		_line.text = tr("Time to explore! Tap a number to change your plan.")
	else:
		labels.insert(1, tr("Free time"))
		_line.text = "   →   ".join(labels)


func _start(guide: bool) -> void:
	if is_queued_for_deletion():
		return
	var key := _next if guide else ""
	SaturdayPlan.choose(_picks, key)
	close()
	if key == SaturdayPlan.MUSIC:
		get_tree().call_group("main", "open_keyboard")
	elif not key.is_empty() and Settings.get_value("guide_bird"):
		get_tree().call_group("guide_bird", "guide_from_letter")


class Pick extends Icon.Tile:
	var order := 0
	var finished := false

	func _draw() -> void:
		draw_set_transform(Vector2(0, -4))
		super()
		draw_set_transform(Vector2.ZERO)
		if order:
			var outline := StyleBoxFlat.new()
			outline.draw_center = false
			outline.set_corner_radius_all(21)
			outline.set_border_width_all(4)
			outline.border_color = Color("266149")
			draw_style_box(outline, Rect2(Vector2(4, 5), size - Vector2(8, 10)))
			var at := Vector2(37, 37)
			draw_circle(at, 22, Color("ffdfa1"))
			draw_circle(at, 19, Color("155749"))
			draw_string(get_theme_font("font", "Label"), at + Vector2(-19, 9), str(order), HORIZONTAL_ALIGNMENT_CENTER, 38, 29, Color("fff2cb"))
		if finished:
			Icon.draw(self, "yes", Rect2(size.x - 52, 10, 40, 40))
