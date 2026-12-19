extends RefCounted
## Learning and time controls for one child, for the grown-ups' page
## (Parent Garden). Codex wires `build` into ParentPanel; everything here is
## kept in the open garden (WorldState "family.controls.*"), so each child
## has their own choices.
##
##   const FamilyControls := preload("res://scripts/ui/family_controls.gd")
##   FamilyControls.build(_body)

const Paths := preload("res://scripts/family_controls/learning_paths.gd")
const Limit := preload("res://scripts/family_controls/playtime_limit.gd")
const Profile := preload("res://scripts/child_profile.gd")
const CARD := Color("fffdf6")
const HEADING := Color("7a4a24")


static func build(parent: VBoxContainer) -> void:
	var root := VBoxContainer.new()
	root.name = "FamilyControls"
	root.add_theme_constant_override("separation", 10)
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(root)
	_learning(root)
	_playtime(root)


static func _child() -> String:
	var name := Profile.nickname()
	return name if not name.is_empty() else TranslationServer.translate("your child")


static func _group(parent: Control, title: String, about: String) -> VBoxContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiStyle.card(CARD, 12))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	var head := UiStyle.label(title)
	head.add_theme_color_override("font_color", HEADING)
	col.add_child(head)
	col.add_child(UiStyle.label(about, "SmallLabel"))
	return col


# --- Learning ------------------------------------------------------------------

static func _learning(root: VBoxContainer) -> void:
	var level := Paths.level()
	var level_name := TranslationServer.translate("younger (about 5 to 7)") if level == "younger" else TranslationServer.translate("older (about 8 to 10)")
	var col := _group(root, TranslationServer.translate("What %s enjoys") % _child(),
		TranslationServer.translate("Choose a few interests to see real work coming up in this garden, at the %s work level. Letters and days stay the same; this only shows where to look.") % level_name)
	col.name = "Learning"
	var chips := HFlowContainer.new()
	chips.name = "Interests"
	chips.add_theme_constant_override("h_separation", 8)
	chips.add_theme_constant_override("v_separation", 8)
	col.add_child(chips)
	var list := VBoxContainer.new()
	list.name = "Suggestions"
	list.add_theme_constant_override("separation", 8)
	var chosen := Paths.chosen()
	for k: Array in Paths.KINDS:
		var id := str(k[0])
		var chip := UiStyle.button(TranslationServer.translate(str(k[1])), false, str(k[2]))
		chip.name = id
		chip.toggle_mode = true
		chip.button_pressed = chosen.has(id)
		# A chosen interest turns green, so the choice reads at a glance.
		chip.theme_type_variation = "PrimaryButton" if chip.button_pressed else ""
		chip.set_meta(&"spoken", TranslationServer.translate(str(k[1])))
		chip.toggled.connect(func(on: bool) -> void:
			chip.theme_type_variation = "PrimaryButton" if on else ""
			Paths.toggle(id, on)
			_fill(list))
		chips.add_child(chip)
	col.add_child(list)
	_fill(list)


static func _fill(list: VBoxContainer) -> void:
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()
	var interests := Paths.chosen()
	if interests.is_empty():
		list.add_child(UiStyle.label(TranslationServer.translate("Choose one or more to see ideas."), "SmallLabel"))
		_refit(list)
		return
	var level := Paths.level()
	var ideas := Paths.suggestions(interests, level)
	if ideas.is_empty():
		list.add_child(UiStyle.label(TranslationServer.translate("No more work is planned in the next two weeks of this garden."), "SmallLabel"))
	var told_filler := false
	for idea: Dictionary in ideas:
		if idea.get("filler", false) and not told_filler:
			told_filler = true
			list.add_child(UiStyle.label(TranslationServer.translate("Nothing else matches soon. Also coming up:"), "SmallLabel"))
		list.add_child(_idea_card(idea))
	_refit(list)


static func _idea_card(idea: Dictionary) -> Control:
	var card := PanelContainer.new()
	card.name = "Idea_" + str(idea.id)
	var style := UiStyle.card(Color("eef4e6"), 10)
	style.set_content_margin_all(12)
	card.add_theme_stylebox_override("panel", style)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	card.add_child(col)
	var title := UiStyle.label(TranslationServer.translate(str(idea.title)))
	title.add_theme_color_override("font_color", Color("345d46"))
	col.add_child(title)
	col.add_child(UiStyle.label(TranslationServer.translate(str(idea.when)), "SmallLabel"))
	col.add_child(UiStyle.label(TranslationServer.translate("Where: %s") % TranslationServer.translate(str(idea.where)), "SmallLabel"))
	var skills: PackedStringArray = idea.get("practises", PackedStringArray())
	if not skills.is_empty():
		col.add_child(UiStyle.label(TranslationServer.translate("Practises: %s") % ", ".join(skills), "SmallLabel"))
	return card


# --- Playtime ------------------------------------------------------------------

static func _playtime(root: VBoxContainer) -> void:
	var col := _group(root, TranslationServer.translate("Playtime"),
		TranslationServer.translate("Off unless you choose a limit. A few minutes before the end, a note says time is nearly up. When it is, the game waits until your child is between activities, saves the garden and says goodbye. Nothing is cut off midway."))
	col.name = "Playtime"
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 10)
	col.add_child(row)
	var words := UiStyle.label(TranslationServer.translate("Daily limit:"))
	words.autowrap_mode = TextServer.AUTOWRAP_OFF
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(words)
	var pick := OptionButton.new()
	pick.name = "Limit"
	pick.custom_minimum_size = Vector2(200, 56)
	for m: int in Limit.OPTIONS:
		pick.add_item(TranslationServer.translate("Off") if m == 0 else TranslationServer.translate("%d minutes") % m, m)
	pick.select(maxi(0, Limit.OPTIONS.find(Limit.limit_minutes())))
	row.add_child(pick)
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
		var more := UiStyle.button(TranslationServer.translate("Add %d minutes today") % m, false, "sun")
		more.name = "Add%d" % m
		more.pressed.connect(func() -> void:
			Limit.grant_extra(m)
			_update_playtime(status, note, extra))
		extra.add_child(more)
	pick.item_selected.connect(func(i: int) -> void:
		Limit.set_limit(pick.get_item_id(i))
		_update_playtime(status, note, extra))
	_update_playtime(status, note, extra)


static func _update_playtime(status: Label, note: Label, extra: Control) -> void:
	status.text = Limit.summary()
	extra.visible = Limit.is_on()
	var rest := int(Settings.get_value("session_minutes"))
	if not Limit.is_on():
		note.text = TranslationServer.translate("The gentle rest reminder (under Time) is separate: it suggests a break once and never stops play.") if rest > 0 else ""
	elif Limit.covers_rest_reminder(rest):
		note.text = TranslationServer.translate("The limit’s own note replaces the gentle rest reminder, which would come at about the same time.")
	elif rest > 0:
		note.text = TranslationServer.translate("The gentle rest reminder still comes first, after %d minutes.") % rest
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
