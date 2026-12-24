class_name ToyKeyboardPanel
extends ModalPanel
## A children's keyboard to play anywhere (the music tile on the HUD): eight
## rainbow keys and five black ones, a piano or a bells voice, a row of fun
## sounds (a drum, a clap, a whistle, and the animals), and a few simple
## songs to follow: the next key to play glows. Nothing is scored. Every finger
## plays, and a finger that slides plays each key it comes to.

const GestureGuide := preload("res://scripts/ui/gesture_guide.gd")
const WHITE := [60, 62, 64, 65, 67, 69, 71, 72]
const BLACK := {61: 0, 63: 1, 66: 3, 68: 4, 70: 5} # note -> white key it sits after
const KEY_W := 104.0
const KEY_H := 174.0
const RIM := 16.0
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
var _sharp_hits := {}
var _afterglow := {}
var _restore_accumulation := false
var _held := {} # pointer id -> sounding note
var _drummed := -1 # the frame in which a button played a fun sound

const SHARPS := {61: "C♯", 63: "D♯", 66: "F♯", 68: "G♯", 70: "A♯"}
const NOTES_PER_LINE := 8
var _beat := -1
var _line := 0
var _ball: Control
var _hop: Tween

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
var _tools: HBoxContainer
var _book_title: Label
var _page: VBoxContainer
var _book: VBoxContainer
var _book_scroll: ScrollContainer
var _staff: Control
var _free: Button
var _badge: Icon.Glyph


func show_keyboard() -> void:
	set_process(false)
	AudioService.piano_focus(self, true)
	_restore_accumulation = Input.use_accumulated_input
	Input.use_accumulated_input = false
	painted_page(930, "desk")
	content.add_theme_constant_override("separation", 5)
	# Reserve one row for navigation. A second, fixed footer was pushing
	# the animal buttons below the scroll clip on a 720-high game canvas.
	var done := UiStyle.story_button(tr("All done"), true, "yes")
	done.pressed.connect(close)
	var top := add_buttons([done], 0)
	_size_tool(done)
	_tools = HBoxContainer.new()
	_tools.size_flags_horizontal = SIZE_EXPAND_FILL
	_tools.add_theme_constant_override("separation", 8)
	top.add_child(_tools)
	top.move_child(_tools, 0)
	_book_title = UiStyle.label("", "HeadingLabel")
	_book_title.size_flags_horizontal = SIZE_EXPAND_FILL
	_book_title.add_theme_color_override("font_color", Color("134e46"))
	_book_title.hide()
	top.add_child(_book_title)
	top.move_child(_book_title, 0)
	_page = VBoxContainer.new()
	_page.add_theme_constant_override("separation", 4)
	content.add_child(_page)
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
		_tools.add_child(b)
	_christmas = Christmas.on()
	var songs := UiStyle.story_button("Songs", false, "book")
	songs.pressed.connect(_show_book)
	_tools.add_child(songs)
	_listen = UiStyle.story_button("Listen", false, "speaker")
	_listen.pressed.connect(_demo)
	_listen.hide()
	_tools.add_child(_listen)
	_free = UiStyle.story_button("Free play", false, "music")
	_free.pressed.connect(_free_play)
	_free.hide()
	_tools.add_child(_free)
	for tool: Button in _tools.get_children():
		_size_tool(tool)
	_preview = Timer.new()
	_preview.one_shot = true
	_preview.timeout.connect(_sample)
	add_child(_preview)
	var header := HBoxContainer.new()
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	_page.add_child(header)
	_badge = Icon.Glyph.new("bird", 50)
	header.add_child(_badge)
	_hint = UiStyle.label(_play_hint("Slide across the keys or pick a song!"), "PromptLabel")
	_hint.size_flags_horizontal = SIZE_EXPAND_FILL
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", mini(35, roundi(30 * UiStyle.text_scale())))
	header.add_child(_hint)
	_staff = Control.new()
	_staff.custom_minimum_size.y = 104
	_staff.mouse_filter = MOUSE_FILTER_IGNORE
	_ball = Control.new()
	_ball.mouse_filter = MOUSE_FILTER_IGNORE
	_ball.draw.connect(func() -> void:
		_ball.draw_circle(Vector2.ZERO, 12, Color("673619"), true, -1, true)
		_ball.draw_circle(Vector2.ZERO, 9, Color("ffb62e"), true, -1, true)
		_ball.draw_circle(Vector2(-2,-3), 3.7, Color("fff6bf")))
	_ball.hide()
	_staff.add_child(_ball)
	_staff.resized.connect(func() -> void: _follow(true))
	_staff.draw.connect(_draw_staff)
	_page.add_child(_staff)
	_board = _keyboard()
	_page.add_child(_board)
	GestureGuide.offer(_board, "slide", _slide_path)
	var fun := HBoxContainer.new()
	fun.name = "Sounds"
	fun.alignment = BoxContainer.ALIGNMENT_CENTER
	fun.add_theme_constant_override("separation", 9)
	for f: Array in FUN:
		var sound: String = f[0]
		var b := Icon.Tile.new({"meow":"cat", "hens":"hen"}.get(sound, sound), tr(f[1]))
		b.custom_minimum_size = Vector2(100, 98)
		b.name = sound
		b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
		b.set_meta(&"spoken", tr(f[1]))
		b.pressed.connect(func() -> void:
			_drummed = Engine.get_process_frames()
			ToyPiano.play_pad(get_tree(), sound))
		# The engine makes a mouse, and so a press, of the first finger only.
		b.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventScreenTouch and event.pressed:
				if _drummed != Engine.get_process_frames():
					ToyPiano.play_pad(get_tree(), sound)
				_drummed = -1)
		fun.add_child(b)
	_page.add_child(fun)
	# Only the song list can scroll. Returning from a full book must
	# never leave the keyboard inside a scrolling container.
	_book_scroll = preload("res://scripts/ui/page_scroll.gd").new()
	_book_scroll.hide()
	content.add_child(_book_scroll)
	_book = VBoxContainer.new()
	_book.size_flags_horizontal = SIZE_EXPAND_FILL
	_book_scroll.add_child(_book)
	resized.connect(_fit_to_screen)
	_make_ready()
	AudioService.narrate(tr("Play a tune! Tap or slide across the keys, or choose a song and follow the glowing key."))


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


# Keep all six controls inside the paper even while following a song.
# Give only these buttons a closer fit so changing songs never shifts the keys.
func _size_tool(b: Button) -> void:
	b.add_theme_font_size_override("font_size", 27)
	for state in ["normal", "pressed", "hover", "hover_pressed"]:
		var patch := b.get_theme_stylebox(state).duplicate() as StyleBox
		patch.content_margin_left = 15
		patch.content_margin_right = 15
		b.add_theme_stylebox_override(state, patch)


# Keep the paper artwork. The music sits on its own band, eight big
# notes at a time even for a long carol. The letter matches the key.
func _letter(note: int) -> String:
	return SHARPS.get(note, ToyPiano.NAMES.get(note, ""))


# The web build has no system music font. Draw the same four strokes on
# the key and score so the sharp is present even on a fresh tablet.
func _draw_sharp(surface: Control, note: int, at: Vector2) -> void:
	var font := UiStyle.font()
	var base := at + Vector2(-20, font.get_ascent(27) - font.get_height(27)*.5)
	surface.draw_string(font, base, _letter(note).left(1), HORIZONTAL_ALIGNMENT_CENTER, 22, 27, Color.WHITE)
	var mark := at + Vector2(10, 0)
	for side in [-1, 1]:
		var line := mark + Vector2(3*side, -side)
		surface.draw_line(line + Vector2(0,-10), line + Vector2(0,10), Color.WHITE, 2, true)
		var bar := mark + Vector2(0,4*side)
		surface.draw_line(bar + Vector2(-6,2), bar + Vector2(6,-2), Color.WHITE, 3, true)


func _centre(i: int) -> float:
	return (_staff.size.x - 56) * (i - _line + .5) / NOTES_PER_LINE + 28


func _draw_staff() -> void:
	var w := _staff.size.x
	var band := UiStyle.card(Color("fffaf0"), 19)
	band.border_color = Color("ba8748")
	band.set_border_width_all(3)
	_staff.draw_style_box(band, Rect2(0, 3, w, 99))
	for y in [42, 55, 68, 81]:
		_staff.draw_line(Vector2(14,y), Vector2(w-14,y), Color("d4bc94"), 2)
	var notes: Array = WHITE if _song.is_empty() else _song
	var font := _staff.get_theme_font("font", "Label")
	for i in range(_line, mini(notes.size(), _line + NOTES_PER_LINE)):
		var n: int = notes[i]
		var at := Vector2(_centre(i), 63)
		var next := i == _beat
		var passed := i < _beat
		var ink := Color("342432")
		if next:
			_staff.draw_circle(at, 37, Color("a35417"), true, -1, true)
			_staff.draw_circle(at, 34, Color("ffcc40"), true, -1, true)
		_staff.draw_circle(at, 29, ink, true, -1, true)
		_staff.draw_circle(at, 26, ToyPiano.KEY_COLORS.get(n, Color("342432")), true, -1, true)
		if n in BLACK:
			_draw_sharp(_staff, n, at)
		else:
			var base := at + Vector2(-30, font.get_ascent(34) - font.get_height(34)/2)
			_staff.draw_string(font, base, _letter(n), HORIZONTAL_ALIGNMENT_CENTER, 60, 34, ink)
		if n == 72:
			_staff.draw_circle(at + Vector2(0,-19), 3.5, ink)
		if passed:
			var p := at + Vector2(21,-19)
			_staff.draw_circle(p, 13, Color("226649"))
			_staff.draw_polyline(PackedVector2Array([p+Vector2(-7,0),p+Vector2(-2,5),p+Vector2(7,-6)]), Color.WHITE, 4, true)
	if notes.size() > _line + NOTES_PER_LINE:
		_staff.draw_polyline(PackedVector2Array([Vector2(w-24,52),Vector2(w-14,63),Vector2(w-24,74)]),Color("76442a"),4,true)


func _follow(snap := false) -> void:
	if not _staff or not _preview:
		return
	var previous := _beat
	var old_line := _line
	_beat = -1 if _song.is_empty() else (_step if _preview.is_stopped() else _index - 1)
	_line = maxi(0, _beat / NOTES_PER_LINE) * NOTES_PER_LINE
	_staff.queue_redraw()
	_ball.visible = _beat >= 0
	if previous == _beat and not snap:
		return
	if _hop:
		_hop.kill()
	if _beat < 0:
		return
	var target := Vector2(_centre(_beat), 18)
	if snap or Settings.get_value("reduced_motion") or previous < 0:
		_ball.position = target
		return
	# The marker only advances on the child's own note or the preview
	# clock. A fast swipe replaces the old hop instead of queuing tweens.
	if old_line != _line or previous > _beat:
		_ball.position = target - Vector2(26,0)
	var duration := .17 if _preview.is_stopped() else minf(.17, _preview.wait_time * .65)
	_hop = create_tween()
	_hop.tween_property(_ball, "position:x", target.x, duration)
	_hop.parallel().tween_property(_ball, "position:y", 9., duration*.5).set_trans(Tween.TRANS_SINE)
	_hop.tween_property(_ball, "position:y", target.y, duration*.5).set_trans(Tween.TRANS_SINE)


func _fit_to_screen() -> void:
	if _book_scroll and _book_scroll.visible:
		# Match the 500-unit instrument on small screens, and use the
		# extra height on taller tablets to show the full song list.
		_book_scroll.custom_minimum_size.y = clampf(get_viewport_rect().size.y * .85 - 110, 500, 710)


# Do not coalesce a quick slide into one burst at the end of a frame.
# Keep the usual input behaviour for scrolling the book and walking.
func _exit_tree() -> void:
	if _restore_accumulation:
		Input.use_accumulated_input = true


func _show_book() -> void:
	Input.use_accumulated_input = _restore_accumulation
	_release_all()
	_stop_demo()
	_page.hide()
	for old in _book.get_children():
		_book.remove_child(old)
		old.queue_free()
	_book_scroll.show()
	_tools.hide()
	_book_title.text = tr("Christmas songs") if _christmas else tr("My songbook")
	_book_title.show()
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
	for button: Button in navigation.get_children():
		button.add_theme_font_size_override("font_size", mini(27, button.get_theme_font_size("font_size")))
	if not _christmas:
		var hint := UiStyle.label(help, "SmallLabel")
		hint.add_theme_font_size_override("font_size", mini(25, hint.get_theme_font_size("font_size")))
		_book.add_child(hint)
	# Fixed rows keep a temporary scrollbar during layout from wrapping
	# the last song onto another line and making that scrollbar permanent.
	var columns := 3 if _christmas else 4
	var row: HBoxContainer
	for i in (CAROLS.size() if _christmas else available):
		if i % columns == 0:
			row = HBoxContainer.new()
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			row.add_theme_constant_override("separation", 10)
			_book.add_child(row)
		var song: String = CAROLS.keys()[i] if _christmas else ToyPiano.SONGS.keys()[i]
		var b := Icon.Tile.new(CAROLS[song][1] if _christmas else ToyPiano.SONG_ART[i], tr(song))
		# Four across fits the complete twelve-song book in three rows.
		# Leave extra width for the longer Christmas titles.
		b.custom_minimum_size = Vector2(266, 128) if _christmas else Vector2(216, 120)
		b.caption_inset = 22.0 if _christmas else 17.0
		b.set_meta(&"spoken", tr(song))
		if WorldState.get_fact(_fact(song), false):
			var badge := Icon.Glyph.new("yes", 38)
			badge.position = Vector2(12, 12)
			b.add_child(badge)
		b.pressed.connect(_start_song.bind(song))
		row.add_child(b)
	_book_scroll.scroll_vertical = 0
	_fit_to_screen()


func _show_keys() -> void:
	Input.use_accumulated_input = false
	_book_title.hide()
	_tools.show()
	_book_scroll.hide()
	_page.show()


func _play_hint(prompt: String) -> String:
	if Settings.get_value("volume_master") <= 0.0:
		return tr("All sound is off in Settings.")
	if Settings.get_value("volume_instruments") <= 0.0:
		return tr("Piano & pads are off in Settings.")
	return prompt


func _free_play() -> void:
	_stop_demo()
	_song = []
	_step = 0
	_hint.text = _play_hint("Play your own tune!")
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
	ToyPiano.play_key(get_tree(), _song[_index], _voice)
	_preview.start(_beats[_index])
	_index += 1
	_glow()


func _stop_demo() -> void:
	_preview.stop()
	_listen.text = "Listen"
	(_listen as Icon.IconButton).kind = "speaker"
	_glow()


# Below the sharps, a short silent sweep along the rainbow keys.
func _slide_path() -> PackedVector2Array:
	if not _song.is_empty() or not _page.visible or not _fingers.is_empty():
		return []
	var y := 39.0 + KEY_H * .68
	return [Vector2(_keys[62].get_rect().get_center().x, y), Vector2(_keys[69].get_rect().get_center().x, y)]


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
		if note == 72:
			b.draw.connect(func() -> void: b.draw_circle(Vector2(b.size.x/2, b.size.y-66), 3.5, Color("342432")))
		b.position = Vector2(14 + i * KEY_W, 39)
		board.add_child(b)
		_bind(b, note)
	for note: int in BLACK:
		var b := _key(Color("3b3430"), Vector2(KEY_W * 0.58, KEY_H * 0.6), "")
		b.draw.connect(func() -> void: _draw_sharp(b, note, b.size*.5))
		b.position = Vector2((BLACK[note] + 1) * KEY_W - KEY_W * 0.29 + 12, 39)
		board.add_child(b)
		_bind(b, note)
		_sharp_hits[note] = b.get_rect().grow_individual(2, RIM, 2, 0)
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


# Touch-down and release can arrive before the same paint. Keep a small
# light above the finger for a moment without holding or delaying the sound.
func _process(delta: float) -> void:
	for note: int in _afterglow.keys():
		_afterglow[note] -= minf(delta, .04)
		if _afterglow[note] <= 0:
			_afterglow.erase(note)
			_keys[note].queue_redraw()
	if _afterglow.is_empty():
		set_process(false)


func _bind(b: Button, note: int) -> void:
	_keys[note] = b
	b.draw.connect(func() -> void:
		if _afterglow.has(note) or b.button_pressed:
			var at := Vector2(b.size.x * .5, 15)
			b.draw_circle(at, 10, Color("994b21"), true, -1, true)
			b.draw_circle(at, 8, Color("ffcd44"), true, -1, true)
			b.draw_circle(at, 5, Color("ffffdf"), true, -1, true))
	b.button_down.connect(func() -> void:
		ToyPiano.play_key(get_tree(), note, _voice)
		_afterglow[note] = .11
		b.queue_redraw()
		set_process(true)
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
	_follow()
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
		up = event.position.x < -1000.0 # taken by the tablet (tools/web_sound.gd)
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
		var note := _note_at(pos)
		if note < 0:
			return
		_fingers[id] = pos
		get_viewport().set_input_as_handled()
		_strike(id, note)
		return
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


## A finger that comes down on the wood just above or below a key means that key.
func _note_at(pos: Vector2) -> int:
	if not Rect2(12, 39 - RIM, KEY_W * WHITE.size(), KEY_H + 2 * RIM).has_point(pos):
		return -1
	for note: int in BLACK:
		if _sharp_hits[note].has_point(pos):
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
		if previous >= 0:
			GestureGuide.learned("slide")


func _lift(id: int) -> void:
	_strike(id, -1)
	_held.erase(id)
	_fingers.erase(id)


func _release_all() -> void:
	for note: int in _afterglow:
		_keys[note].queue_redraw()
	_afterglow.clear()
	set_process(false)
	for id: int in _fingers.keys():
		_lift(id)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_MOUSE_EXIT]:
		_release_all()
