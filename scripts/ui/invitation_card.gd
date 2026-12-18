class_name InvitationCard
extends ModalPanel
## A letter, usually from Miriam. Opening it keeps it in the Journal.


func show_invitation(invitation_id: String, mark_read := true) -> void:
	var data := Invitations.open(invitation_id) if mark_read else Content.get_invitation(invitation_id)
	open(760, Color("fbf3dc"))
	var spoken := tr(str(data.get("body", "")))
	var body := UiStyle.label(preload("res://scripts/ui/greeting_words.gd").opening(spoken), "LetterLabel")
	content.add_child(body)
	var sig := UiStyle.label("— %s" % tr(str(data.get("signature", ""))), "LetterLabel")
	sig.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	content.add_child(sig)
	# The day's jobs, under the letter: the work it asks for and the small
	# everyday ones. The same list stays in the corner of the screen.
	var jobs := TodaysWork.jobs(data)
	if jobs.size() > 1:
		var list := VBoxContainer.new()
		list.add_theme_constant_override("separation", 2)
		content.add_child(list)
		var heading := UiStyle.label(tr("Today's jobs:"), "LetterLabel")
		heading.add_theme_color_override("font_color", Color("7a4a26"))
		list.add_child(heading)
		spoken += "\n" + heading.text
		for j: Dictionary in jobs:
			var row := TodaysWork.row(j, "LetterLabel", 36, true)
			list.add_child(row)
			spoken += "\n" + (row.get_child(2) as Label).text
	var hear := UiStyle.button(tr("Hear it"), false, "speaker")
	hear.pressed.connect(func() -> void: AudioService.narrate(spoken, true))
	var keep := UiStyle.button(tr("Keep it in my journal") if mark_read else tr("Close"), true, "journal" if mark_read else "yes")
	keep.pressed.connect(close)
	var buttons := [hear, keep]
	if not mark_read and Settings.get_value("guide_bird") and not GuideBird.next_job().is_empty():
		var guide := UiStyle.button(tr("Show the way"), false, "bird")
		guide.pressed.connect(func() -> void:
			close()
			get_tree().call_group("guide_bird", "guide_from_letter"))
		buttons.insert(1, guide)
	add_buttons(buttons)
	AudioService.narrate(spoken)
