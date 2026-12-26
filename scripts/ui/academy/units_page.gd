extends "res://scripts/ui/academy/academy_page.gd"
## The family's own units: lessons and real-life things that belong together.
## What this child is in the middle of comes first, then the rest by name.
## args: at, shelf.

const EACH := 6


func build() -> void:
	title = "Units"
	icon = "box"
	foot("Make a unit", "seedling", func() -> void: _open(papers.add_unit({"title": tr("New unit"), "shelf": args.get("shelf", "")}), ""), "New")
	words(self, "A unit gathers lessons and things you do at home around one idea. Give it to one child or to several, as often as you like.", "SmallLabel")
	var do := flow()
	tap(do, "Start from an idea…", "wonder", func() -> void: desk.go("ideas"), papers.units.is_empty()).name = "Ideas"
	var shelves := papers.shelves()
	var only: String = args.get("shelf", "") if args.get("shelf", "") in shelves else ""
	if not shelves.is_empty():
		var pick := flow()
		chip(pick, "All", only.is_empty(), _shelf.bind(""))
		for s in shelves:
			chip(pick, s, s == only, _shelf.bind(s)).auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var so_far := {}
	for unit: Dictionary in papers.units:
		so_far[unit.id] = Papers.unit_so_far(unit.id, plan)
	var shown := papers.units.filter(func(u: Dictionary) -> bool: return only.is_empty() or u.shelf == only)
	var under_way := func(u: Dictionary) -> bool: return so_far[u.id].total > 0 and not so_far[u.id].over
	shown.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if under_way.call(a) != under_way.call(b):
			return under_way.call(a)
		return a.title.naturalnocasecmp_to(b.title) < 0)
	var pages := ceili(shown.size() / float(EACH))
	var at := clampi(int(args.get("at", 0)), 0, maxi(pages - 1, 0))
	for unit: Dictionary in shown.slice(at * EACH, (at + 1) * EACH):
		var under := PackedStringArray([tr("%d things") % unit.lessons.size()])
		if not unit.shelf.is_empty() and only.is_empty():
			under.append(unit.shelf)
		var so: Dictionary = so_far[unit.id]
		if so.over:
			under.append(tr("%s has finished it") % child.name)
		elif so.total > 0:
			under.append(tr("in %s’s plan, %d of %d done") % [child.name, so.done, so.total])
		row(self, unit.title, "  ·  ".join(under), "box", func() -> void: desk.go("unit", {"id": unit.id}), CARD, true)
	if papers.units.is_empty():
		words(self, "No units yet. An idea is the quickest way to begin: it comes filled, and you change what you like.")
	pager(self, at, pages, func(to: int) -> void:
		args.at = to
		desk.redraw())


func _shelf(name_of: String) -> void:
	args.shelf = name_of
	args.at = 0
	desk.redraw()


func _open(id: String, said: String) -> void:
	desk.keep_papers(said)
	desk.go("unit", {"id": id})
