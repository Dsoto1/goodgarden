extends "res://scripts/ui/academy/academy_page.gd"
## The lesson library. Every lesson is work the game really has. Six at a
## time are on the page; the rest are only looked up when somebody turns it.
## args: find (the filters, see CurriculumRegistry.find), at.

const EACH := 6
const SEEN := [["new", "Not tried yet"], ["explored", "Explored before"], ["again", "Worth another visit"], ["soon", "Coming soon in the story"]]


func build() -> void:
	title = "Lesson library"
	var find: Dictionary = args.get_or_add("find", {})
	if not desk.wish.is_empty():
		var asked := HBoxContainer.new()
		card(self, Color("fff0b8")).add_child(asked)
		var said := words(asked, desk.wish.words)
		said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		said.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tap(asked, "Never mind", "back", func() -> void:
			desk.wish = {}
			desk.redraw())
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	add_child(line)
	var typed := field(line, "", str(find.get("text", "")), 60, func(said: String) -> void: find.text = said, "Look for bread, sharing, Luke…")
	typed.name = "Search"
	typed.set_meta(&"spoken", tr("Look for a lesson"))
	typed.text_submitted.connect(func(_t: String) -> void: _again())
	tap(line, "Look", "lens", _again).name = "Look"
	var subjects := flow()
	chip(subjects, "All", not find.has("subject"), _set_filter.bind("subject", null))
	for s: Array in Registry.SUBJECTS:
		var b := chip(subjects, s[3], find.get("subject") == s[0], _set_filter.bind("subject", s[0]), s[2])
		b.name = "Subject_" + s[0]
		b.set_meta(&"spoken", tr(s[1]))
	var more := subjects
	for l: Array in Registry.LEVELS:
		var b := chip(more, str(l[1]).get_slice(" (", 0), find.get("level") == l[0], _set_filter.bind("level", l[0] if find.get("level") != l[0] else null))
		b.name = "Level_" + l[0]
		b.set_meta(&"spoken", tr(l[1]))
	var others := find.keys().filter(func(k: String) -> bool: return not k in ["text", "subject", "level"]).size()
	tap(more, "More filters" if others == 0 else tr("Filters (%d)") % others, "settings", func() -> void: desk.go("filters", {"find": find})).name = "Filters"
	if not find.is_empty():
		tap(more, "Clear", "restart", func() -> void:
			args.find = {}
			_again()).name = "Clear"
	var found := Registry.find(find, child.progress, child.day)
	var pages := ceili(found.size() / float(EACH))
	var at := clampi(int(args.get("at", 0)), 0, maxi(pages - 1, 0))
	words(self, tr("%d lessons") % found.size() if found.size() != 1 else tr("1 lesson"), "SmallLabel").name = "Count"
	for lesson in found.slice(at * EACH, (at + 1) * EACH):
		lesson_row(self, lesson)
	if found.is_empty():
		words(self, "Nothing fits all of that. Try fewer filters, or another word.")
	pager(self, at, pages, func(to: int) -> void:
		args.at = to
		desk.redraw())


func _set_filter(key: String, value: Variant) -> void:
	set_filter(args.find, key, value)
	_again()


static func set_filter(find: Dictionary, key: String, value: Variant) -> void:
	if value == null:
		find.erase(key)
	else:
		find[key] = value
	if key == "subject":
		for narrower: String in ["skill", "strand", "area"]:
			find.erase(narrower) # it may not be in the new subject
	elif key == "book":
		find.erase("chapter")


func _again() -> void:
	args.at = 0
	if str(args.find.get("text", "")).strip_edges().is_empty():
		args.find.erase("text")
	desk.redraw()
