extends RefCounted
## How long one child plays: the daily limit and the gentle reminder to rest,
## for the grown-ups' pages (academy/play_page.gd). The limit is kept in the
## open garden (WorldState "family.controls.*"), so each child has their own.
##
##   const FamilyControls := preload("res://scripts/ui/family_controls.gd")
##   FamilyControls.build(into)

const Limit := preload("res://scripts/family_controls/playtime_limit.gd")


static func build(parent: VBoxContainer) -> void:
	var root := VBoxContainer.new()
	root.name = "FamilyControls"
	root.add_theme_constant_override("separation", 10)
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(root)
	_playtime(root)


## A name on the left and its choice on the right.
static func _pick(into: Control, title: String, options: Array, now: int) -> OptionButton:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	into.add_child(row)
	var words := UiStyle.label(title)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(words)
	var pick := OptionButton.new()
	pick.custom_minimum_size = Vector2(200, 56)
	for m: int in options:
		pick.add_item(TranslationServer.translate("Off") if m == 0 else TranslationServer.translate("%d minutes") % m, m)
	pick.select(maxi(0, options.find(now)))
	row.add_child(pick)
	return pick


static func _playtime(root: VBoxContainer) -> void:
	var col := root
	var pick := _pick(col, TranslationServer.translate("Daily limit"), Limit.OPTIONS, Limit.limit_minutes())
	pick.name = "Limit"
	col.add_child(UiStyle.label(TranslationServer.translate("A few minutes before the end, your child is told. The game then waits for the activity to finish, saves and stops."), "SmallLabel"))
	var status := UiStyle.label(Limit.summary(), "SmallLabel")
	status.name = "Status"
	col.add_child(status)
	var note := UiStyle.label("", "SmallLabel")
	note.name = "RestNote"
	col.add_child(note)
	var extra := HFlowContainer.new()
	extra.name = "Extra"
	extra.add_theme_constant_override("h_separation", 8)
	col.add_child(extra)
	for m: int in Limit.EXTENSIONS:
		var more := UiStyle.story_button(TranslationServer.translate("Add %d minutes today") % m)
		more.name = "Add%d" % m
		more.pressed.connect(func() -> void:
			Limit.grant_extra(m)
			_update_playtime(status, note, extra))
		extra.add_child(more)
	pick.item_selected.connect(func(i: int) -> void:
		Limit.set_limit(pick.get_item_id(i))
		_update_playtime(status, note, extra))
	var rest := _pick(col, TranslationServer.translate("Rest reminder"), [0, 15, 30, 45], int(Settings.get_value("session_minutes")))
	rest.name = "Rest"
	rest.item_selected.connect(func(i: int) -> void:
		Settings.set_value("session_minutes", rest.get_item_id(i))
		_update_playtime(status, note, extra))
	col.add_child(UiStyle.label(TranslationServer.translate("Suggests a break once. It never stops play."), "SmallLabel"))
	col.move_child(note, -1)
	_update_playtime(status, note, extra)


static func _update_playtime(status: Label, note: Label, extra: Control) -> void:
	status.text = Limit.summary()
	extra.visible = Limit.is_on()
	var rest := int(Settings.get_value("session_minutes"))
	if not Limit.is_on():
		note.text = ""
	elif Limit.covers_rest_reminder(rest):
		note.text = TranslationServer.translate("The daily limit replaces the rest reminder, because both would come at about the same time.")
	elif rest > 0:
		note.text = TranslationServer.translate("The rest reminder still comes first, after %d minutes.") % rest
	else:
		note.text = ""
	note.visible = not note.text.is_empty()
	_refit(status)


## Keeps the grown-ups' card fitted to the screen after the contents change.
static func _refit(node: Node) -> void:
	var n := node
	while n != null:
		if n is ModalPanel:
			(n as ModalPanel).refit()
			return
		n = n.get_parent()
