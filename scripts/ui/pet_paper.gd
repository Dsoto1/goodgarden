extends RefCounted
## How the pets page draws on its buttons: cream paper that turns leaf green
## once chosen, words that always fit, and the round badges.

const CREAM := Color("fffaf0")
const CHOSEN := Color("dcebc4")
const EDGE := Color("d8bd8c")


## Repeat the leather stitching down a tall card without stretching it.
static func stitch(b: Button, toggle := false) -> void:
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		var active := toggle and state.ends_with("pressed")
		var base := b.get_theme_stylebox("normal", "PrimaryButton") if active else b.get_theme_stylebox(state)
		if base is StyleBoxTexture:
			var patch := base.duplicate() as StyleBoxTexture
			patch.texture_margin_top = 26
			patch.texture_margin_bottom = 26
			patch.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
			b.add_theme_stylebox_override(state, patch)


## Cream paper that turns leaf green while the button is pressed in.
static func plain(b: Button, fill := CREAM, edge := EDGE) -> void:
	for look: Array in [["normal", fill, edge, 3], ["hover", fill.lightened(0.4), edge.darkened(0.12), 3], ["pressed", fill.darkened(0.06), edge.darkened(0.15), 3], ["hover_pressed", fill.darkened(0.04), edge.darkened(0.15), 3]]:
		b.add_theme_stylebox_override(look[0], _box(look[1], look[2], look[3]))
	if b.toggle_mode:
		green(b)


## The colours of something chosen.
static func green(b: Button) -> void:
	for state: String in (["pressed", "hover_pressed"] if b.toggle_mode else ["normal", "hover", "pressed"]):
		b.add_theme_stylebox_override(state, _box(CHOSEN.lightened(0.25) if state.begins_with("hover") else CHOSEN, UiStyle.LEAF, 5))


## Behind the line of help at the foot: a slip of paper, or nothing yet (then
## the words start where the cards do).
static func slip(shown: bool) -> StyleBox:
	var s: StyleBox = _box(CREAM, EDGE, 3).duplicate() if shown else StyleBoxEmpty.new()
	s.content_margin_left = 12 if shown else 0
	s.content_margin_right = 12
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s


static var _boxes := {} # a few looks, shared by every button that wears them


static func _box(fill: Color, edge: Color, wide: int) -> StyleBoxFlat:
	var id := "%s %s %d" % [fill.to_html(), edge.to_html(), wide]
	if not _boxes.has(id):
		var s := StyleBoxFlat.new()
		s.bg_color = fill
		s.border_color = edge
		s.set_border_width_all(wide)
		s.set_corner_radius_all(16)
		s.shadow_color = Color(0, 0, 0, 0.13)
		s.shadow_size = 3
		s.shadow_offset = Vector2(0, 2)
		_boxes[id] = s
	return _boxes[id]


## Writes `text` in the middle of `r`: as big as `px` when it fits, on two
## lines if `two` allows it, and smaller only when it must be.
static func write(ci: Control, text: String, r: Rect2, px: int, ink := UiStyle.INK, two := false) -> void:
	var font := ci.get_theme_font("font", "Label")
	var lines := split(ci, text, r.size.x, px) if two else PackedStringArray([text])
	while px > 14 and (_wide(font, lines, px) > r.size.x or font.get_height(px) * 0.86 * lines.size() > r.size.y + 4.0):
		px -= 2 # whole steps, so few new letter sizes have to be drawn
	var step := font.get_height(px) * 0.86
	var y := r.get_center().y - step * (lines.size() - 1) / 2.0 + (font.get_ascent(px) - font.get_descent(px)) / 2.0
	for line in lines:
		ci.draw_string(font, Vector2(r.position.x, y), line, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, px, ink)
		y += step


## `text` on one line if it fits in `width`, else on the two shortest ones.
static func split(ci: Control, text: String, width: float, px: int) -> PackedStringArray:
	var font := ci.get_theme_font("font", "Label")
	var lines := PackedStringArray([text])
	if _wide(font, lines, px) <= width:
		return lines
	var words := text.split(" ")
	for k in range(1, words.size()):
		var pair := PackedStringArray([" ".join(words.slice(0, k)), " ".join(words.slice(k))])
		if lines.size() == 1 or _wide(font, pair, px) < _wide(font, lines, px):
			lines = pair
	return lines


static func _wide(font: Font, lines: PackedStringArray, px: int) -> float:
	var most := 0.0
	for line in lines:
		most = maxf(most, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	return most


## The size of a theme label's letters, so tiles follow the text size setting.
static func letters(ci: Control, variation := "Label", part := 1.0) -> int:
	return roundi(ci.get_theme_font_size("font_size", variation) * part / 2.0) * 2


## A small enamel pin for the child's chosen accessory or picture name.
static func pin(ci: Control, at: Vector2, r: float, picture: Texture2D) -> void:
	ci.draw_circle(at + Vector2.DOWN * 2.0, r + 1.0, Color(0.18, 0.1, 0.03, 0.25), true, -1.0, true)
	ci.draw_circle(at, r, Color("e2ac56"), true, -1.0, true)
	ci.draw_circle(at, r - 2.0, CREAM, true, -1.0, true)
	var half := Vector2.ONE * (r * 0.74)
	ci.draw_texture_rect(picture, Rect2(at - half, 2.0 * half), false)


## A round badge on a picture's corner: green footprints for the pet that
## walks along, a tick for what is chosen, a question mark for one to meet.
static func badge(ci: Control, at: Vector2, r: float, kind: String) -> void:
	var green_one := kind != "?"
	ci.draw_circle(at + Vector2(0, 2), r, Color(0, 0, 0, 0.16), true, -1.0, true)
	ci.draw_circle(at, r, CREAM, true, -1.0, true)
	ci.draw_circle(at, r * 0.88, UiStyle.LEAF_DARK if green_one else Color("924621"), true, -1.0, true)
	if kind == "?":
		var font := ci.get_theme_font("font", "Label")
		var px := roundi(r * 0.75) * 2
		ci.draw_string(font, at + Vector2(-r, (font.get_ascent(px) - font.get_descent(px)) / 2.0), "?", HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, px, CREAM)
	elif kind == "tick":
		ci.draw_polyline(PackedVector2Array([at + Vector2(-0.42, 0.02) * r, at + Vector2(-0.1, 0.34) * r, at + Vector2(0.44, -0.32) * r]), CREAM, r * 0.24, true)
	else:
		Icon.draw(ci, kind, Rect2(at - Vector2(r, r) * 0.84, Vector2(r, r) * 1.68), CREAM)
