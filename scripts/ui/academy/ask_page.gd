extends "res://scripts/ui/academy/academy_page.gd"
## One question with many answers, twelve to a page. args: title, about,
## options [[value, words, icon?]], current, then.

const EACH := 12


func build() -> void:
	icon = "lens"
	if not str(args.about).is_empty():
		words(self, args.about, "SmallLabel")
	var options: Array = args.options
	var pages := ceili(options.size() / float(EACH))
	var at := clampi(int(args.get("at", _page_of_current())), 0, maxi(pages - 1, 0))
	var g := grid(columns(2))
	for o: Array in options.slice(at * EACH, (at + 1) * EACH):
		var b := chip(g, o[1], o[0] == args.current, func() -> void: desk.answer(args.then, o[0]), o[2] if o.size() > 2 else "")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	pager(self, at, pages, func(to: int) -> void:
		args.at = to
		desk.redraw())


func _page_of_current() -> int:
	for n in args.options.size():
		if args.options[n][0] == args.current:
			return n / EACH
	return 0
