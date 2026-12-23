class_name PetCard
extends ModalPanel
## A pet's own card (docs/design/PLAYTEST_FUN.md, "My pets"). Page one: a
## name from eight pictures or the child's own letters, and "Walk with me" or
## "Stay home". Page two: how it looks. Every choice applies at once, on the
## little picture of the pet in the card and on the animal in the world.
##
## A typed name is display only: it is never read aloud (buttons that show it
## carry a spoken word of their own), journalled or reported.

const HoldButton := preload("res://scripts/ui/parent_panel.gd").HoldButton
const Preview := preload("res://scripts/ui/pet_preview.gd")
const LETTER := Vector2(52, 56)

var kind := "cat"
var page := "name"
var _title: Label
var _preview: Preview
var _body: VBoxContainer
var _field: LineEdit
var _tray: Control


## Opens on `pet_kind` (or the walking pet, or the cat) at its name page.
func show_pet(pet_kind := "", start_page := "name") -> void:
	kind = pet_kind if Pets.is_kind(pet_kind) and Pets.is_home(pet_kind) else ""
	if kind.is_empty():
		kind = Pets.walking() if not Pets.walking().is_empty() else "cat"
	page = start_page
	painted_page(1000, "meadow", Color("fff3db"))
	Pets.mark_met(kind)
	_build()
	AudioService.narrate(tr("This is %s. Choose a name, if you like.") % Pets.spoken_name(kind))


func _build() -> void:
	for c in content.get_children():
		c.queue_free()
	var pets := Pets.home_kinds()
	if pets.size() > 1:
		var tabs := HFlowContainer.new()
		tabs.add_theme_constant_override("h_separation", 8)
		var group := ButtonGroup.new()
		for k: String in pets:
			var t := Icon.Tile.new(_kind_icon(k), Pets.display_name(k))
			t.set_meta(&"spoken", Pets.spoken_name(k))
			t.toggle_mode = true
			t.button_group = group
			t.button_pressed = k == kind
			t.custom_minimum_size = Vector2(84, 84)
			t.pressed.connect(func() -> void:
				if k != kind:
					kind = k
					page = "name"
					Pets.mark_met(kind)
					_build.call_deferred()
					AudioService.narrate(Pets.spoken_name(kind)))
			tabs.add_child(t)
		content.add_child(tabs)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	content.add_child(top)
	_preview = Preview.new()
	_preview.custom_minimum_size = Vector2(225, 142)
	top.add_child(_preview)
	_preview.show_pet(kind)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(right)
	_title = UiStyle.label("", "HeadingLabel")
	_title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	right.add_child(_title)
	var pages := HBoxContainer.new()
	pages.add_theme_constant_override("separation", 10)
	right.add_child(pages)
	var group := ButtonGroup.new()
	for p: Array in [["name", "Name", "letters"], ["looks", "Looks", "paint"]]:
		var b := UiStyle.story_button(tr(p[1]), false, p[2])
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = page == p[0]
		var id: String = p[0]
		b.pressed.connect(func() -> void:
			if page != id:
				page = id
				_fill_page())
		pages.add_child(b)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 6)
	content.add_child(_body)
	_fill_page()
	var done := UiStyle.story_button(tr("All done"), true, "yes")
	done.pressed.connect(close)
	add_buttons([done], 0)
	_sync_title()
	refit()


func _fill_page() -> void:
	for c in _body.get_children():
		c.queue_free()
	_tray = null
	_field = null
	if page == "looks":
		_looks_page()
	else:
		_name_page()
	refit()


func _sync_title() -> void:
	if is_instance_valid(_title):
		_title.text = Pets.display_name(kind) if Pets.is_named(kind) else tr("Your %s") % tr(str(Pets.WORDS[kind]))
	if is_instance_valid(_preview):
		_preview.show_pet(kind)


func _name_page() -> void:
	var names := GridContainer.new()
	names.columns = 4
	names.add_theme_constant_override("h_separation", 10)
	names.add_theme_constant_override("v_separation", 10)
	var group := ButtonGroup.new()
	group.allow_unpress = true
	for p: Array in Pets.PICTURE_NAMES:
		var id: String = p[0]
		var t := Icon.Tile.new("name_" + id, tr(p[1]))
		t.toggle_mode = true
		t.button_group = group
		t.button_pressed = Pets.picture_name(kind) == id
		t.picture = preload("res://scripts/ui/storybook.gd").cell("names", names.get_child_count(), 4, 2)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.custom_minimum_size = Vector2(118, 99)
		t.pressed.connect(func() -> void:
			if t.button_pressed:
				Pets.set_picture_name(kind, id)
			else:
				Pets.clear_name(kind)
			if _field:
				_field.text = ""
			AudioService.play("place")
			_sync_title())
		names.add_child(t)
	_body.add_child(names)
	# My own name: big letters in order, plus the device keyboard.
	var own := HBoxContainer.new()
	own.add_theme_constant_override("separation", 10)
	_body.add_child(own)
	var mine := UiStyle.story_button(tr("My own name"), false, "letters")
	own.add_child(mine)
	_field = LineEdit.new()
	_field.max_length = Pets.MAX_NAME
	_field.custom_minimum_size = Vector2(220, 60)
	_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_field.placeholder_text = tr("Type a name")
	_field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT
	_field.text = Pets.typed_name(kind)
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color("fffef7")
	paper.border_color = UiStyle.PAPER_EDGE
	paper.set_border_width_all(3)
	paper.set_corner_radius_all(12)
	paper.set_content_margin_all(10)
	_field.add_theme_stylebox_override("normal", paper)
	_field.add_theme_stylebox_override("focus", paper)
	_field.add_theme_color_override("font_color", UiStyle.INK)
	_field.add_theme_color_override("caret_color", UiStyle.INK)
	_field.add_theme_color_override("font_placeholder_color", Color("8a7a66"))
	_field.text_changed.connect(_typed)
	own.add_child(_field)
	_tray = _letter_tray()
	_tray.visible = not Pets.typed_name(kind).is_empty()
	_body.add_child(_tray)
	mine.pressed.connect(func() -> void:
		_tray.visible = not _tray.visible
		refit())
	if Pets.may_walk():
		var walk_row := HBoxContainer.new()
		walk_row.add_theme_constant_override("separation", 12)
		_body.add_child(walk_row)
		var walk_group := ButtonGroup.new()
		var walking := Pets.walking() == kind
		for w: Array in [["walk", "Walk with me", true], ["home", "Stay home", false]]:
			var b := UiStyle.story_button(tr(w[1]), false, w[0])
			b.toggle_mode = true
			b.button_group = walk_group
			b.button_pressed = walking == bool(w[2])
			b.custom_minimum_size = Vector2(200, 72)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var go: bool = w[2]
			b.pressed.connect(func() -> void:
				if go:
					Pets.set_walking(kind)
				elif Pets.walking() == kind:
					Pets.set_walking("")
				AudioService.play("place"))
			b.add_theme_font_size_override("font_size", mini(30, roundi(26 * UiStyle.text_scale())))
			walk_row.add_child(b)
	if kind in Pets.PEN_KINDS:
		var back := HoldButton.new(tr("Back to its first home"), 1.0)
		back.custom_minimum_size = Vector2(0, 56)
		back.held.connect(func() -> void:
			Pets.send_back(kind)
			close())
		_body.add_child(back)


func _letter_tray() -> Control:
	var tray := HFlowContainer.new()
	tray.add_theme_constant_override("h_separation", 6)
	tray.add_theme_constant_override("v_separation", 6)
	for i in 26:
		var letter := String.chr(65 + i)
		var b := Button.new()
		b.text = letter
		b.custom_minimum_size = LETTER
		b.set_meta(&"spoken", "")
		b.pressed.connect(func() -> void:
			var text := _field.text
			if text.length() >= Pets.MAX_NAME:
				return
			text += letter if text.is_empty() else letter.to_lower()
			_field.text = text
			_typed(text)
			var sound := str(preload("res://scripts/activity/primitives/build_word.gd").SOUNDS.get(letter.to_lower(), "")).get_slice(",", 0)
			AudioService.narrate(sound, true))
		tray.add_child(b)
	var rub := UiStyle.story_button("", false, "back")
	rub.custom_minimum_size = Vector2(LETTER.x * 1.6, LETTER.y)
	rub.set_meta(&"spoken", tr("Rub out"))
	rub.pressed.connect(func() -> void:
		_field.text = _field.text.left(-1)
		_typed(_field.text))
	tray.add_child(rub)
	return tray


func _typed(text: String) -> void:
	Pets.set_typed_name(kind, text)
	_sync_title()
	# The picture names let go once the child writes their own.
	if not Pets.typed_name(kind).is_empty():
		for t in _body.find_children("*", "Button", true, false):
			if t is Icon.Tile and (t as Icon.Tile).kind.begins_with("name_"):
				(t as Button).set_pressed_no_signal(false)


func _looks_page() -> void:
	var parts := {"coat": "Coat", "marks": "Markings", "extra": "Collar" if kind != "bunny" else "Ribbon"}
	for part: String in ["coat", "marks", "extra"]:
		var options := Pets.choices(kind, part)
		if options.is_empty():
			continue
		_body.add_child(UiStyle.label(tr(parts[part]), "SmallLabel"))
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", 10)
		row.add_theme_constant_override("v_separation", 10)
		var group := ButtonGroup.new()
		var current := str(Pets.look(kind).get(part, ""))
		for o: Array in options:
			var swatch := str(o[2])
			var b := UiStyle.story_button(tr(o[1]), false, "swatch_" + (swatch if not swatch.is_empty() else "none"))
			b.add_theme_font_size_override("font_size", mini(26, roundi(26 * UiStyle.text_scale())))
			b.toggle_mode = true
			b.button_group = group
			b.button_pressed = str(o[0]) == current
			var value := str(o[0])
			b.pressed.connect(func() -> void:
				Pets.set_look(kind, part, value)
				AudioService.play("place")
				_sync_title())
			row.add_child(b)
		_body.add_child(row)
	if Pets.choices(kind, "coat").is_empty():
		_body.add_child(UiStyle.label(tr("Young farm animals keep their own coats."), "SmallLabel"))


static func _kind_icon(k: String) -> String:
	return str({"cat": "cat", "bunny": "bunny", "bird": "bird", "lamb": "sheep", "puppy": "dog", "piglet": "pig"}.get(k, "heart"))
