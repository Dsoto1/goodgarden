extends ModalPanel
## Browse the same sixteen cloth covers from either side of the Atrium.
## Four at a time so a child never has to scroll or tap a tiny tray.
const Paint := preload("res://scripts/activity/story_paint.gd")
const PER_PAGE := 4
var _items: Array
var _page := 0
var _grid := GridContainer.new()
var _title: Label
var _table: Vector3


func browse(shelf: String, table: Vector3) -> void:
	_table = table
	_items = Content.get_world("atrium_shelf").items
	painted_page(930, "desk")
	content.add_theme_constant_override("separation", 8)
	_title = heading(tr("Choose a story"), "bible")
	_grid.columns = 2
	_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_grid.add_theme_constant_override("h_separation", 14)
	_grid.add_theme_constant_override("v_separation", 10)
	content.add_child(_grid)
	var row := add_buttons([])
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var back := UiStyle.story_button(tr("Back"), false, "back")
	back.pressed.connect(func() -> void: _turn(_page - 1))
	row.add_child(back)
	var done := UiStyle.story_button(tr("Put away"), false, "yes")
	done.pressed.connect(close)
	row.add_child(done)
	var more := UiStyle.story_button(tr("More"), true, "next")
	more.pressed.connect(func() -> void: _turn(_page + 1))
	row.add_child(more)
	for i in _items.size():
		if _items[i].shelf == shelf:
			_turn(i / PER_PAGE)
			return


func _turn(page: int) -> void:
	var total := ceili(float(_items.size()) / PER_PAGE)
	_page = posmod(page, total)
	_title.text = tr("Choose a story") + "     %d / %d" % [_page + 1, total]
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	for i in range(_page * PER_PAGE, mini((_page + 1) * PER_PAGE, _items.size())):
		var id: String = _items[i].activity
		var story := Content.get_activity(id)
		var pick := UiStyle.story_button("", true)
		pick.custom_minimum_size = Vector2(396, 216)
		pick.set_meta(&"spoken", tr(story.title))
		pick.pressed.connect(_choose.bind(id))
		_grid.add_child(pick)
		# The painting and its live caption form one big tap target. A
		# tight crop keeps faces large and saves four little scene redraws.
		var art := TextureRect.new()
		var picture := Paint.illustration(id)
		if picture:
			var height := picture.region.size.x * 149.0 / 370.0
			var top: float = {"calming_storm": 0.0, "fishers": 0.0, "zacchaeus": 0.02, "nativity": 0.69, "lost_sheep": 0.0, "jesus_and_children": 0.14, "good_shepherd": 0.1, "leaven": 0.06, "forgiving_father": 0.02}.get(id, 0.4)
			picture.region.position.y += (picture.region.size.y - height) * top
			picture.region.size.y = height
		art.texture = picture
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.position = Vector2(13, 11)
		art.size = Vector2(370, 149)
		pick.add_child(art)
		var caption := UiStyle.label(tr(story.title))
		caption.autowrap_mode = TextServer.AUTOWRAP_OFF
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caption.position = Vector2(10, 158)
		caption.size = Vector2(376, 50)
		caption.add_theme_color_override("font_color", Color("fff3cb"))
		var points := roundi(29 * UiStyle.text_scale())
		while points > 20 and UiStyle.font().get_string_size(caption.text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > 370:
			points -= 1
		caption.add_theme_font_size_override("font_size", points)
		pick.add_child(caption)
	_focus_button.call_deferred(_grid.get_child(0))


func _choose(id: String) -> void:
	close()
	get_tree().call_group("main", "start_activity_here", id, _table)
