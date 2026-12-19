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
	# An invitation to just one thing. Come back later and the same letter
	# points to the next place, including any missed prerequisite.
	var jobs := TodaysWork.jobs(data)
	var step := TodaysWork.next_in(jobs)
	if not step.is_empty():
		var row := TodaysWork.row(step, "LetterLabel", 46, true)
		content.add_child(row)
		spoken += "\n" + (row.get_child(2) as Label).text
	elif not jobs.is_empty():
		var thanks := tr(str(data.get("done", "Thank you for helping!")))
		content.add_child(UiStyle.label(thanks, "LetterLabel"))
		spoken += "\n" + thanks
	var note := Journal.find_entry("family", invitation_id, Days.current_day)
	if not note.is_empty():
		body.text = body.text.replace("\n\n", "\n")
		content.add_child(preload("res://scripts/family_letters.gd").keepsake(note))
		spoken += "\nA little note from home. " + str(note.text)
	var hear := UiStyle.read_button(tr("Hear it"))
	hear.pressed.connect(func() -> void: AudioService.narrate(spoken, true))
	var keep := UiStyle.button(tr("Keep it in my journal") if mark_read else tr("Close"), true, "journal" if mark_read else "yes")
	keep.pressed.connect(close)
	var buttons := [hear, keep]
	if not mark_read and Settings.get_value("guide_bird") and not step.is_empty():
		var guide := UiStyle.button(tr("Show the way"), false, "bird")
		guide.pressed.connect(func() -> void:
			close()
			get_tree().call_group("guide_bird", "guide_from_letter"))
		buttons.insert(1, guide)
	add_buttons(buttons)
	AudioService.narrate(spoken)
