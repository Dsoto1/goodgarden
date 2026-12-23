class_name ToyKeyboardPanel
extends ModalPanel
## A children's keyboard to play anywhere (the music tile on the HUD): eight
## rainbow keys and five black ones, a piano or a bells voice, a row of fun
## sounds (a drum, a clap, a whistle, and the animals), and a few simple
## songs to follow: the next key to play glows. Nothing is scored.

const WHITE := [60, 62, 64, 65, 67, 69, 71, 72]
const BLACK := {61: 0, 63: 1, 66: 3, 68: 4, 70: 5} # note -> white key it sits after
const KEY_W := 104.0
const KEY_H := 174.0
const FUN := [["drum", "Drum"], ["clap", "Clap"], ["whistle", "Whistle"], ["dog", "Dog"], ["meow", "Cat"], ["sheep", "Sheep"], ["cow", "Cow"], ["hens", "Hen"]]

# Excerpts of the valley's own arrangements. The number of notes ends
# each phrase on a cadence within our octave. Silent Night moves down a tone.
const CAROLS := {
	"Joy to the World": ["joy", "star", 14, 0],
	"Silent Night": ["silent", "moon", 23, -2],
	"Away in a Manger": ["manger", "sheep", 21, 0],
	"The First Noel": ["noel", "lantern", 25, 0],
	"O Christmas Tree": ["tannenbaum", "tree", 15, 0],
	"Deck the Halls": ["deck", "present", 17, 0],
	"We Wish You a Merry Christmas": ["wish", "heart", 30, 0],
	"Jingle Bells": ["jingle", "bells", 26, 0],
}
var _christmas := false
var _beats: Array[float] = []
var _learn_key := ""
var _board: Control
var _fingers := {} # pointer id -> last local position
var _held := {} # pointer id -> sounding note

var _voice := "piano"
var _keys := {} # note -> Button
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
		b.pressed.connect(func() -> void: _voice = voice)
		tools.add_child(b)
	_christmas = Christmas.on()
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
	_page.add_child(header)
	_badge = Icon.Glyph.new("bird", 50)
	header.add_child(_badge)
	_hint = UiStyle.label("Slide across the keys or pick a song!", "PromptLabel")
	_hint.size_flags_horizontal = SIZE_EXPAND_FILL
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_child(_hint)
	_staff = Control.new()
	_staff.custom_minimum_size.y = 44
	_staff.draw.connect(_draw_staff)
	_page.add_child(_staff)
	_board = _keyboard()
	_page.add_child(_board)
	var fun := HBoxContainer.new()
	fun.alignment = BoxContainer.ALIGNMENT_CENTER
	fun.add_theme_constant_override("separation", 9)
	for f: Array in FUN:
		var sound: String = f[0]
		var b := Icon.Tile.new({"meow":"cat", "hens":"hen"}.get(sound, sound), tr(f[1]))
		b.custom_minimum_size = Vector2(100, 98)
		b.set_meta(&"spoken", tr(f[1]))
		b.pressed.connect(func() -> void: ToyPiano.play_fun(get_tree(), sound))
		fun.add_child(b)
	_page.add_child(fun)
	_book = VBoxContainer.new()
	_book.hide()
	content.add_child(_book)
	var done := UiStyle.story_button(tr("All done"), true, "yes")
	done.pressed.connect(close)
	add_buttons([done], 0)
	AudioService.narrate(tr("Play a tune! Tap or slide across the keys, or choose a song and follow the glowing key."))


func _draw_staff() -> void:
	var width := _staff.size.x
	for y in [12,22,32]:
		_staff.draw_line(Vector2(12,y), Vector2(width-12,y), Color("d9bb88"), 1.5)
	var notes: Array = WHITE if _song.is_empty() else _song
	var gap := minf(63.0, (width-32)/notes.size())
	for i in notes.size():
		var note: int = notes[i]
		var pos := Vector2(width/2 + (i - (notes.size()-1)*0.5)*gap, 31-(note-60)*1.4)
		var active := not _song.is_empty() and i == (_step if _preview.is_stopped() else _index - 1)
		if active:
			_staff.draw_circle(pos, 15, Color("f6b83b"))
		var ink := Color("397357") if i < _step else Color("67412e")
		_staff.draw_line(pos+Vector2(7,0),pos+Vector2(7,-15),ink,3,true)
		_staff.draw_circle(pos,9,ink)
		_staff.draw_circle(pos,6,ToyPiano.KEY_COLORS.get(note, Color("31283c")) if i >= _step else Color("397357"))


func _show_book() -> void:
	_release_all()
	_stop_demo()
	_page.hide()
	for old in _book.get_children():
		_book.remove_child(old)
		old.queue_free()
	_book.show()
	var title := UiStyle.label("Christmas songs" if _christmas else "My songbook", "HeadingLabel")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color("134e46"))
	_book.add_child(title)
	var available := ToyPiano.available()
	var help := "Play a new tune all the way through to find another." if available < ToyPiano.SONGS.size() else "All the songs are here. Which shall we play?"
	var navigation := HFlowContainer.new()
	navigation.alignment = FlowContainer.ALIGNMENT_CENTER
	navigation.add_theme_constant_override("h_separation", 12)
	_book.add_child(navigation)
	var back := UiStyle.story_button("Back to the keys", false, "piano")
	back.pressed.connect(_show_keys)
	navigation.add_child(back)
	if Christmas.on():
		var switch := UiStyle.story_button("My songbook" if _christmas else "Christmas songs", false, "book" if _christmas else "star")
		switch.pressed.connect(func() -> void:
			_christmas = not _christmas
			_show_book())
		navigation.add_child(switch)
	if not _christmas:
		_book.add_child(UiStyle.label(help, "SmallLabel"))
	var grid := HFlowContainer.new()
	grid.alignment = FlowContainer.ALIGNMENT_CENTER
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_book.add_child(grid)
	for i in (CAROLS.size() if _christmas else available):
		var song: String = CAROLS.keys()[i] if _christmas else ToyPiano.SONGS.keys()[i]
		var b := Icon.Tile.new(CAROLS[song][1] if _christmas else ToyPiano.SONG_ART[i], tr(song))
		b.custom_minimum_size = Vector2(266, 128)
		b.caption_inset = 22.0
		b.set_meta(&"spoken", tr(song))
		if WorldState.get_fact(_fact(song), false):
			var badge := Icon.Glyph.new("yes", 38)
			badge.position = Vector2(12, 12)
			b.add_child(badge)
		b.pressed.connect(_start_song.bind(song))
		grid.add_child(b)
	var scroll := content.get_node_or_null("FitScroll") as ScrollContainer
	if scroll:
		scroll.scroll_vertical = 0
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
	_preview.start(_beats[_index])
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
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.toggle_mode = true
	b.text = text
	b.add_theme_font_size_override("font_size", 32)
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_BOTTOM
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	for state: String in ["normal", "hover", "pressed", "focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = color.darkened(0.25) if state == "pressed" else (color.lightened(0.1) if state == "hover" else color)
		if state == "pressed" and text.is_empty():
			box.bg_color = Color("b05f32")
		box.set_corner_radius_all(10)
		box.corner_radius_top_left = 2
		box.corner_radius_top_right = 2
		box.border_color = Color("5a3d28")
		box.set_border_width_all(2)
		box.content_margin_top = size.y - 68 if not text.is_empty() else 2
		box.content_margin_bottom = 4
		b.add_theme_stylebox_override(state, box)
	for state in ["font_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, Color("3b3430"))
	return b


func _bind(b: Button, note: int) -> void:
	_keys[note] = b
	b.button_down.connect(func() -> void:
		ToyPiano.play_note(get_tree(), note, _voice)
		if not _preview.is_stopped():
			_stop_demo()
		_played(note)
		# Listening to a preview doesn't count as the child's own music.
		if Days.weekday() == "saturday" and not SaturdayPlan.done(SaturdayPlan.MUSIC):
			WorldState.set_fact(SaturdayPlan.MUSIC, Days.current_day)
			SaveService.autosave())


func _fact(song: String) -> String:
	if _christmas:
		return "music.carol." + str(CAROLS[song][0])
	return ToyPiano.SONG_FACT + str(ToyPiano.SONGS.keys().find(song))


func _start_song(name: String) -> void:
	_stop_demo()
	_show_keys()
	_learn_key = _fact(name)
	_listen.show()
	_free.show()
	_beats.clear()
	if _christmas:
		var spec: Array = CAROLS[name]
		_badge.kind = spec[1]
		var score: Array = MusicBox.CAROLS[spec[0]]
		_song = []
		for pair: Array in score[2]:
			if pair[0] < 0:
				continue
			_song.append(int(pair[0]) + int(spec[3]))
			_beats.append(float(pair[1]) * 60.0 / score[0])
			if _song.size() == spec[2]:
				break
	else:
		_badge.kind = ToyPiano.SONG_ART[ToyPiano.SONGS.keys().find(name)]
		_song = ToyPiano.SONGS[name]
		for beat in ToyPiano.RHYTHMS[name]:
			_beats.append(0.23 * int(beat))
	_badge.queue_redraw()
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
		WorldState.set_fact(_learn_key, true)
		SaveService.autosave()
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
		for state: String in ["normal", "hover", "pressed"]:
			var box := b.get_theme_stylebox(state) as StyleBoxFlat
			box.border_color = Color("f2b53c") if glow else Color("5a3d28")
			box.set_border_width_all(6 if glow else 2)


# Mouse emulation from touch is enabled for the rest of the game. Listen
# before GUI dispatch so a finger owns its slide even over another button.
func _input(event: InputEvent) -> void:
	if _board == null or not _board.is_visible_in_tree() or is_queued_for_deletion() or not _mode_pushed:
		return
	var id := -1
	var down := false
	var up := false
	if event is InputEventScreenTouch:
		id = event.index
		down = event.pressed and not event.canceled
		up = not down
	elif event is InputEventScreenDrag:
		id = event.index
	elif event is InputEventMouseButton:
		if event.device == InputEvent.DEVICE_ID_EMULATION or event.button_index != MOUSE_BUTTON_LEFT:
			return
		down = event.pressed
		up = not down
	elif event is InputEventMouseMotion:
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		up = not (event.button_mask & MOUSE_BUTTON_MASK_LEFT)
	else:
		return
	var pos: Vector2 = _board.get_global_transform_with_canvas().affine_inverse() * event.position
	if down:
		var scroll := content.get_node_or_null("FitScroll") as ScrollContainer
		if scroll and not scroll.get_global_rect().has_point(event.position):
			return
		if _note_at(pos) < 0:
			return
		_fingers[id] = pos
	elif not _fingers.has(id):
		return
	get_viewport().set_input_as_handled()
	if up:
		_lift(id)
		return
	var last: Vector2 = _fingers[id]
	_fingers[id] = pos
	# A tablet may report only the endpoints of a quick sweep. Sample
	# along it, including black keys, without scheduling frame timers.
	var count := clampi(ceili(last.distance_to(pos) / 14.0), 1, 72)
	for i in range(1, count + 1):
		_strike(id, _note_at(last.lerp(pos, float(i) / count)))


func _note_at(pos: Vector2) -> int:
	if not Rect2(12, 39, KEY_W * WHITE.size(), KEY_H).has_point(pos):
		return -1
	for note: int in BLACK:
		if _keys[note].get_rect().has_point(pos):
			return note
	return WHITE[floori((pos.x - 12) / KEY_W)]


func _strike(id: int, note: int) -> void:
	var previous: int = _held.get(id, -1)
	if note == previous:
		return
	_held[id] = note
	if previous >= 0 and previous not in _held.values():
		_keys[previous].set_pressed_no_signal(false)
	if note >= 0:
		_keys[note].set_pressed_no_signal(true)
		_keys[note].button_down.emit()


func _lift(id: int) -> void:
	_strike(id, -1)
	_held.erase(id)
	_fingers.erase(id)


func _release_all() -> void:
	for id: int in _fingers.keys():
		_lift(id)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_MOUSE_EXIT]:
		_release_all()
