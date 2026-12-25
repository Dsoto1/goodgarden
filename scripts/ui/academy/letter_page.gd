extends "res://scripts/ui/academy/academy_page.gd"
## What the next morning letter makes of the plan. The game brings it by
## itself; a parent only looks. args: id (one thing, whenever it is planned).


func build() -> void:
	title = "The morning letter"
	icon = "letter"
	var alone: bool = args.has("id")
	var item: Dictionary = plan.items.get(args.id, {}) if alone else Letter.next(plan, Dates.today())
	if item.is_empty():
		words(self, tr("The letter brings %s nothing from the plan now. The letter from the valley comes as always.") % child.name)
		return
	words(self, "The day’s own letter comes first. Below it stands one line from the plan: to open, to leave, or to come back to. Nothing is ever counted or missed.", "SmallLabel")
	var note := card(self, Color("e9f2df"))
	own_words(note, Letter.words(item), "LetterLabel").name = "LetterWords"
	var do := flow()
	tap(do, tr("See the letter as %s would") % child.name, child.icon, _see.bind(item), true).name = "See"
	words(self, _when(item) if alone else tr("It comes with the next letter %s opens. Another garden day on the same real day may bring the next thing.") % child.name, "SmallLabel").name = "When"


func _see(item: Dictionary) -> void:
	var letter := InvitationCard.new()
	desk.add_child(letter)
	letter.show_preview(Letter.letter_from(child.day), item)


func _when(item: Dictionary) -> String:
	if item.date.is_empty():
		return tr("Without a day it waits in the open list, and no letter brings it.")
	if item.how == "suggested" and plan.mode == "village":
		return tr("In Village Life the letter brings no mere ideas. Choose “Planned” or “With me” if it should.")
	if item.state != "planned":
		return tr("It is no longer ahead, so no letter brings it.")
	return tr("The letter can bring it from %s on, one thing at a time.") % Dates.words(item.date)
