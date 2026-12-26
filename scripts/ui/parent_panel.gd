class_name ParentPanel
extends ModalPanel
## Grown-ups' page behind a simple gate (press and hold for three seconds):
## what the child has been choosing and doing this week (never a score, never
## a judgement of faith or virtue), questions to talk about tonight, a weekly
## picture to keep, settings in groups, and what the game is. The game sends
## nothing anywhere; what it keeps stays on this device (docs/REVIEW.md).

const Pin := preload("res://scripts/parent_pin.gd")
const HOLD_SECONDS := 3.0
const TABS := [["week", "This week", "journal"], ["letters", "Letters", "letter"], ["family", "Family", "tree"], ["talk", "Talk", "talk"], ["settings", "Settings", "settings"], ["about", "About", "book"]]

## Questions for the entries a child's day can hold, by the start of their ref.
const TALK := [
	["sunday_lunch_", "Ask what was for Sunday lunch, and who said grace."],
	["saturday_", "Ask what they did with Pip, Rosie and Tom on Saturday."],
	["hide_seek_", "Ask where Pip, Rosie and Tom were hiding."],
	["gift_", "Ask who they gave flowers to, and what that person said."],
	["fish_", "Ask which fish they caught at the river, and how big it was."],
	["egg_", "Ask which hen hid an egg, and where they found it."],
	["seeds_", "Ask what they are growing in the garden at home."],
	["errand_", "Ask who they helped on the road, and what they carried."],
]

var tab := "week"
var family_first := false
var _body: VBoxContainer
var _tab_buttons := {}
var _hold: HoldButton


## The gate in front of this page. With `then`, the same gate stands in front
## of something else only a grown-up should decide (starting a new garden
## erases the old one): `why` says what, and passing it calls `then`.
func show_gate(why := "", then := Callable()) -> void:
	painted_page(922, "desk")
	heading(tr("For grown-ups"), "lock")
	if not why.is_empty():
		content.add_child(UiStyle.label(why))
	var saved := Pin.read()
	var unlock := func() -> void:
		if saved != Pin.read():
			close()
		elif then.is_valid():
			close()
			then.call()
		else:
			_show_page()
	if saved == "!":
		content.add_child(UiStyle.label("Parent access needs local storage. Check your browser or device settings."))
	elif saved.is_empty():
		var instruction := UiStyle.label(tr("Press and hold the button for three seconds to continue."))
		instruction.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		content.add_child(instruction)
		_hold = HoldButton.new(tr("Hold here"), HOLD_SECONDS)
		_hold.set_meta(&"spoken", "")
		_hold.held.connect(unlock)
		var centre := CenterContainer.new()
		centre.add_child(_hold)
		content.add_child(centre)
	else:
		var field := LineEdit.new()
		field.placeholder_text = "Parent PIN or recovery code"
		field.secret = true
		field.max_length = 20
		field.custom_minimum_size.y = 64
		content.add_child(field)
		var message := UiStyle.label("Forgot your PIN? Use your saved recovery code here, then change your PIN.", "SmallLabel")
		content.add_child(message)
		var submit := UiStyle.story_button("Unlock", true, "lock")
		var attempt := func() -> void:
			var ok := Pin.check(saved, field.text)
			field.clear()
			if ok:
				unlock.call()
			else:
				message.text = "Too many tries. Wait 30 seconds." if Pin.wait_until > Time.get_ticks_msec() else "That code didn’t match. Try again."
		submit.pressed.connect(attempt)
		field.text_submitted.connect(attempt.unbind(1))
		content.add_child(submit)
	var back := UiStyle.story_button(tr("Back"), false, "back")
	back.pressed.connect(close)
	add_buttons([back])


## The week the child is in: its first day and today.
static func week_days() -> Vector2i:
	var first := ((Days.current_day - 1) / 7) * 7 + 1
	return Vector2i(first, Days.current_day)


## This week in numbers: days played, work finished, letters read, things
## found, and the work done most often ("favourite").
static func week_stats() -> Dictionary:
	var span := week_days()
	var played := {}
	var work := 0
	var letters := 0
	var found := 0
	var kinds := {}
	var stories := PackedStringArray()
	for e: Dictionary in Journal.entries():
		var d := int(e.get("day", 0))
		if d < span.x or d > span.y:
			continue
		played[d] = true
		match str(e.get("kind", "")):
			"invitation":
				letters += 1
			"work":
				# Bible stories and prayers are never counted as work done.
				var ref := str(e.get("ref", ""))
				var def := Content.get_activity(ref)
				if def != null and def.ends_quietly():
					if def.is_reflection() and not stories.has(def.title):
						stories.append(def.title)
					continue
				work += 1
				if def != null:
					kinds[ref] = int(kinds.get(ref, 0)) + 1
			"found":
				if not str(e.get("ref", "")).begins_with("star_"):
					found += 1
	var favourite := ""
	var best := 0
	for id: String in kinds:
		if int(kinds[id]) > best:
			best = int(kinds[id])
			favourite = Content.get_activity(id).title
	return {"week": (span.x - 1) / 7 + 1, "days": played.size(), "of_days": span.y - span.x + 1, "work": work, "letters": letters, "found": found, "favourite": favourite, "stories": stories}


## This week's postcards (work and finds), newest first.
static func week_postcards(limit := 8) -> Array[Dictionary]:
	var span := week_days()
	var out: Array[Dictionary] = []
	var all := Journal.entries()
	for i in range(all.size() - 1, -1, -1):
		var e: Dictionary = all[i]
		var d := int(e.get("day", 0))
		if d < span.x or d > span.y or not str(e.get("kind", "")) in ["work", "found"] or str(e.get("ref", "")).begins_with("star_"):
			continue
		out.append(e)
		if out.size() >= limit:
			break
	return out


## Two or three questions for tonight, from what the child actually did in
## the last few days (the newest first; the special days before the rest).
static func talk_questions(limit := 3) -> PackedStringArray:
	var special := PackedStringArray()
	var general := PackedStringArray()
	var all := Journal.entries()
	for i in range(all.size() - 1, -1, -1):
		var e: Dictionary = all[i]
		if int(e.get("day", 0)) < Days.current_day - 6:
			break
		var ref := str(e.get("ref", ""))
		var text := str(e.get("text", ""))
		var q := ""
		for rule: Array in TALK:
			if ref.begins_with(str(rule[0])):
				q = TranslationServer.translate(str(rule[1]))
		# A Bible story from the chapel: an invitation to listen, never a test.
		var story: ActivityDefinition = Content.get_activity(ref) if q.is_empty() and str(e.get("kind", "")) == "work" else null
		if story != null and story.is_reflection():
			q = TranslationServer.translate("Ask them to tell you the story of “%s” in their own words, and just listen.") % TranslationServer.translate(story.title)
		if not q.is_empty():
			if not special.has(q):
				special.append(q)
			continue
		match str(e.get("kind", "")):
			"invitation":
				q = TranslationServer.translate("Ask who wrote them a letter this week, and what it asked them to do.")
			"work":
				if not ref.begins_with("star_"):
					q = TranslationServer.translate("They wrote: “%s” Ask them to show you how, or what was hardest.") % text
			"found":
				if not ref.begins_with("star_"):
					q = TranslationServer.translate("They noticed: “%s” Ask what else they saw.") % text
		if not q.is_empty() and not general.has(q):
			general.append(q)
	var out := special.duplicate()
	out.append_array(general)
	if out.is_empty():
		out.append(TranslationServer.translate("Ask them to show you their cottage and the valley, and what they would like to do first."))
	return out.slice(0, limit)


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
	var stories := PackedStringArray()
	for e: Dictionary in Observations.entries():
		if str(e.get("kind", "")) != "activity_completed" or str(e.get("activity", "")).is_empty():
			continue
		# Bible stories and prayers are never counted as work done.
		var quiet := Content.get_activity(e["activity"])
		if quiet != null and quiet.ends_quietly():
			if quiet.is_reflection() and not stories.has(quiet.title):
				stories.append(quiet.title)
			continue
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
	if not stories.is_empty():
		lines.append(TranslationServer.translate("Bible stories chosen: %s.") % ", ".join(stories))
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
	_button_rows.clear()
	var child := preload("res://scripts/child_profile.gd").nickname()
	heading("Parent Garden" if child.is_empty() else "Parent Garden   ·   " + child, "bouquet")
	var bar := GridContainer.new()
	bar.columns = 3 if UiStyle.text_scale() > 1.15 else 6
	bar.add_theme_constant_override("h_separation", 5)
	bar.add_theme_constant_override("v_separation", 5)
	content.add_child(bar)
	for t: Array in TABS:
		var b := UiStyle.story_button(tr(str(t[1])), false, str(t[2]))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", roundi(22 * UiStyle.text_scale()))
		b.toggle_mode = true
		var id := str(t[0])
		b.pressed.connect(func() -> void: show_tab(id))
		bar.add_child(b)
		_tab_buttons[id] = b
	# Keep all six tabs and Done reachable, even on long settings pages.
	var scroll := preload("res://scripts/ui/page_scroll.gd").new()
	scroll.name = "FitScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	scroll.add_child(_body)
	var done := UiStyle.story_button(tr("Done"), true, "yes")
	done.pressed.connect(close)
	add_buttons([done]).alignment = BoxContainer.ALIGNMENT_CENTER
	resized.connect(_fit_paper)
	_fit_paper()
	# The first time, say what the game is.
	if family_first:
		show_tab("family")
	elif not Settings.get_value("parents_intro_seen"):
		Settings.set_value("parents_intro_seen", true)
		show_tab("about")
	else:
		show_tab("week")


func _fit_paper() -> void:
	content.custom_minimum_size.y = get_viewport_rect().size.y * 0.835 - 24


func show_tab(id: String) -> void:
	tab = id
	var scroll := content.get_node_or_null("FitScroll") as ScrollContainer
	if scroll:
		scroll.scroll_vertical = 0
	for k: String in _tab_buttons:
		var button := _tab_buttons[k] as Button
		button.button_pressed = k == id
		button.theme_type_variation = "PrimaryButton" if k == id else "StoryButton"
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	match id:
		"week":
			_week_tab()
		"letters":
			var composer := preload("res://scripts/ui/parent_letters.gd").new()
			composer.panel = self
			_body.add_child(composer)
		"family":
			var family := preload("res://scripts/ui/family_setup.gd").new()
			family.panel = self
			family.house_first = family_first
			family_first = false
			_body.add_child(family)
		"talk":
			_talk_tab()
		"settings":
			_settings_tab()
		"about":
			_about_tab()
	refit()


func _week_tab() -> void:
	preload("res://scripts/ui/academy/academy_entry.gd").mount(_body, self)
	var s := week_stats()
	_body.add_child(UiStyle.label(tr("Week %d") % int(s["week"]), "HeadingLabel"))
	var grid := GridContainer.new()
	grid.columns = 2 if UiStyle.text_scale() > 1.25 else 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_body.add_child(grid)
	grid.add_child(stat_card("sun", "%d / %d" % [int(s["days"]), int(s["of_days"])], tr("days played")))
	grid.add_child(stat_card("seedling", str(s["work"]), tr("pieces of work")))
	grid.add_child(stat_card("letter", str(s["letters"]), tr("letters read")))
	grid.add_child(stat_card("lens", str(s["found"]), tr("things found")))
	if not str(s["favourite"]).is_empty():
		_body.add_child(UiStyle.label(tr("Done most this week: %s") % str(s["favourite"])))
	if not (s["stories"] as PackedStringArray).is_empty():
		_body.add_child(UiStyle.label(tr("Bible stories chosen: %s") % ", ".join(s["stories"])))
	var cards := week_postcards(4)
	if not cards.is_empty():
		_body.add_child(UiStyle.label(tr("From the journal:"), "SmallLabel"))
		var grid_cards := GridContainer.new()
		grid_cards.columns = 1 if UiStyle.text_scale() > 1.25 else 2
		grid_cards.add_theme_constant_override("h_separation", 12)
		grid_cards.add_theme_constant_override("v_separation", 10)
		_body.add_child(grid_cards)
		for e in cards:
			grid_cards.add_child(JournalPanel.postcard(e))
	if WeekSummary.can_save():
		var save := UiStyle.story_button(tr("Save this week as a picture"), false, "card")
		save.pressed.connect(func() -> void:
			save.disabled = true
			var where: String = await WeekSummary.save(get_tree())
			if is_instance_valid(save):
				save.disabled = false
				save.text = tr("Saved %s") % where if not where.is_empty() else tr("Couldn't save the picture."))
		_body.add_child(save)
		_body.add_child(UiStyle.label(WeekSummary.where_it_goes(), "SmallLabel"))
	_body.add_child(UiStyle.label(tr("Since the start:"), "SmallLabel"))
	for line in at_a_glance():
		_body.add_child(UiStyle.label(line, "SmallLabel"))
	var notes := Observations.summarize()
	if notes.is_empty():
		notes.append(tr("Nothing yet. Observations appear here as your child works."))
	_body.add_child(UiStyle.label(tr("Each piece of work:"), "SmallLabel"))
	# A second scroll area inside This week used to trap swipes.
	for n in notes:
		_body.add_child(UiStyle.label("• " + n, "SmallLabel"))
	_body.add_child(UiStyle.label(tr("Scripture and prayer are never scored. The journal notes which story was chosen and roughly how long it was retold. The little table in the chapel keeps the last scene your child arranged."), "SmallLabel"))


func _talk_tab() -> void:
	_body.add_child(UiStyle.label(tr("Talk about it tonight"), "HeadingLabel"))
	_body.add_child(UiStyle.label(tr("A few questions from what your child did in the last few days. Let them tell it their way."), "SmallLabel"))
	for q in talk_questions():
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UiStyle.card(Color("fffaf0e6"), 14))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)
		row.add_child(Icon.Glyph.new("talk", 44))
		var l := UiStyle.label(q)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		_body.add_child(card)


func _group(title: String, about: String) -> VBoxContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiStyle.card(Color("fffaf0e6"), 14))
	_body.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	card.add_child(col)
	var head := UiStyle.label(title)
	head.add_theme_color_override("font_color", Color("7a4a24"))
	col.add_child(head)
	col.add_child(UiStyle.label(about, "SmallLabel"))
	return col


func _check(col: VBoxContainer, text: String, key: String) -> void:
	var c := CheckButton.new()
	c.text = text
	c.button_pressed = Settings.get_value(key)
	c.toggled.connect(func(on: bool) -> void: Settings.set_value(key, on))
	col.add_child(c)


func _settings_tab() -> void:
	var safety := UiStyle.story_button(tr("Save a copy of the garden, or set a PIN"), false, "keep")
	safety.pressed.connect(func() -> void:
		close()
		get_tree().call_group("main", "show_safety"))
	_body.add_child(safety)
	var any_day := UiStyle.story_button(tr("Try any day or season (your child’s garden stays as it is)"), false, "calendar")
	any_day.name = "AnyDay"
	any_day.pressed.connect(func() -> void:
		close()
		get_tree().call_group("main", "open_trial"))
	_body.add_child(any_day)
	var christmas := _group(tr("Christmas"), tr("Snow, lights and carols all over the valley, in every garden on this device. The days, letters and jobs stay the same, and nothing is lost when you turn it off."))
	_check(christmas, tr("Christmas Mode"), Christmas.KEY)
	var play := _group(tr("Play"), tr("These choices apply to this garden. Sound and comfort are shared on this device."))
	var level_row := HBoxContainer.new()
	play.add_child(level_row)
	var level_label := UiStyle.label(tr("Work level:"))
	level_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	level_row.add_child(level_label)
	var level := OptionButton.new()
	level.name = "WorkLevel"
	var asks := UiStyle.label("", "SmallLabel")
	for name: String in LearningRecord.LEVELS:
		level.add_item(tr(LearningRecord.LEVEL_NAMES[name][0]))
	level.select(LearningRecord.LEVELS.find(LearningRecord.level_for()))
	asks.text = tr(LearningRecord.LEVEL_NAMES[LearningRecord.level_for()][1])
	level.item_selected.connect(func(i: int) -> void:
		Settings.set_value("work_level", LearningRecord.LEVELS[i])
		asks.text = tr(LearningRecord.LEVEL_NAMES[LearningRecord.LEVELS[i]][1]))
	level_row.add_child(level)
	play.add_child(asks)
	var apart := LearningPlan.placement()
	if not apart.is_empty():
		var shelf: GDScript = load("res://scripts/academy/curriculum_registry.gd")
		var own := UiStyle.label(tr("On their own level, chosen in the Parent Academy: %s.") % ", ".join(apart.keys().map(func(s: String) -> String: return "%s, %s" % [tr(shelf.subject_name(s)), tr(LearningRecord.LEVEL_NAMES[apart[s]][0])])), "SmallLabel")
		own.name = "SubjectLevels"
		play.add_child(own)
	play.add_child(UiStyle.label(tr("Only you choose the level; the game never changes it by itself. Work already done stays done. Bible stories are the same for everyone."), "SmallLabel"))
	_check(play, tr("A little bird shows the way to the next job"), "guide_bird")
	_check(play, tr("Offer real-world invitations"), "real_world_invitations")
	_check(play, tr("Pets may walk with my child"), "pets_follow")
	var faith := _group(tr("Faith"), tr("Gentle and never scored."))
	_check(faith, tr("A short prayer at bedtime"), "bedtime_prayer")
	var time := _group(tr("Time"), tr("A soft reminder to rest; the game never nags or rewards long play."))
	var row := HBoxContainer.new()
	time.add_child(row)
	var reminder := UiStyle.label(tr("Gentle rest reminder:"))
	reminder.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(reminder)
	var opt := OptionButton.new()
	for m: int in [0, 15, 30, 45]:
		opt.add_item(tr("Off") if m == 0 else tr("%d minutes") % m, m)
	opt.select(maxi(0, [0, 15, 30, 45].find(int(Settings.get_value("session_minutes")))))
	opt.item_selected.connect(func(i: int) -> void: Settings.set_value("session_minutes", opt.get_item_id(i)))
	row.add_child(opt)
	preload("res://scripts/ui/family_controls.gd").build(_body)
	preload("res://scripts/ui/voice_picker.gd").build(_body)
	var comfort := _group(tr("Sound and comfort"), tr("The reading voice starts off. Children can turn it on or off, and change text size, sounds and motion, from the pause menu."))
	var open_settings := UiStyle.story_button(tr("Open those settings"), false, "settings")
	open_settings.pressed.connect(func() -> void: get_tree().call_group("main", "open_settings"))
	comfort.add_child(open_settings)
	_body.add_child(UiStyle.label(tr("All progress and observations are kept only on this device (in a web browser: in this browser)."), "SmallLabel"))


## What the game is, for a grown-up seeing it for the first time.
static func about_lines() -> PackedStringArray:
	return PackedStringArray([
		TranslationServer.translate("The Good Garden is a gentle world for children of about 5 to 10: a valley, a village and the places beyond."),
		TranslationServer.translate("Each morning a letter asks for a little work (planting, measuring, baking, caring for animals) done with real materials the way a Montessori classroom would, plus small chores and play."),
		TranslationServer.translate("There are no ads or purchases, and work is noticed, never graded."),
		TranslationServer.translate("Your child can pick a pretend name or leave it blank. Anyone who opens this garden can see it. To change or remove it, visit the bedroom mirror, edit or clear the name and choose Keep this look."),
		TranslationServer.translate("The Christian faith is woven in softly: Bible stories in the chapel, grace at Sunday lunch, a short prayer at bedtime. None of it is ever tested."),
		TranslationServer.translate("The game sends nothing over the internet. Your child's garden stays on this device, and words are read aloud only with a voice that runs on this device. This page shows what your child has been doing, and questions to talk about together."),
	])


func _about_tab() -> void:
	_body.add_child(UiStyle.label(tr("What is The Good Garden?"), "HeadingLabel"))
	for line in about_lines():
		_body.add_child(UiStyle.label(line))
	_body.add_child(UiStyle.label(tr("Scripture in the chapel"), "HeadingLabel"))
	_body.add_child(UiStyle.label(tr("The stories are retellings. Gold words on the felt and red words in the books are from the CSB. Choose the Bible beside a story to read the passage.")))
	_body.add_child(UiStyle.label(str(Content.get_world("scripture").license), "SmallLabel"))


static func stat_card(icon: String, number: String, what: String) -> Control:
	var card := PanelContainer.new()
	var paper := UiStyle.card(Color("fffaf0d9"), 12)
	paper.set_content_margin_all(10)
	paper.set_border_width_all(2)
	paper.shadow_size = 2
	paper.shadow_offset.y = 1
	card.add_theme_stylebox_override("panel", paper)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(col)
	var pic := Icon.Glyph.new(icon, 54)
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(pic)
	var n := UiStyle.label(number, "HeadingLabel")
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.add_theme_color_override("font_color", Color("134e46"))
	col.add_child(n)
	var w := UiStyle.label(what, "SmallLabel")
	w.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(w)
	return card


## A button that must be held down: a ring fills around it, and only once it
## is full (after `seconds`) does it say "held". Letting go early empties it.
class HoldButton:
	extends Button
	signal held
	var seconds := 3.0
	var progress := 0.0
	var _started_ms := -1
	var _done := false

	func _init(text_: String, seconds_: float) -> void:
		text = text_
		seconds = seconds_
		custom_minimum_size = Vector2(182, 182)
		theme_type_variation = "StoryButton"
		button_down.connect(func() -> void: _started_ms = Time.get_ticks_msec())
		button_up.connect(_cancel_hold)

	func _cancel_hold() -> void:
		_started_ms = -1
		progress = 0.0
		queue_redraw()

	func _notification(what: int) -> void:
		if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
			_cancel_hold()

	func _process(_delta: float) -> void:
		if _done or _started_ms < 0:
			return
		# Frame time is capped on a struggling tablet. Count one continuous
		# press in real time, discarding any credit when focus or touch is lost.
		progress = minf((Time.get_ticks_msec() - _started_ms) / (seconds * 1000.0), 1.0)
		queue_redraw()
		if progress >= 1.0:
			_done = true
			held.emit()

	func _draw() -> void:
		var c := Vector2(size.x / 2.0, size.y / 2.0)
		var r := minf(size.x, size.y) / 2.0 - 15.0
		if size.y > 150 and size.x > 155:
			Icon.draw(self, "leaf", Rect2(c + Vector2(-18, -62), Vector2(36, 36)))
		draw_arc(c, r, -PI / 2.0, -PI / 2.0 + TAU, 48, Color(0.6, 0.5, 0.35, 0.25), 6.0, true)
		if progress > 0.0:
			draw_arc(c, r, -PI / 2.0, -PI / 2.0 + TAU * progress, 48, Color("6f9a52"), 6.0, true)
