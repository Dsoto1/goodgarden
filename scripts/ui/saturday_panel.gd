class_name SaturdayPanel
extends ModalPanel
## Tap pictures in the order you want. A second tap takes a picture off.
## Cancel leaves the existing plan alone. Free time can last all day.

const Story := preload("res://scripts/ui/storybook.gd")

var _picks: Array[String] = []
var _cards := {}
var _choices := {}
var _line: Label
var _go: Icon.IconButton
var _next := ""
var _stops: Array[Stop] = []
var _roam: Button


func plan() -> void:
	painted_page(892, "desk")
	content.add_theme_constant_override("separation", 10)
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
	_itinerary()
	_go = UiStyle.story_button(tr("Let's go"), true, "next") as Icon.IconButton
	_go.custom_minimum_size = Vector2(225, 78)
	_go.add_theme_font_size_override("font_size", mini(32, roundi(28 * UiStyle.text_scale())))
	_go.pressed.connect(_start.bind(true))
	var row := add_buttons([_go])
	_line = UiStyle.label("", "SmallLabel")
	_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_line.add_theme_font_size_override("font_size", mini(29, roundi(24 * UiStyle.text_scale())))
	_line.add_theme_color_override("font_color", Color("174e40"))
	row.add_child(_line)
	row.move_child(_line, 0)
	_refresh()
	_focus_button.call_deferred(_roam)


## Fixed positions keep the butterfly under the same finger as ideas come
## and go. It is the actual Free time button, even with no stops chosen.
func _itinerary() -> void:
	var strip := Control.new()
	strip.custom_minimum_size.y = 96
	content.add_child(strip)
	_roam = UiStyle.story_button("")
	_roam.set_meta(&"spoken", tr("Free time"))
	_roam.pressed.connect(_start.bind(false))
	Story.place(strip, _roam, .345, 0, .31, 1)
	Story.place(_roam, Icon.Glyph.new("butterfly", 50), .065, .16, .245, .68)
	var caption := Story.caption(_roam, tr("Free time"), mini(32, roundi(27 * UiStyle.text_scale())))
	caption.anchor_left = .27
	caption.anchor_right = .97
	caption.anchor_bottom = 1.0
	for i in 2:
		var stop := Stop.new()
		stop.theme_type_variation = "StoryButton"
		stop.pressed.connect(_remove.bind(i))
		Story.place(strip, stop, .034 if i == 0 else .745, 0, .221, 1)
		_stops.append(stop)
		stop.arrow = Icon.Glyph.new("next", 40)
		Story.place(strip, stop.arrow, .268 if i == 0 else .672, .25, .06, .5)


func _remove(index: int) -> void:
	if index < _picks.size():
		var key := _picks[index]
		_toggle(key)
		# Return focus to a usable picture, even if the removed stop was done.
		if not _cards[key].disabled:
			_cards[key].grab_focus()
		else:
			_roam.grab_focus()


func _toggle(key: String) -> void:
	if key in _picks:
		_picks.erase(key)
	elif _picks.size() < 2 and not SaturdayPlan.done(key):
		_picks.append(key)
	else:
		_line.text = tr("Tap a little picture to make room.")
		for stop in _stops:
			stop.highlight_remove = true
			stop.queue_redraw()
		return
	_refresh()


func _refresh() -> void:
	_next = ""
	for key: String in _cards:
		var tile: Pick = _cards[key]
		tile.finished = SaturdayPlan.done(key)
		tile.order = _picks.find(key) + 1
		tile.disabled = tile.finished and not tile.order
		tile.set_meta(&"spoken", tile.caption + (tr(", done") if tile.finished else (", %d" % tile.order if tile.order else "")))
		tile.queue_redraw()
	for i in _stops.size():
		var stop := _stops[i]
		stop.visible = i < _picks.size()
		stop.arrow.visible = stop.visible
		if stop.visible:
			var key := _picks[i]
			var tile: Pick = _cards[key]
			stop.show_pick(tile)
			if _next.is_empty() and not tile.finished:
				_next = key
	_go.disabled = _next.is_empty()
	_go.kind = "next" if _go.disabled else _cards[_next].kind
	_go.queue_redraw()
	if _picks.is_empty():
		_line.text = tr("Pick one or two pictures, or play freely.")
	elif _next.is_empty():
		_line.text = tr("Time to explore! Tap the butterfly.")
	else:
		_line.text = tr("Tap a picture again to take it off.")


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


static func _number(canvas: Control, at: Vector2, order: int) -> void:
	canvas.draw_circle(at, 22, Color("ffdfa1"), true, -1, true)
	canvas.draw_circle(at, 19, Color("155749"), true, -1, true)
	canvas.draw_string(canvas.get_theme_font("font", "Label"), at + Vector2(-19, 9), str(order), HORIZONTAL_ALIGNMENT_CENTER, 38, 29, Color("fff2cb"))


## The same little sewn badge marks a completed picture in both rows.
static func _check_patch(canvas: Control, at: Vector2) -> void:
	canvas.draw_circle(at, 23, Color("ffdd95"), true, -1, true)
	canvas.draw_circle(at, 21, Color("236247"), true, -1, true)
	Icon.dashes(canvas, at, 17.8, 16, .64, [Color("ffe2a1")], 1.6)
	canvas.draw_polyline(PackedVector2Array([at + Vector2(-10, 0), at + Vector2(-3, 7), at + Vector2(10, -8)]), Color("fff9e5"), 5, true)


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
			SaturdayPanel._number(self, Vector2(37, 37), order)
		if finished:
			SaturdayPanel._check_patch(self, Vector2(size.x - 39, 39))


class Stop extends Button:
	var arrow: Icon.Glyph
	var kind := ""
	var order := 0
	var finished := false
	var highlight_remove := false

	func show_pick(tile: Pick) -> void:
		kind = tile.kind
		order = tile.order
		finished = tile.finished
		highlight_remove = false
		tooltip_text = tr("Take off %s") % tile.caption
		set_meta(&"spoken", tooltip_text)
		queue_redraw()

	func _draw() -> void:
		if kind.is_empty():
			return
		var center := size * .5
		var at := Vector2(39, center.y)
		if finished:
			SaturdayPanel._check_patch(self, at)
		else:
			SaturdayPanel._number(self, at, order)
		Icon.draw(self, kind, Rect2(center - Vector2(34, 34), Vector2(68, 68)))
		var cut := Vector2(size.x - 36, center.y)
		draw_circle(cut, 19 if highlight_remove else 15, Color("b14e28") if highlight_remove else Color("825537"), true, -1, true)
		for y: float in [-6, 6]:
			draw_line(cut - Vector2(6, y), cut + Vector2(6, y), Color("fff5df"), 3.2, true)
