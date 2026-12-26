extends ScrollContainer
## When a page overflows, the ends of the native scrollbar become big
## illustrated page buttons. The whole strip still takes drags and wheel
## events, without another focus stop or a layer over the page's items.
##
## A swipe may begin anywhere on the page, on a card or a button too. Only
## what a finger moves itself (a slider, a line to type in) keeps it.

const WIDTH := 80
const END := 78
## How far a finger moves before it is a swipe. A small one wobbles while it
## presses a button, and that is still a tap.
const SWIPE := 10
const SWIPE_ON_BUTTON := 22
static var _blanks := {}
var _edge := 0
var _rail: VScrollBar


## `plain`, for the grown-ups' pages: the same swipes with a slim bar, and
## without the painted ends.
func _init(plain := false) -> void:
	horizontal_scroll_mode = SCROLL_MODE_DISABLED
	follow_focus = true
	scroll_deadzone = SWIPE
	_rail = get_v_scroll_bar()
	_rail.changed.connect(_set_step)
	if plain:
		for state in ["scroll", "scroll_focus", "grabber", "grabber_highlight", "grabber_pressed"]:
			var slim := StyleBoxFlat.new()
			slim.bg_color = Color("e6ebe9") if state.begins_with("scroll") else Color("98a6a0")
			slim.set_corner_radius_all(4)
			slim.content_margin_left = 4
			slim.content_margin_right = 4
			_rail.add_theme_stylebox_override(state, slim)
		return
	_rail.draw.connect(_draw_ends)
	resized.connect(_size_ends)
	for state in ["scroll", "scroll_focus", "grabber", "grabber_highlight", "grabber_pressed"]:
		var track: bool = state.begins_with("scroll")
		var paint := StyleBoxFlat.new()
		paint.bg_color = Color("ead0a2") if track else Color("b57333" if state == "grabber" else "935024")
		paint.set_corner_radius_all(12)
		paint.content_margin_top = 0 if track else 18
		paint.content_margin_bottom = paint.content_margin_top
		# Narrow the paint without narrowing the touch target.
		paint.expand_margin_left = -28 if track else -22
		paint.expand_margin_right = paint.expand_margin_left
		_rail.add_theme_stylebox_override(state, paint)
	_size_ends()


## Before the page hears of the finger: whatever it is on lets the page
## have it as well.
func _input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and is_visible_in_tree()):
		return
	var over: Node = get_viewport().gui_get_hovered_control()
	if over == null or not is_ancestor_of(over) or over == _rail:
		return
	scroll_deadzone = SWIPE
	while over != self:
		if over is Range or over is LineEdit or over is TextEdit or over is OptionButton or over.has_method(&"_gui_input"):
			return
		if over is BaseButton:
			scroll_deadzone = SWIPE_ON_BUTTON
		if over is Control and over.mouse_filter == MOUSE_FILTER_STOP:
			over.mouse_filter = MOUSE_FILTER_PASS
		over = over.get_parent()


func _set_step() -> void:
	# Keep a little of the previous page in view for context.
	_rail.custom_step = maxf(_rail.page * .70, _rail.page - 128)


func _size_ends() -> void:
	var edge := END if size.y >= 226 else clampi(int((size.y - 42) / 2), 18, 60)
	if edge == _edge:
		return
	_edge = edge
	# Use the scrollbar's own increment/decrement hit regions. Their art
	# is drawn below so it can change at either end of the list.
	if not _blanks.has(edge):
		var image := Image.create(WIDTH, edge, false, Image.FORMAT_RGBA8)
		image.fill(Color.TRANSPARENT)
		_blanks[edge] = ImageTexture.create_from_image(image)
	for end in ["increment", "decrement"]:
		for state in ["", "_highlight", "_pressed"]:
			_rail.add_theme_icon_override(end + state, _blanks[edge])
	_set_step()


func _draw_ends() -> void:
	for down in [false, true]:
		var active: bool = _rail.value + _rail.page < _rail.max_value - .5 if down else _rail.value > .5
		var rect := Rect2(2, _rail.size.y - _edge if down else 0, WIDTH - 4, _edge)
		var box := get_theme_stylebox("normal", "PrimaryButton" if active else "StoryButton")
		_rail.draw_style_box(box, rect)
		var ink := Color("fff3c4") if active else Color("987855")
		var mid := rect.get_center()
		var sign_y := 1.0 if down else -1.0
		if _edge == END:
			mid.y += 14 * sign_y
			var font := UiStyle.font()
			var words := tr("More") if down else tr("Up")
			var baseline := rect.get_center().y - 11 * sign_y + font.get_ascent(22) - font.get_height(22) * .5
			_rail.draw_string(font, Vector2(rect.position.x, baseline), words, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 22, ink)
		var tip := minf(6.5, _edge * .14) * sign_y
		_rail.draw_polyline(PackedVector2Array([mid + Vector2(-13,-tip), mid + Vector2(0,tip), mid + Vector2(13,-tip)]), ink, 6, true)
