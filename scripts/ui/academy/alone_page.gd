extends "res://scripts/ui/academy/academy_page.gd"
## Every skill this child has shown without help, by subject, the newest first.
## args: shelf, at.

const EACH := 10


func build() -> void:
	title = "Does on their own"
	var map := Registry.map() as Curriculum
	var learner: RefCounted = desk.learner()
	var only: String = args.get("shelf", "")
	var shelves := flow()
	chip(shelves, "All subjects", only.is_empty(), _only.bind(""))
	for s: Array in Registry.SUBJECTS:
		if s[0] != "bible": # hearing a story is never a skill
			chip(shelves, s[3], s[0] == only, _only.bind(s[0])).name = "Subject_" + s[0]
	var known: Array = learner.skills_with("independent").filter(func(id: String) -> bool: return only.is_empty() or Curriculum.SHELVES.get(map.skill(id).subject) == only)
	var pages := ceili(known.size() / float(EACH))
	var at := clampi(int(args.get("at", 0)), 0, maxi(pages - 1, 0))
	var box := list()
	for id: String in known.slice(at * EACH, (at + 1) * EACH):
		row(box, map.label(id), learner.words(id), func() -> void: desk.go("skill", {"skill": id})).set_meta(&"skill", id)
	if known.is_empty():
		note(box, "Nothing yet. A skill appears here after a lesson finished without help.")
	pager(self, at, pages, func(to: int) -> void:
		args.at = to
		desk.redraw())


func _only(shelf: String) -> void:
	args.shelf = shelf
	args.at = 0
	desk.redraw()
