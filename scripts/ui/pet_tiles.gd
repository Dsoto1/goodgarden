extends RefCounted
## The big picture buttons of the pets page (PetCard). Each is one touch
## target: a picture, and a short word under it. What is chosen turns leaf
## green with a tick, so it shows without reading.

const Figures := preload("res://scripts/ui/pet_figures.gd")
const Paper := preload("res://scripts/ui/pet_paper.gd")
const Story := preload("res://scripts/ui/storybook.gd")


## One pet on "My pets": its picture and its name, or a soft grey shape for a
## kind the child has not met yet.
class PetTile:
	extends Button
	var kind := ""
	var at_home := true
	var walking := false
	var caption := ""
	var scene: Texture2D # the painting it stands in
	var picture: Texture2D
	var region := Rect2()
	## How much of the picture shows, while it fades in.
	var shown := 0.0:
		set(value):
			shown = value
			queue_redraw()

	func _init(pet: String, words: String, home: bool, walks: bool) -> void:
		kind = pet
		caption = words
		at_home = home
		walking = walks
		custom_minimum_size = Vector2(200, 150)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		if at_home:
			scene = Figures.painting()
			Paper.plain(self)
			if walking:
				Paper.green(self)
		else:
			Paper.plain(self, Color("f3ead3"), Color("dccca6"))

	## Where the pet's picture goes.
	func picture_rect() -> Rect2:
		return Rect2(12, 12, size.x - 24.0, size.y - 22.0 - _name_height())

	func _name_height() -> float:
		return get_theme_font("font", "Label").get_height(Paper.letters(self)) + 4.0

	func show_picture(from: Texture2D, part: Rect2, at_once: bool) -> void:
		picture = from
		region = part
		if at_once or shown > 0.0:
			shown = 1.0
		else:
			create_tween().tween_property(self, "shown", 1.0, 0.2)

	func _draw() -> void:
		var r := picture_rect()
		Figures.ground(self, r, scene)
		if picture and region.size.y > 0.0:
			# The same shape as it was drawn, whatever the tile's shape is now.
			var fit := minf(r.size.x / region.size.x, r.size.y / region.size.y)
			var at := Rect2(r.get_center() - region.size * fit / 2.0, region.size * fit)
			if at_home:
				draw_colored_polygon(Figures.oval(at.position + at.size * Vector2(0.5, 0.79), at.size * Vector2(0.2, 0.05)), Color(0.16, 0.2, 0.08, 0.2 * shown))
			draw_texture_rect_region(picture, at, region, Color(1, 1, 1, shown) if at_home else Color(0, 0, 0, 0.24 * shown))
		var b := clampf(size.y * 0.115, 22.0, 30.0)
		if walking or not at_home:
			Paper.badge(self, Vector2(r.end.x - b * 0.86, r.position.y + b * 0.86), b, "paws" if walking else "?")
		var foot := Rect2(12, r.end.y, size.x - 24.0, size.y - r.end.y - 6.0)
		Paper.write(self, caption, foot, Paper.letters(self), UiStyle.INK if at_home else Color("7d6a50"))


## A choice: its picture with a word under it, and a tick once it is chosen.
class Choice:
	extends Icon.Tile
	## Chosen without being pressed in (a button that opens a page).
	var chosen := false:
		set(value):
			chosen = value
			if chosen:
				Paper.green(self)
			else:
				Paper.plain(self)
			queue_redraw()
	var two_lines := false # may be, if a word in its row needs them
	var part := 0.9 # the word's size against a label's

	func _init(icon_kind: String, words: String, picks := true) -> void:
		super(icon_kind, words)
		tooltip_text = ""
		toggle_mode = picks
		set_meta(&"spoken", words)
		custom_minimum_size = Vector2(72, 104)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		Paper.plain(self)

	func _draw() -> void:
		var px := Paper.letters(self, "Label", part)
		var line := get_theme_font("font", "Label").get_height(px) * 0.86
		var two := two_lines and _row_wraps(px)
		var foot := line * (2.0 if two else 1.0) + 8.0
		var room := Vector2(size.x - 14.0, size.y - foot - 12.0)
		var edge := minf(minf(room.x, room.y), 150.0)
		var at := Rect2(Vector2((size.x - edge) / 2.0, 9.0 + (room.y - edge) / 2.0), Vector2(edge, edge))
		if picture:
			draw_texture_rect(picture, at, false)
		else:
			Icon.draw(self, kind, at)
		Paper.write(self, caption, Rect2(5, size.y - foot - 3.0, size.x - 10.0, foot), px, UiStyle.INK, two)
		if button_pressed or chosen:
			var b := clampf(size.x * 0.11, 13.0, 19.0)
			Paper.badge(self, Vector2(size.x - b - 5.0, b + 5.0), b, "tick")

	## The words of a row line up, and its pictures are as big as they can be.
	func _row_wraps(px: int) -> bool:
		return get_parent().get_children().any(func(t: Node) -> bool: return t is Choice and Paper.split(self, (t as Choice).caption, size.x - 10.0, px).size() > 1)


## A button in the frame: a picture a finger can find, and a word beside it
## (or none, for the little arrow back).
class WideButton:
	extends Button
	var kind := ""
	var caption := ""

	func _init(icon_kind: String, words: String) -> void:
		kind = icon_kind
		caption = words
		set_meta(&"spoken", words)
		custom_minimum_size = Vector2(64, 64)
		Paper.plain(self)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_THEME_CHANGED and not caption.is_empty():
			var font := get_theme_font("font", "Label")
			custom_minimum_size.x = 82.0 + font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, Paper.letters(self)).x

	func _draw() -> void:
		if caption.is_empty():
			var edge := minf(minf(size.x, size.y) - 14.0, 70.0)
			Icon.draw(self, kind, Rect2((size - Vector2(edge, edge)) / 2.0, Vector2(edge, edge)))
			return
		Icon.draw(self, kind, Rect2(10, (size.y - 48.0) / 2.0, 48, 48))
		Paper.write(self, caption, Rect2(62, 0, size.x - 76.0, size.y), Paper.letters(self))


## The wooden arrow of the conversations, turned to point back.
class BackArrow:
	extends Button
	var arrow := Story.art("arrow")

	func _init() -> void:
		custom_minimum_size = Vector2(70, 70)
		for state: String in ["normal", "hover", "pressed"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())

	func _draw() -> void:
		var edge := minf(size.x, size.y) * (0.94 if button_pressed or is_hovered() else 1.0)
		draw_set_transform(size / 2.0, 0.0, Vector2(-1, 1))
		draw_texture_rect(arrow, Rect2(Vector2(edge, edge) / -2.0, Vector2(edge, edge)), false)


## One big letter of the alphabet: vowels blue, the others red, and spoken by
## its sound, as on the letter tiles in the word work.
class Key:
	extends Button
	const SOUNDS := preload("res://scripts/activity/primitives/build_word.gd").SOUNDS
	var letter := ""

	func _init(of: String) -> void:
		letter = of
		set_meta(&"spoken", sound(letter))
		custom_minimum_size = Vector2(64, 64)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		Paper.plain(self)

	static func sound(of: String) -> String:
		return str(SOUNDS.get(of.to_lower(), "")).get_slice(",", 0)

	func _draw() -> void:
		var px := clampi(roundi(minf(size.x, size.y) * 0.31) * 2, 34, 48)
		Paper.write(self, letter, Rect2(Vector2.ZERO, size), px, Color("2f5fa8") if letter in ["A", "E", "I", "O", "U"] else Color("a83a30"))


## A big button that opens a page: a large picture, a large word.
class Doorway:
	extends Button
	var kind := ""
	var caption := ""
	var picture: Texture2D # painted onto the little name board

	func _init(icon_kind: String, words: String) -> void:
		kind = icon_kind
		caption = words
		set_meta(&"spoken", words)
		custom_minimum_size = Vector2(160, 130)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		Paper.plain(self)

	func _draw() -> void:
		var px := Paper.letters(self, "PromptLabel")
		var foot := get_theme_font("font", "Label").get_height(px) + 10.0
		var edge := minf(minf(size.x - 40.0, size.y - foot - 26.0), 210.0)
		var top := maxf(12.0, (size.y - foot - edge) / 2.0)
		var at := Rect2(Vector2((size.x - edge) / 2.0, top), Vector2(edge, edge))
		if picture:
			Icon.draw(self, "board_plain", at)
			draw_texture_rect(picture, Rect2(at.position + Vector2(0.285, 0.395) * edge, Vector2(0.43, 0.43) * edge), false)
		else:
			Icon.draw(self, kind, at)
		Paper.write(self, caption, Rect2(12, size.y - foot - maxf(6.0, top * 0.5), size.x - 24.0, foot), px)


## "Walk with me": on and off in one big button. Off, the child and the pet
## wait on cream paper; on, the button is green with a tick and footprints run
## along it. A second tap sends the pet home again.
class WalkButton:
	extends Button
	var kind := ""
	var look := {}
	var child := {}

	func _init(pet: String, walks: bool) -> void:
		kind = pet
		look = Pets.look(pet)
		child = preload("res://scripts/child_profile.gd").read()
		toggle_mode = true
		button_pressed = walks
		custom_minimum_size = Vector2(300, 130)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		Paper.plain(self)

	func words() -> String:
		return tr("Walking with me") if button_pressed else tr("Walk with me")

	func _draw() -> void:
		var tall := size.y - 24.0
		var wide := minf(tall * 1.35, size.x * 0.46)
		Figures.walk(self, Rect2(16, 12, wide, tall), kind, look, child)
		var px := Paper.letters(self, "PromptLabel")
		var left := wide + 28.0
		var room := Rect2(left, 0, size.x - left - 18.0, size.y)
		if not button_pressed:
			Paper.write(self, words(), room, px, UiStyle.INK, true)
			return
		var b := clampf(size.y * 0.13, 20.0, 30.0)
		Paper.badge(self, Vector2(size.x - b - 10.0, b + 10.0), b, "tick")
		# The words, clear of the tick, over a line of footprints.
		var edge := minf(size.y * 0.24, room.size.x / 4.0)
		room = Rect2(left, 14, room.size.x, size.y - edge - 34.0)
		if Paper.split(self, words(), room.size.x, px).size() > 1:
			room.size.x -= b * 1.7
		Paper.write(self, words(), room, px, UiStyle.INK, true)
		for k in 3:
			Icon.draw(self, "paws", Rect2(room.get_center().x + (k - 1.5) * edge, room.end.y, edge, edge), Color(UiStyle.LEAF_DARK, 0.75))
