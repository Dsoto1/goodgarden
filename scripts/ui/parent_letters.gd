extends VBoxContainer
## All edits stay with the open garden. A draft is private until queued.
const Mail := preload("res://scripts/family_letters.gd")
const Profile := preload("res://scripts/child_profile.gd")
const EXAMPLES := [
	"Could you water a plant at home and tell me what you notice?",
	"At supper, could you put out one napkin for each person?",
	"Think of someone who might like a little kindness today. What could you do?",
]
var panel: ModalPanel
var editor: LineEdit
var _editing := -1
var _preview: Label
var _submit: Button


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	_build()


func _build() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var child := Profile.nickname()
	var heading := "Letters for " + (child if not child.is_empty() else "your gardener")
	add_child(UiStyle.label(heading, "HeadingLabel"))
	add_child(UiStyle.label("One note goes into each weekday letter they open. Weekends stay free. Use nicknames and leave out private details.", "SmallLabel"))
	var lines := Mail.pending()
	var place := _editing if _editing >= 0 else lines.size()
	var date := Mail.next_day(place)
	if place < Mail.LIMIT and date > 0:
		editor = LineEdit.new()
		editor.placeholder_text = "Write one small thing to try together…"
		editor.max_length = Mail.LENGTH
		editor.custom_minimum_size.y = 62
		if _editing >= 0:
			editor.text = lines[_editing]
		add_child(editor)
		var ideas := HFlowContainer.new()
		for i in EXAMPLES.size():
			var idea := UiStyle.story_button(["Garden", "Supper", "Kindness"][i], false, ["seedling", "bread", "heart"][i])
			idea.pressed.connect(func() -> void:
				editor.text = EXAMPLES[i]
				_preview_text(editor.text))
			ideas.add_child(idea)
		add_child(ideas)
		_preview = UiStyle.label("", "LetterLabel")
		_preview.auto_translate = false
		add_child(_preview)
		var action := HFlowContainer.new()
		_submit = UiStyle.story_button("Save changes" if _editing >= 0 else "Add to letter", true, "letter")
		_submit.pressed.connect(_save)
		action.add_child(_submit)
		if _editing >= 0:
			var cancel := UiStyle.story_button("Cancel")
			cancel.pressed.connect(_edit.bind(-1))
			action.add_child(cancel)
		var when := UiStyle.label("Next weekday letter" if place == 0 else "Letter %d in line" % (place + 1), "SmallLabel")
		when.autowrap_mode = TextServer.AUTOWRAP_OFF
		when.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		action.add_child(when)
		add_child(action)
		editor.text_changed.connect(_preview_text)
		_preview_text(editor.text)
	else:
		add_child(UiStyle.label("All available letters have notes." if lines.size() > 0 else "There are no more scheduled letters in this garden."))
	for i in lines.size():
		var row := HBoxContainer.new()
		var label := UiStyle.label("%d. %s" % [i + 1, lines[i]], "SmallLabel")
		label.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(label)
		var edit := UiStyle.story_button("Edit")
		edit.pressed.connect(_edit.bind(i))
		row.add_child(edit)
		var remove := UiStyle.story_button("Remove")
		remove.pressed.connect(func() -> void:
			Mail.remove(i)
			_edit(-1))
		row.add_child(remove)
		add_child(row)
	var count := 0
	for i in range(Journal.entries().size() - 1, -1, -1):
		var e := Journal.entries()[i]
		if e.kind != "family":
			continue
		if count == 0:
			add_child(UiStyle.label("Recently opened"))
		add_child(UiStyle.label("Day %d · %s · %s" % [e.day, "Tried" if e.tried else "Opened", e.text], "SmallLabel"))
		count += 1
		if count == 5:
			break
	if panel:
		panel.refit()


func _preview_text(line: String) -> void:
	_preview.text = line.strip_edges()
	_preview.visible = not _preview.text.is_empty()
	_submit.disabled = not _preview.visible
	if panel:
		panel.refit()


func _save() -> void:
	if Mail.write(editor.text, _editing):
		_edit(-1)


func _edit(index: int) -> void:
	_editing = index
	_build()
