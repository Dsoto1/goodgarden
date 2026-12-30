extends Control
## The bedroom looking glass. All edits belong to a draft, including on the
## title screen. Only the green button can replace the saved gardener.

signal accepted(choices: Dictionary)
signal closed

const Profile := preload("res://scripts/child_profile.gd")
const Portrait := preload("res://scripts/ui/gardener_portrait.gd")
const CHOICES_PICTURE := "res://assets/gardener_choices.png"
const GLASS := "res://assets/looking_glass.svg"
const TABS := ["Me", "Hair", "Face", "Clothes", "Extras"]
const NAMES := ["Poppy", "Pip", "Robin", "Fern"]
const COLOURS := {
	"skin_peach": "Peach", "skin_1": "Sand", "skin_2": "Tan", "skin_umber": "Amber",
	"skin_3": "Brown", "skin_deep": "Deep brown", "skin_4": "Warm sand",
	"iris_brown": "Brown", "iris_hazel": "Hazel", "iris_green": "Green", "iris_blue": "Blue", "iris_grey": "Grey",
	"hair_blond": "Blonde", "hair_dirty_blond": "Dirty blonde", "hair_brown": "Brunette",
	"hair_red": "Red", "hair_dark": "Dark brown", "hair_black": "Black",
	"cloth_cream": "Cream", "cloth_red": "Red", "cloth_gold": "Yellow", "cloth_green": "Green",
	"cloth_blue": "Blue", "cloth_purple": "Purple", "cloth_brown": "Brown", "cloth_tan": "Tan", "shoe": "Brown",
}
const STYLE_NAMES := {
	"long": "Long waves", "braid": "Braids", "pigtails": "Pigtails", "bob": "Bob", "bun": "Bun",
	"curly": "Curls", "puffs": "Puffs", "tousled": "Tousled", "cropped": "Short",
	"play": "Play shirt", "dress": "Dress", "explorer": "Explorer", "overalls": "Overalls",
	"": "None", "bow": "Bow", "crown": "Daisy crown", "straw": "Straw hat", "cap": "Blue cap", "scarf": "Red scarf",
	"bobble": "Warm red hat",
}
const GREEN := Color("265747")
const HONEY := Color("d7ac6a")
const CREAM := Color("fff8e6")
const SELECTED := Color("d8ebce")
## The order in tools/gardener_choices.gd, within each row use CHOICES.
const PICTURES := {"gender": 0, "hair_style": 2, "hat": 11, "outfit": 17}
const BOBBLE_PICTURE := 21 # came later than the rest
var draft: Dictionary
var preview := Portrait.new()
var _new := false
var _setup := CheckButton.new()
var _level_button: Button
var _starting_level := ""
var _default_level := "younger"
var _changed := {}
var _page := 0
var _mirror := Control.new()
var _paper := PanelContainer.new()
var _name_input := LineEdit.new()
var _pages: Array[VBoxContainer] = []
var _later := {} # page -> what puts its choices there: see _fill
var _rest := 3 # frames: the mirror itself comes first
var _tabs: Array[Button] = []
var _options := {}
var _colour_labels := {}
var _next: Button
var _zoom: Button
var _scroll := preload("res://scripts/ui/page_scroll.gd").new()
var _ended := false
var _holding := false # the garden's picture is asleep for this
var _large := false
var _pictures: Texture2D
var _boxes := {}


## Who looks out of the glass before a new garden is begun.
static func newcomer() -> Dictionary:
	return Profile.defaults().merged({"gender": "girl", "hair_style": "braid", "hair": "hair_red",
			"outfit": "dress", "pants": "cloth_blue", "eyes": "iris_green", "freckles": true}, true)


func open(new_garden: bool, slot := 0) -> void:
	name = "MyGardener"
	_new = new_garden
	# Match the first garden's legacy preference and siblings' own default.
	if _new and slot <= 1 and Settings.device_value("work_level") in LearningRecord.LEVELS:
		_default_level = Settings.device_value("work_level")
	draft = newcomer() if _new else Profile.read()
	_large = UiStyle.text_scale() > 1.25
	_pictures = load(CHOICES_PICTURE)
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	GameState.push_mode(GameState.Mode.MENU)
	# The room fills the screen: nothing behind it needs drawing meanwhile.
	if not get_viewport().disable_3d:
		get_viewport().disable_3d = true
		_holding = true
	_build_mirror()
	_build_book()
	resized.connect(_arrange)
	_arrange()
	_sync()
	_show_page(0)
	preview.show_child(draft, true)
	_tabs[0].call_deferred("grab_focus")
	AudioService.play("page")
	AudioService.narrate(tr("Who’s in the mirror? Choose your look. You can pick a pretend name, or leave it blank."))


func _build_mirror() -> void:
	add_child(_mirror)
	_mirror.size = Vector2(540, 704)
	var art := TextureRect.new()
	art.texture = load(GLASS)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.mouse_filter = MOUSE_FILTER_IGNORE
	_mirror.add_child(art)
	art.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_mirror.add_child(preview)
	preview.position = Vector2(70, 68)
	preview.size = Vector2(400, 500)
	var controls := HBoxContainer.new()
	_mirror.add_child(controls)
	controls.position = Vector2(84, 589)
	controls.size = Vector2(372, 66)
	controls.add_theme_constant_override("separation", 14)
	var turn := _button(tr("Turn"), true)
	turn.pressed.connect(preview.turn)
	controls.add_child(turn)
	_zoom = _button(tr("Closer"), true)
	_zoom.pressed.connect(func() -> void: _set_zoom(not preview.close_up))
	controls.add_child(_zoom)


func _build_book() -> void:
	add_child(_paper)
	var paper := UiStyle.card(Color("fff2d5"), 28)
	paper.border_color = HONEY
	paper.set_border_width_all(4)
	paper.set_content_margin_all(26)
	paper.content_margin_top = 13
	paper.content_margin_bottom = 13
	_paper.add_theme_stylebox_override("panel", paper)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	_paper.add_child(col)
	var head := _row(col)
	var title := _label(tr("My gardener"), 46)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	head.add_child(title)
	var surprise := _button(tr("Surprise me"))
	surprise.size_flags_horizontal = SIZE_SHRINK_END
	surprise.size_flags_vertical = SIZE_SHRINK_CENTER
	surprise.pressed.connect(_mix)
	head.add_child(surprise)
	var tabs := _row(col, 6)
	for i in TABS.size():
		var tab := _button(tr(TABS[i]), true)
		tabs.add_child(tab)
		tab.toggle_mode = true
		tab.pressed.connect(_show_page.bind(i))
		_tabs.append(tab)
	col.add_child(_scroll)
	_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	var book := VBoxContainer.new()
	book.size_flags_horizontal = SIZE_EXPAND_FILL
	book.size_flags_vertical = SIZE_EXPAND_FILL
	_scroll.add_child(book)
	for i in TABS.size():
		var page := VBoxContainer.new()
		page.size_flags_vertical = SIZE_EXPAND_FILL
		page.alignment = BoxContainer.ALIGNMENT_CENTER
		var gap := 4 if i == 0 else (6 if i in [3, 4] or _large else 10)
		page.add_theme_constant_override("separation", 4 if i == 4 and _large else gap)
		page.name = TABS[i]
		book.add_child(page)
		_pages.append(page)
	_build_me(_pages[0])
	_later = {1: _build_hair, 2: _build_face, 3: _build_clothes, 4: _build_extras}
	var line := ColorRect.new()
	line.color = Color("dfc398")
	line.custom_minimum_size.y = 2
	col.add_child(line)
	var footer := _row(col)
	var cancel := _button(tr("Go back"))
	cancel.pressed.connect(close)
	footer.add_child(cancel)
	footer.add_spacer(false)
	_next = _button(tr("Next"))
	_next.pressed.connect(func() -> void:
		_show_page(_page + 1)
		_tabs[_page].grab_focus())
	footer.add_child(_next)
	var yes := UiStyle.button(tr("Begin my garden") if _new else tr("Keep this look"), true, "yes")
	yes.name = "Keep"
	yes.add_theme_font_size_override("font_size", _font(27))
	yes.pressed.connect(_accept)
	footer.add_child(yes)


func _build_hair(page: VBoxContainer) -> void:
	_add_swatches(page, tr("Hair color"), "hair")
	_add_grid(page, tr("Hairstyle"), "hair_style", 3)


func _build_face(page: VBoxContainer) -> void:
	_add_swatches(page, tr("Skin tone"), "skin")
	_add_swatches(page, tr("Eyes"), "eyes")
	_add_grid(page, tr("Freckles"), "freckles", 2)


func _build_clothes(page: VBoxContainer) -> void:
	_add_grid(page, tr("Outfit"), "outfit", 4)
	_add_swatches(page, tr("Shirt"), "shirt")
	var bottoms := _row(page, 22)
	for k: String in ["pants", "shoes"]:
		var side := VBoxContainer.new()
		side.size_flags_horizontal = SIZE_EXPAND_FILL
		bottoms.add_child(side)
		_add_swatches(side, tr("Skirt or pants") if k == "pants" else tr("Shoes"), k, false)


func _build_extras(page: VBoxContainer) -> void:
	_add_grid(page, tr("Headwear"), "hat", 3)
	_add_grid(page, tr("Glasses"), "glasses", 2)
	_add_swatches(page, tr("Backpack"), "backpack")


## Only the first page is there when the mirror opens. The others are laid out
## in the frames after it, one at a time, or when their tab is touched sooner.
func _fill(index: int) -> void:
	if _later.has(index):
		var build: Callable = _later[index]
		_later.erase(index)
		build.call(_pages[index])
		_sync()


func _process(_delta: float) -> void:
	_rest -= 1
	if _rest > 0:
		return
	_rest = 2
	if _later.is_empty() or _ended:
		set_process(false)
	else:
		_fill(_later.keys()[0])


func _build_me(page: VBoxContainer) -> void:
	var group := _row(page, 14)
	for gender: String in Profile.CHOICES.gender:
		var choose := _option("gender", gender, tr("Girl") if gender == "girl" else tr("Boy"))
		choose.custom_minimum_size.y = 78
		choose.add_theme_font_size_override("font_size", _font(33))
		group.add_child(choose)
	var name_line := _row(page)
	name_line.add_child(_label(tr("My village name"), 30))
	name_line.add_spacer(false)
	var privacy := _label(tr("Only saved in this garden."), 21)
	privacy.add_theme_color_override("font_color", Color("705439"))
	name_line.add_child(privacy)
	_name_input.name = "Nickname"
	_name_input.placeholder_text = tr("A pretend name, if you like")
	_name_input.text = draft.name
	_name_input.max_length = Profile.MAX_NAME
	_name_input.clear_button_enabled = true
	_name_input.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT
	_name_input.custom_minimum_size.y = 62
	_name_input.add_theme_font_size_override("font_size", _font(29))
	_name_input.add_theme_color_override("font_color", GREEN)
	_name_input.add_theme_color_override("caret_color", GREEN)
	_name_input.add_theme_color_override("font_placeholder_color", Color("766754"))
	_name_input.add_theme_stylebox_override("normal", _box(Color("fffef7"), HONEY))
	_name_input.add_theme_stylebox_override("focus", _box(Color.TRANSPARENT, GREEN))
	_name_input.text_changed.connect(func(value: String) -> void:
		draft.name = Profile.clean(value)
		# Show exactly what can be saved. Keep an unfinished hyphen or
		# apostrophe while the child is still typing their nickname.
		var typed: String = draft.name
		if not typed.is_empty() and value.right(1) in ["-", "’", "'"]:
			typed += value.right(1)
		if value != typed:
			var caret := _name_input.caret_column
			_name_input.text = typed
			_name_input.caret_column = mini(caret, typed.length())
		_sync())
	_name_input.focus_exited.connect(func() -> void: _name_input.text = draft.name)
	_name_input.text_submitted.connect(func(_value: String) -> void:
		_name_input.text = draft.name
		_next.grab_focus())
	page.add_child(_name_input)
	_setup.name = "FamilySetup"
	_setup.text = tr("Set up family with a grown-up")
	_setup.custom_minimum_size.y = 55
	_setup.add_theme_font_size_override("font_size", _font(24))
	var ideas := _row(page)
	for idea: String in NAMES:
		ideas.add_child(_option("name", idea, idea))
	if _new:
		_level_button = UiStyle.story_button("", false, "lock")
		_level_button.name = "LearningLevel"
		_level_button.custom_minimum_size.y = 62
		_level_button.add_theme_font_size_override("font_size", _font(26))
		_level_button.pressed.connect(_ask_parent)
		page.add_child(_level_button)
		_show_level(_default_level)
	page.add_child(_setup)


func _show_level(id: String) -> void:
	_level_button.text = tr("Learning level · %s") % tr(LearningRecord.LEVEL_NAMES[id][0])


func _ask_parent() -> void:
	var gate := ParentPanel.new()
	add_child(gate)
	gate.show_gate(tr("Choose a learning level for this garden."), choose_level)


## Main can open this directly immediately after a grown-up passes the
## Add a gardener or Restart gate. Reopening it always needs the gate.
func choose_level() -> void:
	if not _new or _ended:
		return
	var page := preload("res://scripts/ui/starting_level.gd").new()
	add_child(page)
	page.chosen.connect(func(id: String) -> void:
		_starting_level = id
		_show_level(id))
	page.closed.connect(_level_button.grab_focus)
	page.show_levels(_default_level if _starting_level.is_empty() else _starting_level)


func _add_grid(page: VBoxContainer, title: String, key: String, columns: int) -> void:
	page.add_child(_label(title, 28))
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 9)
	grid.add_theme_constant_override("v_separation", 9)
	page.add_child(grid)
	for value: Variant in Profile.offered(key, _new):
		var caption := tr("Yes") if value is bool and value else tr("No")
		if value is String:
			caption = tr(STYLE_NAMES[value])
		var item := _option(key, value, caption)
		if value is bool:
			item.set_meta("spoken", title + ". " + caption)
		grid.add_child(item)


func _add_swatches(page: VBoxContainer, title: String, key: String, show_label := true) -> void:
	var line := _row(page)
	line.add_child(_label(title, 28))
	if show_label:
		line.add_spacer(false)
		var caption := _label("", 25)
		caption.add_theme_color_override("font_color", Color("825138"))
		line.add_child(caption)
		_colour_labels[key] = caption
	var row := _row(page, 6)
	for id: String in Profile.CHOICES[key]:
		var b := Swatch.new()
		b.paint = Palette.color(id) if id else Color.TRANSPARENT
		b.toggle_mode = true
		b.flat = true
		b.custom_minimum_size = Vector2(54, 62)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		var label := tr(COLOURS.get(id, "None"))
		b.set_meta("spoken", title + ". " + label)
		b.tooltip_text = label
		b.pressed.connect(_select.bind(key, id))
		b.toggled.connect(func(_on: bool) -> void: b.queue_redraw())
		row.add_child(b)
		_remember(key, id, b)


func _option(key: String, value: Variant, caption: String) -> Button:
	var b := _button(caption)
	if PICTURES.has(key):
		var i: int = PICTURES[key] + Profile.CHOICES[key].find(value) if str(value) != "bobble" else BOBBLE_PICTURE
		var piece := AtlasTexture.new()
		piece.atlas = _pictures
		piece.region = Rect2(i % 7 * 144, floori(i / 7.0) * 144, 144, 144)
		piece.filter_clip = true
		b.icon = piece
		b.add_theme_constant_override("icon_max_width", 68 if key == "gender" else 42)
		b.add_theme_constant_override("h_separation", 4)
		if key == "outfit":
			b.add_theme_constant_override("icon_max_width", 35)
			b.add_theme_font_size_override("font_size", 22 if not _large else 24)
			b.add_theme_constant_override("h_separation", 0)
		elif key != "gender" and _large:
			b.add_theme_font_size_override("font_size", 27)
	b.toggle_mode = true
	b.pressed.connect(_select.bind(key, value))
	_remember(key, value, b)
	return b


func _remember(key: String, value: Variant, b: Button) -> void:
	if not _options.has(key):
		_options[key] = {}
	_options[key][value] = b


func _select(key: String, value: Variant) -> void:
	if _ended:
		return
	if key == "name":
		draft.name = Profile.clean(value)
		_name_input.text = draft.name
	elif key == "gender":
		# Offer a starting silhouette without losing any deliberate choices.
		if _new and draft.gender != value:
			var girl: bool = value == "girl"
			if not _changed.has("hair_style"):
				draft.hair_style = "braid" if girl else "tousled"
			if not _changed.has("outfit"):
				draft.outfit = "dress" if girl else "explorer"
			if not _changed.has("pants"):
				draft.pants = "cloth_blue" if girl else "cloth_brown"
		draft.gender = value
	else:
		draft[key] = value
		_changed[key] = true
	if key != "name":
		preview.show_child(draft, key == "gender")
		if key == "backpack":
			_set_zoom(false)
			if value:
				preview.show_back()
			else:
				preview.face_front()
		else:
			preview.face_front()
	_sync()
	AudioService.play("place")


func _mix() -> void:
	for key: String in Profile.CHOICES:
		if key != "gender":
			draft[key] = Profile.offered(key, _new).pick_random()
			_changed[key] = true
	preview.face_front()
	preview.show_child(draft, true)
	_sync()
	AudioService.play("pet")


func _sync() -> void:
	for key: String in _options:
		for value: Variant in _options[key]:
			var button: Button = _options[key][value]
			button.button_pressed = draft[key] == value
	for key: String in _colour_labels:
		_colour_labels[key].text = tr(COLOURS.get(draft[key], "None"))


func _show_page(index: int) -> void:
	_fill(index)
	_page = index
	for i in TABS.size():
		_tabs[i].button_pressed = i == _page
		_pages[i].visible = i == _page
	_next.visible = _page < TABS.size() - 1
	_scroll.scroll_vertical = 0
	preview.face_front()
	_set_zoom(index in [1, 2])


func _set_zoom(enabled: bool) -> void:
	preview.close_up = enabled
	_zoom.text = tr("Full view") if enabled else tr("Closer")


func _accept() -> void:
	if _ended:
		return
	draft.name = Profile.clean(_name_input.text)
	close()
	var choices := draft.duplicate()
	if _setup.button_pressed:
		choices.setup_family = true
	if _new and not _starting_level.is_empty():
		choices.work_level = _starting_level
	accepted.emit(choices)


func close() -> void:
	if _ended:
		return
	_ended = true
	_let_go()
	hide()
	GameState.pop_mode(GameState.Mode.MENU)
	AudioService.stop_narration()
	closed.emit()
	queue_free()


func _exit_tree() -> void:
	_let_go()


func _let_go() -> void:
	if _holding:
		get_viewport().disable_3d = false
		_holding = false


func _unhandled_input(event: InputEvent) -> void:
	if not _ended and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause")):
		close()
		get_viewport().set_input_as_handled()


func _arrange() -> void:
	var tall := size.y > size.x * 0.87
	var span := minf(size.x, 1630.0)
	var left := (size.x - span) * 0.5
	var space := span * 0.435
	var room := Rect2(left, 0, space, size.y)
	var book := Rect2(left + space, 20, span - space - 42, size.y - 40)
	if tall:
		var top := minf(size.y - 694, size.y * 0.53)
		room = Rect2(0, 0, size.x, top)
		book = Rect2(size.x * 0.08, top, size.x * 0.84, size.y - top - 38)
	var factor := minf(room.size.x / 540.0, room.size.y / 704.0)
	_mirror.scale = Vector2.ONE * factor
	_mirror.position = room.get_center() - _mirror.size * 0.5 * factor
	_paper.size = book.size
	_paper.position = book.position
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("204945"))
	for i in range(0, int(size.x) + 98, 98):
		draw_rect(Rect2(i, 0, 48, size.y), Color("264f49"))
		for j in range(0, int(size.y), 97):
			for p in [Vector2(i + 24, j + 24), Vector2(i + 73, j + 73)]:
				var tone := Color("497066")
				draw_line(p + Vector2.UP * 6, p + Vector2.DOWN * 7, tone, 1.8, true)
				draw_line(p, p + Vector2(-6, -5), tone, 2.5, true)
				draw_line(p, p + Vector2(6, -5), tone, 2.5, true)
				draw_circle(p + Vector2.UP * 8, 2.5, tone, true, -1, true)
	var ledge := size.y * 0.82
	draw_rect(Rect2(0, ledge, size.x, size.y - ledge), Color("6d4234"))
	draw_line(Vector2(0, ledge), Vector2(size.x, ledge), Color("bd7c42"), 9)
	draw_line(Vector2(0, ledge - 5), Vector2(size.x, ledge - 5), Color("ebbb6e"), 3)
	for i in range(0, 5):
		var y := ledge + i * 33
		draw_line(Vector2(0, y + 14), Vector2(size.x, y + 14), Color("57362c"), 2)


func _button(caption: String, solid := false) -> Button:
	var b := Button.new()
	b.text = caption
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(58, 57)
	b.add_theme_font_size_override("font_size", _font(25))
	b.add_theme_stylebox_override("normal", _box(CREAM, HONEY))
	b.add_theme_stylebox_override("hover", _box(Color("fffef5"), Color("b28b4f")))
	var chosen := _box(GREEN if solid else SELECTED, GREEN)
	b.add_theme_stylebox_override("pressed", chosen)
	b.add_theme_stylebox_override("hover_pressed", chosen)
	for state: String in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, CREAM if solid and "pressed" in state else GREEN)
	return b


func _label(caption: String, pixels: int) -> Label:
	var words := Label.new()
	words.text = caption
	words.add_theme_font_size_override("font_size", _font(pixels))
	words.add_theme_color_override("font_color", GREEN)
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return words


func _font(pixels: int) -> int:
	return roundi(pixels * minf(UiStyle.text_scale(), 1.25))


func _row(parent: Control, gap := 12) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", gap)
	parent.add_child(row)
	return row


## The same one for everything that looks the same.
func _box(fill: Color, edge: Color) -> StyleBoxFlat:
	if _boxes.has([fill, edge]):
		return _boxes[[fill, edge]]
	var s := StyleBoxFlat.new()
	_boxes[[fill, edge]] = s
	s.bg_color = fill
	s.set_corner_radius_all(12)
	s.border_color = edge
	s.set_border_width_all(2)
	s.set_content_margin_all(7)
	s.content_margin_left = 11
	s.content_margin_right = 11
	return s


class Swatch extends Button:
	var paint: Color

	func _draw() -> void:
		var p := size * 0.5
		var r := minf(24, p.x - 5)
		if is_hovered() or button_pressed:
			draw_circle(p, r + 5, Color("265747"), false, 3, true)
		draw_circle(p, r, paint if paint.a else Color("fff8e6"), true, -1, true)
		draw_circle(p, r, Color("815c3c"), false, 1.4, true)
		if not paint.a:
			draw_line(p + Vector2(-14, 14), p + Vector2(14, -14), Color("aa6143"), 3, true)
		if button_pressed:
			var ink := Color("254331") if paint.get_luminance() > 0.54 else Color.WHITE
			draw_polyline(PackedVector2Array([p + Vector2(-10, 0), p + Vector2(-3, 7), p + Vector2(11, -8)]), ink, 4.0, true)
