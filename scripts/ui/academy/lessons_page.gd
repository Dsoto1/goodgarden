extends "res://scripts/ui/academy/filters_page.gd"
## The lesson library. Every lesson is work the game really has. Six at a
## time are on the page; the rest are only looked up when somebody turns it.
## What is typed finds lessons while it is typed.
## args: find (the filters, see CurriculumRegistry.find), at.

const EACH := 6
const FRONT := ["level", "skill", "theme"]

var _found: VBoxContainer
var _clear: Button
var _pause: Timer


func build() -> void:
	title = "Lesson library"
	var find: Dictionary = args.get_or_add("find", {})
	if not desk.wish.is_empty():
		words(card(self, Color("fff0b8")), desk.wish.words)
		if desk.wish.get("more", false):
			alone = true
			foot(desk.wish.back, "back", desk.back, "Chosen")
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	add_child(line)
	var typed := field(line, "", str(find.get("text", "")), 60, _typed, "Look for bread, sharing, Luke…")
	typed.name = "Search"
	typed.set_meta(&"spoken", tr("Look for a lesson"))
	typed.text_submitted.connect(func(_t: String) -> void: typed.release_focus()) # puts a tablet's keyboard away
	_clear = tap(line, "Clear", "restart", func() -> void:
		args.find = {}
		args.at = 0
		desk.redraw())
	_clear.name = "Clear"
	var subjects := flow()
	chip(subjects, "All", not find.has("subject"), _set_subject.bind(null))
	for s: Array in Registry.SUBJECTS:
		var b := chip(subjects, s[3], find.get("subject") == s[0], _set_subject.bind(s[0]), s[2])
		b.name = "Subject_" + s[0]
		b.set_meta(&"spoken", tr(s[1]))
	var narrow := grid(4 if UiStyle.text_scale() < 1.2 else 2)
	for key: String in FRONT:
		var value := said(key).get_slice(" (", 0)
		var name_of: Array = NAMES.filter(func(n: Array) -> bool: return n[0] == key)[0]
		picker(narrow, value if not value.is_empty() else key.capitalize(), not value.is_empty(), name_of[2], pick.bind(key, name_of[1]), key.capitalize())
	var others := find.keys().filter(func(k: String) -> bool: return not k in ["text", "subject", "topic"] + FRONT).size()
	picker(narrow, "More" if others == 0 else tr("More (%d)") % others, others > 0, "settings", func() -> void: desk.go("filters", {"find": find}), "Filters")
	_found = VBoxContainer.new()
	_found.add_theme_constant_override("separation", 10)
	add_child(_found)
	_pause = Timer.new()
	_pause.one_shot = true
	_pause.wait_time = 0.15
	_pause.timeout.connect(_fill)
	add_child(_pause)
	_fill()


## Only what was found is built anew, so the line keeps its cursor.
func _fill() -> void:
	for c in _found.get_children():
		_found.remove_child(c)
		c.queue_free()
	_clear.visible = not args.find.is_empty()
	var found := Registry.find(args.find, child.progress, child.day)
	var pages := ceili(found.size() / float(EACH))
	var at := clampi(int(args.get("at", 0)), 0, maxi(pages - 1, 0))
	words(_found, tr("%d lessons") % found.size() if found.size() != 1 else tr("1 lesson"), "SmallLabel").name = "Count"
	for lesson in found.slice(at * EACH, (at + 1) * EACH):
		lesson_to_add(_found, lesson, args.find.get("level", ""))
	if found.is_empty():
		words(_found, "Nothing fits all of that. Try fewer filters, or another word.")
	pager(_found, at, pages, func(to: int) -> void:
		args.at = to
		desk.redraw())


func _typed(said: String) -> void:
	args.at = 0
	set_filter(args.find, "text", said if not said.strip_edges().is_empty() else null)
	_pause.start()


func _set_subject(id: Variant) -> void:
	args.at = 0
	set_filter(args.find, "subject", id)
	desk.redraw()
