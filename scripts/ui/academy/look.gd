extends RefCounted
## How the grown-ups' pages look: a plain desk to work at. White cards on a
## light ground, one green for what matters, a clear sans-serif, no pictures
## on buttons. The storybook is for the child; nothing in here is painted.
##
## Everything stands in one theme, so pages that were made for the storybook
## (family_setup.gd, parent_letters.gd, voice_picker.gd) take it on by
## themselves. `plain` in it tells Icon.IconButton to leave its picture out.
## The lettering is the one the engine brings along (Open Sans), so it adds
## nothing to the download.

const GROUND := Color("f3f5f4")
const PAPER := Color("ffffff")
const LINE := Color("dbe1de")
const EDGE := Color("aebab5") # around whatever can be tapped or written in
const INK := Color("1f2a27")
const QUIET := Color("55625e")
const GREEN := Color("1b5e50")
const SOFT := Color("9cc9bb") # begun, beside GREEN
const TINT := Color("e2f0eb")
const SIDE := Color("17423a")
const NOTICE := Color("fff4d6")
const TOUCH := 56 # units: 44 points on a tablet

static var _plain: Font
static var _strong: Font


## The grown-ups' own text size. A young reader's larger letters are for the
## child's pages and don't count here.
static func scale() -> float:
	return clampf(float(Settings.get_value("text_scale")), 0.9, UiStyle.MAX_TEXT)


## Letters so large that things stand under each other instead of beside.
static func roomy() -> bool:
	return scale() > 1.25


static func points(size: int) -> int:
	return roundi(size * scale())


static func font(strong := false) -> Font:
	if _plain == null:
		_strong = _weight(0.0)
		_plain = _weight(-0.35) # what the engine brings is a semibold
	return _strong if strong else _plain


static func _weight(more: float) -> Font:
	var v := FontVariation.new()
	v.base_font = ThemeDB.fallback_font
	v.variation_embolden = more
	v.fallbacks = [load(UiStyle.MARKS_PATH) as Font]
	return v


## In a class of its own because the drawn pieces below need it too: an inner
## class can't call the outer script.
class Flat:
	static func box(fill: Color, edge := Color.TRANSPARENT, radius := 8, across := 16, down := 10) -> StyleBoxFlat:
		var s := StyleBoxFlat.new()
		s.bg_color = fill
		s.border_color = edge
		s.set_border_width_all(0 if edge.a == 0.0 else 1)
		s.set_corner_radius_all(radius)
		s.content_margin_left = across
		s.content_margin_right = across
		s.content_margin_top = down
		s.content_margin_bottom = down
		return s


static func box(fill: Color, edge := Color.TRANSPARENT, radius := 8, across := 16, down := 10) -> StyleBoxFlat:
	return Flat.box(fill, edge, radius, across, down)


static func card(fill := PAPER) -> StyleBoxFlat:
	return box(fill, LINE, 10, 20, 16)


## A line of a list: only a hairline parts it from the next.
static func line() -> StyleBoxFlat:
	var s := box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 20, 8)
	s.border_color = LINE
	s.border_width_bottom = 1
	return s


static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = points(20)
	t.set_constant("plain", "Button", 1)
	t.set_color("font_color", "Label", INK)
	for kind: Array in [["SmallLabel", 18, false], ["PromptLabel", 21, true], ["HeadingLabel", 30, true], ["TitleLabel", 34, true], ["LetterLabel", 20, false]]:
		t.set_type_variation(kind[0], "Label")
		t.set_font_size("font_size", kind[0], points(kind[1]))
		t.set_font("font", kind[0], font(kind[2]))
		t.set_color("font_color", kind[0], QUIET if kind[0] == "SmallLabel" else INK)
	_buttons(t)
	for gap: String in ["h_separation", "v_separation"]:
		t.set_constant(gap, "HFlowContainer", 8)
	t.set_stylebox("panel", "PanelContainer", card())
	t.set_stylebox("panel", "Panel", card())

	var written := box(PAPER, EDGE, 8, 14, 10)
	var writing := box(PAPER, GREEN, 8, 14, 10)
	writing.set_border_width_all(2)
	t.set_stylebox("normal", "LineEdit", written)
	t.set_stylebox("read_only", "LineEdit", box(GROUND, LINE, 8, 14, 10))
	t.set_stylebox("focus", "LineEdit", writing)
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("font_placeholder_color", "LineEdit", Color("6d7a75"))
	t.set_color("caret_color", "LineEdit", GREEN)
	t.set_constant("caret_width", "LineEdit", 2)
	t.set_color("selection_color", "LineEdit", Color("b9ddd2"))
	t.set_color("font_selected_color", "LineEdit", INK)

	t.set_constant("modulate_arrow", "OptionButton", 1)
	t.set_constant("arrow_margin", "OptionButton", 14)
	t.set_stylebox("panel", "PopupMenu", box(PAPER, EDGE, 8, 6, 8))
	t.set_stylebox("hover", "PopupMenu", box(TINT, Color.TRANSPARENT, 6, 8, 8))
	t.set_font_size("font_size", "PopupMenu", points(20))
	t.set_constant("v_separation", "PopupMenu", 26) # a finger's height
	t.set_constant("item_start_padding", "PopupMenu", 10)
	t.set_constant("item_end_padding", "PopupMenu", 18)
	for state: String in ["font_color", "font_hover_color"]:
		t.set_color(state, "PopupMenu", INK)

	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(state, "CheckButton", INK)
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		t.set_stylebox(state, "CheckButton", StyleBoxEmpty.new())
	t.set_icon("checked", "CheckButton", _switch(true))
	t.set_icon("unchecked", "CheckButton", _switch(false))
	return t


static func _buttons(t: Theme) -> void:
	var ring := box(Color.TRANSPARENT, GREEN, 10, 0, 0)
	ring.draw_center = false
	ring.set_border_width_all(2)
	ring.set_expand_margin_all(3)
	# kind, resting, under a finger, edge, words
	for kind: Array in [
			["Button", PAPER, Color("e8eeeb"), EDGE, INK],
			["StoryButton", PAPER, Color("e8eeeb"), EDGE, INK],
			["PrimaryButton", GREEN, Color("124538"), GREEN, PAPER],
			["QuietButton", Color.TRANSPARENT, TINT, Color.TRANSPARENT, GREEN],
			["RowButton", Color.TRANSPARENT, Color(GREEN, 0.08), Color.TRANSPARENT, GREEN],
			["ChipButton", PAPER, TINT, EDGE, INK],
			["TabButton", Color.TRANSPARENT, Color.TRANSPARENT, Color.TRANSPARENT, QUIET],
			["NavButton", Color.TRANSPARENT, Color(1, 1, 1, 0.16), Color.TRANSPARENT, Color("d5e4df")],
			["SideButton", Color(1, 1, 1, 0.08), Color(1, 1, 1, 0.16), Color(1, 1, 1, 0.35), PAPER]]:
		var name: String = kind[0]
		if name != "Button":
			t.set_type_variation(name, "Button")
		var rest := box(kind[1], kind[3])
		var held := box(kind[2], kind[3])
		var over := box((kind[1] as Color).lerp(kind[2], 0.5), kind[3])
		t.set_font("font", name, font(true))
		var held_ink: Color = kind[4]
		match name:
			"ChipButton":
				held = box(TINT, GREEN)
				held.set_border_width_all(2)
				held_ink = GREEN
			"TabButton":
				held = box(Color.TRANSPARENT, Color.TRANSPARENT, 0)
				held.border_color = GREEN
				held.border_width_bottom = 3
				held_ink = GREEN
			"NavButton":
				held_ink = PAPER
		t.set_stylebox("normal", name, rest)
		t.set_stylebox("hover", name, over)
		t.set_stylebox("pressed", name, held)
		t.set_stylebox("hover_pressed", name, held)
		t.set_stylebox("focus", name, ring)
		t.set_stylebox("disabled", name, box(GROUND if kind[1] != Color.TRANSPARENT else Color.TRANSPARENT, LINE if (kind[3] as Color).a > 0.0 else Color.TRANSPARENT))
		for state: String in ["font_color", "font_hover_color", "font_focus_color"]:
			t.set_color(state, name, kind[4])
		for state: String in ["font_pressed_color", "font_hover_pressed_color"]:
			t.set_color(state, name, held_ink)
		t.set_color("font_disabled_color", name, Color("7d8984"))


static var _switches := {}

## An on/off switch, drawn once.
static func _switch(on: bool) -> ImageTexture:
	if not _switches.has(on):
		var wide := 60
		var high := 34
		var image := Image.create(wide, high, false, Image.FORMAT_RGBA8)
		var knob := Vector2(wide - high * 0.5 if on else high * 0.5, high * 0.5)
		for y in high:
			for x in wide:
				var at := Vector2(x + 0.5, y + 0.5)
				var spine := Vector2(clampf(at.x, high * 0.5, wide - high * 0.5), high * 0.5)
				var body := clampf(high * 0.5 - at.distance_to(spine), 0.0, 1.0)
				var dot := clampf(high * 0.5 - 4.0 - at.distance_to(knob), 0.0, 1.0)
				image.set_pixel(x, y, Color((GREEN if on else Color("8d9a95")).lerp(PAPER, dot), body))
		_switches[on] = ImageTexture.create_from_image(image)
	return _switches[on]


## The six signs of the side menu, in lines of one weight.
class Sign:
	extends Control
	var kind := ""
	var ink := PAPER

	func _init(what: String, side := 26.0) -> void:
		kind = what
		custom_minimum_size = Vector2(side, side)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var u := size.x / 24.0
		var line := func(points_of: Array) -> void:
			draw_polyline(PackedVector2Array(points_of.map(func(p: Array) -> Vector2: return Vector2(p[0], p[1]) * u)), ink, 2.0 * u, true)
		var frame := func(x: float, y: float, w: float, h: float) -> void:
			line.call([[x, y], [x + w, y], [x + w, y + h], [x, y + h], [x, y - 1]])
		match kind:
			"grid":
				for at: Array in [[4, 4], [14, 4], [4, 14], [14, 14]]:
					frame.call(at[0], at[1], 6, 6)
			"calendar":
				frame.call(4, 6, 16, 14)
				line.call([[4, 11], [20, 11]])
				line.call([[8.5, 3], [8.5, 8]])
				line.call([[15.5, 3], [15.5, 8]])
			"book":
				line.call([[12, 7], [9, 5], [3, 5], [3, 18], [9, 18], [12, 20], [15, 18], [21, 18], [21, 5], [15, 5], [12, 7], [12, 20]])
			"bars":
				line.call([[3, 20], [21, 20]])
				for bar: Array in [[7, 13], [12, 8], [17, 4]]:
					line.call([[bar[0], 20], [bar[0], bar[1]]])
			"people":
				draw_arc(Vector2(9, 8) * u, 3.5 * u, 0, TAU, 24, ink, 2.0 * u, true)
				draw_arc(Vector2(9, 20) * u, 6.5 * u, PI, TAU, 20, ink, 2.0 * u, true)
				draw_arc(Vector2(17, 10) * u, 2.6 * u, 0, TAU, 20, ink, 2.0 * u, true)
				draw_arc(Vector2(17, 20) * u, 4.6 * u, -PI * 0.55, 0, 14, ink, 2.0 * u, true)
			"sliders":
				for bar: Array in [[6, 15], [12, 8], [18, 14]]:
					line.call([[3, bar[0]], [21, bar[0]]])
					draw_circle(Vector2(bar[1], bar[0]) * u, 3.0 * u, ink)


## How much of something, as a thin bar beside the number that says it.
class Bar:
	extends Control
	var part := 0.0
	var strong := 1.0 # of the whole: this much of it in the full colour

	func _init(of_one: float, full := 1.0) -> void:
		part = clampf(of_one, 0.0, 1.0)
		strong = minf(clampf(full, 0.0, 1.0), part)
		custom_minimum_size = Vector2(90, 8)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_style_box(Flat.box(LINE, Color.TRANSPARENT, 4, 0, 0), Rect2(Vector2.ZERO, size))
		if part > 0.0:
			draw_style_box(Flat.box(GREEN if strong >= part else SOFT, Color.TRANSPARENT, 4, 0, 0), Rect2(0, 0, maxf(size.x * part, size.y * (1.75 if strong > 0.0 else 1.0)), size.y))
			if strong > 0.0 and strong < part:
				draw_style_box(Flat.box(GREEN, Color.TRANSPARENT, 4, 0, 0), Rect2(0, 0, maxf(size.x * strong, size.y), size.y))


## A box to tick, with a finger's room around it.
class Tick:
	extends Button

	func _init(on: bool) -> void:
		toggle_mode = true
		button_pressed = on
		theme_type_variation = "RowButton"
		custom_minimum_size = Vector2(TOUCH, TOUCH)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())

	func _draw() -> void:
		var side := 28.0
		var at := (size - Vector2(side, side)) * 0.5
		var paint := Flat.box(GREEN if button_pressed else PAPER, GREEN if button_pressed else EDGE, 7, 0, 0)
		paint.set_border_width_all(2)
		draw_style_box(paint, Rect2(at, Vector2(side, side)))
		if button_pressed:
			draw_polyline(PackedVector2Array([at + Vector2(7, 14.5), at + Vector2(12, 19.5), at + Vector2(21.5, 9)]), PAPER, 3.0, true)
