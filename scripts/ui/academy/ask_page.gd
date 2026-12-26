extends "res://scripts/ui/academy/academy_page.gd"
## One question with many answers, twelve to a page. A long list can be looked
## through by typing. args: title, about, options [[value, words, icon?]],
## current, then.

const EACH := 12

var _list: VBoxContainer


func build() -> void:
	title = args.title
	icon = "lens"
	if not str(args.about).is_empty():
		words(self, args.about, "SmallLabel")
	if args.options.size() > EACH * 2:
		var typed := field(self, "", args.get("text", ""), 40, func(said: String) -> void:
			args.text = said
			args.at = 0
			_fill(), "Type a word to find one")
		typed.name = "Find"
		typed.set_meta(&"spoken", tr("Type a word to find one"))
		typed.text_submitted.connect(func(_t: String) -> void: typed.release_focus())
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 10)
	add_child(_list)
	_fill()


func _fill() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var asked := str(args.get("text", ""))
	var options: Array = args.options if asked.strip_edges().is_empty() else args.options.filter(func(o: Array) -> bool: return Registry.hears(tr(o[1]), asked))
	var pages := ceili(options.size() / float(EACH))
	var at := clampi(int(args.get("at", _page_of_current())), 0, maxi(pages - 1, 0))
	var g := grid(columns(2), _list)
	for o: Array in options.slice(at * EACH, (at + 1) * EACH):
		var b := chip(g, o[1], o[0] == args.current, func() -> void: desk.answer(args.then, o[0]), o[2] if o.size() > 2 else "")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if options.is_empty():
		words(_list, "Nothing is called that. Try another word.")
	pager(_list, at, pages, func(to: int) -> void:
		args.at = to
		desk.redraw())


func _page_of_current() -> int:
	for n in args.options.size():
		if args.options[n][0] == args.current:
			return n / EACH
	return 0
