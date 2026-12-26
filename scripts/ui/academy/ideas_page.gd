extends "res://scripts/ui/academy/academy_page.gd"
## Units to begin from. Each one becomes the family's own and can be changed
## in every part.

func build() -> void:
	title = "Start from an idea"
	icon = "wonder"
	var all := Papers.ideas()
	for idea: Dictionary in all.filter(func(i: Dictionary) -> bool: return i.of != "topic"):
		row(self, idea.title, idea.about, "box", _begin.bind(idea)).get_parent().name = "Idea_" + idea.get("id", idea.of)
	head(self, "Or gather what the valley has about…")
	words(self, tr("Eight things to begin with, the ones ready in %s’s garden first.") % child.name, "SmallLabel")
	var some := flow()
	for idea: Dictionary in all.filter(func(i: Dictionary) -> bool: return i.of == "topic"):
		tap(some, idea.title, "", _begin.bind(idea)).name = "Topic_" + idea.id


func _begin(idea: Dictionary) -> void:
	var made := Papers.begin(idea, child.garden, plan.placement)
	var id := papers.add_unit(made)
	if id.is_empty():
		desk.say(tr("There is no room for another unit. Take one out first."))
		return
	desk.keep_papers("It’s yours now. Change what you like.")
	desk.go("units") # Back leads there, not to the ideas
	desk.go("unit", {"id": id})
