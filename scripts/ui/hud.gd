class_name Hud
extends Control
## Exploration HUD, laid out like the mockup: the place name top-left, the
## day (a tap opens the calendar) and today's invitation top-right, and
## Backpack and Pause tiles bottom-right. The invitation shows one step and its location. One contextual
## prompt sits at the bottom. The prompt is itself a button, so touch
## players can tap it instead of walking right up to things.

var _prompt_panel: PanelContainer
var _prompt_button: Button
var _place_left := 4.0
const PLACES := {
	"home":"home", "garden":"seedling", "my_garden":"sunflower", "village":"village",
	"chapel":"chapel", "chapel_hall":"chapel", "atrium":"bible", "monastery":"cross",
	"valley":"butterfly", "wilderness":"tree", "farmlands":"mill", "farmhouse":"hen",
	"coast":"boat", "ship_cabin":"boat", "mountains":"sheep", "lake":"fish",
	"river":"bridge", "fishing_spot":"fish", "grove":"leaf", "city":"flag",
	"city_library":"book", "library":"book", "scriptorium":"letter",
	"village_bakery":"bread", "village_workshop":"hammer", "shepherd_hut":"sheep"
}
var _place_art := Icon.Glyph.new("map", 46)
var _place: Label
var _place_chip: PanelContainer
var _day: Label
var _day_button: Button
var _day_chip: PanelContainer
var _invite_text: Label
var _invite_glyph: Icon.Glyph
var _right: VBoxContainer
var _tiles: HBoxContainer
const Guide := preload("res://scripts/ui/gesture_guide.gd")
var _book_tile: Button
var _map_tile: Button
var _family: Button
var _leave_play: Icon.Tile
var _pack: Icon.Tile
const Story := preload("res://scripts/ui/storybook.gd")
var _pocket: Story.Board
var _pack_title: Label
var _caption: PanelContainer
var _caption_label: Label
var _caption_timer: SceneTreeTimer
var _invite: Button
var _invite_heading: Label
var _invite_card: PanelContainer
const Gate := preload("res://scripts/learning/orchard_gate.gd")
var _present: Button # a keepsake that waits to be opened (Milestones). Only while the orchard is there
var _shortcut: Button # to the orchard, below the pockets
var _note: Button # something from home that came after the letter
var _note_id := ""
# Let a child walk past things without a succession of big action cards.
# Direct taps, keyboard and gamepad are always available, even before a pause.
const PAUSE_TO_NOTICE := 0.75
var _near_time := 0.0
var _listening := false
var _step: Dictionary = {}
## Whether today's jobs were all done at the last refresh, so finishing the
## last one (by any route) is announced once.
var _was_done := false
var _announce_done := false
## The day's work was finished by a story or a prayer, so it is said
## without confetti.
var _announce_quietly := false
var _spoken_target: Interactable
var _spoken_places := {}
var _bubbles: SpeechBubbles
var _last_mode := -1
var _hints: HappeningHints
var _badge: FocusBadge
var _prompt_icon: Icon.Glyph
var _prompt_label: Label
var _prompt_card: PanelContainer
var _watch: Button
var _saved: PanelContainer
var _saved_wait := 0.0 # seconds until the "Saved" sign may show again
const SAVED_EVERY := 60.0


func _ready() -> void:
	# Continuing a finished day restores the sunset without replaying the celebration.
	_was_done = TodaysWork.all_done()
	add_to_group("hud")
	add_to_group("mood_listeners")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_place_chip = _chip()
	add_child(_place_chip)
	_place = UiStyle.label("", "HeadingLabel")
	_place.autowrap_mode = TextServer.AUTOWRAP_OFF
	var arrival := HBoxContainer.new()
	arrival.add_theme_constant_override("separation", 10)
	arrival.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place_chip.add_child(arrival)
	_place_art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	arrival.add_child(_place_art)
	_place.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	arrival.add_child(_place)
	_place_chip.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 16)

	_right = VBoxContainer.new()
	_right.add_theme_constant_override("separation", 8)
	_right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_child(_right)
	_day_button = Button.new()
	_day_button.name = "Day"
	_day_button.flat = true
	_day_button.focus_mode = Control.FOCUS_NONE
	_day_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	_day_button.pressed.connect(func() -> void: get_tree().call_group("main", "open_calendar"))
	_day_chip = _chip()
	_day_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var day_row := HBoxContainer.new()
	day_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	day_row.add_child(Icon.Glyph.new("calendar", 30))
	_day = UiStyle.label("", "")
	_day.autowrap_mode = TextServer.AUTOWRAP_OFF
	_day.mouse_filter = Control.MOUSE_FILTER_IGNORE
	day_row.add_child(_day)
	_day_chip.add_child(day_row)
	_day_button.add_child(_day_chip)
	_day_chip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_right.add_child(_day_button)
	var invite := Button.new()
	_invite = invite
	invite.flat = true
	invite.focus_mode = Control.FOCUS_NONE
	invite.custom_minimum_size = Vector2(260, 0)
	invite.pressed.connect(_on_invitation_pressed)
	var card := _chip()
	_invite_card = card
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_invite_glyph = Icon.Glyph.new("letter", 40)
	row.add_child(_invite_glyph)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var heading := UiStyle.label(tr("Today's Invitation"), "SmallLabel")
	heading.add_theme_color_override("font_color", Color("7a4a26"))
	_invite_heading = heading
	col.add_child(heading)
	_invite_text = UiStyle.label("", "SmallLabel")
	_invite_text.custom_minimum_size.x = 250
	col.add_child(_invite_text)
	row.add_child(col)
	card.add_child(row)
	invite.add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_note = _home_note()
	invite.resized.connect(_fit_invite)
	_right.add_child(invite)
	_right.add_child(_note)
	if Gate.open():
		_present = _home_note("Present", "present", tr("Something for you"), "open_milestone")
		_right.add_child(_present)
	_right.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 16)

	_leave_play = Icon.Tile.new("back", tr("Stop"))
	_leave_play.name = "LeavePlay"
	_leave_play.position = Vector2(16, 16)
	_leave_play.pressed.connect(Interaction.leave_play)
	add_child(_leave_play)
	Interaction.play_changed.connect(refresh, CONNECT_DEFERRED)

	_tiles = HBoxContainer.new()
	_tiles.add_theme_constant_override("separation", 10)
	_tiles.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_tiles.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_tiles)
	_pack = Icon.Tile.new("backpack", tr("Backpack"))
	_pack.picture = Story.art("satchel")
	_pack.name = "Backpack"
	_pack.custom_minimum_size = Vector2(136, 108)
	_pack.pressed.connect(func() -> void: _show_pack(not _pocket.visible))
	_tiles.add_child(_pack)
	_pocket = Story.Board.new()
	_pocket.name = "Pocket"
	_pocket.mount(self)
	var tools := Control.new()
	Story.place(_pocket, tools, 0, 0, 1, 1)
	# Centers on the six embroidered labels, in fractions of the painting.
	_book_tile = _pack_item(tools, "journal", tr("Scrapbook"), "open_journal", 0.174)
	_pack_item(tools, "calendar", tr("Calendar"), "open_calendar", 0.310)
	_map_tile = _pack_item(tools, "map", tr("Map"), "open_map", 0.445)
	_pack_item(tools, "music", tr("Music"), "open_keyboard", 0.581)
	_pack_item(tools, "pets", tr("Pets"), "open_pets", 0.720)
	_family = _pack_item(tools, "tree", tr("Family"), "open_family", 0.865)
	_family.hide()
	var close := Story.hit(tr("Close"))
	Story.place(_pocket, close, 0.876, 0, 0.12, 0.21)
	close.pressed.connect(_show_pack.bind(false))
	if Gate.open():
		_shortcut = UiStyle.story_button(tr("My orchard"), true, "tree")
		_shortcut.name = "Orchard"
		Story.place(_pocket, _shortcut, 0.375, 0.868, 0.25, 0.115)
		_shortcut.pressed.connect(func() -> void:
			_show_pack(false)
			get_tree().call_group("main", "open_orchard"))
	_pack_title = Story.caption(_pocket, "", 35)
	_pack_title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_pack_title.anchor_bottom = 0.115
	_pack_title.anchor_top = 0.022
	_pack_title.anchor_left = 0.32
	_pack_title.anchor_right = 0.70
	_pocket.hide()
	set_process_input(false)
	# Opens the pause menu (keep playing, settings, grown-ups, save and stop).
	var settings := Icon.Tile.new("pause", tr("Pause"))
	settings.picture = Story.art("pause")
	settings.custom_minimum_size = Vector2(108, 108)
	settings.pressed.connect(func() -> void: get_tree().call_group("main", "open_pause"))
	_tiles.add_child(settings)
	_tiles.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 16)

	_prompt_panel = PanelContainer.new()
	_prompt_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	add_child(_prompt_panel)
	# The prompt: a picture and a short label share a single touch target.
	_prompt_button = Button.new()
	_prompt_button.flat = true
	_prompt_button.focus_mode = Control.FOCUS_NONE
	_prompt_button.pressed.connect(func() -> void: Interaction.interact_focused())
	_prompt_panel.add_child(_prompt_button)
	var prompt_card := PanelContainer.new()
	prompt_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_card.add_theme_stylebox_override("panel", _chip_box(Color("eef5e2"), Color("6f9a52")))
	_prompt_button.add_child(prompt_card)
	var prompt_col := HBoxContainer.new()
	prompt_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_col.alignment = BoxContainer.ALIGNMENT_CENTER
	prompt_col.add_theme_constant_override("separation", 10)
	prompt_card.add_child(prompt_col)
	_prompt_icon = Icon.Glyph.new("hand", 48)
	_prompt_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	prompt_col.add_child(_prompt_icon)
	_prompt_label = UiStyle.label("", "")
	_prompt_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_color_override("font_color", Color("3f5a2c"))
	prompt_col.add_child(_prompt_label)
	_prompt_card = prompt_card
	_watch = UiStyle.button(tr("Watch"), false, "lens")
	_watch.focus_mode = Control.FOCUS_NONE
	_watch.pressed.connect(_watch_friend)
	add_child(_watch)
	_watch.hide()

	# The garden saves after nearly everything a child does. Now and then a
	# small sign says so, for the grown-up looking on.
	_saved = _chip()
	_saved.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_saved.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_saved.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var saved_row := HBoxContainer.new()
	saved_row.add_theme_constant_override("separation", 6)
	saved_row.add_child(Icon.Glyph.new("yes", 26))
	var saved_words := UiStyle.label(tr("Saved"), "SmallLabel")
	saved_words.autowrap_mode = TextServer.AUTOWRAP_OFF
	saved_row.add_child(saved_words)
	_saved.add_child(saved_row)
	add_child(_saved)
	_saved.hide()
	SaveService.saved.connect(_say_saved.unbind(1))

	_hints = HappeningHints.new()
	add_child(_hints)
	_badge = FocusBadge.new()
	add_child(_badge)
	_bubbles = SpeechBubbles.new()
	add_child(_bubbles)
	_bubbles.avoid = [_right, _place_chip, _leave_play, _tiles, _pocket, _watch, _saved]

	_caption = PanelContainer.new()
	_caption.custom_minimum_size.x = 560
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption.visible = false
	add_child(_caption)
	_caption_label = UiStyle.label("", "SmallLabel")
	_caption_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption_label.custom_minimum_size.x = 520
	_caption.add_child(_caption_label)
	_caption.resized.connect(_place_caption)
	_caption_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubbles.avoid.append(_caption)
	_bubbles.changed.connect(refresh, CONNECT_DEFERRED)

	Interaction.focus_changed.connect(func(_t: Interactable) -> void:
		_near_time = 0.0
		_listening = false
		_spoken_target = null
		refresh())
	# A tap can change what the next one does (the snowman, ball by ball).
	Interaction.interacted.connect(func(_t: Interactable) -> void: refresh(), CONNECT_DEFERRED)
	GameState.mode_changed.connect(func(_m: GameState.Mode) -> void: refresh())
	Discovery.discovered.connect(func(_id: String) -> void: refresh())
	Discovery.entered.connect(func(id: String) -> void:
		_place_left = 4.0
		refresh()
		_speak_place(id))
	Invitations.opened.connect(func(_id: String) -> void:
		_caption.visible = false # stop asking for the letter once it is open
		refresh())
	Invitations.delivered.connect(func(_id: String) -> void: refresh())
	Days.day_started.connect(func(_d: int) -> void:
		_spoken_places.clear()
		_near_time = 0.0
		_listening = false
		_was_done = false
		_announce_done = false
		refresh())
	AudioService.narration_unavailable.connect(_no_voice)
	Journal.changed.connect(refresh)
	ActivityRunner.activity_finished.connect(func(_def: ActivityDefinition, _completed: bool) -> void: refresh())
	WorldState.fact_changed.connect(func(key: String, value: Variant) -> void:
		if key == Gifts.FACT and value == 0:
			_caption.visible = false # "Who will you give them to?" has its answer.
		refresh())
	refresh()


## A small heart below the day's own note, only while there is something from
## home the child hasn't heard of. It asks for nothing and points nowhere.
func _home_note(called := "HomeNote", icon := "heart", says := "", opens := "open_home_note") -> Button:
	var note := Button.new()
	note.name = called
	note.flat = true
	note.focus_mode = Control.FOCUS_NONE
	note.size_flags_horizontal = Control.SIZE_SHRINK_END
	note.pressed.connect(func() -> void: get_tree().call_group("main", opens))
	var card := _chip()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(Icon.Glyph.new(icon, 40))
	var words := UiStyle.label(says if not says.is_empty() else tr("A note from home"), "SmallLabel")
	words.autowrap_mode = TextServer.AUTOWRAP_OFF
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(words)
	card.add_child(row)
	note.add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	note.hide()
	return note


func _show_home_note(news: Dictionary) -> void:
	var id := str(news.get("id", ""))
	_note.visible = not id.is_empty()
	if id != _note_id:
		_note_id = id
		_say_home_note.call_deferred(id)


## Said once, and only when a grown-up has just put it there: a morning's
## letter may still be on its way, and the next of several comes quietly.
func _say_home_note(id: String) -> void:
	if id == _note_id and _note.is_visible_in_tree() and not LearningPlan.expected(id) and not _announce_done and not _caption.visible and not AudioService.is_speaking():
		show_caption(tr("A little note from home has come for you."))


func _pack_item(row: Control, id: String, label: String, action: String, center: float) -> Button:
	var item := Story.hit(label)
	item.name = id
	Story.place(row, item, center - 0.066, 0.29, 0.132, 0.56)
	var points := mini(34, roundi(31 * UiStyle.text_scale()))
	# Only the middle 8% of the 1280-wide painting per pocket is clear
	# of the brass studs. Keep the entire 13.2% pocket tappable.
	while points > 18 and UiStyle.font().get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > 102:
		points -= 1
	var caption := Story.caption(item, label, points)
	caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caption.anchor_top = 0.54
	item.pressed.connect(func() -> void:
		_show_pack(false)
		get_tree().call_group("main", action))
	# A closed pocket covers both the illustration and its label.
	if id in ["map", "tree"]:
		var flap := TextureRect.new()
		flap.name = id + "_flap"
		flap.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		flap.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		flap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		Story.place(_pocket, flap, center - 0.074, 0.258, 0.148, 0.634)
		var update_flap := func() -> void:
			flap.visible = not item.visible
			flap.texture = Story.art("birds" if id == "tree" else "flap") if _pocket.visible and flap.visible else null
		_pocket.visibility_changed.connect(update_flap)
		item.visibility_changed.connect(update_flap)
	return item


## A first visit can start far enough from the activity that the nearest
## action says "Go back outside". Show where to tap after the camera settles.
func show_work_table(toy: Node3D, camera: Camera3D) -> void:
	Guide.offer(self,"work_table",func() -> PackedVector2Array:
		if is_instance_valid(toy) and toy.is_visible_in_tree() and is_instance_valid(camera):
			var at := camera.unproject_position(toy.global_position + Vector3.UP*.35)
			return PackedVector2Array([get_global_transform().affine_inverse() * at])
		return PackedVector2Array())


func _close_pack() -> void:
	if not _pocket.visible:
		return
	_pocket.hide()
	_pocket.texture = null
	GameState.pop_mode(GameState.Mode.MENU)
	set_process_input(false)


func _show_pack(opened: bool) -> void:
	if opened == _pocket.visible:
		return
	if opened:
		var family := preload("res://scripts/family.gd")
		_family.visible = family.can_read() or family.has_links()
		var child := preload("res://scripts/child_profile.gd").nickname()
		_pack_title.text = tr("Backpack") if child.is_empty() else tr("%s’s Backpack") % child
		var points := 44
		while points > 18 and UiStyle.font().get_string_size(_pack_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > _pocket.size.x * 0.36:
			points -= 1
		_pack_title.add_theme_font_size_override("font_size", points)
		_pocket.texture = Story.art("pack")
		_pocket.move_to_front()
		_pocket.show()
		GameState.push_mode(GameState.Mode.MENU)
		set_process_input(true)
		Guide.offer(_pocket,"where_scrapbook",func() -> PackedVector2Array:
			return PackedVector2Array([_pocket.get_global_transform().affine_inverse() * _book_tile.get_global_rect().get_center()]))
		if AudioService.navigated_recently():
			_book_tile.grab_focus()
	else:
		_close_pack()
	refresh()


## The leather around the pockets also dismisses the bag.
func _input(event: InputEvent) -> void:
	if not _pocket.visible:
		return
	if event.is_action_pressed("pause"):
		_show_pack(false)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var point := _pocket.get_global_transform_with_canvas().affine_inverse() * (event as InputEventMouseButton).position
		var uv := point / _pocket.size
		var on_tools := Rect2(0.10, 0.24, 0.84, 0.62).has_point(uv)
		var on_close := uv.x >= 0.87 and uv.y <= 0.22
		var on_shortcut := _shortcut != null and _shortcut.get_rect().has_point(point)
		if not on_tools and not on_close and not on_shortcut:
			_show_pack(false)
			get_viewport().set_input_as_handled()


func _chip() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _chip_box())
	return p


func _chip_box(fill := UiStyle.PAPER, edge := UiStyle.PAPER_EDGE) -> StyleBoxFlat:
	var box := UiStyle.card(fill, 12)
	box.border_color = edge
	box.set_content_margin_all(10)
	box.content_margin_left = 16
	box.content_margin_right = 16
	return box


func refresh() -> void:
	var exploring := GameState.is_exploring()
	# Quiet sitting (fishing, the chapel) has its own captions ("You caught a
	# minnow!"): clear old words only on the way in, not on every refresh.
	var entering_quiet := GameState.mode() == GameState.Mode.REFLECTION and _last_mode != GameState.Mode.REFLECTION
	_last_mode = GameState.mode()
	if GameState.mode() in [GameState.Mode.DIALOGUE, GameState.Mode.ACTIVITY] or entering_quiet:
		_caption.visible = false
		_bubbles.clear()
	# A speaker gets the stage. The child can still open the map or pause.
	if GameState.mode() != GameState.Mode.MENU and _pocket.visible:
		_close_pack()
	var chatting := _bubbles.speaking()
	var playing := Interaction.playing()
	_leave_play.visible = exploring and playing
	_tiles.visible = exploring
	_pack.visible = not playing
	_right.visible = exploring and not chatting and not playing
	_badge.visible = exploring and not chatting and not _pocket.visible
	# Saturday's outing is already a picture in the plan. A second arrow
	# can point away from a chosen stop or cover a nearby action.
	var saturday := SaturdayPlan.available()
	_hints.visible = _badge.visible and not saturday and not playing
	_place.text = _place_name()
	var mark: String = PLACES.get(Discovery.current.trim_prefix("road_"), "door" if Discovery.current.begins_with("visit_") else "map")
	if mark != _place_art.kind:
		_place_art.kind = mark
		_place_art.queue_redraw()
	_place_chip.visible = _right.visible and _place_left > 0.0 and not _place.text.is_empty()
	_day.text = "%s  •  %s" % [Days.weekday_name(), tr(Christmas.season())]
	_day_button.custom_minimum_size = _day_chip.get_combined_minimum_size()
	_day_button.set_meta(&"spoken", tr("%s, at Christmas. Look at the calendar.") % Days.weekday_name() if Christmas.on() else tr("%s, in %s. Look at the calendar.") % [Days.weekday_name(), tr(Days.season())])
	var jobs := TodaysWork.today()
	_step = TodaysWork.next_in(jobs)
	var done := not jobs.is_empty() and _step.is_empty()
	if saturday:
		_step = SaturdayPlan.current()
	var target := Interaction.focused
	var by_letter := target != null and target.is_in_group("letter_stand")
	# At the stand the big action button already says exactly what to do.
	_invite.visible = not Discovery.current.begins_with("visit_") and not (Invitations.has_unread() and by_letter)
	_hints.quiet = Invitations.has_unread() or not _step.is_empty()
	if not _step.is_empty():
		_invite_glyph.kind = _step.icon
		_invite_heading.text = tr(_step.text)
		_invite_text.text = tr(_step.where) if not _step.where.is_empty() else ""
	else:
		_invite_glyph.kind = "letter" if Invitations.has_unread() else ("yes" if done else ("sun" if Days.is_sunday() else "seedling"))
		_invite_heading.text = tr("Done today") if done else tr("Today's Invitation")
		if not Invitations.has_unread() and TodaysWork.letter().is_empty():
			_invite_heading.text = tr("A day of rest") if Days.is_sunday() else tr("Free day")
		_invite_text.text = _invitation_summary()
	var waiting := false
	if saturday and _step.is_empty():
		var chosen := not SaturdayPlan.saved().is_empty()
		_invite_heading.text = tr("Free time") if chosen else tr("Plan Saturday")
		_invite_glyph.kind = "butterfly" if chosen else "calendar"
		_invite_text.text = tr("Tap for your Saturday plan.") if chosen else tr("Pick a game or play freely.")
		for key: String in SaturdayPlan.picks():
			if not SaturdayPlan.done(key):
				_invite_text.text = tr("Tap for your next idea.")
				waiting = true
				break
	var bedtime := is_night() and _step.is_empty() and not waiting and not Invitations.has_unread()
	if bedtime:
		_invite_glyph.kind = "moon"
		_invite_heading.text = tr("Ready for bed?")
		_invite_text.text = tr("The stars are out. Your bed is ready, whenever you are.")
	_invite_glyph.queue_redraw()
	# A completed or free day needs only a badge. Tap it for details.
	_invite_text.visible = not _invite_text.text.is_empty() and (waiting or Invitations.has_unread() or not _step.is_empty()) and not bedtime
	_invite_heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if _invite_text.visible else TextServer.AUTOWRAP_OFF
	_invite.size_flags_horizontal = Control.SIZE_SHRINK_END
	_invite_card.add_theme_stylebox_override("panel", _chip_box(Color("e4efd3"), Color("6f9a52")) if done else _chip_box())
	_invite.set_meta(&"spoken", _invite_heading.text + " " + _invite_text.text)
	if exploring:
		var quiet_corner := not _invite.visible or bedtime or Invitations.has_unread()
		if _present:
			_present.visible = not Discovery.current.begins_with("visit_") and not bedtime and not Milestones.waiting().is_empty()
		_show_home_note({} if quiet_corner else LearningPlan.news(Days.current_day, TodaysWork.next_in(jobs).is_empty()))
	_fit_invite.call_deferred()
	# Finishing the last job, however it happened, is said once, after any
	# activity has handed control back.
	if done and not _was_done:
		_announce_done = true
		# The finishing facts are written while the activity is still current.
		var by: ActivityDefinition = ActivityRunner.current
		_announce_quietly = by != null and by.ends_quietly()
	_was_done = done
	if _announce_done and exploring and not playing:
		_announce_done = false
		_say_day_done(_announce_quietly)
	_map_tile.visible = Discovery.map_unlocked()
	var helping := target and TodaysWork.is_step(target, _step)
	var giving := target and Gifts.count() > 0 and not target.gift_name.is_empty()
	# Only the current game's actions can have focus. Keep the picture
	# or “Found you!” usable while friends are speaking.
	var offer := not chatting and (by_letter or not _hints.quiet or _listening or helping or giving)
	if target and target.finished_today():
		offer = false # the hens are fed: nothing asks for it twice
	_prompt_panel.visible = exploring and not _pocket.visible and target and (playing or offer)
	if _prompt_panel.visible:
		var words := tr(target.shown_prompt())
		if _prompt_label.text != words:
			_prompt_label.text = words
			_prompt_button.set_meta(&"spoken", words)
			_prompt_icon.kind = PromptIcons.for_prompt(target.shown_prompt(), target.icon)
			_prompt_icon.queue_redraw()
			Celebrate.pop(_prompt_icon)
		if _spoken_target != target:
			_spoken_target = target
			_speak_prompt_soon(target)
	# Keep the prompt centered as its text changes width; the button sizes to its card.
	var card_size := _prompt_card.get_combined_minimum_size()
	_prompt_card.size = card_size
	_prompt_button.custom_minimum_size = card_size
	_prompt_panel.reset_size()
	_prompt_panel.position = Vector2((size.x - _prompt_panel.size.x) / 2.0, size.y - _prompt_panel.size.y - 24)
	_watch.visible = _prompt_panel.visible and (_listening or not _hints.quiet) and _worker() != null
	if _watch.visible:
		_watch.reset_size()
		_watch.position = Vector2(maxf(10, _prompt_panel.position.x - _watch.size.x - 14), size.y - 24 - _watch.size.y)
	_place_caption()


func _say_saved() -> void:
	if _saved_wait > 0.0 or not _tiles.is_visible_in_tree() or _pocket.visible:
		return
	_saved_wait = SAVED_EVERY
	_saved.reset_size()
	_saved.position = _tiles.position + Vector2(_tiles.size.x - _saved.size.x, -_saved.size.y - 10.0)
	_saved.modulate.a = 1.0
	_saved.show()
	var tw := _saved.create_tween()
	tw.tween_interval(1.6)
	if not Settings.get_value("reduced_motion"):
		tw.tween_property(_saved, "modulate:a", 0.0, 0.5)
	tw.tween_callback(_saved.hide)


func _process(delta: float) -> void:
	_saved_wait -= delta
	if _place_left > 0.0 and GameState.is_exploring():
		_place_left -= delta
		if _place_left <= 0.0:
			_place_chip.hide()
			_place_caption()
	if _listening or not _hints.quiet or not Interaction.focused or not GameState.is_exploring():
		return
	var player := get_tree().get_first_node_in_group("player") as Player
	if not player or Vector2(player.velocity.x, player.velocity.z).length() > 0.2:
		_near_time = 0.0
		return
	_near_time += delta
	if _near_time >= PAUSE_TO_NOTICE:
		_listening = true
		refresh()


func _worker() -> Node:
	var target := Interaction.focused
	if not is_instance_valid(target) or target.gift_name.is_empty() or Gifts.count() > 0:
		return null
	var worker := target.get_parent().get_node_or_null("DailyRound")
	return worker if worker and worker.can_watch() else null


func _watch_friend() -> void:
	var worker := _worker()
	if worker and GameState.is_exploring():
		worker.watch()


func _unhandled_input(event: InputEvent) -> void:
	if _watch.visible and GameState.is_exploring() and event.is_action_pressed("grab"):
		get_viewport().set_input_as_handled()
		_watch_friend()


## Says what the prompt button will do once the child has paused by something,
## so a child who can't read knows what is in reach.
func _speak_prompt_soon(target: Interactable) -> void:
	await get_tree().create_timer(0.6).timeout
	if Interaction.focused == target and _prompt_panel.visible and GameState.is_exploring() and is_instance_valid(target):
		var words := tr(target.shown_prompt())
		AudioService.narrate(words + ". " + tr("Watch") if _watch.visible else words)


## Names a place the first time the child walks into it each day.
func _speak_place(id: String) -> void:
	if _spoken_places.has(id) or not GameState.is_exploring():
		return
	_spoken_places[id] = true
	var place := _place_name()
	if not place.is_empty() and not AudioService.is_speaking():
		AudioService.narrate(place)


func _place_name() -> String:
	if Discovery.current.begins_with("visit_"):
		var scene := get_tree().get_first_node_in_group("world") as World
		if scene and scene.regions.has(Discovery.current):
			return tr(scene.regions[Discovery.current].display_name)
	if Discovery.current == "my_garden":
		return preload("res://scripts/world/cottage_garden.gd").garden_name()
	var world := Content.get_world("regions")
	for entry: Dictionary in world.get("regions", []) + world.get("places", []):
		if entry["id"] == Discovery.current:
			return tr(str(entry.get("name", "")))
	return ""


func _invitation_summary() -> String:
	if Invitations.has_unread():
		return tr("A letter is waiting by the door at home.")
	var latest := Invitations.latest_read()
	var data := Content.get_invitation(latest)
	if not latest.is_empty() and Journal.has_entry("invitation", latest, Days.current_day):
		if todays_work_done():
			# Say what comes next, so a finished day never leaves the child wondering.
			return tr(str(data.get("done", "All done. Thank you for helping!"))) + "\n" + tr("When you're ready, rest in your bed at home for a new day.")
		return tr(str(data.get("summary", "Read your letter again.")))
	if Days.is_sunday():
		return tr("Sunday is a day of rest. Go wherever you like.")
	if Days.weekday() == "saturday":
		return tr("Tap the picture to plan your Saturday.")
	return tr("A free day. Go wherever you like.")


## The stars are out, after the work and some free play. It is an offer, said
## once: the badge in the corner shows the moon, and the bird knows the way.
func on_night() -> void:
	refresh()
	if GameState.is_exploring() and not _caption.visible and not AudioService.is_speaking():
		show_caption(tr("Look, the stars are out! Your bed is ready, whenever you are."), 5.0)


func is_night() -> bool:
	var world := get_tree().get_first_node_in_group("world") as World if is_inside_tree() else null
	return world != null and world.free_play >= 0.0 and world.night >= World.NIGHT_IS_HERE


## True once every job today's letter asked for has been finished today.
func todays_work_done() -> bool:
	return TodaysWork.all_done()


## Waits for whatever the last job said (a lamb's hop, the hens' grain) to
## be read, then says the day's work is done.
func _say_day_done(quiet := false) -> void:
	var day := Days.current_day
	await get_tree().process_frame
	var guard := 0.0
	while (_caption.visible or _bubbles.speaking() or _celebrating()) and guard < 12.0:
		await get_tree().create_timer(0.25).timeout
		guard += 0.25
	if Days.current_day != day or not is_inside_tree():
		return
	if not quiet:
		Celebrate.burst(self, Vector2.ZERO, true)
	show_caption(tr("Today's work is done! Now it's time to play."), 5.0)
	get_tree().call_group("mood_listeners", "begin_free_play")


## The note's button is as big as its card, so a long list of jobs in large
## text grows the note leftward instead of off the screen.
func _fit_invite() -> void:
	var want := _invite_card.get_combined_minimum_size()
	_invite.custom_minimum_size = Vector2(want.x, maxf(60.0, want.y))
	_note.custom_minimum_size = (_note.get_child(0) as Control).get_combined_minimum_size().max(Vector2(60, 60))
	# Shrink back too (when jobs are ticked off or the day ends), still
	# pinned to the top-right corner.
	_right.reset_size()
	_right.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 16)


func _on_invitation_pressed() -> void:
	if SaturdayPlan.available() and GameState.is_exploring() and _invite_glyph.kind != "moon":
		get_tree().call_group("main", "open_saturday")
	elif is_night() and _step.is_empty() and not Invitations.has_unread() and GameState.is_exploring():
		show_caption(tr("The stars are out. Your bed is ready, whenever you are."))
		get_tree().call_group("guide_bird", "show_home")
	elif Invitations.has_unread():
		var stand := get_tree().get_first_node_in_group("letter_stand") as Interactable
		if stand and stand == Interaction.focused:
			Interaction.interact_focused()
		else:
			show_caption(tr("Your letter is waiting on the stand by the cottage door."))
	elif todays_work_done() or TodaysWork.letter().is_empty():
		show_caption(_invitation_summary())
	else:
		get_tree().call_group("main", "reread_invitation")


## Softer HUD in the Chapel.
func set_quiet(quiet: bool) -> void:
	var a := 0.45 if quiet else 1.0
	for n: Control in [_right, _tiles, _place_chip]:
		if Settings.get_value("reduced_motion"):
			n.modulate.a = a
		else:
			n.create_tween().tween_property(n, "modulate:a", a, 0.8)


## Only a friend's own thanks and recollections use a nickname. Both the
## overhead bubble and the fallback caption have the same unnamed narration.
func show_neighbour(speaker: String, words: String) -> void:
	var prefix := speaker + ": "
	_caption_words(prefix + preload("res://scripts/ui/greeting_words.gd").neighbour(words), prefix + words, 4.5)


## Where the caption ends (0 when none shows), so cards that pop up at the
## top of the screen can sit below it instead of over its words.
func caption_bottom() -> float:
	return _caption.get_rect().end.y if _caption.visible else 0.0


## The top of the action button row at the bottom ("Stand up").
func prompt_top() -> float:
	return _prompt_panel.position.y if _prompt_panel.visible else size.y - 24.0


func show_caption(text: String, seconds := 4.5) -> void:
	_caption_words(text, text, seconds)


## `text` may hold a name the child typed; `spoken` never does.
func show_named_caption(text: String, spoken: String, seconds := 4.5) -> void:
	_caption_words(text, spoken, seconds)


func finish_caption(text: String) -> void:
	if _caption_label.text == text:
		_caption.visible = false
		AudioService.stop_narration()


## A passing exchange belongs to the two speakers. Stay quiet when one
## is off camera, or the child is already listening to something else.
func overhear(speaker: String, words: String) -> void:
	if AudioService.is_speaking() or not caption_text().is_empty():
		return
	var text := speaker + ": " + words
	if _bubbles and _bubbles.say(text, 3.5):
		_last_bubble = text
		AudioService.narrate(text)


func _caption_words(text: String, spoken: String, seconds: float) -> void:
	# Long enough to listen to as well as read.
	var hold := maxf(seconds, 1.5 + text.split(" ").size() * 0.4)
	# "Pip: ..." shows over Pip's head when he is in view.
	# Reflections hide the bubbles. Give the table its own readable caption.
	if GameState.mode() != GameState.Mode.REFLECTION and _bubbles and _bubbles.say(text, hold):
		_last_bubble = text
		_caption.hide()
		AudioService.narrate(spoken)
		return
	_bubbles.clear()
	_caption_label.text = text
	# A short greeting leaves the view through the doorway clear.
	var font := _caption_label.get_theme_font("font")
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _caption_label.get_theme_font_size("font_size")).x
	_caption_label.custom_minimum_size.x = clampf(ceilf(width) + 8.0, 168.0, 520.0)
	_caption.custom_minimum_size.x = _caption_label.custom_minimum_size.x + 40.0
	# Now, not at the next layout: its height was counted at the width of the
	# caption before, which left a long line in a box three lines tall.
	_caption_label.size = Vector2(_caption_label.custom_minimum_size.x, 0)
	_caption_label.update_minimum_size()
	_caption.visible = true
	_caption.size = Vector2.ZERO
	_caption.reset_size()
	_place_caption()
	AudioService.narrate(spoken)
	_caption_timer = get_tree().create_timer(hold)
	var this_timer := _caption_timer
	this_timer.timeout.connect(func() -> void:
		if _caption_timer == this_timer:
			_caption.visible = false)


## Leave the child and the action button visible. For longer messages use
## the space above the controls if the two top cards leave too little room.
func _place_caption() -> void:
	if not _caption.visible:
		return
	var left := _place_chip.get_rect().end.x + 16.0 if _place_chip.visible else 16.0
	if _leave_play.visible:
		left = _leave_play.get_rect().end.x + 16.0
	var right := _right.position.x - 16.0 if _right.visible else size.x - 16.0
	var x := (size.x - _caption.size.x) / 2.0
	if right - left >= _caption.size.x:
		_caption.position = Vector2(clampf(x, left, right - _caption.size.x), 16)
	else:
		var bottom := _prompt_panel.position.y if _prompt_panel.visible else size.y - 110.0
		_caption.position = Vector2(x, maxf(16.0, bottom - _caption.size.y - 12.0))


## A request to listen may come from a letter or activity above this HUD.
func _no_voice() -> void:
	var notice := CanvasLayer.new()
	notice.layer = 5
	add_child(notice)
	var panel := _chip()
	panel.theme = (get_parent() as Control).theme
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice.add_child(panel)
	var label := UiStyle.label(tr("No reading voice found. Ask a grown-up to read with you."), "SmallLabel")
	label.custom_minimum_size.x = 560
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(label)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 12)
	get_tree().create_timer(4.0).timeout.connect(notice.queue_free)
	GameState.mode_changed.connect(notice.queue_free.unbind(1), CONNECT_ONE_SHOT)


var _last_bubble := ""


## The finishing card (DoneSeal) is still naming the work just done.
func _celebrating() -> bool:
	return get_tree().get_nodes_in_group("celebration").any(func(n: Node) -> bool: return not n.is_leaving())


## Screen areas holding words the child may need (the letter's note, a
## caption, the button for what is in reach), so a passing card keeps clear.
func text_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for c: Control in [_right, _caption, _prompt_panel, _place_chip, _leave_play]:
		if c and c.is_visible_in_tree():
			out.append(c.get_global_rect())
	return out


func caption_text() -> String:
	var parts := PackedStringArray()
	if _caption.visible:
		parts.append(_caption_label.text)
	if _bubbles and _bubbles.texts().size() > 0:
		parts.append(_last_bubble)
	return "\n".join(parts)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _prompt_panel:
		refresh()
