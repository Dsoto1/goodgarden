extends ModalPanel
## The child's side of a plan: one invitation, in the parent's own words. What
## else there is today shows only when the child asks. Nothing is ticked or
## counted here, nothing is owed, and "Go and play" is always the big button.
##
## Takes what MorningInvitation.today returns. The morning letter now carries
## the invitation itself. This card, with its question, is a proposal for what
## could open behind it (docs/design/PARENT_ACADEMY.md).

const Letter := preload("res://scripts/academy/morning_invitation.gd")
const Registry := preload("res://scripts/academy/curriculum_registry.gd")

var _plans := {}


func show_plan(plans: Dictionary, asked := false) -> void:
	_plans = plans
	if content == null:
		painted_page(820, "desk")
	for c in content.get_children():
		content.remove_child(c)
		c.queue_free()
	_button_rows.clear()
	heading(tr("A little note from home"), "heart")
	var said := PackedStringArray()
	if not plans.next.is_empty():
		said.append(Letter.words(plans.next))
		_line(plans.next, "PromptLabel")
	if asked:
		content.add_child(UiStyle.label(tr("Or one of these, if you like:")))
		for item: Dictionary in plans.also:
			said.append(Letter.words(item))
			_line(item, "")
	var play := UiStyle.story_button(tr("Go and play"), true, "sun")
	play.pressed.connect(close)
	var buttons := [play]
	if not plans.also.is_empty() and not asked:
		var more := UiStyle.story_button(tr("What else is there?"), false, "wonder")
		more.name = "More"
		more.pressed.connect(show_plan.bind(plans, true), CONNECT_DEFERRED)
		buttons.push_front(more)
	var read := UiStyle.read_button(tr("Read to me"))
	read.pressed.connect(func() -> void: AudioService.narrate("  ".join(said)))
	buttons.push_front(read)
	add_buttons(buttons)
	refit()


func _line(item: Dictionary, kind: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	content.add_child(row)
	var lesson := Registry.lesson(item.lesson)
	row.add_child(Icon.Glyph.new(Registry.subject_icon(lesson.subjects[0]) if not lesson.is_empty() else "home", 64 if kind == "PromptLabel" else 44))
	var l := UiStyle.label(Letter.words(item), kind)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
