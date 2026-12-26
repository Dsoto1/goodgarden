extends "res://scripts/ui/academy/filters_page.gd"
## The lesson library. Every lesson is work the game really has. Eight at a
## time are on the page; the rest are only looked up when somebody turns it.
## What is typed finds lessons while it is typed.
## args: find (the filters, see CurriculumRegistry.find), at.

const EACH := 8

var _found: VBoxContainer
var _pause: Timer


func build() -> void:
	title = "Add lessons" if not desk.wish.is_empty() else "Library"
	var find: Dictionary = args.get_or_add("find", {})
	if not desk.wish.is_empty():
		words(card("", self, Look.TINT), desk.wish.words).name = "Wish"
		if desk.wish.get("more", false):
			foot(desk.wish.back, desk.back, "Chosen")
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	add_child(line)
	var typed := field(line, "", str(find.get("text", "")), 60, _typed, "Search lessons, topics or Bible books")
	typed.name = "Search"
	typed.set_meta(&"spoken", tr("Search lessons"))
	typed.clear_button_enabled = true
	typed.text_submitted.connect(func(_t: String) -> void: typed.release_focus()) # puts a tablet's keyboard away
	var others := find.keys().filter(func(k: String) -> bool: return not k in ["text", "subject"])
	tap(line, "Filters", func() -> void: desk.go("filters", {"find": find})).name = "Filters"
	var subjects := flow()
	chip(subjects, "All subjects", not find.has("subject"), _set_subject.bind(null))
	for s: Array in Registry.SUBJECTS:
		var b := chip(subjects, s[3], find.get("subject") == s[0], _set_subject.bind(s[0]))
		b.name = "Subject_" + s[0]
		b.set_meta(&"spoken", tr(s[1]))
	if not others.is_empty():
		var on := flow()
		on.name = "Active"
		for key: String in others:
			var b := tap(on, "%s: %s  ×" % [tr(name_of(key)), said(key).get_slice(" (", 0)], func() -> void:
				args.at = 0
				set_filter(find, key, null)
				desk.redraw())
			b.name = "Off_" + key
			b.set_meta(&"spoken", tr("Remove filter: %s") % tr(name_of(key)))
		tap(on, "Clear all", func() -> void:
			args.at = 0
			for key: String in others:
				find.erase(key)
			desk.redraw(), "QuietButton").name = "Clear"
	_found = VBoxContainer.new()
	_found.add_theme_constant_override("separation", 14)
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
	var found := Registry.find(args.find, child.progress, child.day)
	var pages := ceili(found.size() / float(EACH))
	var at := clampi(int(args.get("at", 0)), 0, maxi(pages - 1, 0))
	small(_found, tr("%d lessons") % found.size() if found.size() != 1 else tr("1 lesson")).name = "Count"
	var box := list("", _found)
	for lesson in found.slice(at * EACH, (at + 1) * EACH):
		lesson_to_add(box, lesson, args.find.get("level", ""))
	if found.is_empty():
		note(box, "No lessons match. Try another word or fewer filters.")
	pager(_found, at, pages, func(to: int) -> void:
		args.at = to
		desk.redraw())


func _typed(said_words: String) -> void:
	args.at = 0
	set_filter(args.find, "text", said_words if not said_words.strip_edges().is_empty() else null)
	_pause.start()


func _set_subject(id: Variant) -> void:
	args.at = 0
	set_filter(args.find, "subject", id)
	desk.redraw()
