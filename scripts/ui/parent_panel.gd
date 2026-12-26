class_name ParentPanel
extends ModalPanel
## The gate in front of everything only a grown-up should open or decide: press
## and hold for three seconds, or the family's PIN. Behind it is the Parent
## Academy (scripts/ui/academy). The game sends nothing anywhere; what it keeps
## stays on this device (docs/REVIEW.md).
##
## The small summaries of the open garden (this week, what to ask about) stand
## here too: the weekly picture (week_summary.gd) and the Academy use them.

const Ahead := preload("res://scripts/ui/academy/academy_ahead.gd")
const Look := preload("res://scripts/ui/academy/look.gd")
const Week := preload("res://scripts/academy/week_view.gd")
const Pin := preload("res://scripts/parent_pin.gd")
const HOLD_SECONDS := 3.0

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

## Opens the Academy where relatives get a place in the village.
var family_first := false
var academy: ModalPanel
var _hold: HoldButton


## The gate in front of this page. With `then`, the same gate stands in front
## of something else only a grown-up should decide (starting a new garden
## erases the old one): `why` says what, and passing it calls `then`.
func show_gate(why := "", then := Callable()) -> void:
	theme = Look.theme()
	open(620, Look.PAPER)
	(get_child(0) as ColorRect).color = Look.GROUND
	content.get_parent().add_theme_stylebox_override("panel", Look.box(Look.PAPER, Look.LINE, 12, 32, 28))
	content.add_child(UiStyle.label(tr("For grown-ups"), "HeadingLabel"))
	if not why.is_empty():
		content.add_child(UiStyle.label(why))
	if not then.is_valid():
		add_child(Ahead.new()) # the hold is time enough to read the pages in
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
		content.add_child(instruction)
		_hold = HoldButton.new(tr("Hold here"), HOLD_SECONDS)
		_hold.set_meta(&"spoken", "")
		_hold.custom_minimum_size *= clampf(Look.scale(), 1.0, 1.4)
		for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
			_hold.add_theme_stylebox_override(state, Look.box(Look.PAPER if state != "pressed" else Look.TINT, Color.TRANSPARENT, 200, 0, 0))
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
	return Week.span(Days.current_day)


## This week in numbers (week_view.gd).
static func week_stats() -> Dictionary:
	return Week.stats(Journal.entries(), Days.current_day)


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
## The open garden's, unless another journal is given.
static func talk_questions(limit := 3, all: Array = Journal.entries(), today := Days.current_day) -> PackedStringArray:
	var special := PackedStringArray()
	var general := PackedStringArray()
	for i in range(all.size() - 1, -1, -1):
		var e: Dictionary = all[i]
		if int(e.get("day", 0)) < today - 6:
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


## The gate is passed: the Academy stands in its place and closes with it.
func _show_page() -> void:
	for c in get_children():
		if c is CanvasItem:
			(c as CanvasItem).hide()
	academy = Ahead.piece(Ahead.PANEL).new()
	add_child(academy)
	academy.closed.connect(close)
	academy.call("open_academy", 0, "family" if family_first else "home", {"house": true} if family_first else {})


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
		if size.y > 150 and size.x > 155 and get_theme_constant("plain", "Button") != 1:
			Icon.draw(self, "leaf", Rect2(c + Vector2(-18, -62), Vector2(36, 36)))
		draw_arc(c, r, -PI / 2.0, -PI / 2.0 + TAU, 48, Color(0.5, 0.55, 0.5, 0.25), 6.0, true)
		if progress > 0.0:
			draw_arc(c, r, -PI / 2.0, -PI / 2.0 + TAU * progress, 48, Color("1b5e50"), 6.0, true)
