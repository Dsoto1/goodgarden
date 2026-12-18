class_name Hud
extends Control
## Exploration HUD, laid out like the mockup: the place name top-left, the
## day and today's invitation top-right, and Journal / Map / Settings tiles
## bottom-right. The invitation lists the day's three jobs with soft ticks
## (no counts or rewards). One contextual prompt sits at the bottom. No
## currencies, meters or badges. The prompt is itself a button, so touch
## players can tap it instead of walking right up to things.

var _prompt_panel: PanelContainer
var _prompt_button: Button
var _place: Label
var _place_chip: PanelContainer
var _day: Label
var _invite_text: Label
var _invite_glyph: Icon.Glyph
var _right: VBoxContainer
var _tiles: HBoxContainer
var _map_tile: Button
var _caption: PanelContainer
var _caption_label: Label
var _caption_timer: SceneTreeTimer
var _invite: Button
var _invite_heading: Label
var _invite_card: PanelContainer
var _jobs_box: VBoxContainer
var _jobs_key := ""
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
var _hints: HappeningHints
var _prompt_icon: Icon.Glyph
var _prompt_label: Label
var _prompt_card: PanelContainer
var _watch: Button
var _done_seen := {} # job text -> done, to celebrate each tick once


func _ready() -> void:
	add_to_group("hud")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_place_chip = _chip()
	add_child(_place_chip)
	_place = UiStyle.label("", "HeadingLabel")
	_place.autowrap_mode = TextServer.AUTOWRAP_OFF
	_place_chip.add_child(_place)
	_place_chip.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 16)

	_right = VBoxContainer.new()
	_right.add_theme_constant_override("separation", 8)
	_right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_child(_right)
	var day_chip := _chip()
	day_chip.size_flags_horizontal = Control.SIZE_SHRINK_END
	var day_row := HBoxContainer.new()
	day_row.add_child(Icon.Glyph.new("sun", 28))
	_day = UiStyle.label("", "")
	_day.autowrap_mode = TextServer.AUTOWRAP_OFF
	day_row.add_child(_day)
	day_chip.add_child(day_row)
	_right.add_child(day_chip)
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
	_jobs_box = VBoxContainer.new()
	_jobs_box.add_theme_constant_override("separation", 2)
	_jobs_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_jobs_box)
	row.add_child(col)
	card.add_child(row)
	invite.add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	invite.resized.connect(_fit_invite)
	_right.add_child(invite)
	_right.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 16)

	_tiles = HBoxContainer.new()
	_tiles.add_theme_constant_override("separation", 10)
	_tiles.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_tiles.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_tiles)
	var journal := Icon.Tile.new("journal", tr("Journal"))
	journal.pressed.connect(func() -> void: get_tree().call_group("main", "open_journal"))
	_tiles.add_child(journal)
	_map_tile = Icon.Tile.new("map", tr("Map"))
	_map_tile.pressed.connect(func() -> void: get_tree().call_group("main", "open_map"))
	_tiles.add_child(_map_tile)
	var music := Icon.Tile.new("music", tr("Music"))
	music.pressed.connect(func() -> void: get_tree().call_group("main", "open_keyboard"))
	_tiles.add_child(music)
	# Opens the pause menu (keep playing, settings, grown-ups, save and stop).
	var settings := Icon.Tile.new("pause", tr("Pause"))
	settings.pressed.connect(func() -> void: get_tree().call_group("main", "open_pause"))
	_tiles.add_child(settings)
	_tiles.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 16)

	_prompt_panel = PanelContainer.new()
	_prompt_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	add_child(_prompt_panel)
	# The prompt: a big picture of what tapping will do, its words beneath.
	_prompt_button = Button.new()
	_prompt_button.flat = true
	_prompt_button.focus_mode = Control.FOCUS_NONE
	_prompt_button.pressed.connect(func() -> void: Interaction.interact_focused())
	_prompt_panel.add_child(_prompt_button)
	var prompt_card := PanelContainer.new()
	prompt_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_card.add_theme_stylebox_override("panel", _chip_box(Color("eef5e2"), Color("6f9a52")))
	_prompt_button.add_child(prompt_card)
	var prompt_col := VBoxContainer.new()
	prompt_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_col.alignment = BoxContainer.ALIGNMENT_CENTER
	prompt_col.add_theme_constant_override("separation", 2)
	prompt_card.add_child(prompt_col)
	_prompt_icon = Icon.Glyph.new("hand", 84)
	_prompt_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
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

	_hints = HappeningHints.new()
	add_child(_hints)
	_bubbles = SpeechBubbles.new()
	add_child(_bubbles)
	_bubbles.avoid = [_right, _place_chip, _tiles, _watch]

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

	Interaction.focus_changed.connect(func(t: Interactable) -> void:
		refresh()
		_speak_prompt_soon(t))
	GameState.mode_changed.connect(func(_m: GameState.Mode) -> void: refresh())
	Discovery.discovered.connect(func(_id: String) -> void: refresh())
	Discovery.entered.connect(func(id: String) -> void:
		refresh()
		_speak_place(id))
	Invitations.opened.connect(func(_id: String) -> void:
		_caption.visible = false # stop asking for the letter once it is open
		refresh())
	Invitations.delivered.connect(func(_id: String) -> void: refresh())
	Days.day_started.connect(func(_d: int) -> void:
		_spoken_places.clear()
		_done_seen.clear()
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
	if GameState.mode() in [GameState.Mode.DIALOGUE, GameState.Mode.ACTIVITY, GameState.Mode.REFLECTION]:
		_caption.visible = false
	for n: Control in [_place_chip, _right, _tiles]:
		n.visible = exploring
	_place.text = _place_name()
	_place_chip.visible = exploring and not _place.text.is_empty()
	_day.text = "%s  •  %s" % [Days.weekday_name(), tr(Days.season())]
	_invite_text.text = _invitation_summary()
	# Once the day's work is done, the note says so plainly: a green tick and a
	# thank-you, never the old request.
	var done := todays_work_done()
	var jobs := TodaysWork.today()
	var listing := not jobs.is_empty() and not done
	_invite_text.visible = not listing
	_show_jobs(jobs if listing else [])
	_invite_glyph.kind = "letter" if Invitations.has_unread() else ("yes" if done else ("sun" if Days.is_sunday() else "seedling"))
	_invite_glyph.queue_redraw()
	_invite_glyph.visible = not listing # each job has its own picture
	_invite_heading.text = tr("Done today") if done else (tr("Today's jobs") if listing else tr("Today's Invitation"))
	if not Invitations.has_unread() and TodaysWork.letter().is_empty():
		_invite_heading.text = tr("A day of rest") if Days.is_sunday() else tr("Free day")
	_invite_card.add_theme_stylebox_override("panel", _chip_box(Color("e4efd3"), Color("6f9a52")) if done else _chip_box())
	var spoken := _invite_heading.text + ". "
	if listing:
		for j: Dictionary in jobs:
			spoken += tr(j["text"]) + (" " + tr("(done)") if j["done"] else "") + ". "
	else:
		spoken += _invite_text.text
	_invite.set_meta(&"spoken", spoken)
	# Finishing the last job, however it happened, is said once, after any
	# activity has handed control back.
	if done and not _was_done:
		_announce_done = true
		# The finishing facts are written while the activity is still current.
		var by: ActivityDefinition = ActivityRunner.current
		_announce_quietly = by != null and by.ends_quietly()
	_was_done = done
	if _announce_done and exploring:
		_announce_done = false
		_say_day_done(_announce_quietly)
	_map_tile.visible = Discovery.map_unlocked()
	var target := Interaction.focused
	_prompt_panel.visible = exploring and target != null
	if target:
		var words := tr(target.shown_prompt())
		if _prompt_label.text != words:
			_prompt_label.text = words
			_prompt_button.set_meta(&"spoken", words)
			_prompt_icon.kind = PromptIcons.for_prompt(target.shown_prompt(), target.icon)
			_prompt_icon.queue_redraw()
			Celebrate.pop(_prompt_icon)
	# Keep the prompt centered as its text changes width; the button sizes to its card.
	var card_size := _prompt_card.get_combined_minimum_size()
	_prompt_card.size = card_size
	_prompt_button.custom_minimum_size = card_size
	_prompt_panel.reset_size()
	_prompt_panel.position = Vector2((size.x - _prompt_panel.size.x) / 2.0, size.y - _prompt_panel.size.y - 24)
	_watch.visible = exploring and _worker() != null
	if _watch.visible:
		_watch.reset_size()
		_watch.position = Vector2(maxf(10, _prompt_panel.position.x - _watch.size.x - 14), size.y - 24 - _watch.size.y)
	_place_caption()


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
	if target == null or target == _spoken_target:
		if target == null:
			_spoken_target = null
		return
	await get_tree().create_timer(0.6).timeout
	if Interaction.focused == target and GameState.is_exploring() and is_instance_valid(target):
		_spoken_target = target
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
		return tr("Saturday is a free day. Play, explore, or do any work you like.")
	return tr("A free day. Go wherever you like.")


## True once every job today's letter asked for has been finished today.
func todays_work_done() -> bool:
	return TodaysWork.all_done()


## Waits for whatever the last job said (a lamb's hop, the hens' grain) to
## be read, then says the day's work is done.
func _say_day_done(quiet := false) -> void:
	var day := Days.current_day
	await get_tree().process_frame
	var guard := 0.0
	while _caption.visible and guard < 12.0:
		await get_tree().create_timer(0.25).timeout
		guard += 0.25
	if Days.current_day != day or not is_inside_tree():
		return
	if not quiet:
		Celebrate.burst(self, Vector2.ZERO, true)
	show_caption(tr("Today's work is done! The sun is getting low. You can still play and explore, or go home and rest in your bed to start a new day."), 8.0)
	get_tree().call_group("mood_listeners", "begin_evening")


## The note's button is as big as its card, so a long list of jobs in large
## text grows the note leftward instead of off the screen.
func _fit_invite() -> void:
	var want := _invite_card.get_combined_minimum_size()
	_invite.custom_minimum_size = Vector2(maxf(260.0, want.x), want.y)
	# Shrink back too (when jobs are ticked off or the day ends), still
	# pinned to the top-right corner.
	_right.reset_size()
	_right.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 16)


## One line per job: an empty ring, or a green tick once it is done.
func _show_jobs(jobs: Array) -> void:
	# Rebuilt when the child is back exploring too, so a job finished during
	# a board is celebrated once they can see it.
	var exploring := GameState.is_exploring()
	var key := str(jobs) + str(exploring)
	if key == _jobs_key:
		return
	_jobs_key = key
	for c in _jobs_box.get_children():
		_jobs_box.remove_child(c) # so the note's size forgets it at once
		c.queue_free()
	_jobs_box.visible = not jobs.is_empty()
	_fit_invite.call_deferred()
	if jobs.is_empty():
		return
	# Compact: one picture per job (a green tick appears on each as it is
	# done), and only the next job in words. Tapping the note shows the letter
	# with the full list.
	var badges := HBoxContainer.new()
	badges.add_theme_constant_override("separation", 8)
	badges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var newly: Array[Control] = []
	for j: Dictionary in jobs:
		var badge := TodaysWork.Badge.new(j["icon"], j["done"], 40 * UiStyle.text_scale())
		badges.add_child(badge)
		var key_text := str(j["text"])
		if not exploring:
			continue
		if j["done"] and _done_seen.has(key_text) and not _done_seen[key_text] and not _ends_quietly(j):
			newly.append(badge)
		_done_seen[key_text] = j["done"]
	_jobs_box.add_child(badges)
	if not newly.is_empty():
		_celebrate_badges.call_deferred(newly)
	var next: Dictionary = jobs.filter(func(j: Dictionary) -> bool: return not j["done"]).front()
	var line := UiStyle.label(tr("Next: %s") % tr(next["text"]), "SmallLabel")
	line.custom_minimum_size.x = 200 * UiStyle.text_scale()
	_jobs_box.add_child(line)



## A job whose activity is a prayer gets its tick, but no pop or confetti.
static func _ends_quietly(job: Dictionary) -> bool:
	var def := Content.get_activity(str(job.get("activity", "")))
	return def != null and def.ends_quietly()


## A job just ticked off: its picture pops, with a puff of confetti.
func _celebrate_badges(badges: Array[Control]) -> void:
	await get_tree().process_frame
	for b in badges:
		if is_instance_valid(b) and b.is_visible_in_tree():
			Celebrate.pop(b)
			Celebrate.burst(self, b.get_global_rect().get_center() - get_global_rect().position)


func _on_invitation_pressed() -> void:
	if Invitations.has_unread():
		var stand := get_tree().get_first_node_in_group("letter_stand") as Interactable
		if stand and stand == Interaction.focused:
			Interaction.interact_focused()
		else:
			show_caption(tr("Your letter is waiting on the stand by the cottage door."))
	elif TodaysWork.letter().is_empty():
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


func show_caption(text: String, seconds := 4.5) -> void:
	_caption_words(text, text, seconds)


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
		AudioService.narrate(spoken)
		return
	_caption_label.text = text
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
