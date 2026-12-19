extends ModalPanel
## Browse the same sixteen cloth covers from either side of the Atrium.
## Four at a time so a child never has to scroll or tap a tiny tray.
const Cover := preload("res://scripts/activity/story_cover.gd")
const PER_PAGE := 4
var _items: Array
var _page := 0
var _grid := GridContainer.new()
var _title := Label.new()
var _table: Vector3


func browse(shelf: String, table: Vector3) -> void:
	_table = table
	_items = Content.get_world("atrium_shelf").items
	open(910)
	preload("res://scripts/ui/board_backdrop.gd").new().place_behind(self)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_title)
	_grid.columns = 2
	_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_grid.add_theme_constant_override("h_separation", 14)
	_grid.add_theme_constant_override("v_separation", 10)
	content.add_child(_grid)
	var row := add_buttons([])
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var back := UiStyle.button(tr("Back"), false, "back")
	back.pressed.connect(func() -> void: _turn(_page - 1))
	row.add_child(back)
	var done := UiStyle.button(tr("Put away"), false, "yes")
	done.pressed.connect(close)
	row.add_child(done)
	var more := UiStyle.button(tr("More"), true, "next")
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
		var pick := UiStyle.button("")
		pick.custom_minimum_size = Vector2(404, 224)
		pick.set_meta(&"spoken", tr(story.title))
		pick.pressed.connect(_choose.bind(id))
		_grid.add_child(pick)
		var art := Cover.new()
		pick.add_child(art)
		art.setup(story)
		art.scale = Vector2.ONE * 0.4
		art.position = Vector2(2, 0)
	_focus_button.call_deferred(_grid.get_child(0))


func _choose(id: String) -> void:
	close()
	get_tree().call_group("main", "start_activity_here", id, _table)
