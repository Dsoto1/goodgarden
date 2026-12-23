class_name ToyKeyboardPanel
extends ModalPanel
## A children's keyboard to play anywhere (the music tile on the HUD): eight
## rainbow keys and five black ones, a piano or a bells voice, a row of fun
## sounds (a drum, a clap, a whistle, and the animals), and a few simple
## songs to follow: the next key to play glows. Nothing is scored. Every finger
## plays, and a finger that slides plays each key it comes to.

const WHITE := [60, 62, 64, 65, 67, 69, 71, 72]
const BLACK := {61: 0, 63: 1, 66: 3, 68: 4, 70: 5} # note -> white key it sits after
const KEY_W := 104.0
const KEY_H := 168.0
const LINE_GAP := 10.0 # between the lines of the stave
const STEM := 32.0
const FUN := [["drum", "Drum"], ["clap", "Clap"], ["whistle", "Whistle"], ["dog", "Dog"], ["meow", "Cat"], ["sheep", "Sheep"], ["cow", "Cow"], ["hens", "Hen"]]

var _voice := "piano"
var _keys := {} # note -> Button
var _fingers := {} # finger (-1 is the mouse) -> the note of the key it is on, or 0
var _drummed := -1 # the frame in which a button played a fun sound
var _song: Array = []
var _song_name := ""
var _step := 0
var _lit := -1
var _hint: Label
var _arrow: Control
var _listen: Button
var _preview: Timer
var _index := 0
var _page: VBoxContainer
var _book: VBoxContainer
var _staff: Control
var _free: Button
var _badge: Icon.Glyph


func show_keyboard() -> void:
	painted_page(930, "desk")
	content.add_theme_constant_override("separation", 5)
	_page = VBoxContainer.new()
	_page.add_theme_constant_override("separation", 4)
	content.add_child(_page)
	var tools := HFlowContainer.new()
	tools.alignment = FlowContainer.ALIGNMENT_CENTER
	tools.add_theme_constant_override("h_separation", 10)
	_page.add_child(tools)
	var group := ButtonGroup.new()
	for v: Array in [["piano", "Piano"], ["bells", "Bells"]]:
		var b := UiStyle.story_button(tr(v[1]), false, v[0])
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = v[0] == _voice
		var voice: String = v[0]
		b.pressed.connect(func() -> void:
			_voice = voice
			_make_ready())
		tools.add_child(b)
	var songs := UiStyle.story_button("Songs", false, "book")
	songs.pressed.connect(_show_book)
	tools.add_child(songs)
	_listen = UiStyle.story_button("Listen", false, "speaker")
	_listen.pressed.connect(_demo)
	_listen.hide()
	tools.add_child(_listen)
	_free = UiStyle.story_button("Free play", false, "music")
	_free.pressed.connect(_free_play)
	_free.hide()
	tools.add_child(_free)
	_preview = Timer.new()
	_preview.one_shot = true
	_preview.timeout.connect(_sample)
	add_child(_preview)
	var header := HBoxContainer.new()
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	header.add_theme_constant_override("separation", 14)
	_page.add_child(header)
	_badge = Icon.Glyph.new("bird", 50)
	header.add_child(_badge)
	_hint = UiStyle.label("Play a tune or open the songbook!", "PromptLabel")
	_hint.autowrap_mode = TextServer.AUTOWRAP_OFF # beside the picture, on one line
	header.add_child(_hint)
	_staff = Control.new()
	_staff.custom_minimum_size.y = 72
	_staff.draw.connect(_draw_staff)
	_page.add_child(_staff)
	_page.add_child(_keyboard())
	var fun := HBoxContainer.new()
	fun.alignment = BoxContainer.ALIGNMENT_CENTER
	fun.add_theme_constant_override("separation", 5)
	for f: Array in FUN:
		var sound: String = f[0]
		var b := Icon.Tile.new({"meow":"cat", "hens":"hen"}.get(sound, sound), tr(f[1]))
		b.custom_minimum_size = Vector2(102, 94)
		b.set_meta(&"spoken", tr(f[1]))
		# At the touch, like a real drum, and with as many fingers as one likes:
		# the engine makes a mouse, and so a press, of the first one only.
		b.button_down.connect(func() -> void:
			_drummed = Engine.get_process_frames()
			ToyPiano.play_fun(get_tree(), sound))
		b.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventScreenTouch and event.pressed:
				if _drummed != Engine.get_process_frames():
					ToyPiano.play_fun(get_tree(), sound)
				_drummed = -1)
		fun.add_child(b)
	_page.add_child(fun)
	_book = VBoxContainer.new()
	_book.hide()
	content.add_child(_book)
	var done := UiStyle.story_button(tr("All done"), true, "yes")
	done.pressed.connect(close)
	add_buttons([done], 0)
	_make_ready()
	AudioService.narrate(tr("Play a tune! Tap the keys, or choose a song and follow the glowing key."))


## Unpacks whatever the page can play, a little each frame, so that the first
## touch of a key sounds as quickly as the next ones.
func _make_ready() -> void:
	var sounds := (WHITE + BLACK.keys()).map(func(note: int) -> AudioStream: return ToyPiano._note(note, _voice))
	for f: Array in FUN:
		sounds.append_array([ToyPiano._fun(f[0])] if ToyPiano.FUN.has(f[0]) else AudioService._recorded(f[0]))
	for sound: AudioStream in sounds:
		if AudioService.unpack(sound):
			await get_tree().process_frame
			if not is_inside_tree():
				return


## The song on a stave of five lines, each note where music puts it: middle C
## hangs on a short line of its own, and stems are whole. They turn down from
## the middle line up, so the row stays low.
func _draw_staff() -> void:
	var width := _staff.size.x
	var low := _staff.size.y - 22.0 # the bottom line, where E sits
	var line := Color("d9bb88")
	for k in 5:
		_staff.draw_line(Vector2(12, low - k * LINE_GAP), Vector2(width - 12, low - k * LINE_GAP), line, 1.5)
	var notes: Array = WHITE if _song.is_empty() else _song
	var gap := minf(63.0, (width - 40.0) / notes.size())
	for i in notes.size():
		var note: int = notes[i]
		var place := WHITE.find(note)
		var pos := Vector2(width / 2 + (i - (notes.size() - 1) * 0.5) * gap, low + (2 - place) * LINE_GAP * 0.5)
		var active := not _song.is_empty() and i == (_step if _preview.is_stopped() else _index - 1)
		if active:
			_staff.draw_circle(pos, 15, Color("f6b83b"))
		if place == 0:
			_staff.draw_line(pos - Vector2(14, 0), pos + Vector2(14, 0), line.darkened(0.2), 2.0)
		var ink := Color("397357") if i < _step else Color("67412e")
		var up := 1.0 if place < 6 else -1.0
		_staff.draw_line(pos + Vector2(7.5 * up, 0), pos + Vector2(7.5 * up, -STEM * up), ink, 3, true)
		_staff.draw_circle(pos, 9, ink)
		_staff.draw_circle(pos, 6, ToyPiano.KEY_COLORS[note] if i >= _step else Color("397357"))


func _show_book() -> void:
	_stop_demo()
	_page.hide()
	for old in _book.get_children():
		_book.remove_child(old)
		old.queue_free()
	_book.show()
	var title := UiStyle.label("My songbook", "HeadingLabel")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color("134e46"))
	_book.add_child(title)
	var available := ToyPiano.available()
	var help := "Play a new tune all the way through to find another." if available < ToyPiano.SONGS.size() else "All the songs are here. Which shall we play?"
	_book.add_child(UiStyle.label(help, "SmallLabel"))
	var grid := HFlowContainer.new()
	grid.alignment = FlowContainer.ALIGNMENT_CENTER
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_book.add_child(grid)
	for i in available:
		var song: String = ToyPiano.SONGS.keys()[i]
		var b := Icon.Tile.new(ToyPiano.SONG_ART[i], tr(song))
		b.custom_minimum_size = Vector2(266, 120)
		b.set_meta(&"spoken", tr(song))
		if ToyPiano.learned(i):
			var badge := Icon.Glyph.new("yes", 38)
			badge.position = Vector2(12, 12)
			b.add_child(badge)
		b.pressed.connect(_start_song.bind(song))
		grid.add_child(b)
	var back := UiStyle.story_button("Back to the keys", false, "piano")
	back.pressed.connect(_show_keys)
	_book.add_child(back)
	refit()


func _show_keys() -> void:
	_book.hide()
	_page.show()
	var scroll := content.get_node_or_null("FitScroll") as ScrollContainer
	if scroll:
		scroll.scroll_vertical = 0
	refit()


func _free_play() -> void:
	_stop_demo()
	_song = []
	_step = 0
	_hint.text = "Play your own tune!"
	_badge.kind = "music"
	_badge.queue_redraw()
	_free.hide()
	_listen.hide()
	_glow()


func _demo() -> void:
	if not _preview.is_stopped():
		_stop_demo()
		return
	_index = 0
	_listen.text = "Stop"
	(_listen as Icon.IconButton).kind = "stop"
	_sample()


func _sample() -> void:
	if _index >= _song.size():
		_stop_demo()
		return
	ToyPiano.play_note(get_tree(), _song[_index], _voice)
	var rhythm: String = ToyPiano.RHYTHMS[_song_name]
	_preview.start(0.23 * int(rhythm[_index]))
	_index += 1
	_glow()


func _stop_demo() -> void:
	_preview.stop()
	_listen.text = "Listen"
	(_listen as Icon.IconButton).kind = "speaker"
	_glow()


func _keyboard() -> Control:
	var board := Control.new()
	board.custom_minimum_size = Vector2(KEY_W * WHITE.size() + 24, KEY_H + 62)
	board.draw.connect(func() -> void:
		var oak := UiStyle.card(Color("814528"), 22)
		oak.border_color = Color("542e24")
		board.draw_style_box(oak, Rect2(Vector2.ZERO, board.size))
		board.draw_line(Vector2(16,29),Vector2(board.size.x-16,29),Color("d7974f"),3)
		for x in [19, board.size.x - 19]:
			board.draw_circle(Vector2(x,16),5,Color("ffd36d")))
	board.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	board.gui_input.connect(_touched.bind(Vector2.ZERO))
	for i in WHITE.size():
		var note: int = WHITE[i]
		var b := _key(ToyPiano.KEY_COLORS[note], Vector2(KEY_W - 4, KEY_H), ToyPiano.NAMES[note])
		b.position = Vector2(14 + i * KEY_W, 39)
		board.add_child(b)
		_bind(b, note)
	for note: int in BLACK:
		var b := _key(Color("3b3430"), Vector2(KEY_W * 0.58, KEY_H * 0.6), "")
		b.position = Vector2((BLACK[note] + 1) * KEY_W - KEY_W * 0.29 + 12, 39)
		board.add_child(b)
		_bind(b, note)
	# The gold arrow over the next key of a song.
	_arrow = Control.new()
	_arrow.mouse_filter = MOUSE_FILTER_IGNORE
	_arrow.draw.connect(func() -> void:
		_arrow.draw_circle(Vector2(12,16),14,Color("ffe08e"))
		_arrow.draw_colored_polygon(PackedVector2Array([Vector2(2,13),Vector2(22,13),Vector2(12,24)]),Color("76362a")))
	_arrow.visible = false
	board.add_child(_arrow)
	return board


func _key(color: Color, size: Vector2, text: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = size
	b.size = size
	b.focus_mode = Control.FOCUS_NONE
	b.text = text
	b.add_theme_font_size_override("font_size", 32)
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_BOTTOM
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	for state: String in ["normal", "hover", "pressed", "focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = color.lightened(0.1) if state == "hover" else color
		box.set_corner_radius_all(10)
		box.corner_radius_top_left = 2
		box.corner_radius_top_right = 2
		box.border_color = Color("5a3d28")
		box.set_border_width_all(2)
		box.content_margin_top = size.y - 68 if not text.is_empty() else 2
		box.content_margin_bottom = 4
		b.add_theme_stylebox_override(state, box)
	b.add_theme_color_override("font_color", Color("3b3430"))
	return b


func _bind(b: Button, note: int) -> void:
	_keys[note] = b
	b.gui_input.connect(_touched.bind(b.position))


## A finger or the mouse on the keys. The engine makes a mouse of the first
## finger only, and a button never lets go of the finger that pressed it, so
## the keys are played from the touches themselves.
func _touched(event: InputEvent, from: Vector2) -> void:
	var finger := -1
	var down := false
	if event is InputEventScreenTouch:
		finger = event.index
		down = event.pressed
	elif event is InputEventScreenDrag:
		finger = event.index
		down = _fingers.has(finger)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
		down = event.pressed
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		down = _fingers.has(finger)
	else:
		return
	var was: int = _fingers.get(finger, 0)
	var note := _key_at(from + event.position) if down else 0
	if down:
		_fingers[finger] = note
	else:
		_fingers.erase(finger)
	if note != was:
		for n: int in [was, note]:
			if n > 0:
				_keys[n].self_modulate = Color(0.75, 0.75, 0.75) if n in _fingers.values() else Color.WHITE
		if note > 0:
			_play(note)


## The key at a place on the board, or 0. The black ones lie on top, and a
## finger that comes down on the wood just beside a key means that key.
func _key_at(at: Vector2) -> int:
	for note: int in BLACK.keys() + WHITE:
		var b: Button = _keys[note]
		if Rect2(b.position, b.size).grow_individual(2, 0 if BLACK.has(note) else 16, 2, 0 if BLACK.has(note) else 16).has_point(at):
			return note
	return 0


func _play(note: int) -> void:
	ToyPiano.play_note(get_tree(), note, _voice)
	if not _preview.is_stopped():
		_stop_demo()
	_played(note)
	# Listening to a preview doesn't count as the child's own music.
	if Days.weekday() == "saturday" and not SaturdayPlan.done(SaturdayPlan.MUSIC):
		WorldState.set_fact(SaturdayPlan.MUSIC, Days.current_day)
		SaveService.autosave()


func _start_song(name: String) -> void:
	_show_keys()
	_listen.show()
	_free.show()
	_badge.kind = ToyPiano.SONG_ART[ToyPiano.SONGS.keys().find(name)]
	_badge.queue_redraw()
	_song = ToyPiano.SONGS[name]
	_song_name = name
	_step = 0
	_hint.text = tr(name)
	_glow()


func _played(note: int) -> void:
	if _song.is_empty() or note != int(_song[_step]):
		return
	_step += 1
	if _step >= _song.size():
		var old := ToyPiano.available()
		WorldState.set_fact(ToyPiano.SONG_FACT + str(ToyPiano.SONGS.keys().find(_song_name)), true)
		_hint.text = "New song! " + str(ToyPiano.SONGS.keys()[old]) if ToyPiano.available() > old else "You played " + _song_name + "!"
		_listen.hide()
		_step = 0
		_badge.kind = "yes"
		_badge.queue_redraw()
		refit()
		AudioService.narrate(_hint.text)
		_song = []
	_glow()


## The next key of the song glows gold, with an arrow over it; the others
## are as they were.
func _glow() -> void:
	_staff.queue_redraw()
	var at := _step if _preview.is_stopped() else _index - 1
	_arrow.visible = not _song.is_empty()
	if _arrow.visible:
		var key: Button = _keys[int(_song[at])]
		_arrow.position = Vector2(key.position.x + key.custom_minimum_size.x / 2.0 - 12, 0)
	var next := -1 if _song.is_empty() else int(_song[at])
	if next == _lit:
		return
	var previous := _lit
	_lit = next
	for note: int in [previous, next]:
		if note < 0:
			continue
		var b: Button = _keys[note]
		var glow := note == next
		for state: String in ["normal", "hover"]:
			var box := b.get_theme_stylebox(state) as StyleBoxFlat
			box.border_color = Color("f2b53c") if glow else Color("5a3d28")
			box.set_border_width_all(6 if glow else 2)
