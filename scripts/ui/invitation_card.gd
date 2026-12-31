class_name InvitationCard
extends ModalPanel
## A letter, usually from Miriam. Opening it keeps it in the Journal.


var _preview := {}
var _start: Button


## For a grown-up's page: how a letter will look with this planned lesson.
## Nothing is read, kept, chosen or opened by looking.
func show_preview(invitation_id: String, item: Dictionary) -> void:
	_preview = item
	show_invitation(invitation_id, false)


func show_invitation(invitation_id: String, mark_read := true) -> void:
	var data := Invitations.open(invitation_id) if mark_read else Content.get_invitation(invitation_id)
	painted_page(820, "letter")
	var spoken := tr(str(data.get("body", "")))
	var body := UiStyle.label(preload("res://scripts/ui/greeting_words.gd").opening(spoken), "LetterLabel")
	if UiStyle.text_scale() >= 1.3:
		body.text = body.text.replace("\n\n", "\n")
	content.add_child(body)
	var sig := UiStyle.label("— %s" % tr(str(data.get("signature", ""))), "LetterLabel")
	sig.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sig.add_theme_color_override("font_color", Color("165949"))
	content.add_child(sig)
	sig.add_theme_font_size_override("font_size", mini(36, sig.get_theme_font_size("font_size")))
	# An invitation to just one thing. Come back later and the same letter
	# points to the next place, including any missed prerequisite.
	var jobs := TodaysWork.jobs(data)
	var step := TodaysWork.next_in(jobs)
	if not step.is_empty():
		var row := TodaysWork.row(step, "LetterLabel", 46, true)
		content.add_child(row)
		# The picture and destination belong beside the action buttons.
		# Even a long letter from home must leave this first task visible.
		_button_rows.append(row)
		var task := row.get_child(2) as Label
		task.add_theme_font_size_override("font_size", mini(36, task.get_theme_font_size("font_size")))
		spoken += "\n" + task.text
	elif not jobs.is_empty():
		var thanks := tr(str(data.get("done", "Thank you for helping!")))
		content.add_child(UiStyle.label(thanks, "LetterLabel"))
		spoken += "\n" + thanks
	var prize := preload("res://scripts/world/parade_route.gd").prize(Days.current_day)
	if not prize.is_empty() and not World.is_open(prize) and invitation_id == Days.definition().get("invitation"):
		var festival := HBoxContainer.new()
		festival.add_child(Icon.Glyph.new("flag", 48))
		var line := tr("Today’s parade can open the road to %s early. Find the chalk sun in the square.") % tr(prize.name)
		var hint := UiStyle.label(line, "SmallLabel")
		hint.size_flags_horizontal = SIZE_EXPAND_FILL
		festival.add_child(hint)
		content.add_child(festival)
		spoken += "\n" + line
	var note := Journal.find_entry("family", invitation_id, Days.current_day)
	if not note.is_empty():
		body.text = body.text.replace("\n\n", "\n")
		content.add_child(preload("res://scripts/family_letters.gd").keepsake(note))
		spoken += "\nA little note from home. " + str(note.text)
	if not _preview.is_empty():
		spoken += _offer(_preview)
	elif invitation_id == Days.definition().get("invitation"):
		spoken += _offer(LearningPlan.offer(Days.current_day, step.is_empty()))
	var hear := UiStyle.read_button(tr("Hear it"))
	hear.pressed.connect(func() -> void: AudioService.narrate(spoken, true))
	var save_words := tr("Keep it in my journal") if mark_read else tr("Close")
	var keep := UiStyle.story_button(tr("Later") if _start and _preview.is_empty() else save_words, not _start, "journal" if mark_read else "yes")
	keep.pressed.connect(close)
	var buttons := [hear, keep]
	# The first farm trip is a choice on the actual morning letter. A
	# parent preview or an old letter in the album must never move anyone.
	var first_trip: bool = invitation_id == "inv_day_008" and invitation_id == Days.definition().get("invitation") and mark_read and _preview.is_empty()
	if first_trip and Roads.place_open("farmlands") and (step.get("activity") == "farm_feed" or step.get("fact") == "animals.horse.petted_day"):
		keep.text = tr("Later")
		var ride := UiStyle.story_button(tr("Go by map"), false, "map")
		ride.name = "VisitFarm"
		ride.pressed.connect(func() -> void:
			if not is_queued_for_deletion() and Roads.place_open("farmlands"):
				close()
				get_tree().call_group("main", "travel_to", "farmlands"))
		buttons.append(ride)
		var walk := UiStyle.story_button(tr("Walk there"), true, "walk")
		walk.name = "WalkFarm"
		walk.pressed.connect(_walk_to_farm)
		buttons.append(walk)
	if not mark_read and _preview.is_empty() and Settings.get_value("guide_bird") and not step.is_empty():
		var guide := UiStyle.story_button(tr("Show the way"), false, "bird")
		guide.pressed.connect(func() -> void:
			close()
			get_tree().call_group("guide_bird", "guide_from_letter"))
		buttons.insert(1, guide)
	add_buttons(buttons).alignment = BoxContainer.ALIGNMENT_CENTER
	for button: Button in buttons:
		button.add_theme_font_size_override("font_size", mini(31, button.get_theme_font_size("font_size")))
	if _preview.is_empty():
		if _start:
			_focus_button.call_deferred(_start)
		AudioService.narrate(spoken)


func _walk_to_farm() -> void:
	if is_queued_for_deletion() or not Roads.place_open("farmlands"):
		return
	var main := get_tree().get_first_node_in_group("main") as Main
	if not main or not main.world:
		return
	var world := main.world
	close()
	# Walk out of the cottage before turning by the flower beds.
	var steps := preload("res://scripts/world/farm_directions.gd").route(world, true)
	steps.insert(0, world.anchor("home_door").global_position)
	world.player.walk_along(steps)


## Something from home that came after the letter was read, or on a day without
## one (LearningPlan.news): the same line, on a little note of its own.
func show_note(item: Dictionary) -> void:
	painted_page(820, "letter")
	var title := heading(tr("A little note from home"), "heart")
	var spoken := title.text + "." + _offer(item, "LetterLabel")
	var hear := UiStyle.read_button(tr("Hear it"))
	hear.pressed.connect(func() -> void: AudioService.narrate(spoken, true))
	var play := UiStyle.story_button(tr("Later") if _start else tr("Go and play"), not _start, "back" if _start else "sun")
	play.name = "Play"
	play.pressed.connect(close)
	add_buttons([hear, play]).alignment = BoxContainer.ALIGNMENT_CENTER
	if _start:
		_focus_button.call_deferred(_start)
	AudioService.narrate(spoken)


## What a grown-up planned (LearningPlan): one line below the day's own letter,
## to open, to leave, or to come back to. Something of the family's own ("Come
## find me, we're baking bread") has nothing to open. Returns the words to read.
func _offer(item: Dictionary, size_of := "SmallLabel") -> String:
	var def := Content.get_activity(str(item.get("lesson", "")))
	var line := preload("res://scripts/academy/morning_invitation.gd").words(item)
	if line.is_empty():
		return ""
	var row := HBoxContainer.new()
	row.name = "Planned"
	row.add_theme_constant_override("separation", 10)
	row.add_child(Icon.Glyph.new(DoneSeal.stamp_icon(def) if def else "heart", 44 * UiStyle.text_scale()))
	var words := UiStyle.label(line, size_of)
	words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(words)
	content.add_child(row)
	if def:
		# Even a long family letter keeps the name and launch button together
		# in reach. A note with only a family message has no launch button.
		_button_rows.append(row)
		_start = UiStyle.story_button(tr("Start"), true, "next")
		_start.name = "OpenPlanned"
		_start.pressed.connect(func() -> void:
			if not _preview.is_empty() or is_queued_for_deletion():
				return
			close()
			ActivityRunner.practise.call_deferred(def.id, str(item.get("level", ""))))
		row.add_child(_start)
	return "\n" + line
