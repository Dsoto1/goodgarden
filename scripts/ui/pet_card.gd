class_name PetCard
extends ModalPanel
## "My pets" (docs/design/PLAYTEST_FUN.md, section 1). The backpack opens the
## overview: eight picture cards, painted in the coat of each friend, with
## a question mark for friends to meet. Each pet has a page of its own
## with three big buttons: walk with me, its name, its looks.
##
## Every page keeps one frame, so nothing has to be looked for: the big live
## picture with the name under it on the left, only this page's choices on
## the right, "My pets" at the top left and "All done" at the bottom right.
## Back (or Esc) goes one step up, and closes the page at the top.
##
## Every choice applies at once, on the picture and on the animal in the
## world. A typed name is display only: it is never read aloud (buttons that
## show it carry a spoken word of their own), journalled or reported.

const HoldButton := preload("res://scripts/ui/parent_panel.gd").HoldButton
const Preview := preload("res://scripts/ui/pet_preview.gd")
const Pictures := preload("res://scripts/ui/pet_pictures.gd")
const Tiles := preload("res://scripts/ui/pet_tiles.gd")
const Paper := preload("res://scripts/ui/pet_paper.gd")
const Story := preload("res://scripts/ui/storybook.gd")

const WIDTH := 1000.0
const TALL := 770.0
const SIDE := 360.0 # the picture's column
const TARGET := 64.0 # the least a finger needs
## The page above each page.
const UP := {"letters": "name", "name": "pet", "looks": "pet", "pet": "all"}
## Where to meet each kind, and the picture to look for there. True to what
## makes each one ask to come home: see PetInvite, meadow_friends.gd (the
## rabbit hides from rain) and nesting_birds.gd (a twig, eggs, then chicks).
const MEET := {
	"bunny": ["bunny", "On a dry day, stand very still in the clover by your door."],
	"bird": ["bluebird", "Help the bluebirds by the bridge. Wait for the chicks."],
	"lamb": ["sheep", "Pet a lamb at the sheepfold by the village."],
	"puppy": ["dog", "Pet the little dog in the village."],
	"piglet": ["pig", "Pet a pig at Mrs. Hannah’s farm."],
	"calf": ["cow", "Pet a cow at Mrs. Hannah’s farm."],
	"foal": ["coat_foal_red", "Pet the horse at Mrs. Hannah’s farm."],
}

var kind := "cat"
## "all" (My pets), "pet" (a pet's own page), "name", "letters" or "looks".
var page := ""

var _left: VBoxContainer
var _right: VBoxContainer
var _aside: HBoxContainer # beside "All done"
var _done: Button
var _hint: Label
var _title: Label
var _preview: Preview
var _pictures := Pictures.new()
var _tiles := {} # kind -> its card on the overview
var _field: LineEdit
var _tray: Control
var _start: Control # what the keys and the gamepad begin on
var _keys := false # the last thing pressed was a key or a gamepad button
var _turned := false # a page has been turned since it opened
var _first_name := "" # the picture name kept while the child tries letters


## Opens on "My pets", all eight kinds.
func show_all() -> void:
	_frame()
	page = "all"
	_fill("")


## Opens on one pet (or the walking pet, or the cat) at `start_page`.
func show_pet(pet_kind := "", start_page := "name") -> void:
	kind = pet_kind if Pets.is_kind(pet_kind) and Pets.is_home(pet_kind) else ""
	if kind.is_empty():
		kind = Pets.walking() if not Pets.walking().is_empty() else "cat"
	_frame()
	page = start_page if UP.has(start_page) else "pet"
	_fill("")


## Turns to another page, of another pet if `to_kind` is given.
## A button on the changing page connects with CONNECT_DEFERRED. Godot
## still checks the button after its pressed signal during a touch release.
## The permanent My pets button and in-place choices can act immediately.
func go(to_page: String, to_kind := "") -> void:
	var from := page
	if Pets.is_kind(to_kind) and Pets.is_home(to_kind):
		kind = to_kind
	page = to_page
	_turned = true
	AudioService.play("page")
	_fill(from)


## One step up. False when there is none, and Back closes the page: on "My
## pets", and on the page it opened with (a new pet's first pat).
func back() -> bool:
	if not _turned or not UP.has(page):
		return false
	go(UP[page])
	return true


# --- The frame ---------------------------------------------------------------

func _frame() -> void:
	_keys = AudioService.navigated_recently()
	get_viewport().gui_release_focus()
	painted_page(WIDTH, "meadow", Color("fff3db"))
	content.add_theme_constant_override("separation", 12)
	var middle := HBoxContainer.new()
	middle.add_theme_constant_override("separation", 24)
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(middle)
	_left = VBoxContainer.new()
	_left.add_theme_constant_override("separation", 10)
	_left.custom_minimum_size.x = SIDE
	middle.add_child(_left)
	_right = VBoxContainer.new()
	_right.add_theme_constant_override("separation", 10)
	_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.add_child(_right)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 20)
	content.add_child(foot)
	_aside = HBoxContainer.new()
	_aside.add_theme_constant_override("separation", 10)
	_aside.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(_aside)
	_done = UiStyle.button(tr("All done"), true, "yes")
	_done.custom_minimum_size = Vector2(190, TARGET)
	_done.size_flags_vertical = Control.SIZE_SHRINK_END
	_done.pressed.connect(close)
	foot.add_child(_done)
	_fit_to_screen()
	get_viewport().size_changed.connect(_fit_to_screen)


## One size for every page: turning a page moves nothing but its choices.
func _fit_to_screen() -> void:
	if not is_inside_tree() or content == null:
		return
	var view := get_viewport_rect().size
	(content.get_parent() as Control).custom_minimum_size = Vector2(minf(WIDTH, view.x - 40.0), minf(TALL, view.y - 24.0))


func _fill(from: String) -> void:
	for box: Container in [_right, _aside]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	_tiles.clear()
	_field = null
	_tray = null
	_hint = null
	_start = null
	_left.visible = page != "all"
	if page != "all":
		# Opening a pet's page is getting to know it (a new one leaves the gate).
		Pets.mark_met(kind)
		_pet_side()
	match page:
		"all":
			_all_page()
		"pet":
			_pet_page(from)
		"name":
			_name_page(from)
		"letters":
			_letters_page()
		"looks":
			_looks_page()
	if _keys and _start:
		_focus_button.call_deferred(_start)


## "My pets", the live picture and the name: the same on every page of a pet.
func _pet_side() -> void:
	if _preview == null:
		var home := Tiles.WideButton.new("pets", tr("My pets"))
		home.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		home.pressed.connect(func() -> void: go("all"))
		_left.add_child(home)
		_preview = Preview.new()
		_preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_left.add_child(_preview)
		_title = UiStyle.label("", "HeadingLabel")
		_title.autowrap_mode = TextServer.AUTOWRAP_OFF
		_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_left.add_child(_title)
	_sync()


## The picture, the name and the footprints as they are now.
func _sync() -> void:
	if _title == null:
		return
	_title.text = Pets.display_name(kind) if Pets.is_named(kind) else tr("Your %s") % tr(str(Pets.WORDS[kind]))
	# The longest name still fits under the picture.
	_title.remove_theme_font_size_override("font_size")
	var px := _title.get_theme_font_size("font_size")
	while px > 20 and _title.get_theme_font("font").get_string_size(_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > SIDE:
		px -= 2
	_title.add_theme_font_size_override("font_size", px)
	_preview.show_pet(kind)
	_preview.name_picture = _name_picture(Pets.picture_name(kind))
	_preview.walking = Pets.walking() == kind


## A page's name beside the little arrow that goes one step back.
func _heading(text: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var arrow := Tiles.BackArrow.new()
	arrow.set_meta(&"spoken", tr("Back"))
	arrow.pressed.connect(go.bind(UP[page]), CONNECT_DEFERRED)
	row.add_child(arrow)
	var words := UiStyle.label(text, "HeadingLabel")
	words.autowrap_mode = TextServer.AUTOWRAP_OFF
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(words)
	_right.add_child(row)


## The room beside the picture. Choices share it out between them, so nothing
## scrolls; if a page ever holds more, it scrolls here and the rest stays put.
## (The buttons keep every touch to themselves: a small finger that slides a
## little on its button must still press it.)
func _room() -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = "Room"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right.add_child(scroll)
	var pad := MarginContainer.new() # for the focus ring at the edges
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "top", "right", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 6)
	scroll.add_child(pad)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	pad.add_child(box)
	return box


# --- My pets -----------------------------------------------------------------

func _all_page() -> void:
	var top := HBoxContainer.new()
	top.custom_minimum_size.y = TARGET
	top.add_theme_constant_override("separation", 12)
	var glyph := Icon.Glyph.new("pets", 54.0)
	glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(glyph)
	var words := UiStyle.label(tr("My pets"), "HeadingLabel")
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(words)
	if Settings.get_value("guide_bird"):
		# The bird that shows the way is a friend too, though no pet of the pen.
		var guide := Tiles.WideButton.new("guide_bird", Pets.display_name(Pets.GUIDE) if Pets.is_named(Pets.GUIDE) else tr("My guide bird"))
		guide.name = "Guide"
		var feathers := str(Pets.look(Pets.GUIDE).coat)
		guide.picture = _pictures.stamp("guide") if feathers == "bluebird" else _pictures.accessory(Pets.GUIDE, "coat", feathers)
		guide.set_meta(&"spoken", Pets.spoken_name(Pets.GUIDE))
		guide.pressed.connect(go.bind("pet", Pets.GUIDE), CONNECT_DEFERRED)
		top.add_child(guide)
	_right.add_child(top)
	var grid := GridContainer.new()
	grid.columns = Pictures.COLUMNS
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 14)
	_right.add_child(grid)
	for k: String in Pets.KINDS:
		var home := Pets.is_home(k)
		var word := tr(str(Pets.WORDS[k]))
		var shown := (Pets.display_name(k) if Pets.is_named(k) else tr("Your %s") % word) if home else tr("Meet a %s") % word
		var look := Pets.look(k) if home else {}
		var t := Tiles.PetTile.new(k, shown, home, Pets.walking() == k, _pictures.portrait(k, look.get("coat", "")))
		if not str(look.get("extra", "")).is_empty():
			t.accessory = _pictures.accessory(k, "extra", look.extra)
		t.set_meta(&"spoken", Pets.spoken_name(k) if home else shown)
		if home:
			t.pressed.connect(go.bind("pet", k), CONNECT_DEFERRED)
		else:
			t.pressed.connect(_say_where.bind(k))
		grid.add_child(t)
		_tiles[k] = t
	_start = _tiles[kind if _tiles.has(kind) and Pets.is_home(kind) else "cat"]
	_strip([], tr("Tap a pet to see it.") if Pets.home_kinds().size() == Pets.KINDS.size() else tr("Tap a question mark to find a new friend."))
	AudioService.narrate(tr("Here are your pets. Tap one to see it."))


## Where to meet a kind that is not home yet, in words and pictures, on the
## page and aloud. It changes nothing.
func _say_where(k: String) -> void:
	for tile: Tiles.PetTile in _tiles.values():
		tile.highlight(tile.kind == k)
	AudioService.play("place")
	var hint := tr(str(MEET[k][1]))
	if k in ["foal", "calf", "piglet"] and not Roads.place_open("farmlands"):
		hint = tr("The farm road opens next Monday!")
	_strip([str(MEET[k][0]), "come_home"], hint)
	AudioService.narrate(hint)


## The line beside "All done". With pictures it is an answer to a tap, on a
## slip of paper that a child's eye catches; without, a quiet word of help.
func _strip(icons: Array[String], text: String) -> void:
	for c in _aside.get_children():
		_aside.remove_child(c)
		c.queue_free()
	var slip := PanelContainer.new()
	slip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slip.add_theme_stylebox_override("panel", Paper.slip(not icons.is_empty()))
	_aside.add_child(slip)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	slip.add_child(row)
	for icon in icons:
		var g := Icon.Glyph.new(icon, 54.0)
		g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(g)
	_hint = UiStyle.label(text, "SmallLabel")
	_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_hint)
	# Always room for two lines, so the cards above never move.
	_hint.custom_minimum_size.y = maxf(54.0, _hint.get_line_height() * 2.0 + _hint.get_theme_constant("line_spacing"))
	if not icons.is_empty() and not Settings.get_value("reduced_motion"):
		slip.modulate.a = 0.0
		slip.create_tween().tween_property(slip, "modulate:a", 1.0, 0.25)


# --- A pet's own page --------------------------------------------------------

func _pet_page(from: String) -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right.add_child(box)
	if Pets.may_walk() and kind != Pets.GUIDE:
		var together := HBoxContainer.new()
		together.add_theme_constant_override("separation", 16)
		together.size_flags_vertical = Control.SIZE_EXPAND_FILL
		box.add_child(together)
		var play := Tiles.PlayButton.new(kind)
		play.pressed.connect(_play.bind(play), CONNECT_DEFERRED)
		together.add_child(play)
		var walk := Tiles.WalkButton.new(Pets.walking() == kind, _pictures.stamp("boots"))
		walk.set_meta(&"spoken", walk.words())
		walk.pressed.connect(func() -> void:
			Pets.set_walking(kind if walk.button_pressed else "")
			walk.set_meta(&"spoken", walk.words())
			AudioService.play("place")
			AudioService.narrate((tr("%s walks with you.") if walk.button_pressed else tr("%s stays home.")) % Pets.spoken_name(kind))
			_sync())
		together.add_child(walk)
		_start = walk
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(row)
	var name_door := Tiles.Doorway.new(_pictures.stamp("name"), tr("Name"))
	name_door.pressed.connect(go.bind("name"), CONNECT_DEFERRED)
	row.add_child(name_door)
	var looks_door := Tiles.Doorway.new(_pictures.stamp("looks"), tr("Looks"))
	looks_door.pressed.connect(go.bind("looks"), CONNECT_DEFERRED)
	row.add_child(looks_door)
	if from == "looks":
		_start = looks_door
	elif from == "name" or _start == null:
		_start = name_door
	if kind in Pets.PEN_KINDS:
		# For grown-ups: small, held, and far from the big buttons.
		var home := Homeward.new(tr("Hold: back to its first home"))
		home.held.connect(func() -> void:
			Pets.send_back(kind)
			go("all")
			_strip(["come_home"], tr("It went back to its first home. You can meet it there again.")))
		_aside.add_child(home)
	AudioService.narrate(tr("This is %s.") % Pets.spoken_name(kind))


## The backpack has already put itself away. Leave the book open until
## we know there's room to play. A hint fits on the same illustrated tile,
## so the other choices and the grown-up's hold stay where they were.
func _play(button: Tiles.PlayButton) -> void:
	if is_queued_for_deletion() or not is_instance_valid(button) or not button.is_inside_tree():
		return
	if not Pets.may_walk() or not Pets.is_home(kind) or button.kind != kind:
		return
	var follower := get_tree().get_first_node_in_group("pet_follower") as PetFollower
	var hint := follower.play_hint() if follower else tr("Let's go outside to play.")
	if not hint.is_empty():
		button.hint = hint
		button.set_meta(&"spoken", hint)
		button.queue_redraw()
		AudioService.narrate(hint)
		return
	close()
	follower.play_with.call_deferred(kind)


# --- Its name ----------------------------------------------------------------

func _name_page(from: String) -> void:
	_heading(tr("Name"))
	var grid := _grid(_room(), 3)
	var group := ButtonGroup.new()
	for p: Array in Pets.PICTURE_NAMES:
		var id: String = p[0]
		var word := tr(str(p[1]))
		var t := Tiles.Choice.new("name_" + id, word)
		t.picture = _name_picture(id)
		t.button_group = group
		t.button_pressed = Pets.picture_name(kind) == id
		t.pressed.connect(func() -> void:
			Pets.set_picture_name(kind, id)
			(grid.get_child(-1) as Tiles.Choice).chosen = false
			AudioService.play("place")
			AudioService.narrate(word)
			_sync())
		grid.add_child(t)
		if t.button_pressed or _start == null:
			_start = t
	var own := Tiles.Choice.new("letters", tr("My own name"), false)
	own.chosen = not Pets.typed_name(kind).is_empty()
	own.pressed.connect(go.bind("letters"), CONNECT_DEFERRED)
	grid.add_child(own)
	if from == "letters" or own.chosen:
		_start = own
	if from.is_empty(): # a new pet's first pat
		AudioService.narrate(tr("This is %s. Choose a name, if you like.") % Pets.spoken_name(kind))
	else:
		AudioService.narrate(tr("Choose a name."))


## The painted picture of a name (null for a name in the child's own letters).
static func _name_picture(id: String) -> Texture2D:
	for i in Pets.PICTURE_NAMES.size():
		if Pets.PICTURE_NAMES[i][0] == id:
			return Story.cell("names", i, 4, 2)
	return null


## The child's own letters: the field, A to Z and a rubber.
func _letters_page() -> void:
	_heading(tr("My own name"))
	_first_name = Pets.picture_name(kind)
	var box := _room()
	_field = _name_field()
	box.add_child(_field)
	_field.add_theme_font_size_override("font_size", Paper.letters(_field, "HeadingLabel"))
	_tray = _letter_tray()
	box.add_child(_tray)
	AudioService.narrate(tr("Tap the letters to write a name."))


func _name_field() -> LineEdit:
	var field := LineEdit.new()
	field.max_length = Pets.MAX_NAME
	field.custom_minimum_size.y = TARGET
	field.placeholder_text = tr("Type a name")
	field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT
	field.text = Pets.typed_name(kind)
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color("fffef7")
	paper.border_color = UiStyle.PAPER_EDGE
	paper.set_border_width_all(3)
	paper.set_corner_radius_all(12)
	paper.set_content_margin_all(8)
	paper.content_margin_left = 18
	field.add_theme_stylebox_override("normal", paper)
	field.add_theme_stylebox_override("focus", paper)
	field.add_theme_color_override("font_color", UiStyle.INK)
	field.add_theme_color_override("caret_color", UiStyle.INK)
	field.add_theme_color_override("font_placeholder_color", Color("8a7a66"))
	field.text_changed.connect(_typed)
	return field


## Big letters in order, seven to a row, and a wide rubber at the end.
func _letter_tray() -> Control:
	var tray := VBoxContainer.new()
	tray.add_theme_constant_override("separation", 5) # in all, just high enough at the largest letters
	tray.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var row: HBoxContainer
	for i in 27:
		if i % 7 == 0:
			row = HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			row.size_flags_vertical = Control.SIZE_EXPAND_FILL
			tray.add_child(row)
		var b: Button = Tiles.Key.new(String.chr(65 + i)) if i < 26 else Tiles.WideButton.new("rub_out", "")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		row.add_child(b)
		if i < 26:
			b.pressed.connect(write.bind((b as Tiles.Key).letter))
		else:
			b.size_flags_stretch_ratio = 2.11 # two keys and the gap between them
			b.set_meta(&"spoken", tr("Rub out"))
			b.pressed.connect(rub_out)
		if i == 0:
			_start = b
	return tray


## Adds a letter to the name the child is writing, and says its sound.
func write(letter: String) -> void:
	if _field == null or _field.text.length() >= Pets.MAX_NAME:
		return
	_field.text += letter.to_upper() if _field.text.is_empty() else letter.to_lower()
	_typed(_field.text)
	var sound := Tiles.Key.sound(letter)
	if not sound.is_empty():
		AudioService.narrate(sound, true)


func rub_out() -> void:
	if _field == null or _field.text.is_empty():
		return
	_field.text = _field.text.left(-1)
	_typed(_field.text)


func _typed(text: String) -> void:
	Pets.set_typed_name(kind, text)
	# With every letter rubbed out, the picture name it had comes back.
	if not Pets.is_named(kind) and not _first_name.is_empty():
		Pets.set_picture_name(kind, _first_name)
	_sync()


# --- Its looks ---------------------------------------------------------------

func _looks_page() -> void:
	_heading(tr("Looks"))
	var box := _room()
	var parts: Array[String] = []
	for part: String in ["coat", "marks", "extra"]:
		if not Pets.choices(kind, part).is_empty():
			parts.append(part)
	# The pictures say what each row is for, so no words stand between them.
	for part in parts:
		var options := Pets.choices(kind, part)
		# A collar alone has the whole page, so its pictures are bigger.
		var row := _grid(box, 3 if parts.size() == 1 else options.size())
		row.name = part.capitalize()
		var group := ButtonGroup.new()
		var current := str(Pets.look(kind).get(part, ""))
		for o: Array in options:
			var value := str(o[0])
			var word := tr(str({"bunny": "No ribbon", Pets.GUIDE: "No scarf"}.get(kind, o[1]))) if value.is_empty() else tr(str(o[1]))
			var t := Tiles.Choice.new(_look_icon(part, value), word)
			if part == "coat" and kind != Pets.GUIDE:
				t.portrait = _pictures.portrait(kind, value)
			elif part != "marks":
				t.picture = _pictures.accessory(kind, part, value)
				t.crossed_out = value.is_empty()
			t.two_lines = parts.size() > 1
			t.part = 0.9 if parts.size() == 1 else 0.8
			t.button_group = group
			t.button_pressed = value == current
			t.pressed.connect(func() -> void:
				Pets.set_look(kind, part, value)
				AudioService.play("place")
				AudioService.narrate(t.caption)
				_sync()
				if part == "coat":
					_recolour())
			row.add_child(t)
			if _start == null and t.button_pressed:
				_start = t
	AudioService.narrate(tr("Choose how %s looks.") % Pets.spoken_name(kind))


## What a choice would look like: the pet in that coat, the pet as it is now
## with those markings, or the collar itself.
func _look_icon(part: String, value: String) -> String:
	match part:
		"coat":
			return "coat_%s_%s" % [kind, value]
		"marks":
			return "mark_%s_%s_%s" % [kind, value, Pets.look(kind).coat]
	return str({"bunny": "bow_", Pets.GUIDE: "scarf_"}.get(kind, "collar_")) + (value if not value.is_empty() else "none")


## A new coat shows on the little pictures of the markings too.
func _recolour() -> void:
	for t in _right.find_children("*", "Button", true, false):
		if t is Tiles.Choice and (t as Tiles.Choice).kind.begins_with("mark_"):
			var bits := (t as Tiles.Choice).kind.split("_")
			(t as Tiles.Choice).kind = _look_icon("marks", bits[2])
			(t as Control).queue_redraw()


func _grid(box: VBoxContainer, columns: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12 if columns < 5 else 8)
	grid.add_theme_constant_override("v_separation", 12)
	box.add_child(grid)
	return grid


# --- Keys and gamepad --------------------------------------------------------

## The ring that shows where the keys are appears once keys are used; a
## finger never sees it on something that has not been chosen.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		_keys = false
	elif event.is_pressed() and (event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion or event is InputEventAction):
		_keys = true


func _unhandled_input(event: InputEvent) -> void:
	if page == "letters" and _typed_on_keys(event):
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		if not back():
			close()
		get_viewport().set_input_as_handled()
		return
	for action: String in ["ui_left", "ui_right", "ui_up", "ui_down", "ui_focus_next", "ui_focus_prev"]:
		if event.is_action_pressed(action):
			var at := get_viewport().gui_get_focus_owner()
			if _start and (at == null or not is_ancestor_of(at)):
				_start.grab_focus()
				get_viewport().set_input_as_handled()
			return


## A real keyboard writes too, without looking for the field first (P is a
## letter here, not "pause").
func _typed_on_keys(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.ctrl_pressed or key.meta_pressed or key.alt_pressed:
		return false
	if key.keycode == KEY_BACKSPACE:
		rub_out()
		return true
	var letter := Pets.clean(String.chr(key.unicode)) if key.unicode > 32 else ""
	if letter.is_empty():
		return false
	if not key.echo:
		write(letter)
	return true


## The grown-ups' way to send a pet back: held for two seconds, with a green
## line that fills along its foot.
class Homeward:
	extends HoldButton

	func _init(words: String) -> void:
		super(words, 2.0)
		custom_minimum_size = Vector2(0, TARGET)
		size_flags_vertical = Control.SIZE_SHRINK_END
		var plain := StyleBoxFlat.new()
		plain.bg_color = Color(1, 1, 1, 0.25)
		plain.border_color = Color("d9c59b")
		plain.set_border_width_all(2)
		plain.set_corner_radius_all(14)
		plain.content_margin_left = 16
		plain.content_margin_right = 16
		for state: String in ["normal", "hover", "pressed"]:
			add_theme_stylebox_override(state, plain)
		for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			add_theme_color_override(state, Color("7d6a50"))

	func _ready() -> void:
		add_theme_font_size_override("font_size", get_theme_font_size("font_size", "SmallLabel"))

	func _draw() -> void:
		if progress > 0.0:
			var line := Rect2(14, size.y - 12.0, (size.x - 28.0) * progress, 6)
			draw_rect(line, UiStyle.LEAF)
