class_name ToyKeyboardPanel
extends ModalPanel
## A children's keyboard to play anywhere (the music tile on the HUD): eight
## rainbow keys and five black ones, a piano or a bells voice, a row of fun
## sounds (a drum, a clap, a whistle, and the animals), and a few simple
## songs to follow: the next key to play glows. Nothing is scored.

const WHITE := [60, 62, 64, 65, 67, 69, 71, 72]
const BLACK := {61: 0, 63: 1, 66: 3, 68: 4, 70: 5} # note -> white key it sits after
const KEY_W := 70.0
const KEY_H := 170.0
const FUN := [["drum", "Drum"], ["clap", "Clap"], ["whistle", "Whistle"], ["dog", "Dog"], ["meow", "Cat"], ["sheep", "Sheep"], ["cow", "Cow"], ["hens", "Hen"]]

var _voice := "piano"
var _keys := {} # note -> Button
var _song: Array = []
var _song_name := ""
var _step := 0
var _hint: Label
var _arrow: Label


func show_keyboard() -> void:
	open(720)
	content.add_child(UiStyle.label(tr("Play a tune!"), "PromptLabel"))
	var voices := HBoxContainer.new()
	voices.add_theme_constant_override("separation", 10)
	var group := ButtonGroup.new()
	for v: Array in [["piano", "Piano"], ["bells", "Bells"]]:
		var b := UiStyle.button(tr(v[1]), false)
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = v[0] == _voice
		var voice: String = v[0]
		b.pressed.connect(func() -> void: _voice = voice)
		voices.add_child(b)
	content.add_child(voices)
	content.add_child(_keyboard())
	content.add_child(UiStyle.label(tr("Play a song: follow the glowing key."), "SmallLabel"))
	var songs := HFlowContainer.new()
	songs.add_theme_constant_override("h_separation", 8)
	songs.add_theme_constant_override("v_separation", 8)
	for name: String in ToyPiano.SONGS:
		var b := UiStyle.button(tr(name), false, "next")
		b.pressed.connect(func() -> void: _start_song(name))
		songs.add_child(b)
	content.add_child(songs)
	var fun := HFlowContainer.new()
	fun.add_theme_constant_override("h_separation", 8)
	fun.add_theme_constant_override("v_separation", 8)
	for f: Array in FUN:
		var b := UiStyle.button(tr(f[1]), false)
		var sound: String = f[0]
		b.pressed.connect(func() -> void: ToyPiano.play_fun(get_tree(), sound))
		fun.add_child(b)
	content.add_child(fun)
	_hint = UiStyle.label("", "SmallLabel")
	content.add_child(_hint)
	var done := UiStyle.button(tr("All done"), true, "yes")
	done.pressed.connect(close)
	add_buttons([done], 0)
	AudioService.narrate(tr("Play a tune! Tap the keys, or choose a song and follow the glowing key."))


func _keyboard() -> Control:
	var board := Control.new()
	board.custom_minimum_size = Vector2(KEY_W * WHITE.size(), KEY_H + 56)
	board.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for i in WHITE.size():
		var note: int = WHITE[i]
		var b := _key(ToyPiano.KEY_COLORS[note], Vector2(KEY_W - 4, KEY_H), ToyPiano.NAMES[note])
		b.position = Vector2(i * KEY_W, 34)
		board.add_child(b)
		_bind(b, note)
	for note: int in BLACK:
		var b := _key(Color("3b3430"), Vector2(KEY_W * 0.58, KEY_H * 0.6), "")
		b.position = Vector2((BLACK[note] + 1) * KEY_W - KEY_W * 0.29 - 2, 34)
		board.add_child(b)
		_bind(b, note)
	# The gold arrow over the next key of a song.
	_arrow = Label.new()
	_arrow.text = "▼"
	_arrow.add_theme_font_size_override("font_size", 30)
	_arrow.add_theme_color_override("font_color", Color("e8a33c"))
	_arrow.visible = false
	board.add_child(_arrow)
	return board


func _key(color: Color, size: Vector2, text: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = size
	b.size = size
	b.focus_mode = Control.FOCUS_NONE
	b.text = text
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_BOTTOM
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	for state: String in ["normal", "hover", "pressed", "focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = color.darkened(0.25) if state == "pressed" else (color.lightened(0.1) if state == "hover" else color)
		box.set_corner_radius_all(10)
		box.corner_radius_top_left = 2
		box.corner_radius_top_right = 2
		box.border_color = Color("5a3d28")
		box.set_border_width_all(2)
		box.content_margin_top = size.y - 50
		box.content_margin_bottom = 4
		b.add_theme_stylebox_override(state, box)
	b.add_theme_color_override("font_color", Color("3b3430"))
	return b


func _bind(b: Button, note: int) -> void:
	_keys[note] = b
	b.button_down.connect(func() -> void:
		ToyPiano.play_note(get_tree(), note, _voice)
		_played(note))


func _start_song(name: String) -> void:
	_song = ToyPiano.SONGS[name]
	_song_name = name
	_step = 0
	_hint.text = tr("Follow the glowing key: %s") % tr(name)
	_glow()


func _played(note: int) -> void:
	if _song.is_empty() or note != int(_song[_step]):
		return
	_step += 1
	if _step >= _song.size():
		_hint.text = tr("You played %s! Well done!") % tr(_song_name)
		AudioService.narrate(_hint.text)
		_song = []
	_glow()


## The next key of the song glows gold, with an arrow over it; the others
## are as they were.
func _glow() -> void:
	_arrow.visible = not _song.is_empty()
	if _arrow.visible:
		var key: Button = _keys[int(_song[_step])]
		_arrow.position = Vector2(key.position.x + key.custom_minimum_size.x / 2.0 - 12, 0)
	for note: int in _keys:
		var b: Button = _keys[note]
		var glow := not _song.is_empty() and note == int(_song[_step])
		for state: String in ["normal", "hover"]:
			var box := b.get_theme_stylebox(state) as StyleBoxFlat
			box.border_color = Color("f2b53c") if glow else Color("5a3d28")
			box.set_border_width_all(6 if glow else 2)
