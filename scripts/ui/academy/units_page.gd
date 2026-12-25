extends "res://scripts/ui/academy/academy_page.gd"
## The family's own units: lessons and real-life things that belong together.

const EACH := 6


func build() -> void:
	title = "Units"
	icon = "box"
	words(self, "A unit gathers lessons and things you do at home around one idea. Give it to one child or to several.", "SmallLabel")
	var do := flow()
	tap(do, "Make a unit", "seedling", func() -> void:
		var id := papers.add_unit({"title": tr("New unit")})
		desk.keep_papers()
		desk.go("unit", {"id": id}), true).name = "New"
	if not papers.units.any(func(u: Dictionary) -> bool: return u.title == Papers.EXAMPLE.title):
		tap(do, "Start from “Bread From Seed to Table”", "bread", func() -> void:
			var id := papers.add_unit(Papers.EXAMPLE)
			desk.keep_papers("Yours to change as you like.")
			desk.go("unit", {"id": id})).name = "Example"
	var pages := ceili(papers.units.size() / float(EACH))
	var at := clampi(int(args.get("at", 0)), 0, maxi(pages - 1, 0))
	for unit: Dictionary in papers.units.slice(at * EACH, (at + 1) * EACH):
		var so := Papers.unit_so_far(unit.id, plan)
		var under := tr("%d things") % unit.lessons.size()
		if so.total > 0:
			under += "  ·  " + (tr("%s has finished it") % child.name if so.over else tr("in %s’s plan") % child.name)
		row(self, unit.title, under, "box", func() -> void: desk.go("unit", {"id": unit.id}), CARD, true)
	if papers.units.is_empty():
		words(self, "No units yet.")
	pager(self, at, pages, func(to: int) -> void:
		args.at = to
		desk.redraw())
