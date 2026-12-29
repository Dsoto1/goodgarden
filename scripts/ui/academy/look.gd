extends RefCounted
## The parent journal. Illustrated landmarks and book type for headings,
## plain sans-serif for records. The plain flag keeps automatic game icons
## out of long forms. Only the chosen actions carry a picture.

const GROUND := Color("f8eed9")
const PAPER := Color("fffaf0")
const LINE := Color("dfceb0")
const EDGE := Color("ba9963")
const INK := Color("382b24")
const QUIET := Color("645441")
const GREEN := Color("135949")
const SOFT := Color("e9a23a")
const TINT := Color("deeee0")
const SIDE := Color("104c43")
const NOTICE := Color("fff0cd")
const GOLD := Color("eec276")
const ACTIVE := Color("19816a")
const TRACK := Color("e8ddc8")
const BLUE := Color("3576aa")
const PLUM := Color("885991")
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
	return page(fill, 20, 16)


static func page(fill := PAPER, across := 1, down := 1) -> StyleBoxFlat:
	var s := box(fill, LINE, 15, across, down)
	s.shadow_color = Color("784b1c1b")
	s.shadow_size = 3
	s.shadow_offset = Vector2(0, 2)
	return s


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
	for kind: String in ["PromptLabel", "HeadingLabel", "TitleLabel"]:
		t.set_font("font", kind, UiStyle.font())
		t.set_color("font_color", kind, GREEN)
		t.set_font_size("font_size", kind, points(26 if kind == "PromptLabel" else 38))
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
			["Button", PAPER, Color("f5e5c8"), EDGE, INK],
			["StoryButton", PAPER, Color("f5e5c8"), EDGE, INK],
			["PrimaryButton", GREEN, Color("0c4038"), GREEN, PAPER],
			["QuietButton", Color.TRANSPARENT, TINT, Color.TRANSPARENT, GREEN],
			["RowButton", Color.TRANSPARENT, Color(GREEN, 0.08), Color.TRANSPARENT, GREEN],
			["ChipButton", PAPER, TINT, EDGE, INK],
			["TabButton", Color.TRANSPARENT, Color.TRANSPARENT, Color.TRANSPARENT, QUIET],
			["NavButton", Color.TRANSPARENT, Color(1, 1, 1, 0.16), Color.TRANSPARENT, Color("fff6db")],
			["SideButton", Color(1, 1, 1, 0.08), Color(1, 1, 1, 0.16), Color(1, 1, 1, 0.35), PAPER]]:
		var name: String = kind[0]
		if name != "Button":
			t.set_type_variation(name, "Button")
		var rest := box(kind[1], kind[3])
		var held := box(kind[2], kind[3])
		var over := box((kind[1] as Color).lerp(kind[2], 0.5), kind[3])
		t.set_font("font", name, font(true))
		var held_ink: Color = kind[4]
		if name in ["PrimaryButton", "Button", "StoryButton", "ChipButton"]:
			for b: StyleBoxFlat in [rest, over, held]:
				b.set_corner_radius_all(12)
				b.border_width_bottom = 3
				if name == "PrimaryButton":
					b.border_color = Color("083c34")
					b.border_width_top = 1
		match name:
			"ChipButton":
				held = box(TINT, GREEN)
				held.set_border_width_all(2)
				held_ink = GREEN
			"TabButton":
				held = box(Color("f1e1bf"), Color.TRANSPARENT, 11)
				held.border_color = GREEN
				held.border_width_bottom = 3
				held_ink = GREEN
			"NavButton":
				held = box(Color("fff0c9"), GOLD, 12)
				held.set_border_width_all(2)
				held_ink = GREEN
		t.set_stylebox("normal", name, rest)
		t.set_stylebox("hover", name, over)
		t.set_stylebox("pressed", name, held)
		t.set_stylebox("hover_pressed", name, held)
		if name in ["SideButton", "NavButton"]:
			var light := ring.duplicate() as StyleBoxFlat
			light.border_color = GOLD
			t.set_stylebox("focus", name, light)
		else:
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


## A painted stamp from the same atlas the child knows. A cream setting
## keeps its silhouette distinct on the dark cloth.
class Sign:
	extends Control
	const MARKS := {"grid": "home", "calendar": "calendar", "book": "book",
		"bars": "tree", "people": "heart", "sliders": "settings"}
	var kind: String

	func _init(what: String, side := 40.0) -> void:
		kind = MARKS.get(what, what)
		custom_minimum_size = Vector2(side, side)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func _draw() -> void:
		var c := size * .5
		var r := minf(c.x, c.y)
		draw_circle(c, r, Color("c8984f"), true, -1, true)
		draw_circle(c, r - 1.6, Color("fff2d3"), true, -1, true)
		Icon.draw(self, kind, Rect2(c - Vector2.ONE * (r - 3), Vector2.ONE * (r * 2 - 6)))


## A cloth binding along the edge of the page. No frame processing.
class Binding:
	extends PanelContainer

	func _draw() -> void:
		draw_rect(Rect2(size.x - 6, 0, 6, size.y), Color("082f29"))
		draw_rect(Rect2(size.x - 4, 0, 2, size.y), Color("bc9459"))
		for x: float in [6.0, size.x - 11.0]:
			draw_dashed_line(Vector2(x, 0), Vector2(x, size.y), Color("edca8685"), 1.4, 5)
		# The weave goes out in one call: a call for each dot tripled the page's.
		var weave := PackedVector2Array()
		for y in range(10, int(size.y), 24):
			for x in range(18 + (y / 24 % 2) * 12, int(size.x) - 14, 24):
				weave.append_array([Vector2(x - 1, y), Vector2(x + 1, y)])
		if not weave.is_empty():
			draw_multiline(weave, Color("ffefab14"), 2.0)


## Draw only on resize. The fill ends exactly at the fraction, including
## very small values. The hatched part is practice, the solid part independent.
class Bar:
	extends Control
	var part: float
	var strong: float
	var shade: Color

	func _init(of_one: float, full := 1.0, colour := ACTIVE) -> void:
		part = clampf(of_one, 0.0, 1.0)
		strong = clampf(full, 0.0, part)
		shade = colour
		custom_minimum_size = Vector2(90, 15)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := size.y * .5
		draw_style_box(Flat.box(TRACK, Color("d6c6aa"), int(r), 0, 0), Rect2(Vector2.ZERO, size))
		if part <= 0:
			return
		var end := size.x * part
		var solid := size.x * strong
		if strong < part:
			draw_style_box(Flat.box(SOFT, Color.TRANSPARENT, int(r), 0, 0), Rect2(0, 0, end, size.y))
			var x := solid + r
			while x + r < end - 2:
				draw_line(Vector2(x, size.y - 2), Vector2(x + r, 2), Color("ffe8b282"), 3, true)
				x += 11.0
		if solid > 0:
			var fill := Flat.box(shade, Color.TRANSPARENT, int(r), 0, 0)
			if solid < end:
				fill.corner_radius_top_right = 0
				fill.corner_radius_bottom_right = 0
			draw_style_box(fill, Rect2(0, 0, solid, size.y))
		if end > 2 * r:
			draw_line(Vector2(r, 3), Vector2(end - r, 3), Color("ffffff4d"), 1.6, true)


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


## A vignette from the four calendar paintings. Crop one season around the
## middle of its landscape and let the paper show through by the words.
class Landscape:
	extends PanelContainer
	const Fit := preload("res://scripts/ui/painting_fit.gd")
	var art := preload("res://scripts/ui/storybook.gd").art("seasons")
	var season: int

	func _init(value: String) -> void:
		season = maxi(0, ["Spring", "Summer", "Autumn", "Winter"].find(value))
		custom_minimum_size.y = 128
		add_theme_stylebox_override("panel", Flat.box(Color("fff5d9"), Color("d0aa67"), 15, 20, 12))

	func _draw() -> void:
		var dest := Rect2(size.x * .4, 0, size.x * .6, size.y)
		var tile := art.get_size() / 2
		var src := Fit.crop(Rect2(Vector2(season % 2, season / 2) * tile, tile).grow(-2), dest.size)
		# The right corners follow the gold keyline of the panel.
		var pts := PackedVector2Array([dest.position])
		var uv := PackedVector2Array()
		var r := 15.0
		for end in 2:
			var center := Vector2(size.x - r, size.y - r if end else r)
			for i in 9:
				pts.append(center + Vector2.from_angle((end - 1 + i / 8.0) * PI / 2) * r)
		pts.append(Vector2(dest.position.x, dest.end.y))
		for point in pts:
			uv.append((src.position + (point - dest.position) / dest.size * src.size) / art.get_size())
		draw_polygon(pts, PackedColorArray([Color.WHITE]), uv, art)
		var edge := dest.position.x + dest.size.x * .46
		var cream := Color("fff5d9")
		var clear := Color(cream, 0)
		draw_polygon(PackedVector2Array([dest.position, Vector2(edge, 0), Vector2(edge, size.y), pts[-1]]),
			PackedColorArray([cream, clear, clear, cream]))
		var frame := Flat.box(Color.TRANSPARENT, Color("c79b58"), 15, 0, 0)
		frame.draw_center = false
		frame.set_border_width_all(2)
		draw_style_box(frame, Rect2(Vector2.ZERO, size))


## A strand's individual skills use the same key as its total. A future
## lesson has no empty progress marker to fill.
class Stage:
	extends Control
	var kind: String
	var available: bool

	func _init(state: String, offered: bool) -> void:
		kind = state
		available = offered
		custom_minimum_size = Vector2(53, 42)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := Vector2(21, 21)
		if kind.is_empty():
			if available:
				draw_arc(c, 13, 0, TAU, 32, Color("c4b493"), 2, true)
			return
		var done := kind == "yes"
		draw_circle(c, 19, ACTIVE if done else SOFT, true, -1, true)
		if done:
			draw_polyline(PackedVector2Array([Vector2(12, 21), Vector2(18, 27), Vector2(31, 14)]), PAPER, 4, true)
		else:
			Icon.draw(self, kind, Rect2(6, 6, 30, 30))
