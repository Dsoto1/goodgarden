extends ModalPanel
## The grown-up chooses a starting point. Only the creator keeps this
## choice until the child confirms the new garden.

signal chosen(level: String)

const PICTURES := {"younger": "seedling", "older": "flower", "oldest": "tree"}
const EXAMPLES := {
	"younger": "Counting and first words",
	"older": "Sums and telling time",
	"oldest": "Fractions and reading letters",
}


func show_levels(current: String) -> void:
	name = "StartingLevel"
	painted_page(936, "desk")
	content.add_theme_constant_override("separation", 10)
	heading(tr("Learning level"), "book").add_theme_font_size_override("font_size", mini(46, roundi(38 * UiStyle.text_scale())))
	var hint := UiStyle.label(tr("Ages are a guide. You can adjust each subject later in Parent Academy."), "SmallLabel")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", mini(29, roundi(24 * UiStyle.text_scale())))
	content.add_child(hint)
	var buttons: Array[Button] = []
	for id: String in LearningRecord.LEVELS:
		var label := tr(LearningRecord.LEVEL_NAMES[id][0])
		var b := UiStyle.story_button(label + "   ·   " + tr(EXAMPLES[id]), id == current, PICTURES[id])
		b.name = "Choose_" + id
		b.custom_minimum_size.y = 86
		b.add_theme_font_size_override("font_size", mini(31, roundi(28 * UiStyle.text_scale())))
		b.pressed.connect(_choose.bind(id), CONNECT_DEFERRED)
		content.add_child(b)
		buttons.append(b)
	var back := UiStyle.story_button(tr("Back"), false, "back")
	back.pressed.connect(close)
	add_buttons([back])
	_focus_button.call_deferred(buttons[LearningRecord.LEVELS.find(current)])


func _choose(id: String) -> void:
	if not is_queued_for_deletion():
		chosen.emit(id)
		close()
