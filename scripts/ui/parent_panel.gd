class_name ParentPanel
extends ModalPanel
## Grown-ups' page behind a simple gate: what the child has been choosing and
## doing (never a score, never a judgement of faith or virtue), plus a few
## preferences. Everything stays on this device.

const GATES := [[7, 8], [6, 9], [8, 4], [9, 7], [12, 3]]

var _answer := 0


func show_gate() -> void:
	open(560)
	var q: Array = GATES[randi() % GATES.size()]
	_answer = q[0] * q[1]
	content.add_child(UiStyle.label(tr("For grown-ups"), "HeadingLabel"))
	content.add_child(UiStyle.label(tr("Please type the answer to continue: what is %d × %d?") % [q[0], q[1]]))
	var field := LineEdit.new()
	field.custom_minimum_size = Vector2(160, 56)
	field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	content.add_child(field)
	var msg := UiStyle.label("", "SmallLabel")
	content.add_child(msg)
	var back := UiStyle.button(tr("Back"))
	back.pressed.connect(close)
	var go := UiStyle.button(tr("Continue"), true)
	var check := func(_t: String = "") -> void:
		if field.text.strip_edges() == str(_answer):
			_show_page()
		else:
			msg.text = tr("That isn't quite it.")
	go.pressed.connect(check)
	field.text_submitted.connect(check)
	add_buttons([back, go])
	field.call_deferred("grab_focus")


## A few lines that sum up the child's time in the valley: how far they
## have come, how much work, what they've found, and what they play. Counts
## only, never a score.
static func at_a_glance() -> PackedStringArray:
	var lines := PackedStringArray()
	lines.append(TranslationServer.translate("Day %d of the year: %s in %s.") % [Days.current_day, Days.weekday_name(), TranslationServer.translate(Days.season())])
	var letters := 0
	var hide_seek := 0
	var gifts := 0
	var saturdays := 0
	for e: Dictionary in Journal.entries():
		var ref := str(e.get("ref", ""))
		match str(e.get("kind", "")):
			"invitation":
				letters += 1
			"work":
				if ref.begins_with("hide_seek_"):
					hide_seek += 1
				elif ref.begins_with("gift_"):
					gifts += 1
				elif ref.begins_with("saturday_"):
					saturdays += 1
	var done := {}
	for e: Dictionary in Observations.entries():
		if str(e.get("kind", "")) == "activity_completed" and not str(e.get("activity", "")).is_empty():
			done[e["activity"]] = int(done.get(e["activity"], 0)) + 1
	var finished := 0
	for id: String in done:
		finished += int(done[id])
	lines.append(TranslationServer.translate("Letters read: %d. Pieces of work finished: %d (%d different kinds).") % [letters, finished, done.size()])
	if not done.is_empty():
		var ids := done.keys()
		ids.sort_custom(func(a: String, b: String) -> bool: return int(done[a]) > int(done[b]))
		var names := PackedStringArray()
		for id: String in ids.slice(0, 3):
			var def := Content.get_activity(id)
			names.append("%s (%d)" % [def.title if def else id, int(done[id])])
		lines.append(TranslationServer.translate("Done most often: %s.") % ", ".join(names))
	var got := 0
	var total := 0
	var stars := PackedStringArray()
	for section: Array in JournalPanel.found_sections():
		var items: Array = section[1]
		total += items.size()
		got += items.filter(func(i: Array) -> bool: return i[2]).size()
		if CollectionStars.has_star(str(section[2])):
			stars.append(str(section[0]))
	var found_line := TranslationServer.translate("Things found: %d of %d.") % [got, total]
	if not stars.is_empty():
		found_line += " " + TranslationServer.translate("Every one found in: %s.") % ", ".join(stars)
	lines.append(found_line)
	var fish := Fishing.FISH.keys().filter(func(k: String) -> bool: return Fishing.caught(k)).size()
	lines.append(TranslationServer.translate("Play: games of hide-and-seek %d; bunches of flowers given %d; Saturdays with friends %d; kinds of fish caught %d; best stone skip %d.") % [hide_seek, gifts, saturdays, fish, int(WorldState.get_fact("play.best_skips", 0))])
	return lines


func _show_page() -> void:
	for c in content.get_children():
		content.remove_child(c)
		c.queue_free()
	content.add_child(UiStyle.label(tr("What your child has been doing"), "HeadingLabel"))
	var glance := VBoxContainer.new()
	glance.add_theme_constant_override("separation", 2)
	content.add_child(glance)
	for line in at_a_glance():
		glance.add_child(UiStyle.label(line, "SmallLabel"))
	content.add_child(UiStyle.label(tr("Each piece of work:"), "SmallLabel"))
	var notes := Observations.summarize()
	if notes.is_empty():
		notes.append(tr("Nothing yet. Observations appear here as your child works."))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 200
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	for n in notes:
		list.add_child(UiStyle.label("• " + n, "SmallLabel"))
	content.add_child(UiStyle.label(tr("These are observations, not grades. Scripture and prayer are never scored; the game only notes that a material was chosen."), "SmallLabel"))
	var level_row := HBoxContainer.new()
	content.add_child(level_row)
	var level_label := UiStyle.label(tr("Work level:"))
	level_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	level_row.add_child(level_label)
	var level := OptionButton.new()
	level.add_item(tr("Younger (about 5 to 7)"))
	level.add_item(tr("Older (about 8 to 10)"))
	level.select(1 if Settings.get_value("work_level") == "older" else 0)
	level.item_selected.connect(func(i: int) -> void: Settings.set_value("work_level", "older" if i == 1 else "younger"))
	level_row.add_child(level)
	content.add_child(UiStyle.label(tr("Older children get bigger numbers and fewer helps in the same work. Bible stories are the same for everyone."), "SmallLabel"))
	var rw := CheckButton.new()
	rw.text = tr("Offer real-world invitations")
	rw.button_pressed = Settings.get_value("real_world_invitations")
	rw.toggled.connect(func(on: bool) -> void: Settings.set_value("real_world_invitations", on))
	content.add_child(rw)
	var prayer := CheckButton.new()
	prayer.text = tr("A short prayer at bedtime")
	prayer.button_pressed = Settings.get_value("bedtime_prayer")
	prayer.toggled.connect(func(on: bool) -> void: Settings.set_value("bedtime_prayer", on))
	content.add_child(prayer)
	var bird := CheckButton.new()
	bird.text = tr("A little bird shows the way to the next job")
	bird.button_pressed = Settings.get_value("guide_bird")
	bird.toggled.connect(func(on: bool) -> void: Settings.set_value("guide_bird", on))
	content.add_child(bird)
	var row := HBoxContainer.new()
	content.add_child(row)
	var reminder := UiStyle.label(tr("Gentle rest reminder:"))
	reminder.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(reminder)
	var opt := OptionButton.new()
	for m: int in [0, 15, 30, 45]:
		opt.add_item(tr("Off") if m == 0 else tr("%d minutes") % m, m)
	opt.select(maxi(0, [0, 15, 30, 45].find(int(Settings.get_value("session_minutes")))))
	opt.item_selected.connect(func(i: int) -> void: Settings.set_value("session_minutes", opt.get_item_id(i)))
	row.add_child(opt)
	content.add_child(UiStyle.label(tr("All progress and observations are stored only on this device."), "SmallLabel"))
	var done := UiStyle.button(tr("Done"), true)
	done.pressed.connect(close)
	add_buttons([done])
	refit()
