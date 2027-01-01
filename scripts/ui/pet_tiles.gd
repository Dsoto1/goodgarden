extends RefCounted
## The big picture buttons of the pets page (PetCard). Each is one touch
## target: a picture, and a short word under it. What is chosen turns leaf
## green with a tick, so it shows without reading.

const Pictures := preload("res://scripts/ui/pet_pictures.gd")
const Paper := preload("res://scripts/ui/pet_paper.gd")
const Story := preload("res://scripts/ui/storybook.gd")


## An album print. Teal frames belong to friends at home. A question
## mark belongs to a friend to meet, and the selected clue gets a gold ring.
class PetTile:
	extends Button
	var kind := ""
	var at_home := true
	var walking := false
	var caption := ""
	var picture: AtlasTexture
	var accessory: AtlasTexture
	var selected := false

	func _init(pet: String, words: String, home: bool, walks: bool, photo: AtlasTexture) -> void:
		kind = pet
		caption = words
		at_home = home
		walking = walks
		picture = photo
		custom_minimum_size = Vector2(200, 150)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		theme_type_variation = "PrimaryButton" if home else "StoryButton"

	func _ready() -> void:
		Paper.stitch(self)

	func highlight(on: bool) -> void:
		if selected == on:
			return
		selected = on
		queue_redraw()

	func _draw() -> void:
		var foot := minf(size.y * 0.29, get_theme_font("font", "Label").get_height(Paper.letters(self)) + 8.0)
		var r := Rect2(13, 11, size.x - 26.0, size.y - 19.0 - foot)
		Pictures.paint(self, picture, r)
		var b := clampf(size.y * 0.105, 21.0, 26.0)
		var corner := Vector2(r.end.x - b * 0.72, r.position.y + b * 0.72)
		if selected:
			draw_style_box(get_theme_stylebox("focus"), Rect2(Vector2.ZERO, size))
		if accessory:
			Paper.pin(self, Vector2(r.position.x + b * 0.9, r.end.y - b * 0.92), b, accessory)
		if walking or not at_home:
			Paper.badge(self, corner, b, "paws" if walking else "?")
		Paper.write(self, caption, Rect2(21, r.end.y, size.x - 42.0, foot), Paper.letters(self), Paper.CREAM if at_home else UiStyle.INK)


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
	var portrait: AtlasTexture
	var crossed_out := false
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
		if portrait:
			var wide := minf(room.x - 4.0, room.y * 1.68)
			var tall := minf(room.y, wide)
			Pictures.paint(self, portrait, Rect2((size.x - wide) / 2.0, 8.0 + (room.y - tall) / 2.0, wide, tall))
		elif picture:
			draw_texture_rect(picture, at, false, Color(1, 1, 1, 0.55) if crossed_out else Color.WHITE)
			if crossed_out:
				var corner := Vector2(0.37, -0.37) * edge
				draw_line(at.get_center() - corner, at.get_center() + corner, Color("863b2b"), maxf(4.0, edge * 0.08), true)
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
	var picture: Texture2D

	func _init(icon_kind: String, words: String) -> void:
		kind = icon_kind
		caption = words
		set_meta(&"spoken", words)
		custom_minimum_size = Vector2(64, 64)
		theme_type_variation = "StoryButton"

	func _notification(what: int) -> void:
		if what == NOTIFICATION_THEME_CHANGED and not caption.is_empty():
			var font := get_theme_font("font", "Label")
			custom_minimum_size.x = minf(440.0, 98.0 + font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, Paper.letters(self)).x)

	func _draw() -> void:
		if caption.is_empty():
			var edge := minf(minf(size.x, size.y) - 14.0, 70.0)
			Icon.draw(self, kind, Rect2((size - Vector2(edge, edge)) / 2.0, Vector2(edge, edge)))
			return
		var icon_at := Rect2(18, (size.y - 46.0) / 2.0, 46, 46)
		if picture:
			draw_texture_rect(picture, icon_at, false)
		else:
			Icon.draw(self, kind, icon_at)
		Paper.write(self, caption, Rect2(70, 0, size.x - 92.0, size.y), Paper.letters(self))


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


## A painted name tag or a paint box. The whole patch opens the page.
class Doorway:
	extends Button
	var caption := ""
	var picture: Texture2D

	func _init(stamp: Texture2D, words: String) -> void:
		picture = stamp
		caption = words
		set_meta(&"spoken", words)
		custom_minimum_size = Vector2(160, 130)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		theme_type_variation = "StoryButton"

	func _ready() -> void:
		Paper.stitch(self)

	func _draw() -> void:
		var px := Paper.letters(self, "PromptLabel")
		var foot := get_theme_font("font", "Label").get_height(px) + 8.0
		var edge := minf(size.x - 56.0, size.y - foot - 40.0)
		var top := (size.y - foot - edge) / 2.0
		draw_texture_rect(picture, Rect2((size.x - edge) / 2.0, top, edge, edge), false)
		Paper.write(self, caption, Rect2(20, top + edge + 4.0, size.x - 40.0, foot), px)


## The toy is a single painted patch. No extra 3D stage or animated
## surface in the book. A hint replaces the word when the child is indoors.
class PlayButton:
	extends Button
	const Toys := preload("res://scripts/ui/pet_play_icons.gd")
	var kind := ""
	var hint := ""

	func _init(for_pet: String) -> void:
		kind = for_pet
		set_meta(&"spoken", tr("Play"))
		custom_minimum_size = Vector2(160, 130)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		theme_type_variation = "StoryButton"

	func _ready() -> void:
		Paper.stitch(self)

	func _draw() -> void:
		var px := Paper.letters(self, "PromptLabel" if hint.is_empty() else "SmallLabel")
		var foot := minf(size.y * 0.44, get_theme_font("font", "Label").get_height(px) * (1.0 if hint.is_empty() else 2.0) + 8.0)
		var edge := minf(size.x - 42.0, size.y - foot - 32.0)
		Toys.paint(self, kind, Vector2(size.x * 0.5, (size.y - foot) * 0.5), edge)
		var label := Rect2(18, size.y - foot - 12, size.x - 36.0, foot)
		Paper.write(self, tr("Play") if hint.is_empty() else hint, label, px, UiStyle.INK, true)


## One pair of boots for going out. When the pet is already walking along,
## show both the current state and what a second tap will do.
class WalkButton:
	extends Button
	var picture: Texture2D

	func _init(walks: bool, boots: Texture2D) -> void:
		picture = boots
		toggle_mode = true
		button_pressed = walks
		custom_minimum_size = Vector2(160, 130)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		theme_type_variation = "StoryButton"

	func _ready() -> void:
		Paper.stitch(self, true)

	func words() -> String:
		return tr("Walking with me") if button_pressed else tr("Walk with me")

	func _draw() -> void:
		var px := Paper.letters(self, "PromptLabel")
		var small := Paper.letters(self, "SmallLabel")
		var font := get_theme_font("font", "Label")
		var foot := minf(size.y * 0.3, font.get_height(px) + 8.0)
		var help := minf(size.y * 0.19, font.get_height(small) + 4.0) if button_pressed else 0.0
		var edge := minf(size.x - 42.0, size.y - foot - help - 32.0)
		var art := Rect2((size.x - edge) * 0.5, (size.y - foot - help - edge) * 0.5, edge, edge)
		draw_texture_rect(picture, art, false)
		var label := Rect2(18, size.y - foot - help - 12, size.x - 36.0, foot)
		Paper.write(self, words(), label, px, Paper.CREAM if button_pressed else UiStyle.INK)
		if button_pressed:
			Paper.badge(self, Vector2(44, 44), 23.0, "tick")
			Paper.write(self, tr("Tap to stay home"), Rect2(label.position.x, label.end.y, label.size.x, help), small, Color("ffe398"))
