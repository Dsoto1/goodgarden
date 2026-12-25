extends RefCounted
## The one line the Parent Garden needs:
##
##   preload("res://scripts/ui/academy/academy_entry.gd").mount(_body, self)
##
## It adds a card with a button to a page of the Parent Garden. The Academy
## then opens over that page, inside it, so it is always behind the same PIN
## or gate and closes with it. Nothing of the Academy loads before the tap.

static func mount(into: Control, panel: Control) -> Button:
	var paper := PanelContainer.new()
	paper.add_theme_stylebox_override("panel", UiStyle.card(Color("fffaf0e6"), 14))
	into.add_child(paper)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 14)
	paper.add_child(line)
	line.add_child(Icon.Glyph.new("book", 48))
	var said := UiStyle.label(TranslationServer.translate("Lessons, a plan for the week and your own records, for each child."), "SmallLabel")
	said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	said.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.add_child(said)
	var b := UiStyle.story_button(TranslationServer.translate("Parent Academy"), true, "calendar")
	b.name = "OpenAcademy"
	b.pressed.connect(func() -> void:
		var academy: Control = load("res://scripts/ui/academy/academy_panel.gd").new()
		panel.add_child(academy)
		academy.call("open_academy"))
	line.add_child(b)
	return b
