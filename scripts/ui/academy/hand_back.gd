extends ModalPanel
## A lesson from the Academy is over and the tablet is in the child's hands.
## This page stands in front of the grown-ups' pages: one big way back to the
## garden, and the family's PIN or gate for whoever wants to plan on. The
## Academy waits behind it exactly as it was left.
##
## Astra: this is where a small closing scene for a lesson done together could
## go. The words never judge, and a story or prayer is only thanked for.

signal play

const PICTURE := 132


func show_card(def: ActivityDefinition, finished: bool) -> void:
	painted_page(820, "meadow")
	var quiet := def.ends_quietly()
	var title := heading(tr("A good place to stop") if not finished else tr("A quiet time together") if quiet else tr("You did it together!"), "heart")
	var picture := Icon.Glyph.new("book" if quiet else DoneSeal.stamp_icon(def), PICTURE)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(picture)
	var line := UiStyle.label((tr("“%s” will be there whenever you like.") if not finished else tr("You shared “%s”.") if quiet else tr("“%s” is finished.")) % tr(def.title), "PromptLabel")
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(line)
	var parents := UiStyle.story_button(tr("For grown-ups"), false, "lock")
	parents.name = "GrownUps"
	parents.pressed.connect(_ask_grown_up)
	var go := UiStyle.story_button(tr("Go and play"), true, "sun")
	go.name = "Play"
	go.pressed.connect(_play)
	add_buttons([parents, go]).alignment = BoxContainer.ALIGNMENT_CENTER
	AudioService.narrate(title.text + ". " + line.text)


func _ask_grown_up() -> void:
	AudioService.stop_narration()
	var gate := ParentPanel.new()
	add_child(gate)
	gate.show_gate("", close)


func _play() -> void:
	close()
	play.emit()


## Back leads to the garden too, never to the pages behind.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		_play()
		get_viewport().set_input_as_handled()
