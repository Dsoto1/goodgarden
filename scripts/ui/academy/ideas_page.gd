extends "res://scripts/ui/academy/academy_page.gd"
## Units to begin from. Each one becomes the family's own and can be changed
## in every part.

func build() -> void:
	title = "Unit templates"
	var ready := list("Ready-made units")
	var all := Papers.ideas()
	for idea: Dictionary in all.filter(func(i: Dictionary) -> bool: return i.of != "topic"):
		row(ready, idea.title, idea.about, _begin.bind(idea)).name = "Idea_" + idea.get("id", idea.of)
	var box := card("By topic")
	small(box, "Makes a unit of eight lessons that you can change.")
	var some := flow(box)
	for idea: Dictionary in all.filter(func(i: Dictionary) -> bool: return i.of == "topic"):
		tap(some, idea.title, _begin.bind(idea)).name = "Topic_" + idea.id


func _begin(idea: Dictionary) -> void:
	var made := Papers.begin(idea, child.garden, plan.placement)
	var id := papers.add_unit(made)
	if id.is_empty():
		desk.say(tr("There is no room for another unit. Delete one first."))
		return
	desk.keep_papers("Unit created.")
	desk.go("units") # Back leads there, not to the ideas
	desk.go("unit", {"id": id})
